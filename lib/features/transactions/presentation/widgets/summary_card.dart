import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../logic/summary.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.summary,
    required this.dayExpenseCents,
    required this.weekExpenseCents,
    required this.monthExpenseCents,
  });

  final MoneySummary summary;
  final int dayExpenseCents;
  final int weekExpenseCents;
  final int monthExpenseCents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final incomeColor = theme.brightness == Brightness.dark
        ? Colors.green.shade300
        : Colors.green.shade700;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Month balance',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatCents(summary.balanceCents),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryAmount(
                    label: 'Income',
                    amount: formatCents(summary.incomeCents),
                    color: incomeColor,
                    icon: Icons.south_west,
                  ),
                ),
                Expanded(
                  child: _SummaryAmount(
                    label: 'Expense',
                    amount: formatCents(summary.expenseCents),
                    color: colors.error,
                    icon: Icons.north_east,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _PeriodTotal(
                    label: 'Day total',
                    amount: formatCents(dayExpenseCents),
                    valueKey: const ValueKey('day-total'),
                  ),
                ),
                Expanded(
                  child: _PeriodTotal(
                    label: 'Week total',
                    amount: formatCents(weekExpenseCents),
                    valueKey: const ValueKey('week-total'),
                  ),
                ),
                Expanded(
                  child: _PeriodTotal(
                    label: 'Month total',
                    amount: formatCents(monthExpenseCents),
                    valueKey: const ValueKey('month-total'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryAmount extends StatelessWidget {
  const _SummaryAmount({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String label;
  final String amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          amount,
          style: theme.textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PeriodTotal extends StatelessWidget {
  const _PeriodTotal({
    required this.label,
    required this.amount,
    required this.valueKey,
  });

  final String label;
  final String amount;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            amount,
            key: valueKey,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
