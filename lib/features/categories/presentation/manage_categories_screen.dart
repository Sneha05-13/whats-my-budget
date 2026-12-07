import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/category.dart';

class ManageCategoriesScreen extends ConsumerWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(allCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCategoryDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category'),
      ),
      body: WbResponsiveBody(
        child: categoriesAsync.when(
        loading: () => const WbLoadingState(),
        error: (err, _) => WbErrorState(message: err.toString()),
        data: (categories) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final color = Color(cat.colorValue);
              return WbCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        IconMapper.fromKey(cat.iconKey),
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            cat.isDefault ? 'Default category' : 'Custom',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: cat.isActive,
                      onChanged: (active) async {
                        await ref
                            .read(categoryRepositoryProvider)
                            .setCategoryActive(cat.id, active);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      ),
    );
  }

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameController = TextEditingController();
    var selectedIcon = IconMapper.availableKeys.first;
    var selectedColor = AppColors.chartPalette.first.toARGB32();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Add Category'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Category Name',
                        hintText: 'e.g. Subscriptions',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Icon',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: IconMapper.availableKeys.map((key) {
                        final isSelected = key == selectedIcon;
                        return InkWell(
                          onTap: () => setState(() => selectedIcon = key),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Color(selectedColor).withValues(alpha: 0.2)
                                  : null,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? Color(selectedColor)
                                    : Theme.of(ctx).colorScheme.outline,
                              ),
                            ),
                            child: Icon(
                              IconMapper.fromKey(key),
                              size: 20,
                              color: isSelected ? Color(selectedColor) : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Color',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppColors.chartPalette.map((c) {
                        final val = c.toARGB32();
                        final isSelected = val == selectedColor;
                        return GestureDetector(
                          onTap: () => setState(() => selectedColor = val),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: Theme.of(ctx).colorScheme.onSurface,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    if (created == true) {
      final existing = await ref.read(allCategoriesProvider.future);
      await ref.read(categoryRepositoryProvider).upsertCategory(
            Category(
              id: 'cat_${const Uuid().v4()}',
              name: nameController.text.trim(),
              iconKey: selectedIcon,
              colorValue: selectedColor,
              categoryType: CategoryType.both,
              isDefault: false,
              isActive: true,
              sortOrder: existing.length + 1,
            ),
          );
    }
  }
}
