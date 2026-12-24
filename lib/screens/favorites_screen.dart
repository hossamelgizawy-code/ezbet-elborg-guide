import 'package:material_ui/material_ui.dart';

import '../state/directory_controller.dart';
import '../widgets/service_card.dart';
import '../widgets/service_detail_sheet.dart';
import '../widgets/service_editor_sheet.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.controller});

  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = controller.favoriteItems;

    return Column(
      children: [
        Material(
          color: theme.appBarTheme.backgroundColor,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الأرقام المحفوظة',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'متاحة دائماً على جهازك حتى بدون إنترنت',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (items.isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('مسح المفضلة؟'),
                            content: const Text(
                              'هل تريد إزالة جميع الأرقام المحفوظة من قائمة المفضلة؟',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('إلغاء'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('مسح الكل'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) await controller.clearFavorites();
                      },
                      child: Text(
                        'مسح الكل',
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_border_rounded,
                          size: 56,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لا توجد أرقام محفوظة بعد',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'اضغط على النجمة بجانب أي طبيب أو مطعم أو جهة مهمة للوصول إليها بسرعة من هنا.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ServiceCard(
                      item: item,
                      customCategory:
                          controller.customCategoryById(item.customCategoryId),
                      categoryTitle: controller.categoryTitle(item.category),
                      categoryIcon: controller.categoryIcon(item.category),
                      categoryColor: controller.categoryColor(
                        item.category,
                        theme.brightness,
                      ),
                      isFavorite: true,
                      onTap: () => showServiceDetailSheet(
                        context,
                        item: item,
                        controller: controller,
                      ),
                      onToggleFavorite: () => controller.toggleFavorite(item.id),
                      onEdit: controller.isAdminSignedIn
                          ? () => showServiceEditorSheet(
                              context,
                              controller: controller,
                              existing: item,
                            )
                          : null,
                      onDelete: controller.isAdminSignedIn
                          ? () => confirmAndDeleteService(
                              context,
                              controller: controller,
                              item: item,
                            )
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
