import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../../categories/domain/category.dart';
import 'quick_add_provider.dart';
import 'widgets/amount_chip_grid.dart';
import 'widgets/category_grid.dart';

class QuickAddScreen extends ConsumerStatefulWidget {
  const QuickAddScreen({super.key});

  @override
  ConsumerState<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends ConsumerState<QuickAddScreen> {
  final _customAmountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _customAmountFocus = FocusNode();
  final _descriptionFocus = FocusNode();

  @override
  void dispose() {
    _customAmountController.dispose();
    _descriptionController.dispose();
    _customAmountFocus.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  void _unfocusInputs() {
    _customAmountFocus.unfocus();
    _descriptionFocus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(activeCategoriesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final state = ref.watch(quickAddProvider);
    final notifier = ref.read(quickAddProvider.notifier);

    final symbol = settings?.currencySymbol ?? '₹';
    final locale = settings?.locale ?? 'en_IN';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Add'),
      ),
      body: WbResponsiveBody(
        child: GestureDetector(
          onTap: _unfocusInputs,
          behavior: HitTestBehavior.translucent,
          child: categoriesAsync.when(
            loading: () =>
                const WbLoadingState(message: 'Loading categories...'),
            error: (err, _) => WbErrorState(message: err.toString()),
            data: (categories) {
              Category? selectedCategory;
              for (final c in categories) {
                if (c.id == state.selectedCategoryId) {
                  selectedCategory = c;
                  break;
                }
              }

              final amountDisplay = state.effectiveAmountPaise != null
                  ? CurrencyFormatter.formatPaise(
                      state.effectiveAmountPaise!,
                      symbol: symbol,
                      locale: locale,
                    )
                  : '${symbol}0';

              return SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                        children: [
                          _SelectionSummaryBanner(
                            selectedCategory: selectedCategory,
                            amountLabel: amountDisplay,
                            hasAmount: state.effectiveAmountPaise != null,
                            transactionDate: state.transactionDate,
                            onPickDate: () =>
                                _pickDate(context, state.transactionDate),
                          ),
                          const SizedBox(height: 18),
                          _SectionLabel(
                            step: '1',
                            title: 'Select Category',
                            done: selectedCategory != null,
                          ),
                          const SizedBox(height: 10),
                          CategoryGrid(
                            categories: categories,
                            selectedCategoryId: state.selectedCategoryId,
                            onSelected: (id) {
                              _unfocusInputs();
                              notifier.selectCategory(id);
                            },
                          ),
                          const SizedBox(height: 18),
                          _SectionLabel(
                            step: '2',
                            title: 'Tap Amount',
                            done: state.effectiveAmountPaise != null,
                          ),
                          const SizedBox(height: 10),
                          AmountChipGrid(
                            currencySymbol: symbol,
                            locale: locale,
                            selectedPaise: state.selectedPresetPaise,
                            onAmountSelected: (paise) {
                              _unfocusInputs();
                              _customAmountController.clear();
                              notifier.selectPresetAmount(paise);
                            },
                          ),
                          const SizedBox(height: 14),
                          WbCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Column(
                              children: [
                                TextField(
                                  controller: _customAmountController,
                                  focusNode: _customAmountFocus,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Custom amount',
                                    hintText: 'Enter exact amount',
                                    prefixIcon: Container(
                                      margin: const EdgeInsets.all(8),
                                      width: 34,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        symbol,
                                        style: TextStyle(
                                          color: theme
                                              .colorScheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    suffixIcon:
                                        _customAmountController.text.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                ),
                                                onPressed: () {
                                                  _customAmountController
                                                      .clear();
                                                  notifier
                                                      .setCustomAmount(null);
                                                  setState(() {});
                                                },
                                              )
                                            : null,
                                  ),
                                  onChanged: (value) {
                                    final parsed =
                                        CurrencyFormatter.parseMajorToPaise(
                                      value,
                                    );
                                    notifier.setCustomAmount(parsed);
                                    setState(() {});
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _descriptionController,
                                  focusNode: _descriptionFocus,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Note (optional)',
                                    hintText: 'Coffee, lunch, metro pass...',
                                    prefixIcon: Icon(Icons.notes_rounded),
                                  ),
                                  onChanged: notifier.setDescription,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        border: Border(
                          top: BorderSide(color: theme.colorScheme.outline),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (state.errorMessage != null) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                state.errorMessage!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                          Row(
                            children: [
                              _StepBadge(
                                step: '3',
                                isDone: state.canSave,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: state.isSaving
                                      ? null
                                      : () => _handleSave(
                                            context,
                                            selectedCategory,
                                            symbol,
                                            locale,
                                          ),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(54),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  icon: state.isSaving
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: theme.colorScheme.onPrimary,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.check_circle_outline_rounded,
                                        ),
                                  label: Text(
                                    state.isSaving
                                        ? 'Saving...'
                                        : 'Save Expense',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context, DateTime currentDate) async {
    _unfocusInputs();
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      final now = DateTime.now();
      ref.read(quickAddProvider.notifier).setTransactionDate(
            DateTime(
              picked.year,
              picked.month,
              picked.day,
              now.hour,
              now.minute,
            ),
          );
    }
  }

  Future<void> _handleSave(
    BuildContext context,
    Category? category,
    String symbol,
    String locale,
  ) async {
    _unfocusInputs();
    final saved = await ref.read(quickAddProvider.notifier).saveExpense();
    if (saved == null || !context.mounted) return;

    _customAmountController.clear();
    _descriptionController.clear();

    final formatted = CurrencyFormatter.formatPaise(
      saved.amountPaise,
      symbol: symbol,
      locale: locale,
    );
    final categoryName = category?.name ?? 'Expense';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved $formatted to $categoryName'),
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

class _SelectionSummaryBanner extends StatelessWidget {
  const _SelectionSummaryBanner({
    required this.selectedCategory,
    required this.amountLabel,
    required this.hasAmount,
    required this.transactionDate,
    required this.onPickDate,
  });

  final Category? selectedCategory;
  final String amountLabel;
  final bool hasAmount;
  final DateTime transactionDate;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.forestGreen,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.forestGreen.withValues(alpha: 0.2),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -28,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      selectedCategory != null
                          ? IconMapper.fromKey(selectedCategory!.iconKey)
                          : Icons.bolt_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedCategory?.name ?? 'Pick category & amount',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          amountLabel,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: 28,
                            color: hasAmount
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ActionChip(
                    onPressed: onPickDate,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    avatar: const Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    label: Text(
                      AppDateUtils.formatFriendlyDate(transactionDate),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.step,
    required this.title,
    required this.done,
  });

  final String step;
  final String title;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _StepBadge(step: step, isDone: done),
        const SizedBox(width: 10),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.step,
    this.isDone = false,
  });

  final String step;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDone
            ? theme.colorScheme.primary
            : theme.colorScheme.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: isDone
          ? Icon(
              Icons.check_rounded,
              size: 14,
              color: theme.colorScheme.onPrimary,
            )
          : Text(
              step,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
    );
  }
}
