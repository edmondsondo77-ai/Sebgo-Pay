enum InvoiceShareResult {
  shared,
  dismissed,
}

abstract interface class InvoiceSharer {
  Future<InvoiceShareResult> share({
    required String message,
    required String subject,
  });
}
