import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/currency_formatter.dart';

/// Predefined amount chips for 1-tap amount selection.
class AmountChipGrid extends StatelessWidget {
  const AmountChipGrid({
    super.key,
    required this.currencySymbol,
    required this.locale,
    required this.selectedPaise,
    required this.onAmountSelected,
  });

  final String currencySymbol;
  final String locale;
  final int? selectedPaise;
  final ValueChanged<int> onAmountSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 6 : 3;
        const spacing = 10.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: AppConstants.quickAddMajorAmounts.map((majorAmount) {
            final amountPaise = majorAmount * 100;
            final isSelected = selectedPaise == amountPaise;
            final label = CurrencyFormatter.formatPaise(
              amountPaise,
              symbol: currencySymbol,
              locale: locale,
            );

            return SizedBox(
              width: itemWidth,
              height: 54,
              child: AnimatedScale(
                scale: isSelected ? 1.03 : 1.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                child: InkWell(
                onTap: () => onAmountSelected(amountPaise),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      width: isSelected ? 1.8 : 1,
                    ),
                    boxShadow: !isDark
                        ? [
                            BoxShadow(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                      .withValues(alpha: 0.22)
                                  : Colors.black.withValues(alpha: 0.025),
                              blurRadius: isSelected ? 12 : 6,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isSelected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
            );
          }).toList(growable: false),
        );
      },
    );
  }
}
