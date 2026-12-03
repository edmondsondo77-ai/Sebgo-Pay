import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/phone_number_router.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_attempt.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_entity.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_result.dart';
import 'package:sebgo_pay/features/terminal/domain/repositories/terminal_attempt_repository.dart';
import 'package:sebgo_pay/features/terminal/domain/repositories/terminal_repository.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/merchant_terminal_controller.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/flutter_terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/contact_selection_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';

/// Faux repository : aucune communication rÃƒÆ’Ã‚Â©elle avec Supabase.
class FakeTerminalRepository implements TerminalRepository {
  final List<TerminalTransactionEntity> transactions = [];

  bool shouldThrow = false;
  String? sharePaymentToken = 'test-payment-token';

  @override
  Future<TerminalTransactionResult> executeTerminalAction(
    TerminalTransactionEntity transaction,
  ) async {
    if (shouldThrow) {
      throw const ServerException(
        'Erreur de test.',
        code: 'TEST_SERVER_ERROR',
      );
    }

    transactions.add(transaction);

    return TerminalTransactionResult(
      transactionId: transaction.id,
      status: 'PENDING',
      paymentToken:
          transaction.actionType == TerminalTransactionEntity.actionShare
              ? sharePaymentToken
              : null,
      alreadyExists: false,
    );
  }
}

/// SÃƒÆ’Ã‚Â©lectionne exclusivement le montant affichÃƒÆ’Ã‚Â©.

class FakeTerminalAttemptRepository implements TerminalAttemptRepository {
  TerminalTransactionAttempt? attempt;
  bool shouldThrowOnClear = false;

  @override
  Future<TerminalTransactionAttempt?> getAttempt(String merchantId) async {
    if (attempt != null && attempt!.merchantId != merchantId) {
      return null;
    }
    return attempt;
  }

  @override
  Future<void> saveAttempt(TerminalTransactionAttempt value) async {
    attempt = value;
  }

  @override
  Future<void> clearAttempt(String merchantId) async {
    if (shouldThrowOnClear) {
      throw const StorageException('Echec de finalisation locale.');
    }
    attempt = null;
  }
}

class FakeContactPicker implements ContactPicker {
  @override
  Future<ContactSelectionResult> pickPhoneNumber() async {
    return const ContactSelectionResult.cancelled();
  }
}

class FakeTerminalNavigator implements TerminalNavigator {
  String? scanResult;
  int scanCalls = 0;

  @override
  Future<String?> scanQr(BuildContext context) async {
    scanCalls++;
    return scanResult;
  }

  @override
  Future<PhoneRoutingResult?> openP2pRecipient(
    BuildContext context, {
    required double amount,
    required ContactPicker contactPicker,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
  }) {
    return const FlutterTerminalNavigator().openP2pRecipient(
      context,
      amount: amount,
      contactPicker: contactPicker,
      validateRecipientPhoneUseCase: validateRecipientPhoneUseCase,
    );
  }
}

class FakeInvoiceSharer implements InvoiceSharer {
  String? sharedText;
  String? sharedSubject;

  InvoiceShareResult result = InvoiceShareResult.shared;

  @override
  Future<InvoiceShareResult> share({
    required String message,
    required String subject,
  }) async {
    sharedText = message;
    sharedSubject = subject;
    return result;
  }
}

class FakePhoneNumberRouter implements PhoneNumberRouter {
  @override
  PhoneRoutingResult route(
    String input, {
    String defaultCountryCode = '+226',
  }) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    final countryDigits = defaultCountryCode.replaceAll('+', '');

    if (digits.startsWith(countryDigits)) {
      digits = digits.substring(countryDigits.length);
    }

    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }

    return PhoneRoutingResult(
      formattedPhone: "$defaultCountryCode$digits",
      countryName: 'Burkina Faso',
      countryCode: defaultCountryCode,
      flagEmoji: '🇧🇫',
    );
  }
}

Finder findDisplayedAmount(String amount) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Text && widget.data == amount && widget.style?.fontSize == 34,
    description: 'Montant affichÃƒÆ’Ã‚Â© : $amount',
  );
}

