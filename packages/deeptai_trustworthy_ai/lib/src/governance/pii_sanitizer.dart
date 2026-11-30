class SanitizationResult {
  final String sanitizedText;
  final List<String> redactedPiiTypes;
  final bool containsPii;

  SanitizationResult({
    required this.sanitizedText,
    required this.redactedPiiTypes,
    required this.containsPii,
  });
}

/// On-device PII redactor ensuring customer and vehicle identifiers are scrubbed before cloud transit.
class DeepTaiPiiSanitizer {
  static final RegExp _phoneRegex = RegExp(r'\b(?:\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b|\b[6-9]\d{9}\b');
  static final RegExp _vehiclePlateRegex = RegExp(r'\b[A-Z]{2}[-\s]?\d{1,2}[-\s]?[A-Z]{1,3}[-\s]?\d{4}\b', caseSensitive: false);
  static final RegExp _emailRegex = RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b');
  static final RegExp _cardRegex = RegExp(r'\b(?:\d{4}[-\s]?){3}\d{4}\b');

  static SanitizationResult sanitize(String input) {
    String text = input;
    final redacted = <String>[];

    if (_phoneRegex.hasMatch(text)) {
      text = text.replaceAll(_phoneRegex, '[REDACTED_PHONE]');
      redacted.add('PhoneNumber');
    }

    if (_vehiclePlateRegex.hasMatch(text)) {
      text = text.replaceAll(_vehiclePlateRegex, '[REDACTED_VEHICLE_NO]');
      redacted.add('VehiclePlate');
    }

    if (_emailRegex.hasMatch(text)) {
      text = text.replaceAll(_emailRegex, '[REDACTED_EMAIL]');
      redacted.add('Email');
    }

    if (_cardRegex.hasMatch(text)) {
      text = text.replaceAll(_cardRegex, '[REDACTED_CARD]');
      redacted.add('PaymentCard');
    }

    return SanitizationResult(
      sanitizedText: text,
      redactedPiiTypes: redacted,
      containsPii: redacted.isNotEmpty,
    );
  }
}
