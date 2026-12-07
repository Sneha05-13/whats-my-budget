import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/notifications/notification_permission_helper.dart';
import '../../../../core/utils/billing_period_utils.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/providers/core_providers.dart';
import '../../domain/recurring_bill.dart';
import '../recurring_bills_provider.dart';

/// Modal bottom sheet to create or edit a recurring fixed bill.
class BillFormSheet extends ConsumerStatefulWidget {
  const BillFormSheet({super.key, this.existingBill});

  final RecurringBill? existingBill;

  static Future<void> show(BuildContext context, {RecurringBill? bill}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BillFormSheet(existingBill: bill),
    );
  }

  @override
  ConsumerState<BillFormSheet> createState() => _BillFormSheetState();
}

class _BillFormSheetState extends ConsumerState<BillFormSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;

  late String _categoryId;
  late int _dueDay;
  late int _dueMonth;
  late BillFrequency _frequency;
  late int _reminderDaysBefore;
  bool _isSaving = false;
  String? _error;

  static const _reminderOptions = <({int days, String label})>[
    (days: 0, label: 'On due day'),
    (days: 1, label: '1 day before'),
    (days: 2, label: '2 days before'),
    (days: 3, label: '3 days before'),
    (days: 7, label: '1 week before'),
    (days: -1, label: 'Off'),
  ];

  @override
  void initState() {
    super.initState();
    final bill = widget.existingBill;
    final now = DateTime.now();

    _titleController = TextEditingController(text: bill?.title ?? '');
    _amountController = TextEditingController(
      text: bill != null
          ? CurrencyFormatter.toEditableMajor(bill.amountPaise)
          : '',
    );
    _descriptionController =
        TextEditingController(text: bill?.description ?? '');

    _categoryId = bill?.categoryId ?? 'cat_bills';
    _dueDay = bill?.dueDay ?? now.day;
    _dueMonth = bill?.dueMonth ?? now.month;
    _frequency = bill?.frequency ?? BillFrequency.monthly;
    _reminderDaysBefore = bill?.reminderDaysBefore ?? 1;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(activeCategoriesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final symbol = settings?.currencySymbol ?? '₹';
    final isEditing = widget.existingBill != null;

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
            Text(
              isEditing ? 'Edit Recurring Bill' : 'Add Recurring Bill',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Bill Title',
                hintText: 'Rent, Wi-Fi, Electricity, Gym...',
              ),
            ),
            const SizedBox(height: 14),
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
                final validId = categories.any((c) => c.id == _categoryId)
                    ? _categoryId
                    : (categories.isNotEmpty ? categories.first.id : null);
                if (validId != null && validId != _categoryId) {
                  _categoryId = validId;
                }
                return DropdownButtonFormField<String>(
                  initialValue: validId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _categoryId = value);
                  },
                );
              },
            ),
            const SizedBox(height: 14),
            SegmentedButton<BillFrequency>(
              segments: BillFrequency.values
                  .map(
                    (f) => ButtonSegment(
                      value: f,
                      label: Text(f.label),
                    ),
                  )
                  .toList(),
              selected: {_frequency},
              onSelectionChanged: (selection) {
                setState(() => _frequency = selection.first);
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _dueDay,
                    decoration: const InputDecoration(labelText: 'Due Day'),
                    items: List.generate(
                      31,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text('Day ${index + 1}'),
                      ),
                    ),
                    onChanged: (val) {
                      if (val != null) setState(() => _dueDay = val);
                    },
                  ),
                ),
                if (_frequency == BillFrequency.yearly) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _dueMonth,
                      decoration:
                          const InputDecoration(labelText: 'Due Month'),
                      items: List.generate(
                        12,
                        (index) => DropdownMenuItem(
                          value: index + 1,
                          child: Text(
                            DateFormat('MMMM').format(DateTime(2026, index + 1)),
                          ),
                        ),
                      ),
                      onChanged: (val) {
                        if (val != null) setState(() => _dueMonth = val);
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _reminderOptions.any(
                (o) => o.days == _reminderDaysBefore,
              )
                  ? _reminderDaysBefore
                  : 1,
              decoration: const InputDecoration(
                labelText: 'Reminder Schedule',
                prefixIcon: Icon(Icons.notifications_outlined),
              ),
              items: _reminderOptions
                  .map(
                    (o) => DropdownMenuItem(
                      value: o.days,
                      child: Text(o.label),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _reminderDaysBefore = val);
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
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
              onPressed: _isSaving ? null : _submit,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(isEditing ? 'Save Changes' : 'Add Bill'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a bill title.');
      return;
    }

    final paise = CurrencyFormatter.parseMajorToPaise(_amountController.text);
    if (paise == null) {
      setState(() => _error = 'Enter a valid amount greater than zero.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      if (_reminderDaysBefore >= 0 && mounted) {
        await NotificationPermissionHelper.ensureWithRationale(context, ref);
      }

      final existing = widget.existingBill;
      await ref.read(recurringBillsControllerProvider.notifier).saveBill(
            existingId: existing?.id,
            title: title,
            amountPaise: paise,
            categoryId: _categoryId,
            dueDay: _dueDay,
            dueMonth: _dueMonth,
            frequency: _frequency,
            reminderDaysBefore: _reminderDaysBefore,
            description: _descriptionController.text,
            existingLastPaidPeriod: existing?.lastPaidPeriod,
            existingCreatedAt: existing?.createdAt,
            isActive: existing?.isActive ?? true,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = e.toString();
        });
      }
    }
  }
}
