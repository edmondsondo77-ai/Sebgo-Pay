import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// Informations retournées après normalisation du numéro.
class PhoneRoutingResult {
  final String formattedPhone;
  final String countryName;
  final String countryCode;
  final String flagEmoji;

  const PhoneRoutingResult({
    required this.formattedPhone,
    required this.countryName,
    required this.countryCode,
    required this.flagEmoji,
  });
}

/// Erreur de validation d'un numéro de téléphone.
class PhoneNumberFormatException implements Exception {
  final String message;

  const PhoneNumberFormatException(this.message);

  @override
  String toString() => message;
}

class _CountryPhoneInfo {
  final String name;
  final String flag;
  final IsoCode isoCode;
  final String dialCode;

  const _CountryPhoneInfo({
    required this.name,
    required this.flag,
    required this.isoCode,
    required this.dialCode,
  });
}

/// Pays autorisés dans SebGo Pay.
const Map<String, _CountryPhoneInfo> _countries = {
  '226': _CountryPhoneInfo(
    name: 'Burkina Faso',
    flag: '🇧🇫',
    isoCode: IsoCode.BF,
    dialCode: '226',
  ),
  '225': _CountryPhoneInfo(
    name: "Côte d'Ivoire",
    flag: '🇨🇮',
    isoCode: IsoCode.CI,
    dialCode: '225',
  ),
  '223': _CountryPhoneInfo(
    name: 'Mali',
    flag: '🇲🇱',
    isoCode: IsoCode.ML,
    dialCode: '223',
  ),
  '221': _CountryPhoneInfo(
    name: 'Sénégal',
    flag: '🇸🇳',
    isoCode: IsoCode.SN,
    dialCode: '221',
  ),
  '228': _CountryPhoneInfo(
    name: 'Togo',
    flag: '🇹🇬',
    isoCode: IsoCode.TG,
    dialCode: '228',
  ),
  '229': _CountryPhoneInfo(
    name: 'Bénin',
    flag: '🇧🇯',
    isoCode: IsoCode.BJ,
    dialCode: '229',
  ),
  '227': _CountryPhoneInfo(
    name: 'Niger',
    flag: '🇳🇪',
    isoCode: IsoCode.NE,
    dialCode: '227',
  ),
  '233': _CountryPhoneInfo(
    name: 'Ghana',
    flag: '🇬🇭',
    isoCode: IsoCode.GH,
    dialCode: '233',
  ),
  '234': _CountryPhoneInfo(
    name: 'Nigeria',
    flag: '🇳🇬',
    isoCode: IsoCode.NG,
    dialCode: '234',
  ),
  '224': _CountryPhoneInfo(
    name: 'Guinée',
    flag: '🇬🇳',
    isoCode: IsoCode.GN,
    dialCode: '224',
  ),
  '232': _CountryPhoneInfo(
    name: 'Sierra Leone',
    flag: '🇸🇱',
    isoCode: IsoCode.SL,
    dialCode: '232',
  ),
  '231': _CountryPhoneInfo(
    name: 'Libéria',
    flag: '🇱🇷',
    isoCode: IsoCode.LR,
    dialCode: '231',
  ),
  '220': _CountryPhoneInfo(
    name: 'Gambie',
    flag: '🇬🇲',
    isoCode: IsoCode.GM,
    dialCode: '220',
  ),
  '245': _CountryPhoneInfo(
    name: 'Guinée-Bissau',
    flag: '🇬🇼',
    isoCode: IsoCode.GW,
    dialCode: '245',
  ),
  '238': _CountryPhoneInfo(
    name: 'Cap-Vert',
    flag: '🇨🇻',
    isoCode: IsoCode.CV,
    dialCode: '238',
  ),
  '222': _CountryPhoneInfo(
    name: 'Mauritanie',
    flag: '🇲🇷',
    isoCode: IsoCode.MR,
    dialCode: '222',
  ),
};

