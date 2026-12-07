import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/add_expense_use_case.dart';
import '../domain/expense.dart';

class QuickAddState {
  const QuickAddState({
    this.selectedCategoryId,
    this.selectedPresetPaise,
    this.customAmountPaise,
    this.description = '',
    required this.transactionDate,
    this.isSaving = false,
    this.errorMessage,
  });

  final String? selectedCategoryId;
  final int? selectedPresetPaise;
  final int? customAmountPaise;
  final String description;
  final DateTime transactionDate;
  final bool isSaving;
  final String? errorMessage;

  int? get effectiveAmountPaise => customAmountPaise ?? selectedPresetPaise;

  bool get canSave =>
      selectedCategoryId != null &&
      effectiveAmountPaise != null &&
      effectiveAmountPaise! > 0 &&
      !isSaving;

  QuickAddState copyWith({
    String? selectedCategoryId,
    bool clearCategory = false,
    int? selectedPresetPaise,
    bool clearPresetAmount = false,
    int? customAmountPaise,
    bool clearCustomAmount = false,
    String? description,
    DateTime? transactionDate,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return QuickAddState(
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      selectedPresetPaise: clearPresetAmount
          ? null
          : (selectedPresetPaise ?? this.selectedPresetPaise),
      customAmountPaise: clearCustomAmount
          ? null
          : (customAmountPaise ?? this.customAmountPaise),
      description: description ?? this.description,
      transactionDate: transactionDate ?? this.transactionDate,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class QuickAddNotifier extends Notifier<QuickAddState> {
  @override
  QuickAddState build() {
    return QuickAddState(transactionDate: DateTime.now());
  }

  void selectCategory(String categoryId) {
    state = state.copyWith(
      selectedCategoryId: categoryId,
      clearError: true,
    );
  }

  void selectPresetAmount(int amountPaise) {
    state = state.copyWith(
      selectedPresetPaise: amountPaise,
      clearCustomAmount: true,
      clearError: true,
    );
  }

  void setCustomAmount(int? amountPaise) {
    state = state.copyWith(
      customAmountPaise: amountPaise,
      clearCustomAmount: amountPaise == null,
      clearPresetAmount: amountPaise != null,
      clearError: true,
    );
  }

  void setDescription(String value) {
    state = state.copyWith(description: value, clearError: true);
  }

  void setTransactionDate(DateTime date) {
    state = state.copyWith(transactionDate: date, clearError: true);
  }

  Future<Expense?> saveExpense() async {
    final categoryId = state.selectedCategoryId;
    final amountPaise = state.effectiveAmountPaise;

    if (categoryId == null) {
      state = state.copyWith(errorMessage: 'Select a category first.');
      return null;
    }
    if (amountPaise == null || amountPaise <= 0) {
      state = state.copyWith(
        errorMessage: 'Tap an amount or enter a custom amount.',
      );
      return null;
    }

    state = state.copyWith(isSaving: true, clearError: true);

    try {
      final useCase = ref.read(addExpenseUseCaseProvider);
      final isPreset = state.customAmountPaise == null;
      final saved = await useCase(
        AddExpenseParams(
          categoryId: categoryId,
          amountPaise: amountPaise,
          transactionDate: state.transactionDate,
          description: state.description,
          expenseType: isPreset ? ExpenseType.quick : ExpenseType.manual,
        ),
      );

      state = QuickAddState(transactionDate: DateTime.now());

      Future<void>(() async {
        try {
          final settings =
              await ref.read(settingsRepositoryProvider).getSettings();
          await ref
              .read(appNotificationSchedulerProvider)
              .syncWeeklySummary(settings);
        } catch (_) {}
      });

      return saved;
    } on AppException catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to save expense. Please try again.',
      );
      return null;
    }
  }
}

final quickAddProvider = NotifierProvider<QuickAddNotifier, QuickAddState>(
  QuickAddNotifier.new,
);
