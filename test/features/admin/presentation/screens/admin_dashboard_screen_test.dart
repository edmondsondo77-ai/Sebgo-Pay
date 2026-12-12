import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/list_merchant_applications_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/review_merchant_application_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/admin/presentation/screens/admin_dashboard_screen.dart';

class MockListMerchantApplicationsUseCase extends Mock
    implements ListMerchantApplicationsUseCase {}

class MockReviewMerchantApplicationUseCase extends Mock
    implements ReviewMerchantApplicationUseCase {}

void main() {
  late MockListMerchantApplicationsUseCase listApplications;
  late MockReviewMerchantApplicationUseCase reviewApplication;
  late AdminController controller;

  final submittedAt = DateTime.utc(2026, 12, 6);

  final pendingApplication = MerchantApplication(
    requestId: 'request-pending',
    userId: 'user-001',
    businessName: 'Commerce en attente',
    businessType: 'RETAIL',
    registrationNumber: 'RC-001',
    businessDescription: 'Vente de produits',
    requestStatus: 'PENDING',
    submittedAt: submittedAt,
  );

  final rejectedApplication = MerchantApplication(
    requestId: 'request-rejected',
    userId: 'user-002',
    businessName: 'Commerce rejete',
    businessType: 'SERVICE',
    requestStatus: 'REJECTED',
    submittedAt: submittedAt,
    rejectionReason: 'Dossier incomplet',
  );

  setUp(() {
    listApplications = MockListMerchantApplicationsUseCase();
    reviewApplication = MockReviewMerchantApplicationUseCase();

    controller = AdminController(
      listApplicationsUseCase: listApplications,
      reviewApplicationUseCase: reviewApplication,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    Future<void> Function()? onSignOut,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminDashboardScreen(
          controller: controller,
          onSignOut: onSignOut ?? () async {},
        ),
      ),
    );
  }

  group('AdminDashboardScreen', () {
    testWidgets('affiche le chargement initial', (tester) async {
      final completer = Completer<List<MerchantApplication>>();

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) => completer.future);

      await pumpScreen(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([]);

      await tester.pumpAndSettle();

      expect(
        find.text('Aucune demande marchand pour le moment.'),
        findsOneWidget,
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets('affiche les informations des demandes marchands',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [
            pendingApplication,
            rejectedApplication,
          ]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Administration SebGo Pay'), findsOneWidget);
      expect(find.text('Demandes marchands'), findsOneWidget);
      expect(find.text('Commerce en attente'), findsOneWidget);
      expect(find.text('Type : RETAIL'), findsOneWidget);
      expect(find.text('Enregistrement : RC-001'), findsOneWidget);
      expect(find.text('Description : Vente de produits'), findsOneWidget);
      expect(find.text('Statut : PENDING'), findsOneWidget);
      expect(find.text('Commerce rejete'), findsOneWidget);
      expect(find.text('Motif : Dossier incomplet'), findsOneWidget);
      expect(find.text('Approuver'), findsOneWidget);
      expect(find.text('Rejeter'), findsOneWidget);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets(
      'expose les actions de moderation avec des informations semantiques',
      (tester) async {
        final semantics = tester.ensureSemantics();

        try {
          when(
            () => listApplications(status: null, limit: 20, offset: 0),
          ).thenAnswer((_) async => [pendingApplication]);

          await pumpScreen(tester);
          await tester.pumpAndSettle();

          final approve = tester.getSemantics(
            find.byKey(
              const ValueKey('admin-approve-request-pending'),
            ),
          );

          expect(
            approve.label,
            'Approuver la demande pour Commerce en attente',
          );
          expect(
            approve.getSemanticsData().flagsCollection.isButton.toString(),
            'true',
          );

          final reject = tester.getSemantics(
            find.byKey(
              const ValueKey('admin-reject-request-pending'),
            ),
          );

          expect(
            reject.label,
            'Rejeter la demande pour Commerce en attente',
          );
          expect(
            reject.getSemanticsData().flagsCollection.isButton.toString(),
            'true',
          );

          verify(
            () => listApplications(status: null, limit: 20, offset: 0),
          ).called(1);
          verifyNoMoreInteractions(listApplications);
          verifyNoMoreInteractions(reviewApplication);
        } finally {
          semantics.dispose();
        }
      },
    );
    testWidgets('affiche le message lorsque la liste est vide', (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => []);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Aucune demande marchand pour le moment.'),
        findsOneWidget,
      );

      final emptySemantics = tester.widget<Semantics>(
        find.byKey(const ValueKey('admin-empty-state')),
      );
      expect(emptySemantics.properties.liveRegion, isTrue);
      expect(
        emptySemantics.properties.label,
        'Aucune demande marchand pour le moment.',
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets('affiche une erreur et permet de reessayer', (tester) async {
      var callCount = 0;

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async {
        callCount++;

        if (callCount == 1) {
          throw Exception('Erreur serveur');
        }

        return [pendingApplication];
      });

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Impossible de charger les demandes marchands.'),
        findsOneWidget,
      );

      final initialErrorSemantics = tester.widget<Semantics>(
        find.byKey(const ValueKey('admin-initial-error')),
      );
      expect(initialErrorSemantics.properties.liveRegion, isTrue);
      expect(
        initialErrorSemantics.properties.label,
        'Impossible de charger les demandes marchands.',
      );

      expect(find.text('Réessayer'), findsOneWidget);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('Commerce en attente'), findsOneWidget);
      expect(
        find.text('Impossible de charger les demandes marchands.'),
        findsNothing,
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(2);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets('approuve une demande et recharge la liste', (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [pendingApplication]);

      when(
        () => reviewApplication(
          requestId: 'request-pending',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) async {});

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Approuver'));
      await tester.pumpAndSettle();

      expect(find.text("Confirmer l'approbation"), findsOneWidget);
      expect(
        find.text(
          'Voulez-vous vraiment approuver la demande de Commerce en attente ?',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(
        find.text('Demande traitée avec succès.'),
        findsOneWidget,
      );

      final feedbackSemantics = tester.widget<Semantics>(
        find.byKey(const ValueKey('admin-review-feedback')),
      );
      expect(feedbackSemantics.properties.liveRegion, isTrue);
      expect(
        feedbackSemantics.properties.label,
        'Demande traitée avec succès.',
      );

      verify(
        () => reviewApplication(
          requestId: 'request-pending',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(2);
      verifyNoMoreInteractions(reviewApplication);
      verifyNoMoreInteractions(listApplications);
    });

    testWidgets(
      'affiche une erreur lorsque la decision de moderation echoue',
      (tester) async {
        when(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).thenAnswer((_) async => [pendingApplication]);

        when(
          () => reviewApplication(
            requestId: 'request-pending',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).thenAnswer((_) async {
          throw Exception('Erreur de decision');
        });

        await pumpScreen(tester);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Approuver'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirmer'));
        await tester.pumpAndSettle();

        expect(
          find.text('Le traitement de la demande a échoué.'),
          findsOneWidget,
        );

        final feedback = tester.widget<Semantics>(
          find.byKey(const ValueKey('admin-review-feedback')),
        );

        expect(feedback.properties.liveRegion, isTrue);
        expect(
          feedback.properties.label,
          'Le traitement de la demande a échoué.',
        );

        verify(
          () => reviewApplication(
            requestId: 'request-pending',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).called(1);

        verify(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).called(1);
      },
    );

    testWidgets(
      'distingue une decision enregistree dun echec de rechargement',
      (tester) async {
        var loadCount = 0;

        when(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).thenAnswer((_) async {
          loadCount++;

          if (loadCount == 2) {
            throw Exception('Erreur de rechargement');
          }

          return [pendingApplication];
        });

        when(
          () => reviewApplication(
            requestId: 'request-pending',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).thenAnswer((_) async {});

        await pumpScreen(tester);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Approuver'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirmer'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Décision enregistrée, mais la liste n’a pas pu être actualisée.',
          ),
          findsOneWidget,
        );

        final feedback = tester.widget<Semantics>(
          find.byKey(const ValueKey('admin-review-feedback')),
        );

        expect(feedback.properties.liveRegion, isTrue);
        expect(
          feedback.properties.label,
          'Décision enregistrée, mais la liste n’a pas pu être actualisée.',
        );

        verify(
          () => reviewApplication(
            requestId: 'request-pending',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).called(1);

        verify(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).called(2);
      },
    );

    testWidgets(
      'desactive les deux actions pendant une moderation en cours',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final reviewCompleter = Completer<void>();

        try {
          when(
            () => listApplications(status: null, limit: 20, offset: 0),
          ).thenAnswer((_) async => [pendingApplication]);

          when(
            () => reviewApplication(
              requestId: 'request-pending',
              decision: 'APPROVED',
              rejectionReason: null,
            ),
          ).thenAnswer((_) => reviewCompleter.future);

          await pumpScreen(tester);
          await tester.pumpAndSettle();

          await tester.tap(find.text('Approuver'));
          await tester.pumpAndSettle();

          expect(find.text("Confirmer l'approbation"), findsOneWidget);

          await tester.tap(find.text('Confirmer'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(controller.isReviewing('request-pending'), isTrue);
          expect(find.text('Traitement...'), findsNWidgets(2));
          expect(find.byType(CircularProgressIndicator), findsNWidgets(2));

          final approveSemantics = tester.widget<Semantics>(
            find.byKey(
              const ValueKey('admin-approve-request-pending'),
            ),
          );

          final rejectSemantics = tester.widget<Semantics>(
            find.byKey(
              const ValueKey('admin-reject-request-pending'),
            ),
          );

          for (final action in [approveSemantics, rejectSemantics]) {
            expect(
              action.properties.label,
              'Traitement de la demande pour Commerce en attente',
            );
            expect(action.properties.button, isTrue);
            expect(action.properties.enabled, isFalse);
            expect(action.properties.liveRegion, isTrue);
            expect(action.properties.onTap, isNull);
          }

          verify(
            () => reviewApplication(
              requestId: 'request-pending',
              decision: 'APPROVED',
              rejectionReason: null,
            ),
          ).called(1);

          reviewCompleter.complete();
          await tester.pumpAndSettle();

          expect(controller.isReviewing('request-pending'), isFalse);
          expect(find.text('Traitement...'), findsNothing);

          verify(
            () => listApplications(status: null, limit: 20, offset: 0),
          ).called(2);

          verifyNoMoreInteractions(reviewApplication);
          verifyNoMoreInteractions(listApplications);
        } finally {
          if (!reviewCompleter.isCompleted) {
            reviewCompleter.complete();
          }
          semantics.dispose();
        }
      },
    );
    testWidgets('annule l approbation sans envoyer de decision',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [pendingApplication]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Approuver'));
      await tester.pumpAndSettle();

      expect(find.text("Confirmer l'approbation"), findsOneWidget);

      await tester.tap(find.text("Annuler"));
      await tester.pumpAndSettle();

      expect(find.text("Confirmer l'approbation"), findsNothing);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNever(
        () => reviewApplication(
          requestId: 'request-pending',
          decision: 'APPROVED',
          rejectionReason: any(named: 'rejectionReason'),
        ),
      );

      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets('rejette une demande avec un motif obligatoire',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [pendingApplication]);

      when(
        () => reviewApplication(
          requestId: 'request-pending',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        ),
      ).thenAnswer((_) async {});

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rejeter'));
      await tester.pumpAndSettle();

      expect(find.text('Rejeter la demande'), findsOneWidget);
      expect(find.text('Motif du rejet'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Motif du rejet'),
        '  Dossier incomplet  ',
      );

      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      verify(
        () => reviewApplication(
          requestId: 'request-pending',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        ),
      ).called(1);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(2);
      verifyNoMoreInteractions(reviewApplication);
      verifyNoMoreInteractions(listApplications);
    });

    testWidgets('annule le rejet sans envoyer de decision', (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [pendingApplication]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rejeter'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(find.text('Rejeter la demande'), findsNothing);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNever(
        () => reviewApplication(
          requestId: 'request-pending',
          decision: 'REJECTED',
          rejectionReason: any(named: 'rejectionReason'),
        ),
      );
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets('declenche la deconnexion depuis le bouton', (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => []);

      var signOutCalled = false;

      await pumpScreen(
        tester,
        onSignOut: () async {
          signOutCalled = true;
        },
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Déconnexion'));
      await tester.pumpAndSettle();

      expect(signOutCalled, isTrue);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets(
      'expose la recherche avec des informations semantiques accessibles',
      (tester) async {
        final semantics = tester.ensureSemantics();

        try {
          when(
            () => listApplications(status: null, limit: 20, offset: 0),
          ).thenAnswer((_) async => [
                pendingApplication,
                rejectedApplication,
              ]);

          await pumpScreen(tester);
          await tester.pumpAndSettle();

          final searchField = tester.getSemantics(
            find.byKey(const ValueKey('admin-merchant-search-semantics')),
          );
          final searchData = searchField.getSemanticsData();

          expect(
            searchData.label,
            contains('Rechercher un commerce'),
          );
          expect(
            searchData.hint,
            contains('Saisir le nom du commerce'),
          );
          expect(
            searchData.flagsCollection.isTextField.toString(),
            'true',
          );

          await tester.enterText(
            find.byKey(const ValueKey('admin-merchant-search')),
            'Commerce',
          );
          await tester.pumpAndSettle();

          final clearButton = tester.getSemantics(
            find.byKey(const ValueKey('admin-search-clear-semantics')),
          );

          expect(clearButton.label, 'Effacer la recherche');
          expect(
            clearButton.getSemanticsData().flagsCollection.isButton.toString(),
            'true',
          );

          verify(
            () => listApplications(status: null, limit: 20, offset: 0),
          ).called(1);
          verifyNoMoreInteractions(listApplications);
          verifyNoMoreInteractions(reviewApplication);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets('recherche un commerce sans tenir compte de la casse',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [
            pendingApplication,
            rejectedApplication,
          ]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('admin-merchant-search')),
        'COMMERCE REJETE',
      );
      await tester.pumpAndSettle();

      expect(find.text('Commerce rejete'), findsOneWidget);
      expect(find.text('Commerce en attente'), findsNothing);

      await tester.tap(find.byTooltip('Effacer la recherche'));
      await tester.pumpAndSettle();

      expect(find.text('Commerce rejete'), findsOneWidget);
      expect(find.text('Commerce en attente'), findsOneWidget);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets('affiche un message lorsque la recherche ne trouve rien',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [
            pendingApplication,
            rejectedApplication,
          ]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('admin-merchant-search')),
        'Commerce inexistant',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Aucun commerce ne correspond à votre recherche.'),
        findsOneWidget,
      );
      expect(find.text('Commerce en attente'), findsNothing);
      expect(find.text('Commerce rejete'), findsNothing);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets('recherche sans tenir compte des accents et des espaces',
        (tester) async {
      final accentedApplication = MerchantApplication(
        requestId: 'request-accented',
        userId: 'user-003',
        businessName: 'Économie   Centrale',
        businessType: 'RETAIL',
        registrationNumber: 'RC-003',
        businessDescription: 'Commerce de produits',
        requestStatus: 'PENDING',
        submittedAt: DateTime.utc(2026, 12, 6),
      );

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [
            accentedApplication,
            pendingApplication,
          ]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('admin-merchant-search')),
        '  ECONOMIE   CENTRALE  ',
      );
      await tester.pumpAndSettle();

      expect(find.text('Économie   Centrale'), findsOneWidget);
      expect(find.text('Commerce en attente'), findsNothing);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets('actualise les compteurs selon la recherche', (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [
            pendingApplication,
            rejectedApplication,
          ]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Demandes chargees : 2'), findsOneWidget);
      expect(find.text('Resultats affiches : 2'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('admin-merchant-search')),
        'Commerce rejete',
      );
      await tester.pumpAndSettle();

      expect(find.text('Demandes chargees : 2'), findsOneWidget);
      expect(find.text('Resultats affiches : 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Effacer la recherche'));
      await tester.pumpAndSettle();

      expect(find.text('Demandes chargees : 2'), findsOneWidget);
      expect(find.text('Resultats affiches : 2'), findsOneWidget);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets(
        'affiche un message adapte lorsque le statut ne contient aucune demande',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => []);

      when(
        () => listApplications(status: 'PENDING', limit: 20, offset: 0),
      ).thenAnswer((_) async => []);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'En attente'));
      await tester.pumpAndSettle();

      expect(find.text('Aucune demande pour ce statut.'), findsOneWidget);
      expect(
        find.text('Aucune demande marchand pour le moment.'),
        findsNothing,
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verify(() => listApplications(
            status: 'PENDING',
            limit: 20,
            offset: 0,
          )).called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    testWidgets(
        'affiche le message de recherche lorsque la liste chargee est vide',
        (tester) async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => []);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('admin-merchant-search')),
        'commerce inexistant',
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Aucun commerce ne correspond a votre recherche.'),
        findsOneWidget,
      );

      final searchEmptySemantics = tester.widget<Semantics>(
        find.byKey(const ValueKey('admin-search-empty-state')),
      );
      expect(searchEmptySemantics.properties.liveRegion, isTrue);
      expect(
        searchEmptySemantics.properties.label,
        'Aucun commerce ne correspond a votre recherche.',
      );

      expect(
        find.text('Aucune demande marchand pour le moment.'),
        findsNothing,
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets(
        'gere le chargement et la nouvelle tentative sans resultat de recherche',
        (tester) async {
      final firstPage = List.generate(
        20,
        (index) => MerchantApplication(
          requestId: 'pagination-$index',
          userId: 'user-$index',
          businessName: 'Commerce $index',
          businessType: 'RETAIL',
          registrationNumber: 'RC-$index',
          businessDescription: 'Description $index',
          requestStatus: 'PENDING',
          submittedAt: DateTime.utc(2026, 12, 6),
        ),
      );

      final completer = Completer<List<MerchantApplication>>();
      var nextPageCalls = 0;

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => firstPage);

      when(
        () => listApplications(status: null, limit: 20, offset: 20),
      ).thenAnswer((_) {
        nextPageCalls++;
        if (nextPageCalls == 1) {
          return completer.future;
        }
        return Future.value(<MerchantApplication>[]);
      });

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('admin-merchant-search')),
        'commerce inexistant',
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('ne correspond'),
        findsOneWidget,
      );

      await tester.tap(find.text('Charger plus de demandes'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.completeError(Exception('Erreur réseau'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Impossible de charger les demandes'),
        findsOneWidget,
      );

      final paginationErrorSemantics = tester.widget<Semantics>(
        find.byKey(const ValueKey('admin-empty-pagination-error')),
      );
      expect(paginationErrorSemantics.properties.liveRegion, isTrue);
      expect(
        paginationErrorSemantics.properties.label,
        contains('Impossible de charger les demandes'),
      );

      expect(find.textContaining('essayer'), findsOneWidget);
      expect(controller.applications, hasLength(20));
      expect(controller.hasMore, isTrue);
      expect(controller.isLoadingMore, isFalse);

      await tester.tap(find.textContaining('essayer'));
      await tester.pumpAndSettle();

      expect(controller.loadMoreErrorMessage, isNull);
      expect(controller.hasMore, isFalse);
      expect(controller.applications, hasLength(20));
      expect(
        find.textContaining('ne correspond'),
        findsOneWidget,
      );

      verify(() => listApplications(
            status: null,
            limit: 20,
            offset: 0,
          )).called(1);
      verify(() => listApplications(
            status: null,
            limit: 20,
            offset: 20,
          )).called(2);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });
    testWidgets(
        'expose les filtres avec des informations semantiques accessibles',
        (tester) async {
      final semantics = tester.ensureSemantics();

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => [
            pendingApplication,
            rejectedApplication,
          ]);

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      final allFilter = tester.getSemantics(
        find.byKey(const ValueKey('admin-filter-all')),
      );

      expect(
        allFilter.label,
        'Filtrer les demandes : Toutes',
      );
      expect(
        allFilter.getSemanticsData().flagsCollection.isButton.toString(),
        'true',
      );
      expect(
        allFilter.getSemanticsData().flagsCollection.isSelected.toString(),
        'Tristate.isTrue',
      );

      final approvedFilter = tester.getSemantics(
        find.byKey(const ValueKey('admin-filter-APPROVED')),
      );
      expect(approvedFilter.label, 'Filtrer les demandes : Approuvées');
      expect(
        approvedFilter.getSemanticsData().flagsCollection.isButton.toString(),
        'true',
      );

      final rejectedFilter = tester.getSemantics(
        find.byKey(const ValueKey('admin-filter-REJECTED')),
      );
      expect(rejectedFilter.label, 'Filtrer les demandes : Rejetées');
      expect(
        rejectedFilter.getSemanticsData().flagsCollection.isButton.toString(),
        'true',
      );

      await tester.tap(
        find.byKey(const ValueKey('admin-filter-PENDING')),
      );
      await tester.pumpAndSettle();

      final pendingFilter = tester.getSemantics(
        find.byKey(const ValueKey('admin-filter-PENDING')),
      );

      expect(
        pendingFilter.label,
        'Filtrer les demandes : En attente',
      );
      expect(
        pendingFilter.getSemanticsData().flagsCollection.isButton.toString(),
        'true',
      );
      expect(
        pendingFilter.getSemanticsData().flagsCollection.isSelected.toString(),
        'Tristate.isTrue',
      );

      final allFilterAfterSelection = tester.getSemantics(
        find.byKey(const ValueKey('admin-filter-all')),
      );

      expect(
        allFilterAfterSelection
            .getSemanticsData()
            .flagsCollection
            .isSelected
            .toString(),
        'Tristate.isFalse',
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verify(() => listApplications(
            status: 'PENDING',
            limit: 20,
            offset: 0,
          )).called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
      semantics.dispose();
    });
  });
}
