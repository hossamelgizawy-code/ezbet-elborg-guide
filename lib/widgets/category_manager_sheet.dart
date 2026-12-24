import 'package:material_ui/material_ui.dart';

import '../models/custom_category.dart';
import '../models/service_item.dart';
import '../services/cloud_directory_service.dart';
import '../state/directory_controller.dart';

Future<void> showCategoryManagerSheet(
  BuildContext context, {
  required DirectoryController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CategoryManagerContent(controller: controller),
  );
}

Future<void> showCategoryEditorSheet(
  BuildContext context, {
  required DirectoryController controller,
  CustomCategoryItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CategoryEditorContent(
      controller: controller,
      existing: existing,
    ),
  );
}

Future<void> showBuiltinCategoryEditorSheet(
  BuildContext context, {
  required DirectoryController controller,
  required ServiceCategory category,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _BuiltinCategoryEditorContent(
      controller: controller,
      category: category,
    ),
  );
}

class _CategoryManagerContent extends StatefulWidget {
  const _CategoryManagerContent({required this.controller});

  final DirectoryController controller;

  @override
  State<_CategoryManagerContent> createState() =>
      _CategoryManagerContentState();
}

class _CategoryManagerContentState extends State<_CategoryManagerContent> {
  int _tab = 0; // 0 = custom added, 1 = built-in defaults

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final customItems = c.allCustomCategories;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.82,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'إدارة المجالات والمهن',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => showCategoryEditorSheet(
                          context,
                          controller: c,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('مجال جديد'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'أضف أي مهنة جديدة أو عدّل أسماء الأقسام الأساسية الموجودة من البداية — التعديل يظهر فوراً بنفس حجم الأيقونات.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                        label: Text('المضافة (${customItems.length})'),
                      ),
                      const ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.edit_outlined, size: 18),
                        label: Text('الأساسية (17)'),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (sel) =>
                        setState(() => _tab = sel.first),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: _tab == 0
                        ? _buildCustomList(context, c, customItems, scheme)
                        : _buildBuiltinList(context, c, theme, scheme),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomList(
    BuildContext context,
    DirectoryController c,
    List<CustomCategoryItem> items,
    ColorScheme scheme,
  ) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          'لم تُضف مجالات مخصصة بعد.\nاضغط «مجال جديد» لإضافة أول مهنة.',
          style: TextStyle(color: scheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      );
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final cat = items[i];
        final count = c.countForCustomCategory(cat.id);
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cat.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(cat.icon, color: cat.color),
            ),
            title: Text(
              cat.title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                decoration: cat.active ? null : TextDecoration.lineThrough,
              ),
            ),
            subtitle: Text(
              '$count خدمة مسجّلة${cat.active ? "" : " (مخفي)"}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'تعديل',
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: scheme.primary,
                  ),
                  onPressed: () => showCategoryEditorSheet(
                    context,
                    controller: c,
                    existing: cat,
                  ),
                ),
                IconButton(
                  tooltip: 'حذف',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: scheme.error,
                  ),
                  onPressed: () async {
                    try {
                      await c.deleteCustomCategoryOnline(cat.id);
                    } on CloudOperationException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBuiltinList(
    BuildContext context,
    DirectoryController c,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final cats = ServiceCategory.values;
    return ListView.separated(
      itemCount: cats.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final cat = cats[i];
        final ov = c.builtinCategoryOverride(cat);
        final isCustomized = ov != null;
        final isVisible = c.isBuiltinCategoryVisible(cat);
        final color = c.categoryColor(cat, theme.brightness);
        final icon = c.categoryIcon(cat);
        final count = c.countForCategory(cat);

        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color),
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    c.categoryTitle(cat),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: isVisible ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ),
                if (isCustomized) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'معدّل',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            subtitle: Text(
              'المختصر: ${c.categoryShortTitle(cat)} • $count خدمة${isVisible ? "" : " (مخفي)"}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'تعديل الاسم والأيقونة',
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: scheme.primary,
                  ),
                  onPressed: () => showBuiltinCategoryEditorSheet(
                    context,
                    controller: c,
                    category: cat,
                  ),
                ),
                if (isCustomized)
                  IconButton(
                    tooltip: 'استعادة الأصل',
                    icon: Icon(
                      Icons.restore_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    onPressed: () async {
                      try {
                        await c.deleteCustomCategoryOnline(
                          builtinCategoryDocId(cat.id),
                        );
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                'تمت استعادة الاسم الأصلي «${cat.title}»',
                              ),
                            ),
                          );
                        }
                      } on CloudOperationException catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                      }
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BuiltinCategoryEditorContent extends StatefulWidget {
  const _BuiltinCategoryEditorContent({
    required this.controller,
    required this.category,
  });

  final DirectoryController controller;
  final ServiceCategory category;

  @override
  State<_BuiltinCategoryEditorContent> createState() =>
      _BuiltinCategoryEditorContentState();
}

