import 'package:material_ui/material_ui.dart';

import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import '../theme/app_theme.dart';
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
    final gridCats = ServiceCategoryMeta.homeGrid;
    final placesCount = controller.countForCategory(ServiceCategory.places);
    final placesColor = ServiceCategory.places.accentColor(theme.brightness);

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
              Text(
                'اتصال فوري بالطوارئ',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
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

        // 4x3 Balanced Categories Grid
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'المهن والخدمات',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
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
            itemCount: gridCats.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final cat = gridCats[index];
              final color = cat.accentColor(theme.brightness);
              final count = controller.countForCategory(cat);
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onOpenCategory(cat),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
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
                              child: Icon(cat.icon, color: color, size: 22),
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
                        const SizedBox(height: 8),
                        Text(
                          cat.shortTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 10),

        // Paired bottom tiles for Cafes and Places & Landmarks (keeps grid 100% symmetrical)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _PairedBannerCard(
                  category: ServiceCategory.cafes,
                  count: controller.countForCategory(ServiceCategory.cafes),
                  color: ServiceCategory.cafes.accentColor(theme.brightness),
                  onTap: () => onOpenCategory(ServiceCategory.cafes),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PairedBannerCard(
                  category: ServiceCategory.places,
                  count: placesCount,
                  color: placesColor,
                  onTap: () => onOpenCategory(ServiceCategory.places),
                ),
              ),
            ],
          ),
        ),

        if (controller.activeCustomCategories.isNotEmpty) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (var i = 0; i < controller.activeCustomCategories.length; i++) ...[
                  () {
                    final cc = controller.activeCustomCategories[i];
                    final count = controller.countForCustomCategory(cc.id);
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onOpenCustomCategory?.call(cc.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: cc.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(cc.icon, color: cc.color, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cc.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      cc.subtitle.isNotEmpty
                                          ? '${cc.subtitle} • $count مسجّل'
                                          : '$count مسجّل',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_left_rounded,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }(),
                  if (i < controller.activeCustomCategories.length - 1)
                    const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 22),

        // Featured Verified Local Services
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'أبرز خدمات ومعالم المدينة',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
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

class _PairedBannerCard extends StatelessWidget {
  const _PairedBannerCard({
    required this.category,
    required this.count,
    required this.color,
    required this.onTap,
  });

  final ServiceCategory category;
  final int count;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(category.icon, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.shortTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$count مسجّل',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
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
