import 'package:material_ui/material_ui.dart';

import '../models/custom_category.dart';
import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import 'entity_avatar.dart';

class ServiceCard extends StatelessWidget {
  const ServiceCard({
    super.key,
    required this.item,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
    this.customCategory,
    this.categoryTitle,
    this.categoryIcon,
    this.categoryColor,
    this.onEdit,
    this.onDelete,
  });

  final ServiceItem item;
  final CustomCategoryItem? customCategory;
  final String? categoryTitle;
  final IconData? categoryIcon;
  final Color? categoryColor;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final catColor = customCategory?.color ??
        categoryColor ??
        item.category.accentColor(theme.brightness);
    final catIcon = customCategory?.icon ?? categoryIcon ?? item.category.icon;
    final catTitle =
        customCategory?.title ?? categoryTitle ?? item.category.title;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badges + Favorite button
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: catColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(catIcon, size: 13, color: catColor),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  catTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: catColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.subcategory.isNotEmpty)
                          Text(
                            item.subcategory,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (item.zone != ServiceZone.national)
                          _StatusChip(
                            label: item.zone.label,
                            color: scheme.primary,
                          ),
                        if (item.is24h)
                          _StatusChip(
                            label: '24 ساعة',
                            color: theme.brightness == Brightness.dark
                                ? const Color(0xFF4ADE80)
                                : const Color(0xFF15803D),
                          ),
                        if (!item.verified && !item.isCustom)
                          _StatusChip(
                            label: 'تجريبي',
                            color: scheme.onSurfaceVariant,
                          ),
                        if (onEdit != null && item.sortOrder > 0)
                          _StatusChip(
                            label: 'ترتيب #${item.sortOrder}',
                            color: const Color(0xFFD97706),
                          ),
                        if (item.verified)
                          Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: scheme.primary,
                          ),
                      ],
                    ),
                  ),
                  if (onEdit != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'تعديل البيانات',
                      onPressed: onEdit,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color: scheme.primary,
                      ),
                    ),
                  if (onDelete != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'حذف الخدمة',
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: scheme.error,
                      ),
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: isFavorite ? 'إزالة من المفضلة' : 'حفظ في المفضلة',
                    onPressed: onToggleFavorite,
                    icon: Icon(
                      isFavorite
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: isFavorite
                          ? const Color(0xFFD97706)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (item.imageUrl.trim().isNotEmpty) ...[
                    EntityAvatar(
                      imageUrl: item.imageUrl,
                      fallbackIcon: item.category.icon,
                      accentColor: catColor,
                      size: 48,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                item.area,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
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
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              // Quick Action Row
              Row(
                children: [
                  if (item.hasPhone)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            item.category == ServiceCategory.emergency
                                ? scheme.error
                                : scheme.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () =>
                          LauncherHelper.callPhone(context, item.phone),
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: Text(
                        item.phone,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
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
                        size: 16,
                      ),
                      label: Text(
                        item.hasExactMapPin
                            ? 'الموقع الدقيق'
                            : 'عرض على الخريطة',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (item.cleanWhatsapp.isNotEmpty) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.brightness == Brightness.dark
                            ? const Color(0xFF4ADE80)
                            : const Color(0xFF15803D),
                        side: BorderSide(
                          color: (theme.brightness == Brightness.dark
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF15803D))
                              .withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => LauncherHelper.openWhatsApp(
                        context,
                        item.cleanWhatsapp,
                      ),
                      icon: const Icon(Icons.chat_rounded, size: 15),
                      label: const Text('واتساب', style: TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (item.hasPhone)
                    IconButton.outlined(
                      style: IconButton.styleFrom(
                        minimumSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      tooltip: 'نسخ الرقم',
                      onPressed: () => LauncherHelper.copyText(
                        context,
                        item.phone,
                        message: 'تم نسخ الرقم: ${item.phone}',
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                    )
                  else
                    IconButton.outlined(
                      style: IconButton.styleFrom(
                        minimumSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      tooltip: 'نسخ البيانات',
                      onPressed: () => LauncherHelper.copyText(
                        context,
                        item.shareSummary,
                        message: 'تم نسخ بيانات المكان',
                      ),
                      icon: const Icon(Icons.share_rounded, size: 16),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
