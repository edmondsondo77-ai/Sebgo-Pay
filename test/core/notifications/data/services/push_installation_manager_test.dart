import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/core/notifications/data/datasources/push_installation_remote_datasource.dart';
import 'package:sebgo_pay/core/notifications/data/services/push_installation_manager.dart';
import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_notification_service.dart';

class FakePushService implements PushNotificationService {
  final StreamController<String> fidController =
      StreamController<String>.broadcast();

  @override
  Stream<String> get onInstallationIdRegistered => fidController.stream;

  bool permissionGranted = true;
  int permissionRequestCount = 0;
  int registerCount = 0;
  Future<void> Function()? onRegister;

  @override
  Future<bool> requestPermission() async {
    permissionRequestCount++;
    return permissionGranted;
  }

  @override
  Future<void> register() async {
    registerCount++;
    await onRegister?.call();
  }

  @override
  Stream<PushNotificationMessage> get onMessage => const Stream.empty();

  @override
  Stream<PushNotificationMessage> get onMessageOpenedApp =>
      const Stream.empty();

  @override
  Future<PushNotificationMessage?> getInitialMessage() async => null;

  Future<void> close() => fidController.close();
}

class FakeRemoteDataSource implements PushInstallationRemoteDataSource {
  final List<String> events = [];
  Completer<void>? registerGate;
  Completer<void>? registerStarted;
  bool failNextRegister = false;
  bool failNextUnregisterAll = false;

  @override
  Future<void> register({
    required String fid,
    required String platform,
  }) async {
    events.add('register:$fid:$platform');
    if (registerStarted != null && !registerStarted!.isCompleted) {
      registerStarted!.complete();
    }
    await registerGate?.future;

    if (failNextRegister) {
      failNextRegister = false;
      throw StateError('Erreur réseau simulée.');
    }
  }

  @override
  Future<void> unregister({required String fid}) async {
    events.add('unregister:$fid');
  }

  @override
  Future<void> unregisterAll() async {
    events.add('unregister_all');

    if (failNextUnregisterAll) {
      failNextUnregisterAll = false;
      throw StateError('Échec de dissociation simulé.');
    }
  }
}