/// Normalise et identifie un numéro de téléphone.
///
/// Formats acceptés :
/// - Numéro local : 70000000
/// - Numéro local BF avec zéro initial : 070000000
/// - Numéro international : +22670000000
/// - Numéro international avec préfixe 00 : 0022670000000
/// - Numéro international sans + : 22670000000
///
/// Le résultat est normalisé au format E.164.
///
/// Cette fonction valide le format et le type mobile.
/// Elle ne vérifie pas l'attribution réelle du numéro ni
/// sa capacité à recevoir un SMS.
PhoneRoutingResult normalizeAndRoutePhoneNumber(
  String input, {
  String defaultCountryCode = '+226',
}) {
  final rawInput = input.trim();

  if (rawInput.isEmpty) {
    throw const PhoneNumberFormatException(
      'Veuillez saisir un numéro de téléphone.',
    );
  }

  if (!RegExp(r'^\+?[0-9\s().-]+$').hasMatch(rawInput)) {
    throw const PhoneNumberFormatException(
      'Le numéro contient des caractères non autorisés.',
    );
  }

  final defaultCode = defaultCountryCode.replaceAll('+', '');
  final defaultCountry = _countries[defaultCode];

  if (defaultCountry == null) {
    throw const PhoneNumberFormatException(
      'Le pays par défaut n’est pas pris en charge.',
    );
  }

  var cleaned = rawInput.replaceAll(RegExp(r'[\s().-]'), '');

  // Le préfixe 00 indique un numéro international.
  if (cleaned.startsWith('00')) {
    cleaned = '+${cleaned.substring(2)}';
  }

  try {
    late PhoneNumber phone;

    if (cleaned.startsWith('+')) {
      // Numéro explicitement international.
      phone = PhoneNumber.parse(cleaned);
    } else {
      // Vérifier si le numéro commence par un indicatif autorisé.
      final internationalCountry = _findCountryByDialCode(cleaned);

      if (internationalCountry != null) {
        final nationalPart = cleaned.substring(
          internationalCountry.dialCode.length,
        );

        if (nationalPart.isEmpty) {
          throw const PhoneNumberFormatException(
            'Le numéro national est manquant.',
          );
        }

        phone = PhoneNumber.parse('+$cleaned');
      } else {
        // Numéro local : utilisation du pays par défaut.
        var localNumber = cleaned;

        // Compatibilité avec les anciennes saisies burkinabè :
        // 070000000 devient 70000000.
        // Cette règle concerne uniquement le format local BF.
        if (defaultCountry.isoCode == IsoCode.BF &&
            localNumber.length == 9 &&
            localNumber.startsWith('0')) {
          localNumber = localNumber.substring(1);
        }

        phone = PhoneNumber.parse(
          localNumber,
          callerCountry: defaultCountry.isoCode,
        );
      }
    }

    // Refuser les pays hors de la couverture SebGo Pay.
    final country = _countries[phone.countryCode];

    if (country == null) {
      throw const PhoneNumberFormatException(
        'Ce pays n’est pas encore pris en charge par SebGo Pay.',
      );
    }

    // Vérifier la validité du numéro mobile.
    if (!phone.isValid(type: PhoneNumberType.mobile)) {
      throw PhoneNumberFormatException(
        'Le numéro de téléphone ${country.name} est invalide.',
      );
    }

    // Construire le numéro au format E.164.
    final formattedPhone = '+${phone.countryCode}${phone.nsn}';

    // E.164 autorise au maximum 15 chiffres, hors signe +.
    if (formattedPhone.length > 16) {
      throw const PhoneNumberFormatException(
        'Le numéro dépasse la longueur internationale autorisée.',
      );
    }

    return PhoneRoutingResult(
      formattedPhone: formattedPhone,
      countryName: country.name,
      countryCode: '+${country.dialCode}',
      flagEmoji: country.flag,
    );
  } on PhoneNumberFormatException {
    rethrow;
  } catch (_) {
    throw const PhoneNumberFormatException(
      'Le numéro de téléphone est invalide ou son format n’est pas reconnu.',
    );
  }
}

/// Recherche un pays à partir de son indicatif téléphonique.
///
/// Les indicatifs sont comparés du plus long au plus court
/// pour éviter toute ambiguïté.
_CountryPhoneInfo? _findCountryByDialCode(String digits) {
  final matchingCountries = _countries.values
      .where((country) => digits.startsWith(country.dialCode))
      .toList()
    ..sort(
      (a, b) => b.dialCode.length.compareTo(a.dialCode.length),
    );

  return matchingCountries.isEmpty ? null : matchingCountries.first;
}