class _BuiltinCategoryEditorContentState
    extends State<_BuiltinCategoryEditorContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _shortCtrl;
  late final TextEditingController _subCtrl;
  late String _iconKey; // 'category' keeps original default icon
  late String _colorHex;
  late bool _active;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    final cat = widget.category;
    final ov = c.builtinCategoryOverride(cat);
    _titleCtrl = TextEditingController(text: c.categoryTitle(cat));
    _shortCtrl = TextEditingController(text: c.categoryShortTitle(cat));
    _subCtrl = TextEditingController(text: c.categorySubtitle(cat));
    _iconKey = ov?.iconKey ?? 'category';
    _colorHex = ov?.colorHex ?? colorToHex(cat.accentColor(Brightness.light));
    _active = ov?.active ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _shortCtrl.dispose();
    _subCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });

    final cat = widget.category;
    final ov = widget.controller.builtinCategoryOverride(cat);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final title = _titleCtrl.text.trim();
    final shortRaw = _shortCtrl.text.trim().isEmpty
        ? title
        : _shortCtrl.text.trim();
    final shortTitle =
        shortRaw.length > 30 ? shortRaw.substring(0, 30) : shortRaw;

    final item = CustomCategoryItem(
      id: builtinCategoryDocId(cat.id),
      title: title,
      shortTitle: shortTitle,
      subtitle: _subCtrl.text.trim(),
      iconKey: _iconKey,
      colorHex: _colorHex,
      active: _active,
      createdAt: ov?.createdAt ?? nowIso,
    );

    try {
      await widget.controller.saveCustomCategoryOnline(item);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('تم حفظ التعديل على «$title»')),
        );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  Future<void> _reset() async {
    final cat = widget.category;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      await widget.controller
          .deleteCustomCategoryOnline(builtinCategoryDocId(cat.id));
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('تمت استعادة الاسم الأصلي «${cat.title}»')),
        );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final hasOverride = widget.controller.builtinCategoryOverride(cat) != null;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final selectedColor = parseHexColor(_colorHex);
    final defaultHex = colorToHex(cat.accentColor(Brightness.light));

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تعديل القسم الأساسي',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الاسم الأصلي: ${cat.title}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'اسم القسم الجديد *',
                    hintText: 'مثال: عيادات وأطباء',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _shortCtrl,
                  maxLength: 30,
                  decoration: const InputDecoration(
                    labelText: 'الاسم المختصر تحت الأيقونة في الرئيسية',
                    hintText: 'مثال: أطباء',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _subCtrl,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'وصف قصير (اختياري)',
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'الأيقونة (اختياري)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // Default original built-in icon chip
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _iconKey = 'category'),
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: _iconKey == 'category'
                              ? selectedColor.withValues(alpha: 0.18)
                              : scheme.surfaceContainerHighest.withValues(
                                  alpha: 0.5,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _iconKey == 'category'
                                ? selectedColor
                                : Colors.transparent,
                            width: 1.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cat.icon,
                              size: 20,
                              color: _iconKey == 'category'
                                  ? selectedColor
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'الأصلية',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _iconKey == 'category'
                                    ? selectedColor
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (final entry in kCustomCategoryIcons.entries)
                      if (entry.key != 'category')
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _iconKey = entry.key),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: _iconKey == entry.key
                                  ? selectedColor.withValues(alpha: 0.18)
                                  : scheme.surfaceContainerHighest.withValues(
                                      alpha: 0.5,
                                    ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _iconKey == entry.key
                                    ? selectedColor
                                    : Colors.transparent,
                                width: 1.8,
                              ),
                            ),
                            child: Icon(
                              entry.value,
                              color: _iconKey == entry.key
                                  ? selectedColor
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'اللون (اختياري)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    for (final hex in {defaultHex, ...kCustomCategoryColors})
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() => _colorHex = hex),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: parseHexColor(hex),
                            shape: BoxShape.circle,
                            border: _colorHex.toUpperCase() == hex.toUpperCase()
                                ? Border.all(color: scheme.onSurface, width: 2.5)
                                : null,
                          ),
                          child: _colorHex.toUpperCase() == hex.toUpperCase()
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار القسم في الرئيسية'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _error,
                      style: TextStyle(color: scheme.error, fontSize: 12.5),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: const Text('حفظ التعديلات'),
                ),
                if (hasOverride) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _reset,
                    icon: const Icon(Icons.restore_rounded),
                    label: const Text('استعادة الاسم والشكل الأصلي'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryEditorContent extends StatefulWidget {
  const _CategoryEditorContent({required this.controller, this.existing});

  final DirectoryController controller;
  final CustomCategoryItem? existing;

  @override
  State<_CategoryEditorContent> createState() => _CategoryEditorContentState();
}

class _CategoryEditorContentState extends State<_CategoryEditorContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _shortCtrl;
  late final TextEditingController _subCtrl;
  late String _iconKey;
  late String _colorHex;
  late bool _active;
  bool _saving = false;
  String _error = '';

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _shortCtrl = TextEditingController(text: e?.shortTitle ?? '');
    _subCtrl = TextEditingController(text: e?.subtitle ?? '');
    _iconKey = e?.iconKey ?? 'build';
    _colorHex = e?.colorHex ?? kCustomCategoryColors.first;
    _active = e?.active ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _shortCtrl.dispose();
    _subCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final title = _titleCtrl.text.trim();
    final shortTitle =
        _shortCtrl.text.trim().isEmpty ? title : _shortCtrl.text.trim();
    final item = CustomCategoryItem(
      id: widget.existing?.id ?? 'cat-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      shortTitle: shortTitle.length > 30 ? shortTitle.substring(0, 30) : shortTitle,
      subtitle: _subCtrl.text.trim(),
      iconKey: _iconKey,
      colorHex: _colorHex,
      active: _active,
      createdAt: widget.existing?.createdAt ?? nowIso,
    );

    try {
      await widget.controller.saveCustomCategoryOnline(item);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'تم تحديث المجال «${item.title}»'
                  : 'تمت إضافة المجال «${item.title}» للجميع فوراً',
            ),
          ),
        );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final selectedColor = parseHexColor(_colorHex);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'تعديل المجال / المهنة' : 'إضافة مجال أو مهنة جديدة',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'اسم المجال أو المهنة *',
                    hintText: 'مثال: ورش وميكانيكا سيارات',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _shortCtrl,
                  maxLength: 30,
                  decoration: const InputDecoration(
                    labelText: 'اسم مختصر للبطاقة (اختياري)',
                    hintText: 'مثال: سيارات',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _subCtrl,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'وصف قصير (اختياري)',
                    hintText: 'مثال: ميكانيكا، كهرباء سيارات، كاوتش',
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'اختر الأيقونة',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kCustomCategoryIcons.entries.map((entry) {
                    final selected = entry.key == _iconKey;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _iconKey = entry.key),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: selected
                              ? selectedColor.withValues(alpha: 0.18)
                              : scheme.surfaceContainerHighest.withValues(
                                  alpha: 0.5,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? selectedColor : Colors.transparent,
                            width: 1.8,
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          color: selected
                              ? selectedColor
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text(
                  'اختر اللون',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: kCustomCategoryColors.map((hex) {
                    final color = parseHexColor(hex);
                    final selected = hex == _colorHex;
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() => _colorHex = hex),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: scheme.onSurface, width: 2.5)
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار المجال للمستخدمين الآن'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _error,
                      style: TextStyle(color: scheme.error, fontSize: 12.5),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(_isEditing ? 'حفظ التعديلات' : 'إضافة المجال الآن'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
