import 'package:material_ui/material_ui.dart';

import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import 'entity_avatar.dart';
import 'service_editor_sheet.dart';

Future<void> showServiceDetailSheet(
  BuildContext context, {
  required ServiceItem item,
  required DirectoryController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ServiceDetailContent(item: item, controller: controller),
  );
}

class _ServiceDetailContent extends StatelessWidget {
  const _ServiceDetailContent({
    required this.item,
    required this.controller,
  });

  final ServiceItem item;
  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final currentItem = controller.allItems
            .where((e) => e.id == item.id)
            .firstOrNull ??
            item;
        final customCat =
            controller.customCategoryById(currentItem.customCategoryId);
        final catColor = customCat?.color ??
            controller.categoryColor(currentItem.category, theme.brightness);
        final catIcon =
            customCat?.icon ?? controller.categoryIcon(currentItem.category);
        final catTitle =
            customCat?.title ?? controller.categoryTitle(currentItem.category);
        final isFav = controller.isFavorite(currentItem.id);
        final isAdmin = controller.isAdminSignedIn;
        return _buildSheetBody(
          context,
          theme,
          scheme,
          catColor,
          catIcon,
          catTitle,
          currentItem,
          isFav,
          isAdmin,
        );
      },
    );
  }

  Widget _buildSheetBody(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    Color catColor,
    IconData catIcon,
    String catTitle,
    ServiceItem item,
    bool isFav,
    bool isAdmin,
  ) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(catIcon, size: 14, color: catColor),
                          const SizedBox(width: 4),
                          Text(
                            catTitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: catColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.subcategory.isNotEmpty)
                      Chip(
                        label: Text(item.subcategory),
                        visualDensity: VisualDensity.compact,
                        labelStyle: const TextStyle(fontSize: 12),
                      ),
                    if (item.zone != ServiceZone.national)
                      Chip(
                        avatar: Icon(
                          Icons.location_city_rounded,
                          size: 14,
                          color: scheme.primary,
                        ),
                        label: Text(item.zone.label),
                        visualDensity: VisualDensity.compact,
                        labelStyle: const TextStyle(fontSize: 12),
                      ),
                    if (item.verified)
                      Chip(
                        avatar: Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: scheme.primary,
                        ),
                        label: const Text('موثّق'),
                        visualDensity: VisualDensity.compact,
                        labelStyle: const TextStyle(fontSize: 12),
                      ),
                    if (!item.verified && !item.isCustom)
                      Chip(
                        label: const Text('بيانات تجريبية'),
                        visualDensity: VisualDensity.compact,
                        labelStyle: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (item.imageUrl.trim().isNotEmpty) ...[
                      EntityAvatar(
                        imageUrl: item.imageUrl,
                        fallbackIcon: item.category.icon,
                        accentColor: catColor,
                        size: 60,
                        borderRadius: 14,
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(
                        item.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      if (item.hasPhone) ...[
                        _InfoRow(
                          icon: Icons.call_rounded,
                          label: 'الهاتف',
                          value: item.phone,
                          isLtr: true,
                        ),
                        const Divider(height: 18),
                      ],
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: 'العنوان',
                        value: item.area,
                      ),
                      if (item.hours.isNotEmpty) ...[
                        const Divider(height: 18),
                        _InfoRow(
                          icon: Icons.access_time_rounded,
                          label: 'المواعيد',
                          value: item.hours,
                        ),
                      ],
                    ],
                  ),
                ),
                if (item.notes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    item.notes,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (item.hasPhone)
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                item.category == ServiceCategory.emergency
                                    ? scheme.error
                                    : scheme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () =>
                              LauncherHelper.callPhone(context, item.phone),
                          icon: const Icon(Icons.call_rounded),
                          label: const Text(
                            'اتصال مباشر',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => LauncherHelper.openMaps(
                            context,
                            item.name,
                            item.area,
                            mapUrl: item.mapUrl,
                          ),
                          icon: Icon(
                            item.hasExactMapPin
                                ? Icons.pin_drop_rounded
                                : Icons.map_outlined,
                          ),
                          label: Text(
                            item.hasExactMapPin
                                ? 'افتح الموقع الدقيق على الخريطة'
                                : 'عرض الموقع على الخريطة',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    if (item.cleanWhatsapp.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => LauncherHelper.openWhatsApp(
                            context,
                            item.cleanWhatsapp,
                          ),
                          icon: const Icon(Icons.chat_rounded),
                          label: const Text(
                            'واتساب',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final added = await controller.toggleFavorite(item.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? 'تم الحفظ في المفضلة'
                                        : 'تمت الإزالة من المفضلة',
                                  ),
                                ),
                              );
                          }
                        },
                        icon: Icon(
                          isFav
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                        ),
                        label: Text(isFav ? 'محفوظ بالمفضلة' : 'حفظ'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => LauncherHelper.copyText(
                          context,
                          item.shareSummary,
                          message: 'تم نسخ بيانات الخدمة للمشاركة',
                        ),
                        icon: const Icon(Icons.share_rounded),
                        label: const Text('نسخ للمشاركة'),
                      ),
                    ),
                  ],
                ),
                if (item.category != ServiceCategory.emergency) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => LauncherHelper.openMaps(
                      context,
                      item.name,
                      item.area,
                      mapUrl: item.mapUrl,
                    ),
                    icon: Icon(
                      item.hasExactMapPin
                          ? Icons.pin_drop_rounded
                          : Icons.map_outlined,
                    ),
                    label: Text(
                      item.hasExactMapPin
                          ? 'افتح الموقع الدقيق على خرائط Google'
                          : 'عرض الموقع على خرائط Google',
                    ),
                  ),
                ],
                if (isAdmin) ...[
                  const Divider(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => showServiceEditorSheet(
                            context,
                            controller: controller,
                            existing: item,
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('تعديل البيانات'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: scheme.error,
                            side: BorderSide(
                              color: scheme.error.withValues(alpha: 0.5),
                            ),
                          ),
                          onPressed: () async {
                            final deleted = await confirmAndDeleteService(
                              context,
                              controller: controller,
                              item: item,
                            );
                            if (deleted && context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('حذف'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLtr = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLtr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            textDirection: isLtr ? TextDirection.ltr : TextDirection.rtl,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
