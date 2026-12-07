import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/transaction_with_category.dart';
import '../../../../shared/providers/core_providers.dart';

/// Bottom sheet allowing the user to edit or delete an existing expense.
class ExpenseEditSheet extends ConsumerStatefulWidget {
  const ExpenseEditSheet({
    super.key,
    required this.transaction,
  });

  final TransactionWithCategory transaction;

  static Future<void> show(
    BuildContext context,
    TransactionWithCategory transaction,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ExpenseEditSheet(transaction: transaction),
    );
  }

  @override
  ConsumerState<ExpenseEditSheet> createState() => _ExpenseEditSheetState();
}

class _ExpenseEditSheetState extends ConsumerState<ExpenseEditSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late String _categoryId;
  late DateTime _date;
  bool _isBusy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: CurrencyFormatter.toEditableMajor(
        widget.transaction.expense.amountPaise,
      ),
    );
    _descriptionController = TextEditingController(
      text: widget.transaction.expense.description ?? '',
    );
    _categoryId = widget.transaction.expense.categoryId;
    _date = widget.transaction.expense.transactionDate;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(allCategoriesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final symbol = settings?.currencySymbol ?? '₹';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit Expense',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete expense',
                  onPressed: _isBusy ? null : _confirmDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '$symbol ',
              ),
            ),
            const SizedBox(height: 14),
            categoriesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text(err.toString()),
              data: (categories) {
                return DropdownButtonFormField<String>(
                  initialValue:
                      categories.any((c) => c.id == _categoryId)
                          ? _categoryId
                          : (categories.isNotEmpty ? categories.first.id : null),
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map(
                        (cat) => DropdownMenuItem(
                          value: cat.id,
                          child: Text(cat.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _categoryId = value);
                    }
                  },
                );
              },
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Transaction Date',
                  suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                ),
                child: Text(AppDateUtils.formatShortDate(_date)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isBusy ? null : _saveChanges,
              child: _isBusy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Update Expense'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _saveChanges() async {
    final paise = CurrencyFormatter.parseMajorToPaise(_amountController.text);
    if (paise == null) {
      setState(() => _error = 'Enter a valid amount greater than zero.');
      return;
    }

    setState(() {
      _isBusy = true;
      _error = null;
    });

    try {
      final updated = widget.transaction.expense.copyWith(
        categoryId: _categoryId,
        amountPaise: paise,
        transactionDate: _date,
        description: _descriptionController.text.trim(),
      );
      await ref.read(updateExpenseUseCaseProvider)(updated);
      final settings = await ref.read(settingsRepositoryProvider).getSettings();
      await ref
          .read(appNotificationSchedulerProvider)
          .syncWeeklySummary(settings);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: const Text(
          'This removes the expense and updates your dashboard and analytics.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isBusy = true);
      await ref.read(deleteExpenseUseCaseProvider)(
        widget.transaction.expense.id,
      );
      final settings = await ref.read(settingsRepositoryProvider).getSettings();
      await ref
          .read(appNotificationSchedulerProvider)
          .syncWeeklySummary(settings);
      if (mounted) Navigator.of(context).pop();
    }
  }
}
