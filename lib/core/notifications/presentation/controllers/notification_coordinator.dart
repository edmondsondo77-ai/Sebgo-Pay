import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_notification_service.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_installation_session_lifecycle.dart';

/// Coordonne les événements de notification et les changements de session.
///
/// Aucune permission n'est demandée ici.
/// Aucun FID n'est associé à un utilisateur.
/// Aucune navigation n'est déclenchée automatiquement.
class NotificationCoordinator {
  final PushNotificationService _pushNotificationService;
  final Stream<AuthState> _authStateChanges;
  final PushInstallationSessionLifecycle? _installationLifecycle;
  final String? _initialUserId;

  final StreamController<AuthState> _sessionEvents =
      StreamController<AuthState>.broadcast();

  final StreamController<PushNotificationMessage> _messages =
      StreamController<PushNotificationMessage>.broadcast();

  final StreamController<PushNotificationMessage> _openedMessages =
      StreamController<PushNotificationMessage>.broadcast();

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<PushNotificationMessage>? _messageSubscription;
  StreamSubscription<PushNotificationMessage>? _openedSubscription;

  bool _started = false;
  bool _disposed = false;

  NotificationCoordinator({
    required PushNotificationService pushNotificationService,
    required Stream<AuthState> authStateChanges,
    PushInstallationSessionLifecycle? installationLifecycle,
    String? initialUserId,
  })  : _pushNotificationService = pushNotificationService,
        _authStateChanges = authStateChanges,
        _installationLifecycle = installationLifecycle,
        _initialUserId = initialUserId;

  Stream<AuthState> get onSessionChanged => _sessionEvents.stream;

  Stream<PushNotificationMessage> get onMessage => _messages.stream;

  Stream<PushNotificationMessage> get onMessageOpened => _openedMessages.stream;

  void start() {
    if (_started || _disposed) return;
    _started = true;

    _installationLifecycle?.start(
      userIdChanges:
          _sessionEvents.stream.map((state) => state.session?.user.id),
      initialUserId: _initialUserId,
    );

    _authSubscription = _authStateChanges.listen(
      _sessionEvents.add,
      onError: _sessionEvents.addError,
    );

    _messageSubscription = _pushNotificationService.onMessage.listen(
      _messages.add,
      onError: _messages.addError,
    );

    _openedSubscription = _pushNotificationService.onMessageOpenedApp.listen(
      _openedMessages.add,
      onError: _openedMessages.addError,
    );

    unawaited(_loadInitialMessage());
  }

  Future<void> _loadInitialMessage() async {
    try {
      final message = await _pushNotificationService.getInitialMessage();

      if (!_disposed && message != null) {
        _openedMessages.add(message);
      }
    } catch (error, stackTrace) {
      if (!_disposed) {
        _openedMessages.addError(error, stackTrace);
      }
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;

    unawaited(_authSubscription?.cancel());
    unawaited(_installationLifecycle?.dispose());
    unawaited(_messageSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());

    unawaited(_sessionEvents.close());
    unawaited(_messages.close());
    unawaited(_openedMessages.close());
  }
}
