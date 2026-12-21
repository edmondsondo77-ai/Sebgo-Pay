import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_notification_service.dart';

class FirebasePushNotificationService implements PushNotificationService {
  final FirebaseMessaging _messaging;

  FirebasePushNotificationService({
    FirebaseMessaging? messaging,
  }) : _messaging = messaging ?? FirebaseMessaging.instance;

  PushNotificationMessage _mapMessage(RemoteMessage message) {
    return PushNotificationMessage(
      id: message.messageId,
      title: message.notification?.title,
      body: message.notification?.body,
      data: Map<String, dynamic>.unmodifiable(message.data),
    );
  }

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<void> register() {
    return _messaging.register();
  }

  @override
  Stream<String> get onInstallationIdRegistered => _messaging.onRegistered;

  @override
  Stream<PushNotificationMessage> get onMessage =>
      FirebaseMessaging.onMessage.map(_mapMessage);

  @override
  Stream<PushNotificationMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(_mapMessage);

  @override
  Future<PushNotificationMessage?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();

    return message == null ? null : _mapMessage(message);
  }
}
