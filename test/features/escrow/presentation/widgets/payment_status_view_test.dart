import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';
import 'package:sebgo_pay/features/escrow/presentation/widgets/payment_status_view.dart';

void main() {
  testWidgets('présente explicitement une tentative pending', (tester) async {
    const attempt = PaymentAttemptEntity(
      status: PaymentAttemptStatus.pending,
      reference: 'REF-001',
      paymentMethod: 'WAVE_SN',
      country: 'SN',
      message: 'Demande reçue par le prestataire.',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentStatusView(attempt: attempt),
        ),
      ),
    );

    expect(
      find.text('Paiement en attente de confirmation'),
      findsOneWidget,
    );
    expect(find.text('Demande reçue par le prestataire.'), findsOneWidget);
    expect(find.text('Référence : REF-001'), findsOneWidget);
    expect(find.text('Paiement confirmé'), findsNothing);
  });

  testWidgets('affiche le statut confirmé uniquement si succeeded',
      (tester) async {
    const attempt = PaymentAttemptEntity(
      status: PaymentAttemptStatus.succeeded,
      paymentMethod: 'WAVE_SN',
      country: 'SN',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentStatusView(attempt: attempt),
        ),
      ),
    );

    expect(find.text('Paiement confirmé'), findsOneWidget);
  });

  testWidgets('présente une tentative échouée', (tester) async {
    const attempt = PaymentAttemptEntity(
      status: PaymentAttemptStatus.failed,
      paymentMethod: 'WAVE_SN',
      country: 'SN',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentStatusView(attempt: attempt),
        ),
      ),
    );

    expect(find.text('Paiement échoué'), findsOneWidget);
  });

  testWidgets('presente une tentative expiree', (tester) async {
    const attempt = PaymentAttemptEntity(
      status: PaymentAttemptStatus.expired,
      paymentMethod: 'WAVE_SN',
      country: 'SN',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentStatusView(attempt: attempt),
        ),
      ),
    );

    expect(find.text('Tentative expirée'), findsOneWidget);
    expect(
      find.text('Cette tentative de paiement a expiré.'),
      findsOneWidget,
    );
  });

  testWidgets('presente un statut inconnu', (tester) async {
    const attempt = PaymentAttemptEntity(
      status: PaymentAttemptStatus.unknown,
      paymentMethod: 'WAVE_SN',
      country: 'SN',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentStatusView(attempt: attempt),
        ),
      ),
    );

    expect(find.text('Statut à vérifier'), findsOneWidget);
    expect(
      find.textContaining('ne peut pas être interprété'),
      findsOneWidget,
    );
  });
}
