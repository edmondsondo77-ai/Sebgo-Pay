import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/screens/access_denied_screen.dart';

void main() {
  group('AccessDeniedScreen', () {
    testWidgets('affiche le message de refus d’accès', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AccessDeniedScreen(
            onSignOut: () async {},
          ),
        ),
      );

      expect(find.byType(AccessDeniedScreen), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(
        find.text('Accès marchand non autorisé.'),
        findsOneWidget,
      );
      expect(find.text('Se déconnecter'), findsOneWidget);
    });

    testWidgets('affiche le bouton de déconnexion', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AccessDeniedScreen(
            onSignOut: () async {},
          ),
        ),
      );

      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets('appelle onSignOut lors du clic', (tester) async {
      var signOutCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: AccessDeniedScreen(
            onSignOut: () async {
              signOutCalled = true;
            },
          ),
        ),
      );

      await tester.tap(find.text('Se déconnecter'));
      await tester.pump();

      expect(signOutCalled, isTrue);
    });

    testWidgets('permet une déconnexion asynchrone', (tester) async {
      var signOutCompleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: AccessDeniedScreen(
            onSignOut: () async {
              await Future<void>.delayed(
                const Duration(milliseconds: 10),
              );
              signOutCompleted = true;
            },
          ),
        ),
      );

      await tester.tap(find.text('Se déconnecter'));

      expect(signOutCompleted, isFalse);

      await tester.pump(const Duration(milliseconds: 10));

      expect(signOutCompleted, isTrue);
    });
  });
}
