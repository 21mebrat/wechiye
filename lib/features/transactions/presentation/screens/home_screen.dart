import 'package:material_ui/material_ui.dart';

import '../../../../core/ethiopian_calendar/ethiopian_date.dart';
import '../../../../core/ethiopian_calendar/ethiopian_date_picker.dart';
import '../../../sharing/presentation/screens/sharing_screen.dart';
import '../../data/money_transaction.dart';
import '../view_models/transactions_controller.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final TransactionsController controller;

  Future<void> _openForm(
    BuildContext context, {
    MoneyTransaction? existing,
  }) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            TransactionFormScreen(controller: controller, existing: existing),
      ),
    );
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openSharing(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => SharingScreen(controller: controller)),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showEthiopianDatePicker(
      context,
      initialDate: controller.selectedDate,
      title: 'Pick a date',
    );
    if (picked == null || !context.mounted) return;
    controller.selectDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Wechiye'),
            actions: [
              IconButton(
                tooltip: 'Sharing & settlement',
                onPressed: () => _openSharing(context),
                icon: const Icon(Icons.handshake_outlined),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (controller.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.loadError != null) {
      return _LoadError(onRetry: controller.load);
    }

    final selectedDate = controller.selectedDate;
    final items = controller.dayTransactions;

    return Column(
      children: [
        _DateHeader(
          date: selectedDate,
          isToday: controller.isToday,
          onPickDate: () => _pickDate(context),
          onPreviousDay: controller.previousDay,
          onNextDay: controller.nextDay,
          onToday: controller.goToToday,
        ),
        SummaryCard(
          summary: controller.summary,
          dayExpenseCents: controller.dayExpenseCents,
          weekExpenseCents: controller.weekExpenseCents,
          monthExpenseCents: controller.monthExpenseCents,
        ),
        Expanded(
          child: items.isEmpty
              ? _EmptyDay(date: selectedDate, isShared: controller.isShared)
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final transaction = items[index];
                    return TransactionTile(
                      transaction: transaction,
                      showPayer: controller.isShared,
                      onTap: () => _openForm(context, existing: transaction),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({
    required this.date,
    required this.isToday,
    required this.onPickDate,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onToday,
  });

  final EthiopianDate date;
  final bool isToday;
  final VoidCallback onPickDate;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final month = EthiopianMonth(date.year, date.month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous day',
                onPressed: onPreviousDay,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: InkWell(
                  key: const ValueKey('home-date-selector'),
                  onTap: onPickDate,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        Text(
                          formatEthiopianDateWithWeekday(date),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatEthiopianMonth(month)} · '
                          'Week ${date.weekOfMonth}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next day',
                onPressed: onNextDay,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          if (!isToday)
            TextButton(onPressed: onToday, child: const Text('Back to today')),
        ],
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.date, required this.isShared});

  final EthiopianDate date;
  final bool isShared;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No items on ${formatEthiopianDate(date)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              isShared
                  ? 'Tap Add to record an expense and who paid for it.'
                  : 'Tap Add to record income or an expense for this day.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(
              'Could not load your transactions.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
