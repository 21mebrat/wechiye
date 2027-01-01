import '../../../core/money/money.dart';

enum TransactionType { income, expense }

/// Who paid for a transaction. Only matters in shared mode.
enum Payer { me, friend }

class MoneyTransaction {
  final int? id; // null until the database saves it
  final TransactionType type;

  /// Item name for an expense, description for income.
  final String description;

  /// Income: the amount entered. Expense: quantity x price of one (total).
  final int amountCents;

  /// Local date and time when the money moved.
  final DateTime occurredAt;

  final Payer paidBy;

  /// Expense only: quantity x 1000 (1.5 -> 1500). Null for income.
  final int? quantityMilli;

  /// Expense only: price of one in cents. Null for income.
  final int? unitPriceCents;

  const MoneyTransaction({
    this.id,
    required this.type,
    required this.description,
    required this.amountCents,
    required this.occurredAt,
    this.paidBy = Payer.me,
    this.quantityMilli,
    this.unitPriceCents,
  });

  /// Builds an expense and calculates its total automatically.
  factory MoneyTransaction.expense({
    int? id,
    required String itemName,
    required int quantityMilli,
    required int unitPriceCents,
    required DateTime occurredAt,
    Payer paidBy = Payer.me,
  }) {
    return MoneyTransaction(
      id: id,
      type: TransactionType.expense,
      description: itemName,
      amountCents: expenseTotalCents(quantityMilli, unitPriceCents),
      occurredAt: occurredAt,
      paidBy: paidBy,
      quantityMilli: quantityMilli,
      unitPriceCents: unitPriceCents,
    );
  }

  bool get isExpense => type == TransactionType.expense;
  bool get isIncome => type == TransactionType.income;

  /// True when quantity and unit price are known (not a legacy v1 expense).
  bool get hasItemDetails => quantityMilli != null && unitPriceCents != null;

  MoneyTransaction copyWith({
    int? id,
    TransactionType? type,
    String? description,
    int? amountCents,
    DateTime? occurredAt,
    Payer? paidBy,
    int? quantityMilli,
    int? unitPriceCents,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      description: description ?? this.description,
      amountCents: amountCents ?? this.amountCents,
      occurredAt: occurredAt ?? this.occurredAt,
      paidBy: paidBy ?? this.paidBy,
      quantityMilli: quantityMilli ?? this.quantityMilli,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
    );
  }

  // Dart object -> database row
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'type': type.name,
      'description': description,
      'amount_cents': amountCents,
      'date': occurredAt.toIso8601String(),
      'paid_by': paidBy.name,
      'quantity_milli': quantityMilli,
      'unit_price_cents': unitPriceCents,
    };
  }

  // database row -> Dart object
  factory MoneyTransaction.fromMap(Map<String, Object?> map) {
    final payerName = map['paid_by'] as String?;
    return MoneyTransaction(
      id: map['id'] as int?,
      type: TransactionType.values.byName(map['type'] as String),
      description: map['description'] as String,
      amountCents: map['amount_cents'] as int,
      occurredAt: DateTime.parse(map['date'] as String),
      paidBy: payerName == null ? Payer.me : Payer.values.byName(payerName),
      quantityMilli: map['quantity_milli'] as int?,
      unitPriceCents: map['unit_price_cents'] as int?,
    );
  }
}
