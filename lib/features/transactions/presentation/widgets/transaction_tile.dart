import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../data/money_transaction.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
    this.showPayer = false,
  });

  final MoneyTransaction transaction;
  final VoidCallback onTap;
  final bool showPayer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isIncome = transaction.type == TransactionType.income;
    final color = isIncome
        ? (theme.brightness == Brightness.dark
              ? Colors.green.shade300
              : Colors.green.shade700)
        : colors.error;

    final time = TimeOfDay.fromDateTime(transaction.occurredAt).format(context);
    final details = <String>[time];
    if (transaction.isExpense && transaction.hasItemDetails) {
      details.add(
        '${formatQuantityMilli(transaction.quantityMilli!)} × '
        '${formatCents(transaction.unitPriceCents!)}',
      );
    }
    if (showPayer) {
      details.add(
        transaction.paidBy == Payer.me ? 'Paid by you' : 'Paid by friend',
      );
    }

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        child: Icon(isIncome ? Icons.south_west : Icons.north_east, size: 20),
      ),
      title: Text(
        transaction.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(details.join(' · '), maxLines: 2),
      trailing: Text(
        '${isIncome ? '+' : '-'}${formatCents(transaction.amountCents)}',
        style: theme.textTheme.titleSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
