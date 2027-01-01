import 'package:material_ui/material_ui.dart';

import '../../../sharing/presentation/screens/sharing_screen.dart';
import '../../data/money_transaction.dart';
import '../../logic/month.dart';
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

    final month = controller.month;
    final items = controller.visibleTransactions;
    final isCurrentMonth = isSameMonth(month, DateTime.now());

    return Column(
      children: [
        _MonthSelector(
          month: month,
          showThisMonth: !isCurrentMonth,
          onPrevious: controller.previousMonth,
          onNext: controller.nextMonth,
          onThisMonth: controller.goToCurrentMonth,
        ),
        SummaryCard(summary: controller.summary),
        Expanded(
          child: items.isEmpty
              ? _EmptyList(month: month, isShared: controller.isShared)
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

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.showThisMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onThisMonth,
  });

  final DateTime month;
  final bool showThisMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onThisMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                formatMonth(month),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (showThisMonth)
          TextButton(
            onPressed: onThisMonth,
            child: const Text('Back to this month'),
          ),
      ],
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.month, required this.isShared});

  final DateTime month;
  final bool isShared;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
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
              'No transactions in ${formatMonth(month)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              isShared
                  ? 'Tap Add to record an expense and who paid for it.'
                  : 'Tap Add to record income or an expense.',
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
