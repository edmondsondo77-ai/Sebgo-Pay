import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/presentation/screens/p2p_recipient_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/contact_selection_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';

class FakeContactPicker implements ContactPicker {
  final ContactSelectionResult result;
  final Object? error;

  const FakeContactPicker({
    this.result = const ContactSelectionResult.cancelled(),
    this.error,
  });

  @override
  Future<ContactSelectionResult> pickPhoneNumber() async {
    if (error != null) {
      throw error!;
    }
    return result;
  }
}

void main() {
  Future<void> pumpRecipientScreen(
    WidgetTester tester, {
    double amount = 1500,
    double width = 400,
    double height = 800,
    ContactPicker? contactPicker,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final PhoneRoutingResult? result =
                        await Navigator.of(context).push<PhoneRoutingResult>(
                      MaterialPageRoute(
                        builder: (_) => P2pRecipientScreen(
                          amount: amount,
                          contactPicker:
                              contactPicker ?? const FakeContactPicker(),
                          validateRecipientPhoneUseCase:
                              ValidateRecipientPhoneUseCase(
                            router: PhoneNumberRouterImpl(),
                          ),
                        ),
                      ),
                    );

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          result == null
                              ? 'Aucun bénéficiaire confirmé'
                              : 'Bénéficiaire confirmé : ${result.formattedPhone}',
                        ),
                      ),
                    );
                  },
                  child: const Text('Ouvrir P2P'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir P2P'));
    await tester.pumpAndSettle();
  }

  group('P2pRecipientScreen', () {
    group('Affichage initial', () {
      testWidgets(
        'affiche le montant et le champ du bénéficiaire',
        (tester) async {
          await pumpRecipientScreen(tester);

          expect(find.text('Montant à envoyer'), findsOneWidget);
          expect(find.text('1500 XOF'), findsOneWidget);
          expect(find.text('Numéro Mobile Money'), findsOneWidget);
          expect(find.byType(TextField), findsOneWidget);
          expect(find.text('Continuer'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'affiche correctement le formulaire sur un petit écran',
        (tester) async {
          await pumpRecipientScreen(
            tester,
            width: 320,
            height: 640,
          );

          expect(find.text('Montant à envoyer'), findsOneWidget);
          expect(find.byType(TextField), findsOneWidget);
          expect(find.text('Continuer'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    });

    group('Validation du numéro', () {
      testWidgets(
        'affiche une erreur si le numéro est vide',
        (tester) async {
          await pumpRecipientScreen(tester);

          await tester.tap(find.text('Continuer'));
          await tester.pump();

          expect(
            find.text('Veuillez entrer un numéro de téléphone valide.'),
            findsOneWidget,
          );

          expect(
            find.text('Confirmation du transfert'),
            findsNothing,
          );
        },
      );

      testWidgets(
        'rejette un numéro de téléphone trop court',
        (tester) async {
          await pumpRecipientScreen(tester);

          await tester.enterText(
            find.byType(TextField),
            '5',
          );

          await tester.tap(find.text('Continuer'));
          await tester.pump();

          expect(
            find.text('Le numéro de téléphone Burkina Faso est invalide.'),
            findsOneWidget,
          );

          expect(
            find.text('Confirmation du transfert'),
            findsNothing,
          );
        },
      );
    });

    group('Confirmation du transfert', () {
      testWidgets(
        'affiche le récapitulatif pour un numéro burkinabè valide',
        (tester) async {
          await pumpRecipientScreen(tester);

          await tester.enterText(
            find.byType(TextField),
            '70000000',
          );

          await tester.tap(find.text('Continuer'));
          await tester.pumpAndSettle();

          expect(
            find.text('Confirmation du transfert'),
            findsOneWidget,
          );

          expect(find.text('+22670000000'), findsOneWidget);
          expect(find.text('Montant'), findsOneWidget);

          // Le montant apparaît en haut, dans le récapitulatif
          // et dans le total à prélever.
          expect(find.text('1500 XOF'), findsNWidgets(3));

          expect(find.text('Frais de transfert'), findsOneWidget);
          expect(find.text('0 XOF'), findsOneWidget);
          expect(find.text('Total à prélever'), findsOneWidget);
          expect(find.text('Annuler'), findsOneWidget);
          expect(find.text('Confirmer'), findsOneWidget);
        },
      );

      testWidgets(
        'affiche le récapitulatif dans une fenêtre desktop',
        (tester) async {
          await pumpRecipientScreen(
            tester,
            width: 800,
            height: 900,
          );

          await tester.enterText(
            find.byType(TextField),
            '70000000',
          );

          await tester.tap(find.text('Continuer'));
          await tester.pumpAndSettle();

          expect(
            find.text('Confirmation du transfert'),
            findsOneWidget,
          );

          expect(find.byType(Dialog), findsOneWidget);
          expect(find.text('+22670000000'), findsOneWidget);
          expect(find.text('Confirmer'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'retourne le numéro normalisé après confirmation',
        (tester) async {
          await pumpRecipientScreen(tester);

          await tester.enterText(
            find.byType(TextField),
            '070 00 00 00',
          );

          await tester.tap(find.text('Continuer'));
          await tester.pumpAndSettle();

          expect(find.text('+22670000000'), findsOneWidget);

          await tester.tap(find.text('Confirmer'));
          await tester.pumpAndSettle();

          expect(
            find.text('Bénéficiaire confirmé : +22670000000'),
            findsOneWidget,
          );

          expect(
            find.text('Confirmation du transfert'),
            findsNothing,
          );
        },
      );

      testWidgets(
        'permet d’annuler le récapitulatif sans confirmer',
        (tester) async {
          await pumpRecipientScreen(tester);

          await tester.enterText(
            find.byType(TextField),
            '70000000',
          );

          await tester.tap(find.text('Continuer'));
          await tester.pumpAndSettle();

          expect(
            find.text('Confirmation du transfert'),
            findsOneWidget,
          );

          await tester.tap(find.text('Annuler'));
          await tester.pumpAndSettle();

          expect(
            find.text('Confirmation du transfert'),
            findsNothing,
          );

          expect(find.text('Numéro Mobile Money'), findsOneWidget);
          expect(find.text('Continuer'), findsOneWidget);
        },
      );
    });

    group('Sélection des contacts', () {
      testWidgets('remplit le numéro après sélection d un contact',
          (tester) async {
        await pumpRecipientScreen(
          tester,
          contactPicker: const FakeContactPicker(
            result: ContactSelectionResult.selected('+22670123456'),
          ),
        );

        await tester.tap(
          find.byTooltip('Sélectionner depuis les contacts'),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          '+22670123456',
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('conserve le numéro lorsque la sélection est annulée',
          (tester) async {
        await pumpRecipientScreen(
          tester,
          contactPicker: const FakeContactPicker(),
        );

        await tester.enterText(
          find.byType(TextField),
          '+22670000000',
        );

        await tester.tap(
          find.byTooltip('Sélectionner depuis les contacts'),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          '+22670000000',
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('affiche un message si le sélecteur de contacts échoue',
          (tester) async {
        await pumpRecipientScreen(
          tester,
          contactPicker: FakeContactPicker(
            error: StateError('Erreur simulée'),
          ),
        );

        await tester.tap(
          find.byTooltip('Sélectionner depuis les contacts'),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('contacts non disponible'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('soumet le numéro avec la touche Entrée', (tester) async {
      await pumpRecipientScreen(tester);

      await tester.enterText(
        find.byType(TextField),
        '+22670123456',
      );

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Confirmation du transfert'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
