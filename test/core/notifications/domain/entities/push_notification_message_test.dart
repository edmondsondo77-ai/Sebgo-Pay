import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/core/notifications/domain/entities/push_notification_message.dart';

void main() {
  group('PushNotificationMessage', () {
    test('conserve les informations de notification', () {
      const message = PushNotificationMessage(
        id: 'message-001',
        title: 'Demande validée',
        body: 'Votre demande marchand a été approuvée.',
        data: {
          'type': 'merchant_onboarding',
          'status': 'APPROVED',
        },
      );

      expect(message.id, 'message-001');
      expect(message.title, 'Demande validée');
      expect(message.body, 'Votre demande marchand a été approuvée.');
      expect(message.data['type'], 'merchant_onboarding');
      expect(message.data['status'], 'APPROVED');
    });

    test('accepte une notification sans contenu facultatif', () {
      const message = PushNotificationMessage();

      expect(message.id, isNull);
      expect(message.title, isNull);
      expect(message.body, isNull);
      expect(message.data, isEmpty);
    });
  });
}
