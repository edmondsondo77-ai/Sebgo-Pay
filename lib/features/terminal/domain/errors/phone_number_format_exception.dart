class PhoneNumberFormatException implements Exception {
  final String message;

  const PhoneNumberFormatException(this.message);

  @override
  String toString() => message;
}
