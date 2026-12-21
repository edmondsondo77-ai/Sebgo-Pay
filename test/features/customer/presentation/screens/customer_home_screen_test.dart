import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebgo_pay/features/customer/presentation/screens/customer_home_screen.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

void main() {
  group('CustomerHomeScreen', () {
    var signOutCalls = 0;

    late Map<String, dynamic> submittedData;

    Widget buildTestWidget({
      Future<void> Function()? onSignOut,
      Future<MerchantOnboardingRequest?> Function()?
          onLoadMerchantOnboardingRequest,
      Future<void> Function()? onMerchantStatusRefreshed,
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
          onLoadMerchantOnboardingRequest:
              onLoadMerchantOnboardingRequest ?? () async => null,
          onMerchantStatusRefreshed: onMerchantStatusRefreshed,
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

    MerchantOnboardingRequest makeOnboardingRequest({
      required String status,
      String? rejectionReason,
    }) {
      return MerchantOnboardingRequest(
        requestId: 'request-007',
        businessName: 'Ma boutique',
        businessType: 'Commerce',
        requestStatus: status,
        submittedAt: DateTime(2026, 12, 11),
        rejectionReason: rejectionReason,
      );
    }

    setUp(() {
      signOutCalls = 0;
      submittedData = {};
    });

    testWidgets('affiche correctement l’espace client', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Votre PIN personnel reste le même'),
        findsOneWidget,
      );
    });

    testWidgets('ouvre le formulaire de demande marchand', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Devenir marchand'));
      await tester.pumpAndSettle();

      expect(find.text('Devenir marchand'), findsNWidgets(2));
      expect(find.text('Nom commercial *'), findsOneWidget);
      expect(find.textContaining('Type d’activité *'), findsOneWidget);
      expect(find.text('Soumettre la demande'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
    });

    testWidgets('refuse une demande sans nom commercial', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();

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

      await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();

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

        await tester.pumpAndSettle();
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
    testWidgets('affiche le statut PENDING du dossier marchand',
        (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async =>
              makeOnboardingRequest(status: 'PENDING'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demande en attente de validation'), findsOneWidget);
      expect(find.textContaining('Ma boutique'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsNothing);
    });

    testWidgets('affiche le motif et autorise une nouvelle demande REJECTED',
        (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async => makeOnboardingRequest(
            status: 'REJECTED',
            rejectionReason: 'Documents incomplets',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demande non approuvée'), findsOneWidget);
      expect(find.text('Motif : Documents incomplets'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsOneWidget);
    });

    testWidgets('affiche APPROVED sans ouvrir le terminal marchand',
        (tester) async {
      var callbackCalls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async =>
              makeOnboardingRequest(status: 'APPROVED'),
          onMerchantStatusRefreshed: () async {
            callbackCalls++;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(callbackCalls, 0);

      expect(find.text('Demande approuvée'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsNothing);
      expect(find.text('Bienvenue sur SebGo Pay'), findsOneWidget);
    });

    testWidgets('permet de réessayer après une erreur de lecture',
        (tester) async {
      var loadCalls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            loadCalls++;
            if (loadCalls == 1) {
              throw Exception('Erreur réseau');
            }
            return null;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(loadCalls, 1);
      expect(
        find.textContaining('Impossible de récupérer votre dossier'),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsOneWidget);

      await tester.ensureVisible(find.textContaining('essayer'));
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(loadCalls, 2);
      expect(find.text('Devenir marchand'), findsOneWidget);
    });

    testWidgets('recharge le dossier après une soumission réussie',
        (tester) async {
      var loadCalls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            loadCalls++;
            if (loadCalls == 1) return null;
            return makeOnboardingRequest(status: 'PENDING');
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Devenir marchand'), findsOneWidget);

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

      expect(loadCalls, 2);
      expect(find.text('Demande en attente de validation'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsNothing);
    });
    testWidgets('appelle onSignOut depuis les deux boutons', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Se déconnecter'));
      await tester.pump();

      expect(signOutCalls, 1);

      await tester.ensureVisible(find.text('Se déconnecter'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Se déconnecter'));
      await tester.pump();

      expect(signOutCalls, 2);
    });

    testWidgets('actualise PENDING vers REJECTED', (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            if (calls == 1) {
              return makeOnboardingRequest(status: 'PENDING');
            }
            return makeOnboardingRequest(
              status: 'REJECTED',
              rejectionReason: 'Documents illisibles',
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demande en attente de validation'), findsOneWidget);

      await tester.ensureVisible(find.text('Actualiser mon dossier'));
      await tester.tap(find.text('Actualiser mon dossier'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Demande non approuvée'), findsOneWidget);
      expect(find.text('Motif : Documents illisibles'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsOneWidget);
      expect(find.text('Actualiser mon dossier'), findsOneWidget);
    });

    testWidgets('actualise le dossier au retour au premier plan',
        (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;

            if (calls == 1) {
              return makeOnboardingRequest(status: 'PENDING');
            }

            return makeOnboardingRequest(
              status: 'REJECTED',
              rejectionReason: 'Documents illisibles',
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.text('Demande en attente de validation'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Demande non approuvée'), findsOneWidget);
      expect(find.text('Motif : Documents illisibles'), findsOneWidget);
    });

    testWidgets('actualise PENDING vers APPROVED', (tester) async {
      var calls = 0;
      var callbackCalls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            return makeOnboardingRequest(
              status: calls == 1 ? 'PENDING' : 'APPROVED',
            );
          },
          onMerchantStatusRefreshed: () async {
            callbackCalls++;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Actualiser mon dossier'));
      await tester.tap(find.text('Actualiser mon dossier'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(callbackCalls, 1);
      expect(find.text('Demande approuvée'), findsOneWidget);
      expect(find.text('Demande en attente de validation'), findsNothing);
      expect(find.text('Devenir marchand'), findsNothing);
    });

    testWidgets('conserve le statut connu après une erreur', (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            if (calls == 1) {
              return makeOnboardingRequest(status: 'PENDING');
            }
            throw Exception('Erreur réseau');
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Actualiser mon dossier'));
      await tester.tap(find.text('Actualiser mon dossier'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Demande en attente de validation'), findsOneWidget);
      expect(
        find.textContaining('Impossible de récupérer votre dossier'),
        findsOneWidget,
      );
      expect(find.text('Actualiser mon dossier'), findsOneWidget);
    });

    testWidgets('empêche les actualisations simultanées', (tester) async {
      final refreshCompleter = Completer<MerchantOnboardingRequest?>();
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () {
            calls++;
            if (calls == 1) {
              return Future.value(
                makeOnboardingRequest(status: 'PENDING'),
              );
            }
            return refreshCompleter.future;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Actualiser mon dossier'));
      await tester.tap(find.text('Actualiser mon dossier'));
      await tester.pump();

      expect(calls, 2);
      expect(find.text('Actualisation...'), findsOneWidget);

      final refreshButton = tester.widget<TextButton>(
        find.ancestor(
          of: find.text('Actualisation...'),
          matching: find.byType(TextButton),
        ),
      );

      expect(refreshButton.onPressed, isNull);

      refreshCompleter.complete(
        makeOnboardingRequest(status: 'APPROVED'),
      );

      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Demande approuvée'), findsOneWidget);
      expect(find.text('Actualiser mon dossier'), findsOneWidget);
    });

    testWidgets('détecte automatiquement le rejet après 30 secondes',
        (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            if (calls == 1) {
              return makeOnboardingRequest(status: 'PENDING');
            }
            return makeOnboardingRequest(
              status: 'REJECTED',
              rejectionReason: 'Documents illisibles',
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.text('Demande en attente de validation'), findsOneWidget);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Demande non approuvée'), findsOneWidget);
      expect(find.text('Motif : Documents illisibles'), findsOneWidget);

      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();

      expect(calls, 2);
    });

    testWidgets(
        'détecte automatiquement l’approbation et synchronise les accès',
        (tester) async {
      var calls = 0;
      var callbackCalls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            return makeOnboardingRequest(
              status: calls == 1 ? 'PENDING' : 'APPROVED',
            );
          },
          onMerchantStatusRefreshed: () async {
            callbackCalls++;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(callbackCalls, 1);
      expect(find.text('Demande approuvée'), findsOneWidget);
      expect(find.text('Devenir marchand'), findsNothing);

      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(callbackCalls, 1);
    });

    testWidgets('suspend le polling en arrière-plan et reprend au retour',
        (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            return makeOnboardingRequest(status: 'PENDING');
          },
        ),
      );
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();

      expect(calls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(calls, 2);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(calls, 3);
    });

    testWidgets('conserve le statut en attente et continue après erreur réseau',
        (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () async {
            calls++;
            if (calls == 1) {
              return makeOnboardingRequest(status: 'PENDING');
            }
            if (calls == 2) {
              throw Exception('Erreur réseau');
            }
            return makeOnboardingRequest(
              status: 'REJECTED',
              rejectionReason: 'Pièce non valide',
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Demande en attente de validation'), findsOneWidget);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(calls, 3);
      expect(find.text('Demande non approuvée'), findsOneWidget);
      expect(find.text('Motif : Pièce non valide'), findsOneWidget);
    });
    testWidgets('ne met pas à jour un widget détruit', (tester) async {
      final completer = Completer<MerchantOnboardingRequest?>();

      await tester.pumpWidget(
        buildTestWidget(
          onLoadMerchantOnboardingRequest: () => completer.future,
        ),
      );

      await tester.pump();

      await tester.pumpWidget(const SizedBox());

      completer.complete(
        makeOnboardingRequest(status: 'PENDING'),
      );

      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.text('Demande en attente de validation'),
        findsNothing,
      );
    });
  });
}
