import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/escrow/presentation/widgets/payment_method_selector.dart';
import 'package:sebgo_pay/features/escrow/presentation/models/payment_method_option.dart';

const waveMethod = PaymentMethodOption(
  countryCode: 'SN',
  id: 'WAVE_SN',
  name: 'Wave Sénégal',
  subtitle: 'Paiement via la page sécurisée Wave',
  icon: Icons.waves_rounded,
  color: Color(0xFF1DC3F7),
);

void main() {
  testWidgets('affiche un message si aucun moyen de paiement est disponible',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentMethodSelector(
            methods: [],
            selectedMethodId: '',
            onChanged: _ignoreMethod,
          ),
        ),
      ),
    );

    expect(find.text('Moyen de paiement'), findsOneWidget);
    expect(
      find.textContaining('Aucun moyen de paiement'),
      findsOneWidget,
    );
  });

  testWidgets('affiche et sélectionne le moyen de paiement', (tester) async {
    String? selectedMethod;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodSelector(
            methods: const [waveMethod],
            selectedMethodId: '',
            onChanged: (method) => selectedMethod = method,
          ),
        ),
      ),
    );

    expect(find.text('Wave Sénégal'), findsOneWidget);

    await tester.tap(find.text('Wave Sénégal'));
    await tester.pumpAndSettle();

    expect(selectedMethod, 'WAVE_SN');
  });

  testWidgets('ne transmet pas de sélection si le widget est désactivé',
      (tester) async {
    var callbackCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodSelector(
            methods: const [waveMethod],
            selectedMethodId: '',
            enabled: false,
            onChanged: (_) => callbackCalled = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Wave Sénégal'));
    await tester.pumpAndSettle();

    expect(callbackCalled, isFalse);
  });

  testWidgets(
      'ignore une valeur null et transmet une valeur valide au RadioGroup',
      (tester) async {
    String? selectedMethod;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodSelector(
            methods: const [waveMethod],
            selectedMethodId: '',
            onChanged: (method) => selectedMethod = method,
          ),
        ),
      ),
    );

    final radioGroup = tester.widget<RadioGroup<String>>(
      find.byType(RadioGroup<String>),
    );

    radioGroup.onChanged.call(null);
    expect(selectedMethod, isNull);

    radioGroup.onChanged.call('WAVE_SN');
    expect(selectedMethod, 'WAVE_SN');
  });

  testWidgets('ignore le callback RadioGroup lorsque le widget est desactive',
      (tester) async {
    var callbackCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentMethodSelector(
            methods: const [waveMethod],
            selectedMethodId: '',
            enabled: false,
            onChanged: (_) => callbackCalled = true,
          ),
        ),
      ),
    );

    final radioGroup = tester.widget<RadioGroup<String>>(
      find.byType(RadioGroup<String>),
    );

    radioGroup.onChanged.call('WAVE_SN');

    expect(callbackCalled, isFalse);
  });

  testWidgets('verifie le style visuel du moyen de paiement selectionne',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PaymentMethodSelector(
            methods: [waveMethod],
            selectedMethodId: 'WAVE_SN',
            onChanged: _ignoreMethod,
          ),
        ),
      ),
    );

    final animatedContainer = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );

    final decoration = animatedContainer.decoration as BoxDecoration;
    final border = decoration.border as Border;

    expect(
      decoration.color,
      waveMethod.color.withValues(alpha: 0.05),
    );
    expect(border.top.color, waveMethod.color);
    expect(border.top.width, 2);
  });
}

void _ignoreMethod(String _) {}
