import 'package:material_ui/material_ui.dart';

import '../../../../core/ethiopian_calendar/ethiopian_date.dart';
import '../../../../core/ethiopian_calendar/ethiopian_date_picker.dart';
import '../../../../core/money/money.dart';
import '../../../transactions/presentation/view_models/transactions_controller.dart';
import '../../data/settings_repository.dart';
import '../../logic/settlement.dart';

class SharingScreen extends StatefulWidget {
  const SharingScreen({super.key, required this.controller});

  final TransactionsController controller;

  @override
  State<SharingScreen> createState() => _SharingScreenState();
}

class _SharingScreenState extends State<SharingScreen> {
  late EthiopianMonth _fromMonth;
  late EthiopianMonth _toMonth;

  @override
  void initState() {
    super.initState();
    _toMonth = widget.controller.selectedMonth;
    _fromMonth = _toMonth.previous;
  }

  Future<void> _pickMonth({required bool isFrom}) async {
    final current = isFrom ? _fromMonth : _toMonth;
    final picked = await showEthiopianMonthPicker(
      context,
      initialMonth: current,
      title: isFrom ? 'Pick the first month' : 'Pick the last month',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromMonth = picked;
        if (_toMonth.isBefore(_fromMonth)) _toMonth = _fromMonth;
      } else {
        _toMonth = picked;
        if (_fromMonth.isAfter(_toMonth)) _fromMonth = _toMonth;
      }
    });
  }

  Future<void> _setShared(bool value) async {
    try {
      await widget.controller.setMode(value ? AppMode.shared : AppMode.single);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the setting. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sharing')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final shared = widget.controller.isShared;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: SwitchListTile(
                  title: const Text('Share costs with a friend'),
                  subtitle: const Text(
                    'Take turns paying for full Ethiopian months, then settle the difference in cash.',
                  ),
                  value: shared,
                  onChanged: _setShared,
                ),
              ),
              const SizedBox(height: 8),
              if (!shared)
                const _SingleModeInfo()
              else
                ..._buildSharedSections(context),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildSharedSections(BuildContext context) {
    final theme = Theme.of(context);
    final period = settlementForRange(
      widget.controller.all,
      _fromMonth,
      _toMonth,
    );
    final months = monthlyBreakdown(
      widget.controller.all,
      _fromMonth,
      _toMonth,
    );

    return [
      Text('Settlement period', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      _MonthPickerField(
        label: 'From month',
        month: _fromMonth,
        onTap: () => _pickMonth(isFrom: true),
      ),
      const SizedBox(height: 12),
      _MonthPickerField(
        label: 'To month',
        month: _toMonth,
        onTap: () => _pickMonth(isFrom: false),
      ),
      const SizedBox(height: 16),
      _SettlementCard(settlement: period),
      const SizedBox(height: 24),
      Text('Month by month', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      Card(
        child: Column(
          children: [
            for (var i = 0; i < months.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              _MonthBreakdownTile(item: months[i]),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Only expenses are counted. Income stays personal and is never part of the settlement.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ];
  }
}

class _SingleModeInfo extends StatelessWidget {
  const _SingleModeInfo();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Single mode', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'You are tracking only your own income and expenses. Turn on sharing when you and a friend take turns paying for full months.',
            ),
            const SizedBox(height: 16),
            Text('How sharing works', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            const _HowItWorksStep(
              number: '1',
              text: 'Each person covers a full Ethiopian month in turn and records the expenses with "Paid by".',
            ),
            const _HowItWorksStep(
              number: '2',
              text: 'Pick the months you want to settle below.',
            ),
            const _HowItWorksStep(
              number: '3',
              text: 'Whoever paid less pays the difference to the other person in cash.',
            ),
          ],
        ),
      ),
    );
  }
}

class _HowItWorksStep extends StatelessWidget {
  const _HowItWorksStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.onPrimaryContainer,
            child: Text(number, style: theme.textTheme.labelSmall),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _MonthPickerField extends StatelessWidget {
  const _MonthPickerField({
    required this.label,
    required this.month,
    required this.onTap,
  });

  final String label;
  final EthiopianMonth month;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_month_outlined),
        ),
        child: Text(formatEthiopianMonth(month)),
      ),
    );
  }
}

class _SettlementCard extends StatelessWidget {
  const _SettlementCard({required this.settlement});

  final Settlement settlement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final green = theme.brightness == Brightness.dark
        ? Colors.green.shade300
        : Colors.green.shade700;
    final balance = settlement.balanceCents;

    final String headline;
    final String amount;
    final IconData icon;
    final Color color;
    if (balance > 0) {
      headline = 'Friend pays you';
      amount = formatCents(balance);
      icon = Icons.south_west;
      color = green;
    } else if (balance < 0) {
      headline = 'You pay your friend';
      amount = formatCents(-balance);
      icon = Icons.north_east;
      color = colors.error;
    } else {
      headline = 'All settled up';
      amount = formatCents(0);
      icon = Icons.check_circle_outline;
      color = colors.primary;
    }

    return Card(
      color: colors.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _PaidTotal(
                    label: 'You paid',
                    amount: formatCents(settlement.mePaidCents),
                  ),
                ),
                Expanded(
                  child: _PaidTotal(
                    label: 'Friend paid',
                    amount: formatCents(settlement.friendPaidCents),
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(headline, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              amount,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaidTotal extends StatelessWidget {
  const _PaidTotal({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MonthBreakdownTile extends StatelessWidget {
  const _MonthBreakdownTile({required this.item});

  final MonthSettlement item;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(formatEthiopianMonth(item.month)),
      subtitle: Text(
        'You ${formatCents(item.mePaidCents, symbol: '')} · '
        'Friend ${formatCents(item.friendPaidCents, symbol: '')}',
      ),
      trailing: Text(
        formatCents(item.totalCents),
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
