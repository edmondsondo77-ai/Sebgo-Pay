import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/widgets/country_picker.dart';

void main() {
  const countries = <String, Map<String, dynamic>>{
    'BF': {
      'name': 'Burkina Faso',
      'dial': '+226',
      'flag': '🇧🇫',
    },
    'CI': {
      'name': "Côte d'Ivoire",
      'dial': '+225',
      'flag': '🇨🇮',
    },
    'SN': {
      'name': 'Sénégal',
      'dial': '+221',
      'flag': '🇸🇳',
    },
  };

  Future<void> openPicker(
    WidgetTester tester, {
    required ValueChanged<String> onSelected,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CountryPicker.show(
                  context,
                  countries: countries,
                  onSelected: onSelected,
                );
              },
              child: const Text('Choisir un pays'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Choisir un pays'));
    await tester.pumpAndSettle();
  }

  group('CountryPicker', () {
    Finder findCountryName(String name) {
      return find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == name,
      );
    }

    testWidgets('affiche le titre et les pays disponibles', (tester) async {
      await openPicker(tester, onSelected: (_) {});

      expect(find.text('Sélectionnez votre pays'), findsOneWidget);
      expect(find.text('Burkina Faso'), findsOneWidget);
      expect(find.text("Côte d'Ivoire"), findsOneWidget);
      expect(find.text('Sénégal'), findsOneWidget);
    });

    testWidgets('recherche un pays par son nom', (tester) async {
      await openPicker(tester, onSelected: (_) {});

      await tester.enterText(find.byType(TextField), 'Sénégal');
      await tester.pumpAndSettle();

      expect(findCountryName('Sénégal'), findsOneWidget);
      expect(findCountryName('Burkina Faso'), findsNothing);
      expect(findCountryName("Côte d'Ivoire"), findsNothing);
    });
    testWidgets('recherche un pays par son indicatif', (tester) async {
      await openPicker(tester, onSelected: (_) {});

      await tester.enterText(find.byType(TextField), '+225');
      await tester.pumpAndSettle();

      expect(find.text("Côte d'Ivoire"), findsOneWidget);
      expect(find.text('Burkina Faso'), findsNothing);
      expect(find.text('Sénégal'), findsNothing);
    });

    testWidgets('affiche un message si aucun pays ne correspond',
        (tester) async {
      await openPicker(tester, onSelected: (_) {});

      await tester.enterText(find.byType(TextField), 'PaysInexistant');
      await tester.pumpAndSettle();

      expect(find.text('Aucun pays trouvé.'), findsOneWidget);
      expect(find.text('Burkina Faso'), findsNothing);
    });

    testWidgets('transmet le code du pays sélectionné et ferme la fenêtre',
        (tester) async {
      String? selectedCountry;

      await openPicker(
        tester,
        onSelected: (code) => selectedCountry = code,
      );

      await tester.tap(find.text('Sénégal'));
      await tester.pumpAndSettle();

      expect(selectedCountry, 'SN');
      expect(find.text('Sélectionnez votre pays'), findsNothing);
    });

    testWidgets(
      'recherche sans tenir compte de la casse ni des espaces',
      (tester) async {
        await openPicker(tester, onSelected: (_) {});

        await tester.enterText(
          find.byType(TextField),
          '  SÉNÉGAL  ',
        );
        await tester.pumpAndSettle();

        expect(findCountryName('Sénégal'), findsOneWidget);
        expect(findCountryName('Burkina Faso'), findsNothing);
        expect(findCountryName("Côte d'Ivoire"), findsNothing);
      },
    );

    testWidgets('gère une liste de pays vide', (tester) async {
      var selectionCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  CountryPicker.show(
                    context,
                    countries: const <String, Map<String, dynamic>>{},
                    onSelected: (_) => selectionCalls++,
                  );
                },
                child: const Text('Choisir un pays'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Choisir un pays'));
      await tester.pumpAndSettle();

      expect(find.text('Aucun pays trouvé.'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      expect(selectionCalls, 0);
    });

    testWidgets(
      'ferme la fenêtre sans sélectionner de pays',
      (tester) async {
        var selectionCalls = 0;

        await openPicker(
          tester,
          onSelected: (_) => selectionCalls++,
        );

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(find.text('Sélectionnez votre pays'), findsNothing);
        expect(selectionCalls, 0);
      },
    );
  });
}
