import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/escrow/presentation/widgets/country_selector.dart';

void main() {
  const countries = {
    'BF': 'Burkina Faso',
    'SN': 'Sénégal',
  };

  testWidgets('affiche le libellé et le pays sélectionné', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CountrySelector(
            selectedCountryCode: 'BF',
            countries: countries,
            onChanged: _onCountryChanged,
          ),
        ),
      ),
    );

    expect(find.text('Pays de règlement'), findsOneWidget);
    expect(find.text('Burkina Faso'), findsOneWidget);
  });

  testWidgets('affiche le texte indicatif si le pays est inconnu',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CountrySelector(
            selectedCountryCode: 'XX',
            countries: countries,
            onChanged: _onCountryChanged,
          ),
        ),
      ),
    );

    expect(find.text('Sélectionner un pays'), findsOneWidget);
  });

  testWidgets('transmet le nouveau pays sélectionné', (tester) async {
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CountrySelector(
            selectedCountryCode: 'BF',
            countries: countries,
            onChanged: (code) => selected = code,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sénégal').last);
    await tester.pumpAndSettle();

    expect(selected, 'SN');
  });

  testWidgets('ne transmet pas de changement lorsque le widget est désactivé',
      (tester) async {
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CountrySelector(
            selectedCountryCode: 'BF',
            countries: countries,
            enabled: false,
            onChanged: (code) => selected = code,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sénégal').last);
    await tester.pumpAndSettle();

    expect(selected, isNull);
  });
}

void _onCountryChanged(String code) {}
