import 'dart:async';

import 'package:sebgo_pay/core/notifications/data/datasources/push_installation_remote_datasource.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_installation_lifecycle.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_installation_session_lifecycle.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_notification_service.dart';

/// Synchronise le FID Firebase avec le compte Supabase actif.
///
/// Aucune permission n'est demandée automatiquement et
/// PushNotificationService.register() n'est jamais appelé ici.
class PushInstallationManager
    implements PushInstallationLifecycle, PushInstallationSessionLifecycle {
  final PushNotificationService _pushService;
  final PushInstallationRemoteDataSource _remoteDataSource;
  final String _platform;

  StreamSubscription<String>? _fidSubscription;
  StreamSubscription<String?>? _userSubscription;

  String? _latestFid;
  String? _activeUserId;
  String? _linkedFid;

  bool _started = false;
  bool _disposed = false;
  bool _blockedAccountSwitch = false;
  bool _logoutPrepared = false;

  Object? _lastOperationError;
  StackTrace? _lastOperationStackTrace;

  int _sessionGeneration = 0;
  Future<void> _operationQueue = Future<void>.value();
  final Set<String> _queuedRegistrationKeys = {};

  PushInstallationManager({
    required PushNotificationService pushService,
    required PushInstallationRemoteDataSource remoteDataSource,
    required String platform,
  })  : _pushService = pushService,
        _remoteDataSource = remoteDataSource,
        _platform = platform {
    if (!const {'android', 'ios', 'web'}.contains(platform)) {
      throw ArgumentError.value(platform, 'platform');
    }
  }

  String? get activeUserId => _activeUserId;
  String? get latestFid => _latestFid;
  bool get isAccountSwitchBlocked => _blockedAccountSwitch;
  Object? get lastOperationError => _lastOperationError;
  StackTrace? get lastOperationStackTrace => _lastOperationStackTrace;

  /// Démarre l'écoute des changements de FID et de session.
  @override
  void start({
    required Stream<String?> userIdChanges,
    String? initialUserId,
  }) {
    if (_started || _disposed) return;

    _started = true;
    _activeUserId = initialUserId;

    _fidSubscription = _pushService.onInstallationIdRegistered.listen(
      _onFidReceived,
    );

    _userSubscription = userIdChanges.listen(_onUserChanged);

    final fid = _latestFid;
    if (fid != null && initialUserId != null) {
      _queueRegistration(fid, initialUserId);
    }
  }

  void _onFidReceived(String fid) {
    final normalized = fid.trim();
    if (normalized.isEmpty || _disposed) return;

    _latestFid = normalized;

    final userId = _activeUserId;
    if (userId != null && !_blockedAccountSwitch && !_logoutPrepared) {
      _queueRegistration(normalized, userId);
    }
  }

  void _onUserChanged(String? userId) {
    if (_disposed) return;

    if (userId == null) {
      _activeUserId = null;
      _linkedFid = null;
      _blockedAccountSwitch = false;
      _logoutPrepared = false;
      _sessionGeneration++;
      return;
    }

    final previousUserId = _activeUserId;

    if (_logoutPrepared ||
        (previousUserId != null && previousUserId != userId)) {
      _blockedAccountSwitch = true;
      _activeUserId = userId;
      _sessionGeneration++;
      return;
    }

    _activeUserId = userId;
    _sessionGeneration++;

    final fid = _latestFid;
    if (fid != null && !_blockedAccountSwitch) {
      _queueRegistration(fid, userId);
    }
  }

  void _queueRegistration(String fid, String userId) {
    final generation = _sessionGeneration;
    final registrationKey = '$generation:$userId:$fid';

    if (!_queuedRegistrationKeys.add(registrationKey)) return;

    _enqueue(() async {
      try {
        if (_disposed ||
            _logoutPrepared ||
            _blockedAccountSwitch ||
            _activeUserId != userId ||
            _sessionGeneration != generation) {
          return;
        }

        if (_linkedFid == fid) return;

        final previousFid = _linkedFid;

        if (previousFid != null) {
          await _remoteDataSource.unregister(fid: previousFid);
          _linkedFid = null;
        }

        if (_disposed ||
            _logoutPrepared ||
            _blockedAccountSwitch ||
            _activeUserId != userId ||
            _sessionGeneration != generation ||
            _latestFid != fid) {
          return;
        }

        await _remoteDataSource.register(
          fid: fid,
          platform: _platform,
        );

        // Une session modifiée pendant l'appel distant ne doit jamais
        // être considérée comme une association active pour le nouveau compte.
        if (_disposed ||
            _logoutPrepared ||
            _blockedAccountSwitch ||
            _activeUserId != userId ||
            _sessionGeneration != generation) {
          return;
        }

        _linkedFid = fid;
        _lastOperationError = null;
        _lastOperationStackTrace = null;
      } finally {
        _queuedRegistrationKeys.remove(registrationKey);
      }
    });
  }

  void _enqueue(Future<void> Function() operation) {
    _operationQueue = _operationQueue.then((_) async {
      try {
        await operation();
      } catch (error, stackTrace) {
        _lastOperationError = error;
        _lastOperationStackTrace = stackTrace;
      }
    });
  }

  /// Attend les opérations en cours.
  ///
  /// Les erreurs éventuelles sont consultables via [lastOperationError].
  Future<void> waitForPendingOperations() => _operationQueue;

  /// Active explicitement les notifications sur cet appareil.
  ///
  /// Retourne true uniquement après confirmation de l'association
  /// du FID au compte Supabase qui était connecté au démarrage.
  Future<bool> activate() async {
    if (_disposed) {
      throw StateError('PushInstallationManager déjà détruit.');
    }

    if (!_started ||
        _activeUserId == null ||
        _blockedAccountSwitch ||
        _logoutPrepared) {
      throw StateError('Aucun compte actif autorisé pour cette activation.');
    }

    final userId = _activeUserId!;
    final generation = _sessionGeneration;

    final permissionGranted = await _pushService.requestPermission();

    if (!permissionGranted) {
      throw StateError('Autorisation des notifications refusée.');
    }

    if (_disposed ||
        _activeUserId != userId ||
        _sessionGeneration != generation ||
        _blockedAccountSwitch ||
        _logoutPrepared) {
      throw StateError('La session a changé pendant l’activation.');
    }

    _lastOperationError = null;
    _lastOperationStackTrace = null;

    final fidCompleter = Completer<String>();
    final fidWaitSubscription =
        _pushService.onInstallationIdRegistered.listen((fid) {
      final normalized = fid.trim();
      if (normalized.isNotEmpty && !fidCompleter.isCompleted) {
        fidCompleter.complete(normalized);
      }
    });

    try {
      await _pushService.register();

      final fid = fidCompleter.isCompleted
          ? await fidCompleter.future
          : _latestFid ??
              await fidCompleter.future.timeout(
                const Duration(seconds: 20),
                onTimeout: () => throw TimeoutException(
                  'Aucun identifiant Firebase reçu après activation.',
                ),
              );

      if (_disposed ||
          _activeUserId != userId ||
          _sessionGeneration != generation ||
          _blockedAccountSwitch ||
          _logoutPrepared) {
        throw StateError('La session a changé pendant l’activation.');
      }

      // Le listener principal a également reçu le FID et a placé
      // son association dans la file sérialisée.
      _latestFid = fid;
      _queueRegistration(fid, userId);
      await waitForPendingOperations();

      if (_disposed ||
          _activeUserId != userId ||
          _sessionGeneration != generation ||
          _blockedAccountSwitch ||
          _logoutPrepared) {
        throw StateError('La session a changé pendant l’association.');
      }

      if (_lastOperationError != null || _linkedFid != fid) {
        throw StateError('L’association Firebase au compte a échoué.');
      }

      return true;
    } finally {
      await fidWaitSubscription.cancel();
    }
  }

  /// Relance explicitement l'association du dernier FID connu.
  ///
  /// Retourne true si l'opération s'est terminée sans erreur.
  Future<bool> retryPendingRegistration() async {
    if (_disposed) {
      throw StateError('PushInstallationManager déjà détruit.');
    }

    final fid = _latestFid;
    final userId = _activeUserId;

    if (fid == null ||
        userId == null ||
        _blockedAccountSwitch ||
        _logoutPrepared) {
      return false;
    }

    _lastOperationError = null;
    _lastOperationStackTrace = null;

    _queueRegistration(fid, userId);
    await waitForPendingOperations();

    return _lastOperationError == null;
  }

  /// Dissocie toutes les installations avant la déconnexion Supabase.
  @override
  Future<void> unregisterAll() async {
    if (_disposed) {
      throw StateError('PushInstallationManager déjà détruit.');
    }

    if (_logoutPrepared) return;

    _logoutPrepared = true;
    _sessionGeneration++;

    try {
      await _operationQueue;
      await _remoteDataSource.unregisterAll();

      _activeUserId = null;
      _linkedFid = null;
      _lastOperationError = null;
      _lastOperationStackTrace = null;
    } catch (_) {
      _logoutPrepared = false;
      rethrow;
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;
    await _fidSubscription?.cancel();
    await _userSubscription?.cancel();
    await _operationQueue;
  }
}
