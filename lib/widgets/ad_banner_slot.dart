import 'package:material_ui/material_ui.dart';

import '../models/news_item.dart';
import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import '../theme/app_theme.dart';
import 'entity_avatar.dart';
import 'lighthouse_watermark.dart';
import 'news_editor_sheet.dart';
import 'news_ticker_bar.dart';

/// Reserved commercial banner slot on the home screen.
///
/// Automatically showcases active `offer` / `opening` items from `/news`.
/// When no sponsor ads are published yet, it displays a polished house self-ad
/// inviting local businesses to advertise on the app via Call/WhatsApp.
class AdBannerSlot extends StatefulWidget {
  const AdBannerSlot({super.key, required this.controller});

  final DirectoryController controller;

  @override
  State<AdBannerSlot> createState() => _AdBannerSlotState();
}

class _AdBannerSlotState extends State<AdBannerSlot> {
  final PageController _pageCtrl = PageController();
  int _activeIndex = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ads = c.activeAdBanners;

    // Total slides: real ads when available, plus always keep a compact
    // self-promo slot when there are 0 ads (or as the final slide for sponsors).
    final totalSlides = ads.isEmpty ? 1 : ads.length + 1;
    final safeIndex = _activeIndex >= totalSlides ? 0 : _activeIndex;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.campaign_rounded,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'إعلانات وعروض',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (c.isAdminSignedIn)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => showNewsManagerSheet(context, controller: c),
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text(
                    'إدارة الإعلانات',
                    style: TextStyle(fontSize: 12),
                  ),
                )
              else if (ads.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'مساحة إعلانية',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 136,
            child: PageView.builder(
              controller: _pageCtrl,
              itemCount: totalSlides,
              onPageChanged: (idx) {
                if (mounted) setState(() => _activeIndex = idx);
              },
              itemBuilder: (context, index) {
                if (index < ads.length) {
                  return _SponsoredAdCard(
                    item: ads[index],
                    controller: c,
                  );
                }
                return _HousePromoCard(controller: c);
              },
            ),
          ),
          if (totalSlides > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < totalSlides; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: i == safeIndex ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == safeIndex
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SponsoredAdCard extends StatelessWidget {
  const _SponsoredAdCard({
    required this.item,
    required this.controller,
  });

  final NewsItem item;
  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badgeColor = item.type.badgeColor(theme.brightness);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: badgeColor.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: () => showNewsDetailSheet(
          context,
          controller: controller,
          item: item,
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: isDark
                  ? [
                      badgeColor.withValues(alpha: 0.22),
                      scheme.surfaceContainerHigh,
                    ]
                  : [
                      badgeColor.withValues(alpha: 0.12),
                      scheme.surface,
                    ],
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              EntityAvatar(
                imageUrl: item.imageUrl,
                fallbackIcon: item.type.icon,
                accentColor: badgeColor,
                size: 66,
                borderRadius: 16,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            item.type.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: badgeColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (item.zone != ServiceZone.national)
                          Flexible(
                            child: Text(
                              item.zone.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    if (item.body.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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
  }
}

class _HousePromoCard extends StatelessWidget {
  const _HousePromoCard({required this.controller});

  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: isDark
                ? const [Color(0xFF0E4D8A), Color(0xFF082744)]
                : const [AppTheme.primaryTeal, AppTheme.primaryTealLight],
          ),
        ),
        child: Stack(
          children: [
            const PositionedDirectional(
              end: -10,
              bottom: -16,
              child: LighthouseWatermark(
                size: 118,
                color: Colors.white,
                opacity: 0.14,
                showLightBeams: true,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'مساحة إعلانية • إعلان مؤقت',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أعلن عن نشاطك أو عروضك في ${controller.appName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'اوصل لأهالي عزبة البرج ورأس البر والشيخ ضرغام بسهولة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (controller.hasAdminWhatsApp)
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => LauncherHelper.openWhatsApp(
                              context,
                              controller.adminWhatsApp,
                              message:
                                  'السلام عليكم، أرغب في حجز مساحة إعلانية على تطبيق ${controller.appName}',
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.chat_rounded,
                                    size: 14,
                                    color: AppTheme.primaryTeal,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'احجز إعلانك واتساب',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryTeal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (controller.hasAdminWhatsApp &&
                          controller.hasAdminPhone)
                        const SizedBox(width: 8),
                      if (controller.hasAdminPhone)
                        Material(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => LauncherHelper.callPhone(
                              context,
                              controller.adminPhone,
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.call_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'اتصال',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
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
      ),
    );
  }
}