void main() {
  group('PushInstallationManager', () {
    late FakePushService pushService;
    late FakeRemoteDataSource remote;
    late StreamController<String?> users;
    late PushInstallationManager manager;

    setUp(() {
      pushService = FakePushService();
      remote = FakeRemoteDataSource();
      users = StreamController<String?>.broadcast();

      manager = PushInstallationManager(
        pushService: pushService,
        remoteDataSource: remote,
        platform: 'android',
      );

      manager.start(userIdChanges: users.stream);
    });

    tearDown(() async {
      await manager.dispose();
      await users.close();
      await pushService.close();
    });

    test('refuse l activation sans compte actif', () async {
      await expectLater(
        manager.activate(),
        throwsA(isA<StateError>()),
      );

      expect(pushService.permissionRequestCount, 0);
      expect(pushService.registerCount, 0);
      expect(remote.events, isEmpty);
    });

    test('refuse l activation lorsque la permission est refusee', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);
      pushService.permissionGranted = false;

      await expectLater(
        manager.activate(),
        throwsA(isA<StateError>()),
      );

      expect(pushService.permissionRequestCount, 1);
      expect(pushService.registerCount, 0);
      expect(remote.events, isEmpty);
    });

    test('interrompt la confirmation si le compte change pendant association',
        () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      final gate = Completer<void>();
      final started = Completer<void>();
      remote.registerGate = gate;
      remote.registerStarted = started;

      pushService.onRegister = () async {
        pushService.fidController.add('fid-session-race');
      };

      final activation = manager.activate();

      await started.future;

      users.add('user-B');
      await Future<void>.delayed(Duration.zero);

      gate.complete();

      await expectLater(
        activation,
        throwsA(isA<StateError>()),
      );

      expect(manager.activeUserId, 'user-B');
      expect(manager.isAccountSwitchBlocked, isTrue);
      expect(remote.events, ['register:fid-session-race:android']);
    });
    test('active et associe le FID emis pendant register', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.onRegister = () async {
        pushService.fidController.add('fid-activation');
      };

      final activated = await manager.activate();

      expect(activated, isTrue);
      expect(pushService.permissionRequestCount, 1);
      expect(pushService.registerCount, 1);
      expect(remote.events, ['register:fid-activation:android']);
      expect(manager.latestFid, 'fid-activation');
      expect(manager.lastOperationError, isNull);
    });

    test('reutilise le FID deja connu sans attendre un nouvel evenement',
        () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-already-known');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(remote.events, ['register:fid-already-known:android']);

      final activated = await manager.activate();

      expect(activated, isTrue);
      expect(pushService.registerCount, 1);
      expect(remote.events, ['register:fid-already-known:android']);
    });

    test('refuse activation si association distante echoue', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      remote.failNextRegister = true;
      pushService.onRegister = () async {
        pushService.fidController.add('fid-activation-error');
      };

      await expectLater(
        manager.activate(),
        throwsA(isA<StateError>()),
      );

      expect(remote.events, ['register:fid-activation-error:android']);
      expect(manager.lastOperationError, isA<StateError>());
    });
    test('conserve le FID reçu avant la connexion', () async {
      pushService.fidController.add('fid-before-login');
      await Future<void>.delayed(Duration.zero);

      expect(manager.latestFid, 'fid-before-login');
      expect(remote.events, isEmpty);

      users.add('user-A');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(remote.events, ['register:fid-before-login:android']);
    });

    test('associe un FID reçu après la connexion', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-after-login');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(remote.events, ['register:fid-after-login:android']);
    });

    test('bloque un changement direct de compte', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-shared');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      users.add('user-B');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-new-event');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(manager.isAccountSwitchBlocked, isTrue);
      expect(remote.events, ['register:fid-shared:android']);
    });

    test('réautorise une nouvelle connexion après déconnexion', () async {
      pushService.fidController.add('fid-reused');
      await Future<void>.delayed(Duration.zero);

      users.add('user-A');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      await manager.unregisterAll();

      users.add(null);
      await Future<void>.delayed(Duration.zero);
      users.add('user-B');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(
        remote.events,
        [
          'register:fid-reused:android',
          'unregister_all',
          'register:fid-reused:android',
        ],
      );
      expect(manager.isAccountSwitchBlocked, isFalse);
    });

    test('attend une association en cours avant unregisterAll', () async {
      final gate = Completer<void>();
      final started = Completer<void>();

      remote.registerGate = gate;
      remote.registerStarted = started;

      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-pending');
      await started.future;

      var logoutCompleted = false;
      final logout = manager.unregisterAll().then((_) {
        logoutCompleted = true;
      });

      await Future<void>.delayed(Duration.zero);
      expect(logoutCompleted, isFalse);
      expect(remote.events, ['register:fid-pending:android']);

      gate.complete();
      await logout;

      expect(logoutCompleted, isTrue);
      expect(
        remote.events,
        ['register:fid-pending:android', 'unregister_all'],
      );
    });

    test('dissocie l ancien FID avant le nouveau', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-old');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      pushService.fidController.add('fid-new');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(
        remote.events,
        [
          'register:fid-old:android',
          'unregister:fid-old',
          'register:fid-new:android',
        ],
      );
    });

    test('signale un échec puis permet de relancer l association', () async {
      remote.failNextRegister = true;

      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-retry');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(manager.lastOperationError, isA<StateError>());
      expect(
        remote.events,
        ['register:fid-retry:android'],
      );

      final retried = await manager.retryPendingRegistration();

      expect(retried, isTrue);
      expect(manager.lastOperationError, isNull);
      expect(
        remote.events,
        [
          'register:fid-retry:android',
          'register:fid-retry:android',
        ],
      );
    });

    test('clears a previous error after a successful new registration',
        () async {
      remote.failNextRegister = true;

      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-error-then-success');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(manager.lastOperationError, isA<StateError>());

      pushService.fidController.add('fid-success-after-error');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(manager.lastOperationError, isNull);
      expect(manager.lastOperationStackTrace, isNull);
      expect(
        remote.events,
        [
          'register:fid-error-then-success:android',
          'register:fid-success-after-error:android',
        ],
      );
    });

    test('clears a previous error after a successful unregister all', () async {
      remote.failNextRegister = true;

      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-error-before-logout');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(manager.lastOperationError, isA<StateError>());

      await manager.unregisterAll();

      expect(manager.lastOperationError, isNull);
      expect(manager.lastOperationStackTrace, isNull);
      expect(manager.activeUserId, isNull);
      expect(
        remote.events,
        [
          'register:fid-error-before-logout:android',
          'unregister_all',
        ],
      );
    });
    test('permet de retenter une dissociation après un échec', () async {
      users.add('user-A');
      await Future<void>.delayed(Duration.zero);

      pushService.fidController.add('fid-logout-retry');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      remote.failNextUnregisterAll = true;

      await expectLater(
        manager.unregisterAll(),
        throwsA(isA<StateError>()),
      );

      expect(manager.activeUserId, 'user-A');

      await manager.unregisterAll();

      expect(
        remote.events,
        [
          'register:fid-logout-retry:android',
          'unregister_all',
          'unregister_all',
        ],
      );

      expect(manager.activeUserId, isNull);
    });

    test('n appelle jamais register Firebase automatiquement', () async {
      users.add('user-A');
      pushService.fidController.add('fid-no-permission');
      await Future<void>.delayed(Duration.zero);
      await manager.waitForPendingOperations();

      expect(remote.events, ['register:fid-no-permission:android']);
    });
  });
}
