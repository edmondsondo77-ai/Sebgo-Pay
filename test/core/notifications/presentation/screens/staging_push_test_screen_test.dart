import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebgo_pay/core/notifications/presentation/screens/staging_push_test_screen.dart';

void main() {
  Widget buildScreen({
    required Future<void> Function() onActivate,
    required Future<void> Function() onSendTest,
  }) {
    return MaterialApp(
      home: StagingPushTestScreen(
        onActivate: onActivate,
        onSendTest: onSendTest,
      ),
    );
  }

  group('StagingPushTestScreen', () {
    testWidgets('ne lance aucune activation ni aucun envoi automatiquement',
        (tester) async {
      var activationCount = 0;
      var sendCount = 0;

      await tester.pumpWidget(buildScreen(
        onActivate: () async => activationCount++,
        onSendTest: () async => sendCount++,
      ));

      expect(find.text('Diagnostic FCM Staging'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('staging-fcm-activate')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('staging-fcm-send-test')), findsOneWidget);
      expect(activationCount, 0);
      expect(sendCount, 0);

      final sendButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('staging-fcm-send-test')),
      );
      expect(sendButton.onPressed, isNull);
    });

    testWidgets('active l’appareil avant de permettre l’envoi', (tester) async {
      var activationCount = 0;
      var sendCount = 0;

      await tester.pumpWidget(buildScreen(
        onActivate: () async => activationCount++,
        onSendTest: () async => sendCount++,
      ));

      await tester.tap(find.byKey(const ValueKey('staging-fcm-activate')));
      await tester.pumpAndSettle();

      expect(activationCount, 1);
      expect(find.text('Appareil associé au compte connecté.'), findsOneWidget);

      final sendButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('staging-fcm-send-test')),
      );
      expect(sendButton.onPressed, isNotNull);

      await tester.tap(find.byKey(const ValueKey('staging-fcm-send-test')));
      await tester.pumpAndSettle();

      expect(sendCount, 1);
      expect(
        find.textContaining('Firebase a accepté la demande'),
        findsOneWidget,
      );
      expect(
        find.textContaining('ne confirme pas encore la réception'),
        findsOneWidget,
      );
    });

    testWidgets('bloque l’envoi si l’activation échoue', (tester) async {
      var sendCount = 0;

      await tester.pumpWidget(buildScreen(
        onActivate: () async {
          throw Exception('Erreur activation confidentielle');
        },
        onSendTest: () async => sendCount++,
      ));

      await tester.tap(find.byKey(const ValueKey('staging-fcm-activate')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Activation impossible'), findsOneWidget);
      expect(find.textContaining('Erreur activation confidentielle'),
          findsNothing);

      final sendButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('staging-fcm-send-test')),
      );
      expect(sendButton.onPressed, isNull);
      expect(sendCount, 0);
    });

    testWidgets('affiche un message lorsque la demande échoue', (tester) async {
      await tester.pumpWidget(buildScreen(
        onActivate: () async {},
        onSendTest: () async {
          throw Exception('Erreur serveur confidentielle');
        },
      ));

      await tester.tap(find.byKey(const ValueKey('staging-fcm-activate')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('staging-fcm-send-test')));
      await tester.pumpAndSettle();

      expect(
          find.textContaining('Échec de la demande de test'), findsOneWidget);
      expect(
          find.textContaining('Erreur serveur confidentielle'), findsNothing);
    });

    testWidgets('désactive les boutons pendant l’activation', (tester) async {
      final completer = Completer<void>();

      await tester.pumpWidget(buildScreen(
        onActivate: () => completer.future,
        onSendTest: () async {},
      ));

      await tester.tap(find.byKey(const ValueKey('staging-fcm-activate')));
      await tester.pump();

      final activateButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('staging-fcm-activate')),
      );
      final sendButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('staging-fcm-send-test')),
      );

      expect(activateButton.onPressed, isNull);
      expect(sendButton.onPressed, isNull);
      expect(find.text('Activation en cours...'), findsOneWidget);

      completer.complete();
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('staging-fcm-send-test')),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('désactive le bouton pendant un envoi en cours',
        (tester) async {
      final completer = Completer<void>();
      var sendCount = 0;

      await tester.pumpWidget(buildScreen(
        onActivate: () async {},
        onSendTest: () {
          sendCount++;
          return completer.future;
        },
      ));

      await tester.tap(find.byKey(const ValueKey('staging-fcm-activate')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('staging-fcm-send-test')));
      await tester.pump();

      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey('staging-fcm-send-test')),
      );

      expect(button.onPressed, isNull);
      expect(find.text('Envoi en cours...'), findsOneWidget);
      expect(sendCount, 1);

      completer.complete();
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('staging-fcm-send-test')),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        find.textContaining('Firebase a accepté la demande'),
        findsOneWidget,
      );
    });
  });
}
