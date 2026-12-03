import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/screens/access_error_screen.dart';

void main() {
  group('AccessErrorScreen', () {
    testWidgets('affiche l’icône et le message principal', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AccessErrorScreen(
            onRetry: () async {},
          ),
        ),
      );

      expect(find.byType(AccessErrorScreen), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off), findsOneWidget);
      expect(
        find.text('Vérification du compte impossible.'),
        findsOneWidget,
      );
    });

    testWidgets('explique la conduite à tenir', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AccessErrorScreen(
            onRetry: () async {},
          ),
        ),
      );

      expect(
        find.textContaining('Vérifiez votre connexion Internet'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Votre compte n’a pas été déclaré absent.'),
        findsOneWidget,
      );
    });

    testWidgets('affiche le bouton Réessayer', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AccessErrorScreen(
            onRetry: () async {},
          ),
        ),
      );

      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('appelle onRetry lors du clic', (tester) async {
      var retryCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: AccessErrorScreen(
            onRetry: () async {
              retryCalled = true;
            },
          ),
        ),
      );

      await tester.tap(find.text('Réessayer'));
      await tester.pump();

      expect(retryCalled, isTrue);
    });

    testWidgets('exécute une nouvelle tentative asynchrone', (tester) async {
      var retryCompleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: AccessErrorScreen(
            onRetry: () async {
              await Future<void>.delayed(
                const Duration(milliseconds: 10),
              );
              retryCompleted = true;
            },
          ),
        ),
      );

      await tester.tap(find.text('Réessayer'));

      expect(retryCompleted, isFalse);

      await tester.pump(const Duration(milliseconds: 10));

      expect(retryCompleted, isTrue);
    });
  });
}
