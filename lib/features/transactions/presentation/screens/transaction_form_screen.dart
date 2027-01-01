import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ethiopian_calendar/ethiopian_date.dart';
import '../../../../core/ethiopian_calendar/ethiopian_date_picker.dart';
import '../../../../core/money/money.dart';
import '../../data/money_transaction.dart';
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
  late final TextEditingController _itemNameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitPriceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _amountController;

  late TransactionType _type;
  late EthiopianDate _date;
  late TimeOfDay _time;
  late Payer _paidBy;
  bool _saving = false;
  String? _saveError;

  bool get _isEditing => widget.existing != null;
  bool get _isExpense => _type == TransactionType.expense;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? TransactionType.expense;
    if (existing != null) {
      _date = EthiopianDate.fromGregorian(existing.occurredAt);
      _time = TimeOfDay.fromDateTime(existing.occurredAt);
    } else {
      _date = widget.controller.selectedDate;
      _time = TimeOfDay.fromDateTime(widget.controller.now);
    }
    _paidBy = existing?.paidBy ?? Payer.me;

    _itemNameController = TextEditingController(
      text: existing != null && existing.isExpense ? existing.description : '',
    );
    if (existing != null && existing.isExpense) {
      if (existing.hasItemDetails) {
        _quantityController = TextEditingController(
          text: formatQuantityMilli(existing.quantityMilli!),
        );
        _unitPriceController = TextEditingController(
          text: centsToInput(existing.unitPriceCents!),
        );
      } else {
        // Legacy expense from version 1: treat it as 1 item at the total price.
        _quantityController = TextEditingController(text: '1');
        _unitPriceController = TextEditingController(
          text: centsToInput(existing.amountCents),
        );
      }
    } else {
      _quantityController = TextEditingController();
      _unitPriceController = TextEditingController();
    }

    _descriptionController = TextEditingController(
      text: existing != null && existing.isIncome ? existing.description : '',
    );
    _amountController = TextEditingController(
      text: existing != null && existing.isIncome
          ? centsToInput(existing.amountCents)
          : '',
    );
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _quantityController.dispose();
    _unitPriceController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  int? get _previewTotalCents {
    final quantityMilli = parseQuantityToMilli(_quantityController.text);
    final unitPriceCents = parseUnitPriceToCents(_unitPriceController.text);
    if (quantityMilli == null ||
        unitPriceCents == null ||
        quantityMilli <= 0 ||
        unitPriceCents <= 0) {
      return null;
    }
    final total = expenseTotalCents(quantityMilli, unitPriceCents);
    return total <= 0 ? null : total;
  }

  Future<void> _pickDate() async {
    final picked = await showEthiopianDatePicker(
      context,
      initialDate: _date,
      title: 'Pick a date',
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final g = _date.toGregorian();
    final occurredAt = DateTime(
      g.year,
      g.month,
      g.day,
      _time.hour,
      _time.minute,
    );
    final existing = widget.existing;

    late final MoneyTransaction transaction;
    if (_isExpense) {
      final quantityMilli = parseQuantityToMilli(_quantityController.text);
      final unitPriceCents = parseUnitPriceToCents(_unitPriceController.text);
      if (quantityMilli == null || unitPriceCents == null) return;
      final totalCents = expenseTotalCents(quantityMilli, unitPriceCents);
      if (totalCents <= 0) {
        setState(() => _saveError = 'Total must be at least 0.01 birr');
        return;
      }
      transaction = MoneyTransaction.expense(
        id: existing?.id,
        itemName: _itemNameController.text.trim(),
        quantityMilli: quantityMilli,
        unitPriceCents: unitPriceCents,
        occurredAt: occurredAt,
        paidBy: _paidBy,
      );
    } else {
      final amountCents = parseBirrToCents(_amountController.text);
      if (amountCents == null) return;
      transaction = MoneyTransaction(
        id: existing?.id,
        type: TransactionType.income,
        description: _descriptionController.text.trim(),
        amountCents: amountCents,
        occurredAt: occurredAt,
        paidBy: _paidBy,
      );
    }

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
    final previewTotal = _previewTotalCents;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Edit transaction'
              : (_isExpense ? 'Add expense' : 'Add income'),
        ),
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
                    : (selection) => setState(() {
                        _type = selection.first;
                        _saveError = null;
                      }),
              ),
              const SizedBox(height: 20),
              if (_isExpense)
                ..._expenseFields(context, previewTotal)
              else
                ..._incomeFields(),
              const SizedBox(height: 16),
              InkWell(
                key: const ValueKey('date-field'),
                onTap: _saving ? null : _pickDate,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(formatEthiopianDateWithWeekday(_date)),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                key: const ValueKey('time-field'),
                onTap: _saving ? null : _pickTime,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Time',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.schedule_outlined),
                  ),
                  child: Text(_time.format(context)),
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

  List<Widget> _expenseFields(BuildContext context, int? previewTotal) {
    final theme = Theme.of(context);
    return [
      TextFormField(
        key: const ValueKey('item-name-field'),
        controller: _itemNameController,
        enabled: !_saving,
        autofocus: !_isEditing,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: 'Item name',
          hintText: 'e.g. Sugar, teff, rent',
          border: OutlineInputBorder(),
        ),
        validator: (value) => (value == null || value.trim().isEmpty)
            ? 'Enter the item name'
            : null,
      ),
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextFormField(
              key: const ValueKey('quantity-field'),
              controller: _quantityController,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Quantity',
                hintText: '1.5',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final quantity = parseQuantityToMilli(value ?? '');
                if (quantity == null) return 'Enter quantity, e.g. 1.5';
                if (quantity <= 0) return 'Quantity must be more than 0';
                return null;
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              key: const ValueKey('unit-price-field'),
              controller: _unitPriceController,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Price of one',
                hintText: '0.00',
                suffixText: 'birr',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final price = parseUnitPriceToCents(value ?? '');
                if (price == null) return 'Enter a valid price';
                if (price <= 0) return 'Price must be more than 0';
                return null;
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total', style: theme.textTheme.titleMedium),
                  Text(
                    'Quantity × price of one',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              previewTotal == null ? '—' : formatCents(previewTotal),
              key: const ValueKey('auto-total'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _incomeFields() {
    return [
      TextFormField(
        key: const ValueKey('description-field'),
        controller: _descriptionController,
        enabled: !_saving,
        autofocus: !_isEditing,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: 'Description',
          hintText: 'e.g. Salary, gift',
          border: OutlineInputBorder(),
        ),
        validator: (value) => (value == null || value.trim().isEmpty)
            ? 'Enter a description'
            : null,
      ),
      const SizedBox(height: 16),
      TextFormField(
        key: const ValueKey('amount-field'),
        controller: _amountController,
        enabled: !_saving,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        textInputAction: TextInputAction.done,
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
    ];
  }
}
