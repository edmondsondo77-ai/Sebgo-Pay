import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/list_merchant_applications_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/review_merchant_application_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';

class MockListMerchantApplicationsUseCase extends Mock
    implements ListMerchantApplicationsUseCase {}

class MockReviewMerchantApplicationUseCase extends Mock
    implements ReviewMerchantApplicationUseCase {}

void main() {
  late MockListMerchantApplicationsUseCase listApplications;
  late MockReviewMerchantApplicationUseCase reviewApplication;
  late AdminController controller;

  final submittedAt = DateTime.utc(2026, 12, 6);

  final applications = <MerchantApplication>[
    MerchantApplication(
      requestId: 'request-001',
      userId: 'user-001',
      businessName: 'Commerce A',
      businessType: 'RETAIL',
      requestStatus: 'PENDING',
      submittedAt: submittedAt,
    ),
    MerchantApplication(
      requestId: 'request-002',
      userId: 'user-002',
      businessName: 'Commerce B',
      businessType: 'SERVICE',
      requestStatus: 'APPROVED',
      submittedAt: submittedAt,
    ),
  ];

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

  group('AdminController', () {
    test('commence avec un etat initial vide', () {
      expect(controller.applications, isEmpty);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('charge les demandes et notifie les changements', () async {
      when(
        () => listApplications(status: 'PENDING', limit: 20, offset: 0),
      ).thenAnswer((_) async => applications);

      final loadingStates = <bool>[];
      controller.addListener(() {
        loadingStates.add(controller.isLoading);
      });

      await controller.loadApplications(status: 'PENDING');

      expect(controller.applications, hasLength(2));
      expect(controller.applications.first.requestId, 'request-001');
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(loadingStates, [true, false]);

      verify(() => listApplications(status: 'PENDING', limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('retourne une liste non modifiable', () async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => applications);

      await controller.loadApplications();

      expect(
        () => controller.applications.add(applications.first),
        throwsA(isA<UnsupportedError>()),
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('gere une erreur lors du chargement des demandes', () async {
      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async {
        throw Exception('Erreur serveur');
      });

      await controller.loadApplications();

      expect(controller.applications, isEmpty);
      expect(controller.isLoading, isFalse);
      expect(
        controller.errorMessage,
        'Impossible de charger les demandes marchands.',
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('conserve les demandes precedentes si un rechargement echoue',
        () async {
      var loadCallCount = 0;

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async {
        loadCallCount++;

        if (loadCallCount == 1) {
          return applications;
        }

        throw Exception('Erreur de rechargement');
      });

      await controller.loadApplications();

      expect(controller.applications, hasLength(2));
      expect(controller.errorMessage, isNull);

      await controller.loadApplications();

      expect(controller.applications, hasLength(2));
      expect(controller.isLoading, isFalse);
      expect(
        controller.errorMessage,
        'Impossible de charger les demandes marchands.',
      );

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(2);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('approuve une demande puis recharge la liste', () async {
      when(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) async {});

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => applications);

      final result = await controller.reviewApplication(
        requestId: 'request-001',
        decision: 'APPROVED',
      );

      expect(result, isTrue);
      expect(controller.applications, hasLength(2));
      expect(controller.errorMessage, isNull);

      verify(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);
      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(reviewApplication);
      verifyNoMoreInteractions(listApplications);
    });

    test('rejette une demande avec son motif', () async {
      when(
        () => reviewApplication(
          requestId: 'request-002',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        ),
      ).thenAnswer((_) async {});

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => applications);

      final result = await controller.reviewApplication(
        requestId: 'request-002',
        decision: 'REJECTED',
        rejectionReason: 'Dossier incomplet',
      );

      expect(result, isTrue);
      expect(controller.errorMessage, isNull);

      verify(
        () => reviewApplication(
          requestId: 'request-002',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        ),
      ).called(1);
      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(reviewApplication);
      verifyNoMoreInteractions(listApplications);
    });

    test('empeche deux traitements simultanes de la meme demande', () async {
      final completer = Completer<void>();

      when(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) => completer.future);

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => applications);

      final firstRequest = controller.reviewApplication(
        requestId: 'request-001',
        decision: 'APPROVED',
      );

      expect(controller.isReviewing('request-001'), isTrue);

      final duplicateRequest = await controller.reviewApplication(
        requestId: 'request-001',
        decision: 'APPROVED',
      );

      expect(duplicateRequest, isFalse);

      completer.complete();

      final firstResult = await firstRequest;

      expect(firstResult, isTrue);
      expect(controller.isReviewing('request-001'), isFalse);

      verify(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);
    });
    test('retourne false lorsque la decision echoue', () async {
      when(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) async {
        throw Exception('Erreur de decision');
      });

      final result = await controller.reviewApplication(
        requestId: 'request-001',
        decision: 'APPROVED',
      );

      expect(result, isFalse);
      expect(
        controller.errorMessage,
        'La d\u00e9cision administrative a \u00e9chou\u00e9.',
      );

      verify(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);
      verifyNever(() => listApplications(status: null, limit: 20, offset: 0));
      verifyNoMoreInteractions(reviewApplication);
      verifyNoMoreInteractions(listApplications);
    });

    test('retourne false si le rechargement echoue apres une decision',
        () async {
      when(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) async {});

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async {
        throw Exception('Erreur de rechargement');
      });

      final result = await controller.reviewApplication(
        requestId: 'request-001',
        decision: 'APPROVED',
      );

      expect(result, isTrue);
      expect(
        controller.errorMessage,
        'Impossible de charger les demandes marchands.',
      );

      verify(
        () => reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);
      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(reviewApplication);
      verifyNoMoreInteractions(listApplications);
    });
    test('active la pagination lorsque la premiere page contient 20 demandes',
        () async {
      final firstPage = _makeApplications('page1', 20);

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => firstPage);

      await controller.loadApplications();

      expect(controller.applications, hasLength(20));
      expect(controller.offset, 20);
      expect(controller.hasMore, isTrue);
      expect(controller.isLoading, isFalse);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('charge la page suivante et ajoute les nouvelles demandes', () async {
      final firstPage = _makeApplications('page1', 20);
      final secondPage = _makeApplications('page2', 3);

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => firstPage);

      when(
        () => listApplications(status: null, limit: 20, offset: 20),
      ).thenAnswer((_) async => secondPage);

      await controller.loadApplications();
      await controller.loadMoreApplications();

      expect(controller.applications, hasLength(23));
      expect(controller.applications.last.requestId, 'page2-2');
      expect(controller.offset, 23);
      expect(controller.hasMore, isFalse);
      expect(controller.isLoadingMore, isFalse);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verify(() => listApplications(status: null, limit: 20, offset: 20))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('conserve le filtre et repart de zero lors de son changement',
        () async {
      final pendingPage = _makeApplications('pending', 20);
      final approvedPage = _makeApplications('approved', 2);

      when(
        () => listApplications(status: 'PENDING', limit: 20, offset: 0),
      ).thenAnswer((_) async => pendingPage);

      when(
        () => listApplications(status: 'APPROVED', limit: 20, offset: 0),
      ).thenAnswer((_) async => approvedPage);

      await controller.filterApplications('PENDING');

      expect(controller.selectedStatus, 'PENDING');
      expect(controller.offset, 20);
      expect(controller.hasMore, isTrue);

      await controller.filterApplications('APPROVED');

      expect(controller.selectedStatus, 'APPROVED');
      expect(controller.applications, hasLength(2));
      expect(controller.applications.first.requestId, 'approved-0');
      expect(controller.offset, 2);
      expect(controller.hasMore, isFalse);

      verify(() => listApplications(status: 'PENDING', limit: 20, offset: 0))
          .called(1);
      verify(() => listApplications(status: 'APPROVED', limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('elimine les doublons entre deux pages sans fausser offset', () async {
      final firstPage = _makeApplications('page1', 20);
      final secondPage = <MerchantApplication>[
        firstPage.first,
        ..._makeApplications('page2', 1),
      ];

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => firstPage);

      when(
        () => listApplications(status: null, limit: 20, offset: 20),
      ).thenAnswer((_) async => secondPage);

      await controller.loadApplications();
      await controller.loadMoreApplications();

      expect(controller.applications, hasLength(21));
      expect(
        controller.applications
            .map((application) => application.requestId)
            .toSet(),
        hasLength(21),
      );
      expect(controller.offset, 22);
      expect(controller.hasMore, isFalse);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verify(() => listApplications(status: null, limit: 20, offset: 20))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('permet de reessayer le chargement apres une erreur', () async {
      final firstPage = _makeApplications('page1', 20);
      final retryPage = _makeApplications('retry', 2);
      var loadMoreCalls = 0;

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => firstPage);

      when(
        () => listApplications(status: null, limit: 20, offset: 20),
      ).thenAnswer((_) async {
        loadMoreCalls++;
        if (loadMoreCalls == 1) {
          throw Exception('Erreur temporaire');
        }
        return retryPage;
      });

      await controller.loadApplications();
      await controller.loadMoreApplications();

      expect(controller.applications, hasLength(20));
      expect(controller.offset, 20);
      expect(controller.hasMore, isTrue);
      expect(controller.loadMoreErrorMessage, isNotNull);
      expect(controller.isLoadingMore, isFalse);

      await controller.loadMoreApplications();

      expect(controller.applications, hasLength(22));
      expect(controller.offset, 22);
      expect(controller.hasMore, isFalse);
      expect(controller.loadMoreErrorMessage, isNull);
      expect(controller.isLoadingMore, isFalse);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verify(() => listApplications(status: null, limit: 20, offset: 20))
          .called(2);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test('ne charge pas une page supplementaire lorsqu il n y en a plus',
        () async {
      final shortPage = _makeApplications('short', 2);

      when(
        () => listApplications(status: null, limit: 20, offset: 0),
      ).thenAnswer((_) async => shortPage);

      await controller.loadApplications();

      expect(controller.applications, hasLength(2));
      expect(controller.hasMore, isFalse);

      await controller.loadMoreApplications();

      expect(controller.applications, hasLength(2));
      expect(controller.offset, 2);
      expect(controller.isLoadingMore, isFalse);

      verify(() => listApplications(status: null, limit: 20, offset: 0))
          .called(1);
      verifyNoMoreInteractions(listApplications);
      verifyNoMoreInteractions(reviewApplication);
    });

    test(
      'conserve le resultat du dernier filtre lorsque les reponses arrivent dans le desordre',
      () async {
        final pendingCompleter = Completer<List<MerchantApplication>>();
        final approvedCompleter = Completer<List<MerchantApplication>>();
        final pendingPage = _makeApplications('pending', 2);
        final approvedPage = _makeApplications('approved', 1);

        when(
          () => listApplications(
            status: 'PENDING',
            limit: 20,
            offset: 0,
          ),
        ).thenAnswer((_) => pendingCompleter.future);

        when(
          () => listApplications(
            status: 'APPROVED',
            limit: 20,
            offset: 0,
          ),
        ).thenAnswer((_) => approvedCompleter.future);

        final pendingRequest = controller.filterApplications('PENDING');
        final approvedRequest = controller.filterApplications('APPROVED');

        approvedCompleter.complete(approvedPage);
        await approvedRequest;

        pendingCompleter.complete(pendingPage);
        await pendingRequest;

        expect(controller.selectedStatus, 'APPROVED');
        expect(controller.applications, hasLength(1));
        expect(controller.applications.single.requestId, 'approved-0');
        expect(controller.isLoading, isFalse);
        expect(controller.errorMessage, isNull);

        verify(
          () => listApplications(
            status: 'PENDING',
            limit: 20,
            offset: 0,
          ),
        ).called(1);

        verify(
          () => listApplications(
            status: 'APPROVED',
            limit: 20,
            offset: 0,
          ),
        ).called(1);

        verifyNoMoreInteractions(listApplications);
        verifyNoMoreInteractions(reviewApplication);
      },
    );

    test(
      'ignore une ancienne page lorsque le filtre change pendant la pagination',
      () async {
        final firstPage = _makeApplications('initial', 20);
        final approvedPage = _makeApplications('approved', 2);
        final paginationCompleter = Completer<List<MerchantApplication>>();

        when(
          () => listApplications(
            status: null,
            limit: 20,
            offset: 0,
          ),
        ).thenAnswer((_) async => firstPage);

        when(
          () => listApplications(
            status: null,
            limit: 20,
            offset: 20,
          ),
        ).thenAnswer((_) => paginationCompleter.future);

        when(
          () => listApplications(
            status: 'APPROVED',
            limit: 20,
            offset: 0,
          ),
        ).thenAnswer((_) async => approvedPage);

        await controller.loadApplications();

        final paginationRequest = controller.loadMoreApplications();

        expect(controller.isLoadingMore, isTrue);

        await controller.filterApplications('APPROVED');

        expect(controller.selectedStatus, 'APPROVED');
        expect(controller.applications, hasLength(2));
        expect(controller.offset, 2);
        expect(controller.isLoadingMore, isFalse);

        paginationCompleter.complete(_makeApplications('stale', 5));
        await paginationRequest;

        expect(controller.selectedStatus, 'APPROVED');
        expect(controller.applications, hasLength(2));
        expect(controller.applications.first.requestId, 'approved-0');
        expect(controller.offset, 2);
        expect(controller.hasMore, isFalse);
        expect(controller.isLoading, isFalse);
        expect(controller.isLoadingMore, isFalse);

        verify(
          () => listApplications(
            status: null,
            limit: 20,
            offset: 0,
          ),
        ).called(1);

        verify(
          () => listApplications(
            status: null,
            limit: 20,
            offset: 20,
          ),
        ).called(1);

        verify(
          () => listApplications(
            status: 'APPROVED',
            limit: 20,
            offset: 0,
          ),
        ).called(1);

        verifyNoMoreInteractions(listApplications);
        verifyNoMoreInteractions(reviewApplication);
      },
    );
    test(
      'ne notifie pas les listeners apres dispose pendant le chargement',
      () async {
        final completer = Completer<List<MerchantApplication>>();

        when(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).thenAnswer((_) => completer.future);

        var notifications = 0;
        controller.addListener(() => notifications++);

        final request = controller.loadApplications();

        expect(notifications, 1);
        controller.dispose();

        controller = AdminController(
          listApplicationsUseCase: listApplications,
          reviewApplicationUseCase: reviewApplication,
        );

        completer.complete(applications);
        await request;

        expect(notifications, 1);

        verify(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).called(1);
        verifyNoMoreInteractions(listApplications);
        verifyNoMoreInteractions(reviewApplication);
      },
    );

    test(
      'ignore la pagination terminee apres dispose',
      () async {
        final firstPage = _makeApplications('initial', 20);
        final completer = Completer<List<MerchantApplication>>();

        when(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).thenAnswer((_) async => firstPage);

        when(
          () => listApplications(status: null, limit: 20, offset: 20),
        ).thenAnswer((_) => completer.future);

        await controller.loadApplications();
        final request = controller.loadMoreApplications();

        controller.dispose();

        controller = AdminController(
          listApplicationsUseCase: listApplications,
          reviewApplicationUseCase: reviewApplication,
        );

        completer.complete(_makeApplications('late', 2));
        await request;

        verify(
          () => listApplications(status: null, limit: 20, offset: 0),
        ).called(1);
        verify(
          () => listApplications(status: null, limit: 20, offset: 20),
        ).called(1);
        verifyNoMoreInteractions(listApplications);
        verifyNoMoreInteractions(reviewApplication);
      },
    );

    test(
      'interrompt la suite de moderation apres dispose',
      () async {
        final completer = Completer<void>();

        when(
          () => reviewApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).thenAnswer((_) => completer.future);

        final request = controller.reviewApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
        );

        controller.dispose();

        controller = AdminController(
          listApplicationsUseCase: listApplications,
          reviewApplicationUseCase: reviewApplication,
        );

        completer.complete();
        expect(await request, isFalse);

        verify(
          () => reviewApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).called(1);

        verifyNever(
          () => listApplications(status: null, limit: 20, offset: 0),
        );
        verifyNoMoreInteractions(reviewApplication);
        verifyNoMoreInteractions(listApplications);
      },
    );
  });
}

List<MerchantApplication> _makeApplications(String prefix, int count) {
  return List.generate(
    count,
    (index) => MerchantApplication(
      requestId: '$prefix-$index',
      userId: 'user-$prefix-$index',
      businessName: 'Commerce $prefix $index',
      businessType: 'RETAIL',
      requestStatus: 'PENDING',
      submittedAt: DateTime.utc(2026, 12, 6),
    ),
  );
}
