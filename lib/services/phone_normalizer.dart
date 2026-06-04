class PhoneNormalizer {
  /// Normalizes a phone number to E.164 format.
  /// Examples:
  /// - '0803 123 4567', '+234' -> '+2348031234567'
  /// - '+234 812 345 6789', '+234' -> '+2348123456789'
  /// - '8123456789', '+234' -> '+2348123456789'
  static String normalize(String raw, String defaultPrefix) {
    // 1. Remove all non-numeric characters (except leading +)
    var clean = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    
    if (clean.isEmpty) return '';

    // 2. Handle numbers starting with '0' (common in local formats like Nigeria 080...)
    if (clean.startsWith('0') && !clean.startsWith('00')) {
      clean = clean.substring(1);
      // Ensure the prefix is applied
      var prefix = defaultPrefix.replaceAll('+', '');
      return '+$prefix$clean';
    }

    // 3. Handle numbers already starting with + (International format)
    if (clean.startsWith('+')) {
      return clean;
    }

    // 4. Handle numbers without + or 0 (Just the local number)
    var prefix = defaultPrefix.startsWith('+') ? defaultPrefix : '+$defaultPrefix';
    
    // Check if the number already starts with the prefix (without the +)
    var prefixNoPlus = prefix.replaceAll('+', '');
    if (clean.startsWith(prefixNoPlus)) {
      return '+$clean';
    }

    return '$prefix$clean';
  }
}
