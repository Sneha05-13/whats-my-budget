import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/dashboard_summary.dart';

class MonthlyOverviewCard extends StatelessWidget {
  const MonthlyOverviewCard({
    super.key,
    required this.summary,
    required this.currencySymbol,
    required this.locale,
    required this.onQuickAddTap,
    required this.onSetBudgetTap,
  });

  final DashboardSummary summary;
  final String currencySymbol;
  final String locale;
  final VoidCallback onQuickAddTap;
  final VoidCallback onSetBudgetTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final totalFormatted = CurrencyFormatter.formatPaise(
      summary.totalSpentPaise,
      symbol: currencySymbol,
      locale: locale,
    );

    final deltaBadge = _buildDeltaBadge(
      summary.totalSpentPaise,
      summary.previousMonthSpentPaise,
    );

    final unpaidBillsFormatted = CurrencyFormatter.formatPaise(
      summary.dueBillsTotalPaise,
      symbol: currencySymbol,
      locale: locale,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.forestGreen,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.forestGreen.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Subtle architectural circles for depth without noisy gradients.
            Positioned(
              right: -36,
              top: -42,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.045),
                ),
              ),
            ),
            Positioned(
              right: 32,
              top: 26,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.03),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Monthly Spending',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      ?deltaBadge,
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                    child: Text(
                      totalFormatted,
                      key: ValueKey<String>(
                        '${summary.selectedMonth.year}-${summary.selectedMonth.month}-$totalFormatted',
                      ),
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (summary.hasBudget) ...[
                    _BudgetProgressSection(
                      summary: summary,
                      currencySymbol: currencySymbol,
                      locale: locale,
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.track_changes_rounded,
                            size: 18,
                            color: AppColors.softAmber,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Set a monthly budget to track remaining spend.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: onSetBudgetTap,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.softAmber,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Set',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _InnerMetricTile(
                          label: 'Transactions',
                          value: '${summary.transactionCount}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _InnerMetricTile(
                          label: 'Pending Bills',
                          value: unpaidBillsFormatted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onQuickAddTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.softAmber,
                        foregroundColor: AppColors.primaryText,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.bolt_rounded, size: 20),
                      label: const Text(
                        '3-Tap Quick Add',
                        style: TextStyle(fontWeight: FontWeight.w700),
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

  Widget? _buildDeltaBadge(int curr, int prev) {
    if (prev == 0 && curr == 0) return null;
    if (prev == 0) {
      return _StatusChip(
        text: 'New activity',
        color: AppColors.softMint,
        bgColor: Colors.white.withValues(alpha: 0.12),
      );
    }
    final diff = curr - prev;
    final pct = ((diff.abs() / prev) * 100).round();
    if (diff == 0) {
      return _StatusChip(
        text: 'Even vs last mo',
        color: AppColors.softMint,
        bgColor: Colors.white.withValues(alpha: 0.12),
      );
    }
    final isHigher = diff > 0;
    return _StatusChip(
      text: '${isHigher ? '↑' : '↓'} $pct% vs last mo',
      color: isHigher ? AppColors.softAmber : AppColors.softMint,
      bgColor: Colors.white.withValues(alpha: 0.12),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.text,
    required this.color,
    required this.bgColor,
  });

  final String text;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InnerMetricTile extends StatelessWidget {
  const _InnerMetricTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetProgressSection extends StatelessWidget {
  const _BudgetProgressSection({
    required this.summary,
    required this.currencySymbol,
    required this.locale,
  });

  final DashboardSummary summary;
  final String currencySymbol;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final remaining = summary.remainingBudgetPaise ?? 0;
    final isOver = summary.isOverBudget;
    final remainingText = CurrencyFormatter.formatPaise(
      remaining.abs(),
      symbol: currencySymbol,
      locale: locale,
    );
    final budgetText = CurrencyFormatter.formatPaise(
      summary.monthlyBudgetPaise,
      symbol: currencySymbol,
      locale: locale,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isOver
                    ? 'Over budget by $remainingText'
                    : '$remainingText remaining',
                style: TextStyle(
                  color: isOver ? const Color(0xFFFFB5AC) : AppColors.softMint,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Budget $budgetText',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: summary.budgetProgress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver ? const Color(0xFFFF8C7E) : AppColors.softAmber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
