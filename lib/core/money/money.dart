/// Money helpers for Wechiye.
///
/// All amounts in the app are stored as integer cents (1 birr = 100 cents)
/// so calculations never suffer from floating point rounding errors.
library;

final _birrPattern = RegExp(r'^\d+(\.\d{1,2})?$');

// Guards against absurd values and integer overflow when multiplying by 100.
const _maxWholeBirr = 999999999999;

/// Formats integer cents as birr with thousands separators.
///
/// Example: 150050 -> "1,500.50 birr", -5 -> "-0.05 birr".
String formatCents(int cents, {String symbol = 'birr'}) {
  final negative = cents < 0;
  final absolute = cents.abs();
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final body = '${_groupThousands(whole.toString())}.$fraction';
  final text = symbol.isEmpty ? body : '$body $symbol';
  return negative ? '-$text' : text;
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Parses user input in birr into integer cents.
///
/// Accepts "1500", "1500.5", "1500.50" and comma separators like "1,500.50".
/// Returns null when the input is not a valid positive amount with at most
/// two decimal places.
int? parseBirrToCents(String input) {
  final cleaned = input.trim().replaceAll(',', '').replaceAll(' ', '');
  if (!_birrPattern.hasMatch(cleaned)) return null;

  final parts = cleaned.split('.');
  final whole = int.tryParse(parts[0]);
  if (whole == null || whole > _maxWholeBirr) return null;

  final fraction = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  return whole * 100 + fraction;
}

/// Formats integer cents as plain editable text without separators.
///
/// Example: 150050 -> "1500.50". Used to pre-fill the edit form.
String centsToInput(int cents) {
  final absolute = cents.abs();
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final text = '$whole.$fraction';
  return cents < 0 ? '-$text' : text;
}