void main() {
  late FakeTerminalRepository repository;
  late FakeTerminalAttemptRepository attemptRepository;
  late ProcessTerminalActionUsecase usecase;
  late FakeInvoiceSharer invoiceSharer;

  setUp(() {
    invoiceSharer = FakeInvoiceSharer();
    repository = FakeTerminalRepository();
    attemptRepository = FakeTerminalAttemptRepository();

    usecase = ProcessTerminalActionUsecase(
      repository: repository,
      attemptRepository: attemptRepository,
    );
  });

  Future<void> pumpController(
    WidgetTester tester, {
    String merchantId = 'merchant-test-123',
    ThemeMode mode = ThemeMode.light,
    ValueChanged<ThemeMode>? onThemeChanged,
    TerminalNavigator? terminalNavigator,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MerchantTerminalController(
          merchantId: merchantId,
          currentMode: mode,
          processActionUsecase: usecase,
          contactPicker: FakeContactPicker(),
          invoiceSharer: invoiceSharer,
          terminalNavigator:
              terminalNavigator ?? const FlutterTerminalNavigator(),
          validateRecipientPhoneUseCase: ValidateRecipientPhoneUseCase(
            router: FakePhoneNumberRouter(),
          ),
          onThemeChanged: onThemeChanged ?? (_) {},
        ),
      ),
    );
  }

  Future<void> enterAmount(
    WidgetTester tester,
    String amount,
  ) async {
    for (final digit in amount.split('')) {
      final digitFinder = find.text(digit);
      expect(digitFinder, findsWidgets,
          reason:
              'La touche numÃƒÆ’Ã‚Â©rique $digit doit ÃƒÆ’Ã‚Âªtre affichÃƒÆ’Ã‚Â©e.');
      await tester.tap(digitFinder.last);
      await tester.pump();
    }
  }

  /// Ouvre le parcours P2P et confirme le rÃƒÆ’Ã‚Â©capitulatif.
  Future<void> openAndConfirmP2p(
    WidgetTester tester, {
    String phone = '70000000',
  }) async {
    await tester.tap(find.text("Envoi d'argent"));
    await tester.pumpAndSettle();

    expect(find.textContaining('Mobile Money'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      phone,
    );

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    // VÃƒÆ’Ã‚Â©rifie que le rÃƒÆ’Ã‚Â©capitulatif est effectivement ouvert.
    expect(
      find.text('Confirmation du transfert'),
      findsOneWidget,
    );

    expect(find.text('Confirmer'), findsOneWidget);

    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
  }

  group('MerchantTerminalController', () {
    group('Affichage initial', () {
      testWidgets(
        'affiche le montant initial et la devise XOF',
        (tester) async {
          await pumpController(tester);

          expect(findDisplayedAmount('0'), findsOneWidget);
          expect(find.text('XOF'), findsOneWidget);
          expect(
            find.text('MONTANT DE LA TRANSACTION'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'ne crÃƒÆ’Ã‚Â©e aucune transaction au dÃƒÆ’Ã‚Â©marrage',
        (tester) async {
          await pumpController(tester);

          expect(repository.transactions, isEmpty);
        },
      );
    });

    group('Saisie du montant', () {
      testWidgets(
        'met ÃƒÆ’Ã‚Â  jour le montant aprÃƒÆ’Ã‚Â¨s une saisie numÃƒÆ’Ã‚Â©rique',
        (tester) async {
          await pumpController(tester);

          await tester.tap(find.text('1').last);
          await tester.pump();

          expect(findDisplayedAmount('1'), findsOneWidget);

          await tester.tap(find.text('5').last);
          await tester.pump();

          expect(findDisplayedAmount('15'), findsOneWidget);
        },
      );

      testWidgets(
        'remplace le zÃƒÆ’Ã‚Â©ro initial lors de la premiÃƒÆ’Ã‚Â¨re saisie',
        (tester) async {
          await pumpController(tester);

          await tester.tap(find.text('7').last);
          await tester.pump();

          expect(findDisplayedAmount('7'), findsOneWidget);
          expect(findDisplayedAmount('07'), findsNothing);
        },
      );

      testWidgets(
        'efface le montant avec la touche C',
        (tester) async {
          await pumpController(tester);

          await enterAmount(tester, '12');

          expect(findDisplayedAmount('12'), findsOneWidget);

          await tester.tap(find.text('C'));
          await tester.pump();

          expect(findDisplayedAmount('0'), findsOneWidget);
        },
      );

      testWidgets(
        'supprime le dernier chiffre avec la touche retour',
        (tester) async {
          await pumpController(tester);

          await enterAmount(tester, '12');

          expect(findDisplayedAmount('12'), findsOneWidget);

          await tester.tap(
            find.byIcon(Icons.backspace_outlined),
          );
          await tester.pump();

          expect(findDisplayedAmount('1'), findsOneWidget);
        },
      );

      testWidgets(
        'revient ÃƒÆ’Ã‚Â  zÃƒÆ’Ã‚Â©ro aprÃƒÆ’Ã‚Â¨s suppression du dernier chiffre',
        (tester) async {
          await pumpController(tester);

          await enterAmount(tester, '5');

          expect(findDisplayedAmount('5'), findsOneWidget);

          await tester.tap(
            find.byIcon(Icons.backspace_outlined),
          );
          await tester.pump();

          expect(findDisplayedAmount('0'), findsOneWidget);
        },
      );

      testWidgets(
        'limite la saisie ÃƒÆ’Ã‚Â  neuf chiffres',
        (tester) async {
          await pumpController(tester);

          for (var i = 0; i < 10; i++) {
            await tester.tap(find.text('1').last);
            await tester.pump();
          }

          expect(
            findDisplayedAmount('111 111 111'),
            findsOneWidget,
          );

          expect(
            findDisplayedAmount('1 111 111 111'),
            findsNothing,
          );
        },
      );
    });

    group('Gestion du thÃƒÆ’Ã‚Â¨me', () {
      testWidgets(
        'demande le changement vers le thÃƒÆ’Ã‚Â¨me sombre',
        (tester) async {
          ThemeMode? requestedMode;

          await pumpController(
            tester,
            onThemeChanged: (mode) => requestedMode = mode,
          );

          await tester.tap(find.byIcon(Icons.dark_mode));
          await tester.pump();

          expect(requestedMode, ThemeMode.dark);
        },
      );

      testWidgets(
        'demande le changement vers le thÃƒÆ’Ã‚Â¨me clair',
        (tester) async {
          ThemeMode? requestedMode;

          await pumpController(
            tester,
            mode: ThemeMode.dark,
            onThemeChanged: (mode) => requestedMode = mode,
          );

          await tester.tap(find.byIcon(Icons.light_mode));
          await tester.pump();

          expect(requestedMode, ThemeMode.light);
        },
      );
    });

    group('Scanner QR', () {
      testWidgets(
        'déclenche le scanner et affiche un message lorsqu’un QR est détecté',
        (tester) async {
          final navigator = FakeTerminalNavigator()
            ..scanResult = 'sebgo://merchant?merchant_id=test-123';

          await pumpController(
            tester,
            terminalNavigator: navigator,
          );

          await tester.tap(find.text('Scanner'));
          await tester.pumpAndSettle();

          expect(navigator.scanCalls, 1);
          expect(
            find.textContaining('QR code détecté'),
            findsOneWidget,
          );
          expect(repository.transactions, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'ne signale aucun QR lorsque le scanner est annulé',
        (tester) async {
          final navigator = FakeTerminalNavigator();

          await pumpController(
            tester,
            terminalNavigator: navigator,
          );

          await tester.tap(find.text('Scanner'));
          await tester.pumpAndSettle();

          expect(navigator.scanCalls, 1);
          expect(find.byType(SnackBar), findsNothing);
          expect(repository.transactions, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    });
    group('QR marchand', () {
      testWidgets(
        'affiche le QR marchand sans montant',
        (tester) async {
          await pumpController(tester);

          await tester.tap(find.byIcon(Icons.qr_code));

          // L'interface QR peut conserver une animation active.
          // On avance le temps nÃƒÆ’Ã‚Â©cessaire ÃƒÆ’Ã‚Â  l'ouverture du dialogue
          // sans attendre l'arrÃƒÆ’Ã‚Âªt de toutes les animations.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.text('Mon QR marchand'), findsOneWidget);

          expect(
            find.textContaining('QR code'),
            findsOneWidget,
          );

          expect(repository.transactions, isEmpty);

          await tester.tap(find.text('Fermer'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.text('Mon QR marchand'), findsNothing);
        },
      );

      testWidgets(
        'affiche une erreur si lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢identifiant marchand est vide',
        (tester) async {
          await pumpController(tester, merchantId: '');

          await tester.tap(find.byIcon(Icons.qr_code));
          await tester.pumpAndSettle();

          expect(
            find.textContaining('erreur inattendue'),
            findsOneWidget,
          );

          expect(repository.transactions, isEmpty);
        },
      );
    });

    group('Validation des actions', () {
      testWidgets(
        'ne permet pas de partager une facture avec un montant nul',
        (tester) async {
          await pumpController(tester);

          final shareButton = tester.widget<OutlinedButton>(
            find.ancestor(
              of: find.text('Partager'),
              matching: find.byType(OutlinedButton),
            ),
          );

          expect(shareButton.onPressed, isNull);
          expect(repository.transactions, isEmpty);
        },
      );

      testWidgets(
        'ne permet pas le transfert P2P avec un montant nul',
        (tester) async {
          await pumpController(tester);

          final p2pButton = tester.widget<OutlinedButton>(
            find.ancestor(
              of: find.text("Envoi d'argent"),
              matching: find.byType(OutlinedButton),
            ),
          );

          expect(p2pButton.onPressed, isNull);
          expect(repository.transactions, isEmpty);
        },
      );
    });

    group('Partage de facture', () {
      testWidgets(
        'finalise la tentative apres un partage reussi',
        (tester) async {
          await pumpController(tester);
          await enterAmount(tester, '2500');

          await tester.tap(find.text('Partager'));
          await tester.pumpAndSettle();

          expect(repository.transactions, hasLength(1));
          expect(
            repository.transactions.single.actionType,
            TerminalTransactionEntity.actionShare,
          );
          expect(repository.transactions.single.amount, 2500);

          expect(invoiceSharer.sharedText, isNotNull);
          expect(
            invoiceSharer.sharedText,
            contains('test-payment-token'),
          );
          expect(invoiceSharer.sharedSubject, isNotNull);

          expect(attemptRepository.attempt, isNull);
          expect(findDisplayedAmount('0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'conserve la tentative lorsque le partage est annule',
        (tester) async {
          invoiceSharer.result = InvoiceShareResult.dismissed;

          await pumpController(tester);
          await enterAmount(tester, '2500');

          await tester.tap(find.text('Partager'));
          await tester.pumpAndSettle();

          expect(repository.transactions, hasLength(1));
          expect(attemptRepository.attempt, isNotNull);
          expect(findDisplayedAmount('0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'signale un jeton absent sans lancer le partage',
        (tester) async {
          repository.sharePaymentToken = null;

          await pumpController(tester);
          await enterAmount(tester, '2500');

          await tester.tap(find.text('Partager'));
          await tester.pumpAndSettle();

          expect(repository.transactions, hasLength(1));
          expect(invoiceSharer.sharedText, isNull);
          expect(find.byType(SnackBar), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'signale un jeton vide sans lancer le partage',
        (tester) async {
          repository.sharePaymentToken = '';

          await pumpController(tester);
          await enterAmount(tester, '2500');

          await tester.tap(find.text('Partager'));
          await tester.pumpAndSettle();

          expect(repository.transactions, hasLength(1));
          expect(invoiceSharer.sharedText, isNull);
          expect(find.byType(SnackBar), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'signale un echec de finalisation locale apres le partage',
        (tester) async {
          attemptRepository.shouldThrowOnClear = true;

          await pumpController(tester);
          await enterAmount(tester, '2500');

          await tester.tap(find.text('Partager'));
          await tester.pumpAndSettle();

          expect(invoiceSharer.sharedText, isNotNull);
          expect(attemptRepository.attempt, isNotNull);
          expect(find.byType(SnackBar), findsOneWidget);
          expect(findDisplayedAmount('0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    });

    group('Transfert P2P', () {
      testWidgets(
        'enregistre le transfert avec le montant et le numÃƒÆ’Ã‚Â©ro normalisÃƒÆ’Ã‚Â©',
        (tester) async {
          await pumpController(tester);
          await enterAmount(tester, '5000');

          await openAndConfirmP2p(
            tester,
            phone: '070 00 00 00',
          );

          expect(repository.transactions, hasLength(1));

          final transaction = repository.transactions.single;

          expect(transaction.amount, 5000);
          expect(transaction.currency, 'XOF');

          expect(
            transaction.actionType,
            TerminalTransactionEntity.actionP2pTransfer,
          );

          expect(
            transaction.recipientPhone,
            '+22670000000',
          );

          expect(
            find.textContaining(
              'Demande de transfert de 5000.0 XOF',
            ),
            findsOneWidget,
          );

          expect(findDisplayedAmount('0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'ne crÃƒÆ’Ã‚Â©e aucune transaction lorsque le transfert est annulÃƒÆ’Ã‚Â©',
        (tester) async {
          await pumpController(tester);
          await enterAmount(tester, '5000');

          await tester.tap(find.text("Envoi d'argent"));
          await tester.pumpAndSettle();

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

          // Annuler ferme le rÃƒÆ’Ã‚Â©capitulatif,
          // mais laisse l'ÃƒÆ’Ã‚Â©cran de saisie P2P ouvert.
          await tester.tap(find.text('Annuler'));
          await tester.pumpAndSettle();

          expect(
            find.textContaining('Mobile Money'),
            findsOneWidget,
          );

          expect(repository.transactions, isEmpty);

          // Retour ÃƒÆ’Ã‚Â  l'ÃƒÆ’Ã‚Â©cran terminal.
          await tester.pageBack();
          await tester.pumpAndSettle();

          expect(
            find.textContaining('Mobile Money'),
            findsNothing,
          );

          expect(
            findDisplayedAmount('5 000'),
            findsOneWidget,
          );

          expect(repository.transactions, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'affiche une erreur serveur sans rÃƒÆ’Ã‚Â©initialiser le montant',
        (tester) async {
          await pumpController(tester);
          await enterAmount(tester, '5000');

          repository.shouldThrow = true;

          await openAndConfirmP2p(tester);

          expect(repository.transactions, isEmpty);

          expect(
            find.textContaining('Le service est'),
            findsOneWidget,
          );

          expect(
            findDisplayedAmount('5 000'),
            findsOneWidget,
          );

          expect(tester.takeException(), isNull);
        },
      );
    });
  });
}
