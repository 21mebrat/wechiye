import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../data/money_transaction.dart';
import '../../logic/month.dart';
import '../view_models/transactions_controller.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    required this.controller,
    this.existing,
  });

  final TransactionsController controller;
  final MoneyTransaction? existing;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;

  late TransactionType _type;
  late DateTime _date;
  late Payer _paidBy;
  bool _saving = false;
  String? _saveError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? TransactionType.expense;
    _date = dateOnly(existing?.date ?? DateTime.now());
    _paidBy = existing?.paidBy ?? Payer.me;
    _amountController = TextEditingController(
      text: existing == null ? '' : centsToInput(existing.amountCents),
    );
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pick a date',
    );
    if (picked != null && mounted) {
      setState(() => _date = dateOnly(picked));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amountCents = parseBirrToCents(_amountController.text);
    if (amountCents == null) return;

    final existing = widget.existing;
    final transaction = MoneyTransaction(
      id: existing?.id,
      type: _type,
      description: _descriptionController.text.trim(),
      amountCents: amountCents,
      date: _date,
      paidBy: _paidBy,
    );

    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      if (_isEditing) {
        await widget.controller.updateTransaction(transaction);
      } else {
        await widget.controller.addTransaction(transaction);
      }
      if (!mounted) return;
      Navigator.of(context)
          .pop(_isEditing ? 'Transaction updated' : 'Transaction added');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Could not save. Please try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing?.id == null || _saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text(
          '“${existing!.description}” will be removed permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.controller.deleteTransaction(existing!.id!);
      if (!mounted) return;
      Navigator.of(context).pop('Transaction deleted');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Could not delete. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isShared = widget.controller.isShared;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit transaction' : 'Add transaction'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                    icon: Icon(Icons.north_east),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Income'),
                    icon: Icon(Icons.south_west),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: _saving
                    ? null
                    : (selection) => setState(() => _type = selection.first),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _amountController,
                enabled: !_saving,
                autofocus: !_isEditing,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  hintText: '0.00',
                  suffixText: 'birr',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final cents = parseBirrToCents(value ?? '');
                  if (cents == null) {
                    return 'Enter a valid amount, like 150 or 150.50';
                  }
                  if (cents <= 0) return 'Amount must be more than zero';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                enabled: !_saving,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Items / description',
                  hintText: 'e.g. Groceries, rent, salary',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Add a short description'
                    : null,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _saving ? null : _pickDate,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(formatDate(_date)),
                ),
              ),
              if (isShared) ...[
                const SizedBox(height: 20),
                Text('Paid by', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<Payer>(
                  segments: const [
                    ButtonSegment(
                      value: Payer.me,
                      label: Text('You'),
                      icon: Icon(Icons.person_outline),
                    ),
                    ButtonSegment(
                      value: Payer.friend,
                      label: Text('Friend'),
                      icon: Icon(Icons.person_outline),
                    ),
                  ],
                  selected: {_paidBy},
                  onSelectionChanged: _saving
                      ? null
                      : (selection) =>
                            setState(() => _paidBy = selection.first),
                ),
              ],
              if (_saveError != null) ...[
                const SizedBox(height: 16),
                Text(
                  _saveError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(_isEditing ? 'Save changes' : 'Save transaction'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
