import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';

abstract interface class PushNotificationService {
  Future<bool> requestPermission();

  Future<void> register();

  Stream<String> get onInstallationIdRegistered;

  Stream<PushNotificationMessage> get onMessage;

  Stream<PushNotificationMessage> get onMessageOpenedApp;

  Future<PushNotificationMessage?> getInitialMessage();
}
