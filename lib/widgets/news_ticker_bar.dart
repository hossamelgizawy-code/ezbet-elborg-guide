import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../models/news_item.dart';
import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import 'entity_avatar.dart';
import 'news_editor_sheet.dart';

/// Smooth continuous Arabic RTL marquee news/offers ticker strip placed just
/// above the NavigationBar.
///
/// Moves steadily from left to right so the beginning of each Arabic headline
/// enters first and every announcement can be read in full without tapping.
/// Touch-and-hold pauses scrolling; tapping any headline opens full details
/// with Call/WhatsApp actions.
class NewsTickerBar extends StatefulWidget {
  const NewsTickerBar({
    super.key,
    required this.controller,
    this.autoScroll = true,
  });

  final DirectoryController controller;

  /// Can be disabled in smoke tests that rely on `pumpAndSettle()`.
  final bool autoScroll;

  @override
  State<NewsTickerBar> createState() => _NewsTickerBarState();
}

class _NewsTickerBarState extends State<NewsTickerBar>
    with SingleTickerProviderStateMixin {
  static const double _pixelsPerSecond = 38.0;

  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _firstLoopKey = GlobalKey();

  Ticker? _ticker;
  Duration? _lastElapsed;
  double _offset = 0.0;
  double _loopWidth = 0.0;
  bool _isPaused = false;
  String _lastSignature = '';

  @override
  void initState() {
    super.initState();
    if (widget.autoScroll) {
      _ticker = createTicker(_onTick)..start();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureLoopWidth());
  }

  @override
  void didUpdateWidget(covariant NewsTickerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoScroll != oldWidget.autoScroll) {
      if (widget.autoScroll) {
        _lastElapsed = null;
        _ticker ??= createTicker(_onTick);
        if (!_ticker!.isActive) _ticker!.start();
      } else {
        _ticker?.stop();
      }
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _measureLoopWidth() {
    if (!mounted) return;
    final ctx = _firstLoopKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final w = box.size.width;
    if (w > 0 && (w - _loopWidth).abs() > 0.5) {
      _loopWidth = w;
      if (_offset >= _loopWidth && _loopWidth > 0) {
        _offset %= _loopWidth;
      }
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null || _isPaused || !_scrollCtrl.hasClients) return;

    if (_loopWidth <= 0) {
      _measureLoopWidth();
      return;
    }

    final dt = (elapsed - prev).inMicroseconds / 1000000.0;
    if (dt <= 0 || dt > 0.25) return;

    _offset += _pixelsPerSecond * dt;
    if (_offset >= _loopWidth) {
      _offset -= _loopWidth;
    }

    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    if (maxScroll > 0) {
      _scrollCtrl.jumpTo(_offset.clamp(0.0, maxScroll));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.tickerEnabled) return const SizedBox.shrink();

    final items = c.activeTickerNews;
    if (items.isEmpty) return const SizedBox.shrink();

    final sig = items.map((e) => '${e.id}:${e.title}:${e.type.id}').join('|');
    if (sig != _lastSignature) {
      _lastSignature = sig;
      _loopWidth = 0.0;
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureLoopWidth());
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
        ),
        child: Row(
          children: [
            // Scrolling marquee region (RTL: offset increasing moves content left -> right)
            Expanded(
              child: Listener(
                onPointerDown: (_) => _isPaused = true,
                onPointerUp: (_) {
                  _isPaused = false;
                  _lastElapsed = null;
                },
                onPointerCancel: (_) {
                  _isPaused = false;
                  _lastElapsed = null;
                },
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.035, 0.965, 1.0],
                  ).createShader(rect),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: SingleChildScrollView(
                      controller: _scrollCtrl,
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      child: Row(
                        children: [
                          KeyedSubtree(
                            key: _firstLoopKey,
                            child: _TickerSequence(
                              items: items,
                              controller: c,
                            ),
                          ),
                          // Duplicate sequence for seamless infinite looping
                          _TickerSequence(
                            items: items,
                            controller: c,
                          ),
                          // Extra copy ensures wide screens/tablets stay filled seamlessly
                          _TickerSequence(
                            items: items,
                            controller: c,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (c.isAdminSignedIn) ...[
              Container(
                width: 1,
                height: 22,
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                tooltip: 'إدارة الأخبار والعروض',
                onPressed: () => showNewsManagerSheet(context, controller: c),
                icon: Icon(
                  Icons.edit_note_rounded,
                  size: 20,
                  color: scheme.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TickerSequence extends StatelessWidget {
  const _TickerSequence({
    required this.items,
    required this.controller,
  });

  final List<NewsItem> items;
  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in items) ...[
          InkWell(
            onTap: () => showNewsDetailSheet(
              context,
              controller: controller,
              item: item,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.imageUrl.trim().isNotEmpty) ...[
                    EntityAvatar(
                      imageUrl: item.imageUrl,
                      fallbackIcon: item.type.icon,
                      accentColor: item.type.badgeColor(theme.brightness),
                      size: 24,
                      borderRadius: 6,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: item.type
                          .badgeColor(theme.brightness)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.type.icon,
                          size: 13,
                          color: item.type.badgeColor(theme.brightness),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.type.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: item.type.badgeColor(theme.brightness),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.title,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Subtle coastal diamond/dot separator between consecutive announcements
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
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
