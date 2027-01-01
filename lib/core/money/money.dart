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

// ---- Expense items: quantity x price of one -------------------------------

/// Quantities are stored in thousandths (1.5 -> 1500, 0.25 -> 250) so decimal
/// quantities stay exact without floating point.
const int maxQuantityMilli = 999999999; // 999,999.999

/// Upper limit for the price of one: 9,999,999.99 birr.
const int maxUnitPriceCents = 999999999;

final _quantityPattern = RegExp(r'^\d+(\.\d{1,3})?$');

/// Parses a quantity like "1", "1.5" or "0.25" into thousandths.
/// Returns null for invalid input, negatives, or too large values.
int? parseQuantityToMilli(String input) {
  final cleaned = input.trim().replaceAll(' ', '');
  if (!_quantityPattern.hasMatch(cleaned)) return null;
  final parts = cleaned.split('.');
  final whole = int.tryParse(parts[0]);
  if (whole == null) return null;
  final fraction = parts.length == 1 ? 0 : int.parse(parts[1].padRight(3, '0'));
  final milli = whole * 1000 + fraction;
  return milli > maxQuantityMilli ? null : milli;
}

/// Formats thousandths back to a short decimal string.
/// Example: 1500 -> "1.5", 250 -> "0.25", 1000 -> "1".
String formatQuantityMilli(int milli) {
  final negative = milli < 0;
  final absolute = milli.abs();
  final whole = absolute ~/ 1000;
  var fraction = (absolute % 1000).toString().padLeft(3, '0');
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  final body = fraction.isEmpty ? '$whole' : '$whole.$fraction';
  return negative ? '-$body' : body;
}

/// Parses the price of one item in birr, with a safe upper limit.
int? parseUnitPriceToCents(String input) {
  final cents = parseBirrToCents(input);
  if (cents == null || cents > maxUnitPriceCents) return null;
  return cents;
}

/// Total expense in cents = quantity x price of one, rounded half-up to the
/// nearest cent. Example: 1.5 kg x 200.00 birr = 30000 cents.
int expenseTotalCents(int quantityMilli, int unitPriceCents) {
  if (quantityMilli <= 0 || unitPriceCents <= 0) return 0;
  return (quantityMilli * unitPriceCents + 500) ~/ 1000;
}
