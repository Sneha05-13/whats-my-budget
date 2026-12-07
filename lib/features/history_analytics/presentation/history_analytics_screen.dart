import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_empty_state.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../../categories/domain/category.dart';
import '../../dashboard/presentation/widgets/category_pie_chart_card.dart';
import '../../dashboard/presentation/widgets/monthly_bar_chart_card.dart';
import '../../quick_add/presentation/widgets/expense_edit_sheet.dart';
import '../domain/analytics_summary.dart';
import '../domain/expense_filter.dart';
import 'history_analytics_provider.dart';
import 'widgets/category_breakdown_list.dart';
import 'widgets/spending_trends_chart.dart';

class HistoryAnalyticsScreen extends ConsumerStatefulWidget {
  const HistoryAnalyticsScreen({super.key});

  @override
  ConsumerState<HistoryAnalyticsScreen> createState() =>
      _HistoryAnalyticsScreenState();
}

class _HistoryAnalyticsScreenState extends ConsumerState<HistoryAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(expenseFilterProvider);
    final filterNotifier = ref.read(expenseFilterProvider.notifier);
    final categories = ref.watch(allCategoriesProvider).value ?? const [];
    final txAsync = ref.watch(filteredTransactionsProvider);
    final summaryAsync = ref.watch(analyticsSummaryProvider);
    final settings = ref.watch(appSettingsProvider).value;

    final symbol = settings?.currencySymbol ?? '₹';
    final locale = settings?.locale ?? 'en_IN';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('History & Insights'),
      ),
      body: WbResponsiveBody(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: _SegmentedModeSwitcher(
                currentIndex: _tabController.index,
                onChanged: (idx) => _tabController.animateTo(idx),
              ),
            ),
            _FilterSection(
              filter: filter,
              categories: categories,
              searchController: _searchController,
              onPresetSelected: (preset) async {
                if (preset == DateRangePreset.custom) {
                  final now = DateTime.now();
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: now.add(const Duration(days: 30)),
                    initialDateRange: DateTimeRange(
                      start: filter.customStart ??
                          DateTime(now.year, now.month, 1),
                      end: filter.customEnd ?? now,
                    ),
                  );
                  if (picked != null) {
                    filterNotifier.setCustomRange(picked.start, picked.end);
                  }
                } else {
                  filterNotifier.setPreset(preset);
                }
              },
              onCategorySelected: filterNotifier.setCategory,
              onSearchChanged: filterNotifier.setSearchQuery,
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  summaryAsync.when(
                    loading: () => const WbLoadingState(),
                    error: (err, _) => WbErrorState(message: err.toString()),
                    data: (summary) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  label: 'Total Spend',
                                  value: CurrencyFormatter.formatPaise(
                                    summary.totalPaise,
                                    symbol: symbol,
                                    locale: locale,
                                  ),
                                  subtitle:
                                      '${summary.transactionCount} transactions',
                                  highlight: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatCard(
                                  label: 'Average Expense',
                                  value: CurrencyFormatter.formatPaise(
                                    summary.averagePerTransactionPaise,
                                    symbol: symbol,
                                    locale: locale,
                                  ),
                                  subtitle:
                                      'Max ${CurrencyFormatter.formatPaise(summary.highestTransactionPaise, symbol: symbol, locale: locale)}',
                                ),
                              ),
                            ],
                          ),
                          if (summary.categoryBreakdown.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _InsightHighlightCard(
                              summary: summary,
                              currencySymbol: symbol,
                              locale: locale,
                            ),
                          ],
                          const SizedBox(height: 16),
                          CategoryPieChartCard(
                            breakdown: summary.categoryBreakdown,
                            currencySymbol: symbol,
                            locale: locale,
                            title: 'Category Distribution',
                          ),
                          const SizedBox(height: 16),
                          SpendingTrendsChart(
                            points: summary.dailyTrend,
                            currencySymbol: symbol,
                            locale: locale,
                          ),
                          const SizedBox(height: 16),
                          MonthlyBarChartCard(
                            monthlyData: summary.monthlyComparison,
                            currencySymbol: symbol,
                            locale: locale,
                            title: '6-Month Comparison',
                          ),
                          const SizedBox(height: 16),
                          CategoryBreakdownList(
                            breakdown: summary.categoryBreakdown,
                            currencySymbol: symbol,
                            locale: locale,
                          ),
                        ],
                      );
                    },
                  ),
                  txAsync.when(
                    loading: () => const WbLoadingState(),
                    error: (err, _) => WbErrorState(message: err.toString()),
                    data: (transactions) {
                      if (transactions.isEmpty) {
                        return WbEmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No matching expenses',
                          subtitle:
                              'Try broadening your date range, category, or search term.',
                          actionLabel: 'Reset Filters',
                          onAction: () {
                            _searchController.clear();
                            filterNotifier.reset();
                          },
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        itemCount: transactions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = transactions[index];
                          final catColor = Color(item.category.colorValue);
                          final title = (item.expense.description != null &&
                                  item.expense.description!.isNotEmpty)
                              ? item.expense.description!
                              : item.category.name;

                          return WbCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            onTap: () => ExpenseEditSheet.show(context, item),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: catColor.withValues(alpha: 0.13),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    IconMapper.fromKey(item.category.iconKey),
                                    color: catColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.category.name} • ${AppDateUtils.formatFriendlyDate(item.expense.transactionDate)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  CurrencyFormatter.formatPaise(
                                    item.expense.amountPaise,
                                    symbol: symbol,
                                    locale: locale,
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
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

class _SegmentedModeSwitcher extends StatelessWidget {
  const _SegmentedModeSwitcher({
    required this.currentIndex,
    required this.onChanged,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: [
          _ModeTab(
            label: 'Analytics',
            selected: currentIndex == 0,
            onTap: () => onChanged(0),
          ),
          _ModeTab(
            label: 'History',
            selected: currentIndex == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _InsightHighlightCard extends StatelessWidget {
  const _InsightHighlightCard({
    required this.summary,
    required this.currencySymbol,
    required this.locale,
  });

  final AnalyticsSummary summary;
  final String currencySymbol;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final top = summary.categoryBreakdown.first;
    final activeDays = summary.dailyTrend.length;
    final dailyAvg = activeDays > 0 ? summary.totalPaise ~/ activeDays : 0;

    return WbCard(
      color: theme.brightness == Brightness.dark
          ? AppColors.darkSurfaceElevated
          : AppColors.softMint,
      borderColor: theme.brightness == Brightness.dark
          ? AppColors.darkOutline
          : AppColors.forestGreen.withValues(alpha: 0.14),
      hasShadow: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.forestGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.softAmber,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Top category: ${top.category.name} (${top.percentage.toStringAsFixed(0)}%)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Daily average across $activeDays active ${activeDays == 1 ? 'day' : 'days'}: ${CurrencyFormatter.formatPaise(dailyAvg, symbol: currencySymbol, locale: locale)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({
    required this.filter,
    required this.categories,
    required this.searchController,
    required this.onPresetSelected,
    required this.onCategorySelected,
    required this.onSearchChanged,
  });

  final ExpenseFilter filter;
  final List<Category> categories;
  final TextEditingController searchController;
  final ValueChanged<DateRangePreset> onPresetSelected;
  final ValueChanged<String?> onCategorySelected;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search notes or categories...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    )
                  : null,
            ),
            onChanged: onSearchChanged,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final preset in DateRangePreset.values) ...[
                  ChoiceChip(
                    label: Text(preset.label),
                    selected: filter.preset == preset,
                    onSelected: (_) => onPresetSelected(preset),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    label: const Text('All Categories'),
                    selected: filter.categoryId == null,
                    onSelected: (_) => onCategorySelected(null),
                  ),
                  const SizedBox(width: 8),
                  for (final cat in categories) ...[
                    ChoiceChip(
                      label: Text(cat.name),
                      selected: filter.categoryId == cat.id,
                      onSelected: (_) => onCategorySelected(cat.id),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String subtitle;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final useForest = highlight && !isDark;

    return WbCard(
      padding: const EdgeInsets.all(16),
      color: useForest ? AppColors.forestGreen : null,
      borderColor: useForest ? AppColors.forestGreen : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: useForest ? Colors.white.withValues(alpha: 0.78) : null,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: useForest ? Colors.white : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.labelSmall?.copyWith(
              color: useForest ? AppColors.softMint : null,
            ),
          ),
        ],
      ),
    );
  }
}
