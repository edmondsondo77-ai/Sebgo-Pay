import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/presentation/models/payment_method_option.dart';
import 'package:sebgo_pay/features/escrow/presentation/widgets/escrow_payment_form.dart';
import 'package:sebgo_pay/features/escrow/presentation/widgets/payment_status_view.dart';

const _invoice = PublicEscrowEntity(
  id: 'escrow-test-1',
  paymentToken: 'test-token',
  amount: 12500,
  currency: 'XOF',
  status: EscrowStatus.pending,
  actionType: 'PAYMENT_LINK',
);

const _methods = [
  PaymentMethodOption(
    countryCode: 'BF',
    id: 'orange_money',
    name: 'Orange Money',
    subtitle: 'Paiement mobile',
    icon: Icons.phone_android,
    color: Colors.orange,
  ),
];

Widget _buildForm({
  TextEditingController? controller,
  bool isReady = false,
  bool isSubmitting = false,
  bool isPending = false,
  String selectedMethod = 'orange_money',
  PaymentAttemptEntity? paymentAttempt,
  VoidCallback? onSubmit,
  ValueChanged<String>? onCountryChanged,
  ValueChanged<String>? onMethodChanged,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: EscrowPaymentForm(
            invoice: _invoice,
            phoneController: controller ?? TextEditingController(),
            selectedCountryCode: 'BF',
            countries: const {
              'BF': 'Burkina Faso',
              'SN': 'Sénégal',
            },
            methods: _methods,
            selectedPaymentMethod: selectedMethod,
            isReady: isReady,
            isSubmitting: isSubmitting,
            isPending: isPending,
            paymentAttempt: paymentAttempt,
            onCountryChanged: onCountryChanged ?? (_) {},
            onPaymentMethodChanged: onMethodChanged ?? (_) {},
            onSubmit: onSubmit ?? () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('affiche les informations de la facture', (tester) async {
    await tester.pumpWidget(_buildForm());

    expect(find.text('12500'), findsOneWidget);
    expect(find.text('XOF'), findsOneWidget);
    expect(
      find.text('Paiement sécurisé par coffre-fort Escrow'),
      findsOneWidget,
    );
  });

  testWidgets('désactive le bouton lorsque le formulaire n’est pas prêt',
      (tester) async {
    await tester.pumpWidget(_buildForm(isReady: false));

    final button = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton),
    );

    expect(button.onPressed, isNull);
  });

  testWidgets('désactive le bouton sans moyen de paiement sélectionné',
      (tester) async {
    await tester.pumpWidget(
      _buildForm(
        isReady: true,
        selectedMethod: '',
      ),
    );

    final button = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton),
    );

    expect(button.onPressed, isNull);
  });

  testWidgets('permet de soumettre lorsque le formulaire est prêt',
      (tester) async {
    var submitted = false;

    await tester.pumpWidget(
      _buildForm(
        isReady: true,
        onSubmit: () => submitted = true,
      ),
    );

    final buttonFinder = find.byType(ElevatedButton);
    await tester.ensureVisible(buttonFinder);

    final button = tester.widget<ElevatedButton>(buttonFinder);
    expect(button.onPressed, isNotNull);

    await tester.tap(buttonFinder);
    await tester.pump();

    expect(submitted, isTrue);
  });

  testWidgets(
      'affiche le chargement et désactive le téléphone pendant '
      'la soumission', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _buildForm(
        controller: controller,
        isReady: true,
        isSubmitting: true,
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final button = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton),
    );
    expect(button.onPressed, isNull);

    final phoneField = tester.widget<TextField>(
      find.byType(TextField),
    );
    expect(phoneField.enabled, isFalse);
  });

  testWidgets('affiche le message en attente et désactive le bouton',
      (tester) async {
    await tester.pumpWidget(
      _buildForm(
        isReady: true,
        isPending: true,
      ),
    );

    expect(
      find.text('Demande envoyée — en attente'),
      findsOneWidget,
    );

    final button = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('affiche le composant de statut si une tentative existe',
      (tester) async {
    const attempt = PaymentAttemptEntity(
      status: PaymentAttemptStatus.pending,
      paymentMethod: 'orange_money',
      country: 'BF',
      reference: 'REF-TEST-001',
      message: 'Paiement en attente',
    );

    await tester.pumpWidget(
      _buildForm(paymentAttempt: attempt),
    );

    expect(find.byType(PaymentStatusView), findsOneWidget);
  });
}
