enum TransactionType { income, expense }

/// Who paid for a transaction. Only matters in shared mode.
enum Payer { me, friend }

class MoneyTransaction {
  final int? id; // null until the database saves it
  final TransactionType type;
  final String description;
  final int amountCents; // 150.50 birr = 15050
  final DateTime date;
  final Payer paidBy;

  const MoneyTransaction({
    this.id,
    required this.type,
    required this.description,
    required this.amountCents,
    required this.date,
    this.paidBy = Payer.me,
  });

  MoneyTransaction copyWith({
    int? id,
    TransactionType? type,
    String? description,
    int? amountCents,
    DateTime? date,
    Payer? paidBy,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      description: description ?? this.description,
      amountCents: amountCents ?? this.amountCents,
      date: date ?? this.date,
      paidBy: paidBy ?? this.paidBy,
    );
  }

  // Dart object -> database row
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'type': type.name,
      'description': description,
      'amount_cents': amountCents,
      'date': date.toIso8601String(),
      'paid_by': paidBy.name,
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
      date: DateTime.parse(map['date'] as String),
      paidBy: payerName == null ? Payer.me : Payer.values.byName(payerName),
    );
  }
}
