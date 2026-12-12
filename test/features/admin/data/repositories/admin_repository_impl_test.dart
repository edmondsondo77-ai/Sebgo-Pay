import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/admin/data/datasources/admin_remote_datasource.dart';
import 'package:sebgo_pay/features/admin/data/models/merchant_application_model.dart';
import 'package:sebgo_pay/features/admin/data/repositories/admin_repository_impl.dart';

class MockAdminRemoteDataSource extends Mock implements AdminRemoteDataSource {}

void main() {
  late MockAdminRemoteDataSource dataSource;
  late AdminRepositoryImpl repository;

  final submittedAt = DateTime.utc(2026, 12, 6);

  final applications = <MerchantApplicationModel>[
    MerchantApplicationModel(
      requestId: 'request-001',
      userId: 'user-001',
      businessName: 'Commerce A',
      businessType: 'RETAIL',
      requestStatus: 'PENDING',
      submittedAt: submittedAt,
    ),
    MerchantApplicationModel(
      requestId: 'request-002',
      userId: 'user-002',
      businessName: 'Commerce B',
      businessType: 'SERVICE',
      requestStatus: 'APPROVED',
      submittedAt: submittedAt,
    ),
  ];

  setUp(() {
    dataSource = MockAdminRemoteDataSource();
    repository = AdminRepositoryImpl(dataSource);
  });

  group('AdminRepositoryImpl', () {
    group('isCurrentUserAdmin', () {
      test('transmet une verification administrateur reussie', () async {
        when(() => dataSource.isCurrentUserAdmin())
            .thenAnswer((_) async => true);

        final result = await repository.isCurrentUserAdmin();

        expect(result, isTrue);
        verify(() => dataSource.isCurrentUserAdmin()).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('transmet un acces administrateur refuse', () async {
        when(() => dataSource.isCurrentUserAdmin())
            .thenAnswer((_) async => false);

        final result = await repository.isCurrentUserAdmin();

        expect(result, isFalse);
        verify(() => dataSource.isCurrentUserAdmin()).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('propage une erreur du DataSource', () async {
        final failure = Exception('Erreur de verification admin');

        when(() => dataSource.isCurrentUserAdmin()).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          repository.isCurrentUserAdmin(),
          throwsA(same(failure)),
        );

        verify(() => dataSource.isCurrentUserAdmin()).called(1);
        verifyNoMoreInteractions(dataSource);
      });
    });

    group('listMerchantApplications', () {
      test('recupere les demandes avec les parametres par defaut', () async {
        when(
          () => dataSource.listMerchantApplications(
            status: null,
            limit: 50,
            offset: 0,
          ),
        ).thenAnswer((_) async => applications);

        final result = await repository.listMerchantApplications();

        expect(result, hasLength(2));
        expect(result.first.requestId, 'request-001');
        expect(result.last.requestStatus, 'APPROVED');

        verify(
          () => dataSource.listMerchantApplications(
            status: null,
            limit: 50,
            offset: 0,
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('transmet le statut et la pagination au DataSource', () async {
        when(
          () => dataSource.listMerchantApplications(
            status: 'PENDING',
            limit: 10,
            offset: 20,
          ),
        ).thenAnswer((_) async => [applications.first]);

        final result = await repository.listMerchantApplications(
          status: 'PENDING',
          limit: 10,
          offset: 20,
        );

        expect(result, hasLength(1));
        expect(result.single.requestStatus, 'PENDING');

        verify(
          () => dataSource.listMerchantApplications(
            status: 'PENDING',
            limit: 10,
            offset: 20,
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('retourne une liste vide fournie par le DataSource', () async {
        when(
          () => dataSource.listMerchantApplications(
            status: null,
            limit: 50,
            offset: 0,
          ),
        ).thenAnswer((_) async => []);

        final result = await repository.listMerchantApplications();

        expect(result, isEmpty);

        verify(
          () => dataSource.listMerchantApplications(
            status: null,
            limit: 50,
            offset: 0,
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('propage une erreur du DataSource', () async {
        final failure = Exception('Erreur de chargement');

        when(
          () => dataSource.listMerchantApplications(
            status: null,
            limit: 50,
            offset: 0,
          ),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          repository.listMerchantApplications(),
          throwsA(same(failure)),
        );

        verify(
          () => dataSource.listMerchantApplications(
            status: null,
            limit: 50,
            offset: 0,
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });
    });

    group('reviewMerchantApplication', () {
      test('transmet une approbation au DataSource', () async {
        when(
          () => dataSource.reviewMerchantApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).thenAnswer((_) async {});

        await repository.reviewMerchantApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
        );

        verify(
          () => dataSource.reviewMerchantApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('transmet un rejet avec son motif', () async {
        when(
          () => dataSource.reviewMerchantApplication(
            requestId: 'request-002',
            decision: 'REJECTED',
            rejectionReason: 'Dossier incomplet',
          ),
        ).thenAnswer((_) async {});

        await repository.reviewMerchantApplication(
          requestId: 'request-002',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        );

        verify(
          () => dataSource.reviewMerchantApplication(
            requestId: 'request-002',
            decision: 'REJECTED',
            rejectionReason: 'Dossier incomplet',
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });

      test('propage une erreur du DataSource', () async {
        final failure = Exception('Echec de la decision');

        when(
          () => dataSource.reviewMerchantApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          repository.reviewMerchantApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
          ),
          throwsA(same(failure)),
        );

        verify(
          () => dataSource.reviewMerchantApplication(
            requestId: 'request-001',
            decision: 'APPROVED',
            rejectionReason: null,
          ),
        ).called(1);
        verifyNoMoreInteractions(dataSource);
      });
    });
  });
}
