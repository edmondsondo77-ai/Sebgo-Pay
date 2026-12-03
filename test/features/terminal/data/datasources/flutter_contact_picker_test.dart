import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/data/datasources/flutter_contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/contact_selection_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(
    'github.com/QuisApp/flutter_contacts',
  );

  const picker = FlutterContactPicker();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('FlutterContactPicker', () {
    test('retourne permissionDenied si la permission est refusée', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'requestPermission');
        expect(call.arguments, true);
        return false;
      });

      final result = await picker.pickPhoneNumber();

      expect(result.status, ContactSelectionStatus.permissionDenied);
      expect(result.phoneNumber, isNull);
    });

    test('retourne cancelled si la sélection est annulée', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'requestPermission':
            return true;
          case 'openExternalPick':
            return null;
          default:
            throw MissingPluginException('Méthode inattendue : ${call.method}');
        }
      });

      final result = await picker.pickPhoneNumber();

      expect(result.status, ContactSelectionStatus.cancelled);
      expect(result.phoneNumber, isNull);
    });

    test('retourne noPhoneNumber si le contact ne possède aucun numéro',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'requestPermission':
            return true;
          case 'openExternalPick':
            return 'contact-1';
          case 'select':
            return [
              {
                'id': 'contact-1',
                'displayName': 'Contact sans numéro',
                'phones': <Map<String, dynamic>>[],
              },
            ];
          default:
            throw MissingPluginException('Méthode inattendue : ${call.method}');
        }
      });

      final result = await picker.pickPhoneNumber();

      expect(result.status, ContactSelectionStatus.noPhoneNumber);
      expect(result.phoneNumber, isNull);
    });

    test('retourne le numéro nettoyé du contact sélectionné', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'requestPermission':
            return true;
          case 'openExternalPick':
            return 'contact-2';
          case 'select':
            return [
              {
                'id': 'contact-2',
                'displayName': 'Contact SebGo',
                'phones': [
                  {'number': '+226 70-12-34-56'},
                ],
              },
            ];
          default:
            throw MissingPluginException('Méthode inattendue : ${call.method}');
        }
      });

      final result = await picker.pickPhoneNumber();

      expect(result.status, ContactSelectionStatus.selected);
      expect(result.phoneNumber, '+22670123456');
    });

    test('retourne noPhoneNumber si le numéro nettoyé est vide', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'requestPermission':
            return true;
          case 'openExternalPick':
            return 'contact-3';
          case 'select':
            return [
              {
                'id': 'contact-3',
                'displayName': 'Contact invalide',
                'phones': [
                  {'number': '---'},
                ],
              },
            ];
          default:
            throw MissingPluginException('Méthode inattendue : ${call.method}');
        }
      });

      final result = await picker.pickPhoneNumber();

      expect(result.status, ContactSelectionStatus.noPhoneNumber);
      expect(result.phoneNumber, isNull);
    });
  });
}
