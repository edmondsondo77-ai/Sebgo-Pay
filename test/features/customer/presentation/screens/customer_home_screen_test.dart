import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebgo_pay/features/customer/presentation/screens/customer_home_screen.dart';

void main() {
  group('CustomerHomeScreen', () {
    var signOutCalls = 0;

    late Map<String, dynamic> submittedData;

    Widget buildTestWidget({
      Future<void> Function()? onSignOut,
      Future<String> Function({
        required String businessName,
        required String businessType,
        String? registrationNumber,
        String? businessDescription,
      })? onSubmitMerchantApplication,
    }) {
      return MaterialApp(
        home: CustomerHomeScreen(
          onSignOut: onSignOut ??
              () async {
                signOutCalls++;
              },
          onSubmitMerchantApplication: onSubmitMerchantApplication ??
              ({
                required String businessName,
                required String businessType,
                String? registrationNumber,
                String? businessDescription,
              }) async {
                submittedData = {
                  'businessName': businessName,
                  'businessType': businessType,
                  'registrationNumber': registrationNumber,
                  'businessDescription': businessDescription,
                };
                return 'application-id';
              },
        ),
      );
    }

    setUp(() {
      signOutCalls = 0;
      submittedData = {};
    });

    testWidgets('affiche correctement l’espace client', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('SebGo Pay'), findsOneWidget);
      expect(find.text('Bienvenue sur SebGo Pay'), findsOneWidget);
      expect(find.text('Votre espace client est actif.'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsOneWidget);
      expect(
          find.byIcon(Icons.account_balance_wallet_outlined), findsOneWidget);
    });

    testWidgets('informe le client que son PIN personnel est conservé',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(
        find.textContaining('Votre PIN personnel reste le même'),
        findsOneWidget,
      );
    });

    testWidgets('ouvre le formulaire de demande marchand', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      expect(find.text('Devenir marchand'), findsNWidgets(2));
      expect(find.text('Nom commercial *'), findsOneWidget);
      expect(find.textContaining('Type d’activité'), findsOneWidget);
      expect(find.text('Soumettre la demande'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
    });

    testWidgets('refuse une demande sans nom commercial', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).at(1),
        'Commerce général',
      );

      await tester.tap(find.text('Soumettre la demande'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Le nom commercial et le type d’activité sont obligatoires.',
        ),
        findsOneWidget,
      );
      expect(submittedData, isEmpty);
    });

    testWidgets('refuse une demande sans type d’activité', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).at(0),
        'Ma boutique',
      );

      await tester.tap(find.text('Soumettre la demande'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Le nom commercial et le type d’activité sont obligatoires.',
        ),
        findsOneWidget,
      );
      expect(submittedData, isEmpty);
    });

    testWidgets('soumet une demande avec les informations renseignées',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).at(0),
        'Ma boutique',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Commerce général',
      );
      await tester.enterText(
        find.byType(TextField).at(2),
        'RC-2026-001',
      );
      await tester.enterText(
        find.byType(TextField).at(3),
        'Vente de produits alimentaires',
      );

      await tester.tap(find.text('Soumettre la demande'));
      await tester.pumpAndSettle();

      expect(submittedData['businessName'], 'Ma boutique');
      expect(submittedData['businessType'], 'Commerce général');
      expect(submittedData['registrationNumber'], 'RC-2026-001');
      expect(
        submittedData['businessDescription'],
        'Vente de produits alimentaires',
      );

      expect(
        find.text('Demande envoyée. Elle est en attente de validation.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'supprime les espaces et convertit les champs facultatifs vides en null',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).at(0),
        '  Ma boutique  ',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        '  Commerce  ',
      );

      await tester.tap(find.text('Soumettre la demande'));
      await tester.pumpAndSettle();

      expect(submittedData['businessName'], 'Ma boutique');
      expect(submittedData['businessType'], 'Commerce');
      expect(submittedData['registrationNumber'], isNull);
      expect(submittedData['businessDescription'], isNull);
    });

    testWidgets('affiche un message si la soumission échoue', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          onSubmitMerchantApplication: ({
            required String businessName,
            required String businessType,
            String? registrationNumber,
            String? businessDescription,
          }) async {
            throw Exception('Erreur réseau');
          },
        ),
      );

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).at(0),
        'Ma boutique',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Commerce',
      );

      await tester.tap(find.text('Soumettre la demande'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Impossible de soumettre la demande'),
        findsOneWidget,
      );
      expect(find.text('Soumettre la demande'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
    });

    testWidgets('permet d’annuler la demande marchand', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(find.text('Soumettre la demande'), findsNothing);
      expect(find.text('Bienvenue sur SebGo Pay'), findsOneWidget);
      expect(submittedData, isEmpty);
    });

    testWidgets(
      'désactive les actions pendant la soumission et confirme le succès',
      (tester) async {
        final completer = Completer<String>();
        var submissionCalls = 0;

        await tester.pumpWidget(
          buildTestWidget(
            onSubmitMerchantApplication: ({
              required String businessName,
              required String businessType,
              String? registrationNumber,
              String? businessDescription,
            }) {
              submissionCalls++;
              return completer.future;
            },
          ),
        );

        await tester.tap(find.text('Devenir marchand'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).at(0), 'Ma boutique');
        await tester.enterText(find.byType(TextField).at(1), 'Commerce');

        await tester.tap(find.text('Soumettre la demande'));
        await tester.pump();

        expect(submissionCalls, 1);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        final submitButton = tester.widget<ElevatedButton>(
          find.ancestor(
            of: find.byType(CircularProgressIndicator),
            matching: find.byType(ElevatedButton),
          ),
        );

        final cancelButton = tester.widget<TextButton>(
          find.ancestor(
            of: find.text('Annuler'),
            matching: find.byType(TextButton),
          ),
        );

        expect(submitButton.onPressed, isNull);
        expect(cancelButton.onPressed, isNull);

        completer.complete('application-id');
        await tester.pumpAndSettle();

        expect(find.text('Soumettre la demande'), findsNothing);
        expect(find.text('Bienvenue sur SebGo Pay'), findsOneWidget);
        expect(submissionCalls, 1);
      },
    );
    testWidgets('appelle onSignOut depuis les deux boutons', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.tap(find.byTooltip('Se déconnecter'));
      await tester.pump();

      expect(signOutCalls, 1);

      await tester.tap(find.text('Se déconnecter'));
      await tester.pump();

      expect(signOutCalls, 2);
    });
  });
}
