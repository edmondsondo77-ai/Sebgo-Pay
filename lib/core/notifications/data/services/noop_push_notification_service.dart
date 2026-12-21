import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_notification_service.dart';

/// Implémentation neutre utilisée sur Web.
/// Firebase Messaging et les FID restent réservés aux plateformes mobiles.
class NoopPushNotificationService implements PushNotificationService {
  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> register() async {}

  @override
  Stream<String> get onInstallationIdRegistered => const Stream.empty();

  @override
  Stream<PushNotificationMessage> get onMessage => const Stream.empty();

  @override
  Stream<PushNotificationMessage> get onMessageOpenedApp =>
      const Stream.empty();

  @override
  Future<PushNotificationMessage?> getInitialMessage() async => null;
}
