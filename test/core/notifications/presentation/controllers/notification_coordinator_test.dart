import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_notification_service.dart';
import 'package:sebgo_pay/core/notifications/presentation/controllers/notification_coordinator.dart';

class FakePushNotificationService implements PushNotificationService {
  final StreamController<String> installationIds =
      StreamController<String>.broadcast();

  final StreamController<PushNotificationMessage> messages =
      StreamController<PushNotificationMessage>.broadcast();

  final StreamController<PushNotificationMessage> openedMessages =
      StreamController<PushNotificationMessage>.broadcast();

  int initialMessageCalls = 0;

  Future<PushNotificationMessage?> Function()? initialMessageHandler;

  @override
  Stream<String> get onInstallationIdRegistered => installationIds.stream;

  @override
  Stream<PushNotificationMessage> get onMessage => messages.stream;

  @override
  Stream<PushNotificationMessage> get onMessageOpenedApp =>
      openedMessages.stream;

  @override
  Future<PushNotificationMessage?> getInitialMessage() {
    initialMessageCalls++;

    final handler = initialMessageHandler;
    return handler == null ? Future.value(null) : handler();
  }

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> register() async {}

  Future<void> close() async {
    await installationIds.close();
    await messages.close();
    await openedMessages.close();
  }
}

void main() {
  group('NotificationCoordinator', () {
    late FakePushNotificationService service;
    late StreamController<AuthState> authStates;
    late NotificationCoordinator coordinator;

    setUp(() {
      service = FakePushNotificationService();
      authStates = StreamController<AuthState>.broadcast();

      coordinator = NotificationCoordinator(
        pushNotificationService: service,
        authStateChanges: authStates.stream,
      );
    });

    tearDown(() async {
      coordinator.dispose();
      await Future<void>.delayed(Duration.zero);
      await authStates.close();
      await service.close();
    });

    test('start est idempotent et ne souscrit quâ€™une seule fois', () async {
      final received = <PushNotificationMessage>[];
      final subscription = coordinator.onMessage.listen(received.add);

      coordinator.start();
      coordinator.start();
      coordinator.start();

      const message = PushNotificationMessage(id: 'message-001');
      service.messages.add(message);

      await Future<void>.delayed(Duration.zero);

      expect(received, [message]);
      expect(service.initialMessageCalls, 1);

      await subscription.cancel();
    });

    test('transmet les changements de session', () async {
      final received = <AuthState>[];
      final subscription = coordinator.onSessionChanged.listen(received.add);

      coordinator.start();

      const state = AuthState(AuthChangeEvent.signedIn, null);
      authStates.add(state);

      await Future<void>.delayed(Duration.zero);

      expect(received, [state]);

      await subscription.cancel();
    });

    test('transmet les notifications reÃ§ues', () async {
      final received = <PushNotificationMessage>[];
      final subscription = coordinator.onMessage.listen(received.add);

      coordinator.start();

      const message = PushNotificationMessage(
        id: 'received-001',
        title: 'Notification reÃ§ue',
      );

      service.messages.add(message);

      await Future<void>.delayed(Duration.zero);

      expect(received, [message]);

      await subscription.cancel();
    });

    test('transmet les notifications ouvertes depuis lâ€™application',
        () async {
      final received = <PushNotificationMessage>[];
      final subscription = coordinator.onMessageOpened.listen(received.add);

      coordinator.start();

      const message = PushNotificationMessage(
        id: 'opened-001',
        title: 'Notification ouverte',
      );

      service.openedMessages.add(message);

      await Future<void>.delayed(Duration.zero);

      expect(received, [message]);

      await subscription.cancel();
    });

    test('transmet la notification initiale lorsquâ€™elle existe', () async {
      final received = <PushNotificationMessage>[];
      final subscription = coordinator.onMessageOpened.listen(received.add);

      const message = PushNotificationMessage(
        id: 'initial-001',
        title: 'Notification initiale',
      );

      service.initialMessageHandler = () async => message;

      coordinator.start();

      await Future<void>.delayed(Duration.zero);

      expect(received, [message]);
      expect(service.initialMessageCalls, 1);

      await subscription.cancel();
    });

    test('ne transmet rien si aucune notification initiale existe', () async {
      final received = <PushNotificationMessage>[];
      final subscription = coordinator.onMessageOpened.listen(received.add);

      service.initialMessageHandler = () async => null;

      coordinator.start();

      await Future<void>.delayed(Duration.zero);

      expect(received, isEmpty);
      expect(service.initialMessageCalls, 1);

      await subscription.cancel();
    });

    test('propage les erreurs de rÃ©cupÃ©ration de notification initiale',
        () async {
      final receivedErrors = <Object>[];
      final subscription = coordinator.onMessageOpened.listen(
        (_) {},
        onError: (Object error) => receivedErrors.add(error),
      );

      service.initialMessageHandler = () async {
        throw StateError('Erreur initiale simulÃ©e');
      };

      coordinator.start();

      await Future<void>.delayed(Duration.zero);

      expect(receivedErrors, hasLength(1));
      expect(receivedErrors.single, isA<StateError>());

      await subscription.cancel();
    });

    test('propage les erreurs des flux de notifications', () async {
      final receivedErrors = <Object>[];
      final subscription = coordinator.onMessage.listen(
        (_) {},
        onError: (Object error) => receivedErrors.add(error),
      );

      coordinator.start();
      service.messages.addError(StateError('Erreur de flux simulÃ©e'));

      await Future<void>.delayed(Duration.zero);

      expect(receivedErrors, hasLength(1));
      expect(receivedErrors.single, isA<StateError>());

      await subscription.cancel();
    });

    test('dispose est idempotent et arrÃªte la transmission', () async {
      final received = <PushNotificationMessage>[];
      final subscription = coordinator.onMessage.listen(received.add);

      coordinator.start();

      coordinator.dispose();
      coordinator.dispose();

      await Future<void>.delayed(Duration.zero);

      service.messages.add(
        const PushNotificationMessage(id: 'after-dispose'),
      );

      await Future<void>.delayed(Duration.zero);

      expect(received, isEmpty);

      coordinator.start();

      expect(service.initialMessageCalls, 1);

      await subscription.cancel();
    });
  });
}
