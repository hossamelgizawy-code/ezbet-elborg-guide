import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/news_item.dart';
import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import 'entity_avatar.dart';
import 'news_editor_sheet.dart';

/// Compact rotating news/offers ticker strip placed just above the NavigationBar.
class NewsTickerBar extends StatefulWidget {
  const NewsTickerBar({super.key, required this.controller});

  final DirectoryController controller;

  @override
  State<NewsTickerBar> createState() => _NewsTickerBarState();
}

class _NewsTickerBarState extends State<NewsTickerBar> {
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final items = widget.controller.activeTickerNews;
      if (items.length <= 1) return;
      setState(() => _index = (_index + 1) % items.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.tickerEnabled) return const SizedBox.shrink();

    final items = c.activeTickerNews;
    if (items.isEmpty) return const SizedBox.shrink();
    final safeIdx = _index % items.length;
    final current = items[safeIdx];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badgeColor = current.type.badgeColor(theme.brightness);

    return Material(
      color: scheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => showNewsDetailSheet(context, controller: c, item: current),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
            ),
          ),
          child: Row(
            children: [
              if (current.imageUrl.trim().isNotEmpty) ...[
                EntityAvatar(
                  imageUrl: current.imageUrl,
                  fallbackIcon: current.type.icon,
                  accentColor: badgeColor,
                  size: 24,
                  borderRadius: 6,
                ),
                const SizedBox(width: 6),
              ],
              // Animated type badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(current.type.icon, size: 13, color: badgeColor),
                    const SizedBox(width: 4),
                    Text(
                      current.type.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Rotating headline
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.25),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Align(
                    key: ValueKey(current.id),
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      current.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              if (items.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '${safeIdx + 1}/${items.length}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (c.isAdminSignedIn)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: 'إدارة الأخبار والعروض',
                  onPressed: () => showNewsManagerSheet(context, controller: c),
                  icon: Icon(Icons.edit_note_rounded, size: 19, color: scheme.primary),
                )
              else
                Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showNewsDetailSheet(
  BuildContext context, {
  required DirectoryController controller,
  required NewsItem item,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final badgeColor = item.type.badgeColor(theme.brightness);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(item.type.icon, size: 14, color: badgeColor),
                        const SizedBox(width: 4),
                        Text(
                          item.type.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.zone != ServiceZone.national)
                    Chip(
                      label: Text(item.zone.label),
                      visualDensity: VisualDensity.compact,
                      labelStyle: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (item.imageUrl.trim().isNotEmpty) ...[
                    EntityAvatar(
                      imageUrl: item.imageUrl,
                      fallbackIcon: item.type.icon,
                      accentColor: badgeColor,
                      size: 60,
                      borderRadius: 14,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      item.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              if (item.body.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  item.body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ],
              if (item.hasPhone || item.cleanWhatsapp.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (item.hasPhone)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              LauncherHelper.callPhone(ctx, item.phone),
                          icon: const Icon(Icons.call_rounded),
                          label: const Text('اتصال'),
                        ),
                      ),
                    if (item.hasPhone && item.cleanWhatsapp.isNotEmpty)
                      const SizedBox(width: 10),
                    if (item.cleanWhatsapp.isNotEmpty)
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => LauncherHelper.openWhatsApp(
                            ctx,
                            item.cleanWhatsapp,
                            message: 'استفسار بخصوص: ${item.title}',
                          ),
                          icon: const Icon(Icons.chat_rounded),
                          label: const Text('واتساب'),
                        ),
                      ),
                  ],
                ),
              ],
              if (controller.isAdminSignedIn) ...[
                const Divider(height: 22),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showNewsManagerSheet(context, controller: controller);
                  },
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text('إدارة كل الأخبار والعروض'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
