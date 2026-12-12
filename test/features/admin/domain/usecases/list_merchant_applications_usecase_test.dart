import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/list_merchant_applications_usecase.dart';

class MockAdminRepository extends Mock implements AdminRepository {}

void main() {
  late MockAdminRepository repository;
  late ListMerchantApplicationsUseCase useCase;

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
    repository = MockAdminRepository();
    useCase = ListMerchantApplicationsUseCase(repository);
  });

  group('ListMerchantApplicationsUseCase', () {
    test('recupere les demandes avec les parametres par defaut', () async {
      when(
        () => repository.listMerchantApplications(
          status: null,
          limit: 50,
          offset: 0,
        ),
      ).thenAnswer((_) async => applications);

      final result = await useCase();

      expect(result, hasLength(2));
      expect(result.first.requestId, 'request-001');
      expect(result.last.requestStatus, 'APPROVED');

      verify(
        () => repository.listMerchantApplications(
          status: null,
          limit: 50,
          offset: 0,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('transmet le statut et la pagination au repository', () async {
      when(
        () => repository.listMerchantApplications(
          status: 'PENDING',
          limit: 10,
          offset: 20,
        ),
      ).thenAnswer((_) async => [applications.first]);

      final result = await useCase(
        status: 'PENDING',
        limit: 10,
        offset: 20,
      );

      expect(result, hasLength(1));
      expect(result.single.requestStatus, 'PENDING');

      verify(
        () => repository.listMerchantApplications(
          status: 'PENDING',
          limit: 10,
          offset: 20,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('retourne une liste vide lorsque aucune demande existe', () async {
      when(
        () => repository.listMerchantApplications(
          status: null,
          limit: 50,
          offset: 0,
        ),
      ).thenAnswer((_) async => []);

      final result = await useCase();

      expect(result, isEmpty);
      verify(
        () => repository.listMerchantApplications(
          status: null,
          limit: 50,
          offset: 0,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('propage une erreur du repository', () async {
      final failure = Exception('Erreur de chargement');

      when(
        () => repository.listMerchantApplications(
          status: null,
          limit: 50,
          offset: 0,
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(useCase(), throwsA(same(failure)));

      verify(
        () => repository.listMerchantApplications(
          status: null,
          limit: 50,
          offset: 0,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });
  });
}
