import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/review_merchant_application_usecase.dart';

class MockAdminRepository extends Mock implements AdminRepository {}

void main() {
  late MockAdminRepository repository;
  late ReviewMerchantApplicationUseCase useCase;

  setUp(() {
    repository = MockAdminRepository();
    useCase = ReviewMerchantApplicationUseCase(repository);
  });

  group('ReviewMerchantApplicationUseCase', () {
    test('transmet une approbation au repository', () async {
      when(
        () => repository.reviewMerchantApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) async {});

      await useCase(
        requestId: 'request-001',
        decision: 'APPROVED',
      );

      verify(
        () => repository.reviewMerchantApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('normalise la decision et le motif de rejet', () async {
      when(
        () => repository.reviewMerchantApplication(
          requestId: 'request-002',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        ),
      ).thenAnswer((_) async {});

      await useCase(
        requestId: 'request-002',
        decision: ' rejected ',
        rejectionReason: '  Dossier incomplet  ',
      );

      verify(
        () => repository.reviewMerchantApplication(
          requestId: 'request-002',
          decision: 'REJECTED',
          rejectionReason: 'Dossier incomplet',
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('refuse une decision inconnue', () async {
      expect(
        () => useCase(
          requestId: 'request-001',
          decision: 'PENDING',
        ),
        throwsA(isA<ArgumentError>()),
      );

      verifyNever(
        () => repository.reviewMerchantApplication(
          requestId: any(named: 'requestId'),
          decision: any(named: 'decision'),
          rejectionReason: any(named: 'rejectionReason'),
        ),
      );
      verifyNoMoreInteractions(repository);
    });

    test('refuse un motif vide pour un rejet', () async {
      expect(
        () => useCase(
          requestId: 'request-001',
          decision: 'REJECTED',
          rejectionReason: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );

      verifyNever(
        () => repository.reviewMerchantApplication(
          requestId: any(named: 'requestId'),
          decision: any(named: 'decision'),
          rejectionReason: any(named: 'rejectionReason'),
        ),
      );
      verifyNoMoreInteractions(repository);
    });

    test('refuse un identifiant de demande vide', () async {
      expect(
        () => useCase(
          requestId: '   ',
          decision: 'APPROVED',
        ),
        throwsA(isA<ArgumentError>()),
      );

      verifyNever(
        () => repository.reviewMerchantApplication(
          requestId: any(named: 'requestId'),
          decision: any(named: 'decision'),
          rejectionReason: any(named: 'rejectionReason'),
        ),
      );
      verifyNoMoreInteractions(repository);
    });

    test('propage une erreur du repository', () async {
      final failure = Exception('Echec de la decision');

      when(
        () => repository.reviewMerchantApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(
          requestId: 'request-001',
          decision: 'APPROVED',
        ),
        throwsA(same(failure)),
      );

      verify(
        () => repository.reviewMerchantApplication(
          requestId: 'request-001',
          decision: 'APPROVED',
          rejectionReason: null,
        ),
      ).called(1);
      verifyNoMoreInteractions(repository);
    });
  });
}
