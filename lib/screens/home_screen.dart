import 'package:material_ui/material_ui.dart';

import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/category_manager_sheet.dart';
import '../widgets/lighthouse_watermark.dart';
import '../widgets/service_card.dart';
import '../widgets/service_detail_sheet.dart';
import '../widgets/service_editor_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenCategory,
    required this.onOpenSearch,
    this.onOpenCustomCategory,
  });

  final DirectoryController controller;
  final ValueChanged<ServiceCategory?> onOpenCategory;
  final ValueChanged<String>? onOpenCustomCategory;
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final builtinCats = controller.visibleBuiltinCategories;
    final customCats = controller.activeCustomCategories;
    final totalCats = builtinCats.length + customCats.length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Coastal Hero Header with subtle vector lighthouse watermark
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(26),
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: isDark
                    ? const [Color(0xFF0C4F8C), Color(0xFF092C4F)]
                    : const [AppTheme.primaryTeal, AppTheme.primaryTealLight],
              ),
            ),
            child: Stack(
              children: [
                const PositionedDirectional(
                  end: -14,
                  bottom: -18,
                  child: LighthouseWatermark(
                    size: 168,
                    color: Colors.white,
                    opacity: 0.13,
                    showLightBeams: true,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              alignment: Alignment.center,
                              child: const LighthouseWatermark(
                                size: 32,
                                color: Colors.white,
                              ),
                            ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.appName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            controller.appSubtitle,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: isDark ? 'الوضع الفاتح' : 'الوضع الداكن',
                      onPressed: controller.toggleDarkMode,
                      icon: Icon(
                        isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Material(
                  color: isDark ? const Color(0xFF132429) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onOpenSearch,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ابحث عن طبيب، صنايعي، صيدلية، معدية، مطعم أو مكان...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Separate Zone / Town Selector
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _HeaderZonePill(
                        label: 'الكل',
                        selected: controller.selectedZone == null,
                        onTap: () => controller.setZone(null),
                      ),
                      const SizedBox(width: 6),
                      for (final z in ServiceZoneMeta.selectableZones) ...[
                        _HeaderZonePill(
                          label: '${z.label} (${controller.countForZone(z)})',
                          selected: controller.selectedZone == z,
                          onTap: () => controller.setZone(z),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),

        // Emergency Quick-Dial Grid
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: scheme.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'اتصال فوري بالطوارئ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => onOpenCategory(ServiceCategory.emergency),
                child: const Text('كل الأرقام'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.emergencyQuickList.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.32,
            ),
            itemBuilder: (context, index) {
              final item = controller.emergencyQuickList[index];
              final shortLabel = _shortEmergencyLabel(item.id, item.name);
              return Material(
                color: scheme.error.withValues(alpha: isDark ? 0.16 : 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: scheme.error.withValues(alpha: 0.30),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => LauncherHelper.callPhone(context, item.phone),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        item.phone,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: scheme.error,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 22),

        // Unified 3-column Categories Grid (built-in + owner-added share identical tile size)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'المهن والخدمات',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (controller.isAdminSignedIn) ...[
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => showCategoryManagerSheet(
                    context,
                    controller: controller,
                  ),
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text(
                    'إدارة الأقسام',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Text(
                '${controller.allItems.length} خدمة ومكان',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCats,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              if (index < builtinCats.length) {
                final cat = builtinCats[index];
                return _CategoryGridTile(
                  label: controller.categoryShortTitle(cat),
                  icon: controller.categoryIcon(cat),
                  color: controller.categoryColor(cat, theme.brightness),
                  count: controller.countForCategory(cat),
                  onTap: () => onOpenCategory(cat),
                );
              }
              final cc = customCats[index - builtinCats.length];
              return _CategoryGridTile(
                label: cc.shortTitle.isNotEmpty ? cc.shortTitle : cc.title,
                icon: cc.icon,
                color: cc.color,
                count: controller.countForCustomCategory(cc.id),
                onTap: () => onOpenCustomCategory?.call(cc.id),
              );
            },
          ),
        ),

        const SizedBox(height: 20),

        // Reserved commercial ad / offer / house promo space
        AdBannerSlot(controller: controller),

        const SizedBox(height: 22),

        // Featured Verified Local Services
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'أبرز خدمات ومعالم المدينة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => onOpenCategory(null),
                child: const Text('عرض الكل'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final item in controller.featuredItems) ...[
                ServiceCard(
                  item: item,
                  customCategory:
                      controller.customCategoryById(item.customCategoryId),
                  categoryTitle: controller.categoryTitle(item.category),
                  categoryIcon: controller.categoryIcon(item.category),
                  categoryColor: controller.categoryColor(
                    item.category,
                    theme.brightness,
                  ),
                  isFavorite: controller.isFavorite(item.id),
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
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _shortEmergencyLabel(String id, String fallback) {
    switch (id) {
      case 'em-123':
        return 'الإسعاف';
      case 'em-122':
        return 'النجدة';
      case 'em-180':
        return 'المطافئ';
      case 'em-129':
        return 'الغاز';
      case 'em-121':
        return 'الكهرباء';
      case 'em-125':
        return 'المياه';
      default:
        return fallback;
    }
  }
}

class _CategoryGridTile extends StatelessWidget {
  const _CategoryGridTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  Positioned(
                    top: -4,
                    left: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: scheme.outlineVariant,
                        ),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderZonePill extends StatelessWidget {
  const _HeaderZonePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? Colors.white
          : Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppTheme.primaryTeal : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
