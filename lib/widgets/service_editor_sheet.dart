import 'package:material_ui/material_ui.dart';

import '../models/service_item.dart';
import '../services/cloud_directory_service.dart';
import '../state/directory_controller.dart';
import 'category_manager_sheet.dart';
import 'image_input_field.dart';
import 'map_location_field.dart';

Future<bool> showServiceEditorSheet(
  BuildContext context, {
  required DirectoryController controller,
  ServiceItem? existing,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ServiceEditorContent(
      controller: controller,
      existing: existing,
    ),
  );
  return saved == true;
}

Future<bool> confirmAndDeleteService(
  BuildContext context, {
  required DirectoryController controller,
  required ServiceItem item,
}) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('حذف الخدمة؟'),
      content: Text(
        'سيتم حذف «${item.name}» من الدليل فوراً لدى جميع المستخدمين. هل أنت متأكد؟',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('حذف نهائي'),
        ),
      ],
    ),
  );
  if (confirm != true) return false;

  try {
    await controller.deleteServiceOnline(item.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('تم حذف «${item.name}» من الدليل')),
        );
    }
    return true;
  } on CloudOperationException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
    return false;
  }
}

class _ServiceEditorContent extends StatefulWidget {
  const _ServiceEditorContent({
    required this.controller,
    this.existing,
  });

  final DirectoryController controller;
  final ServiceItem? existing;

  @override
  State<_ServiceEditorContent> createState() => _ServiceEditorContentState();
}

class _ServiceEditorContentState extends State<_ServiceEditorContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _subCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _waCtrl;
  late final TextEditingController _areaCtrl;
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _sortOrderCtrl;

  late ServiceCategory _category;
  late String _customCategoryId;
  late ServiceZone _zone;
  late bool _is24h;
  late bool _verified;
  late bool _featured;
  late String _imageUrl;
  late String _mapUrl;
  bool _saving = false;
  String _error = '';

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _subCtrl = TextEditingController(text: e?.subcategory ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _waCtrl = TextEditingController(text: e?.whatsapp ?? '');
    _areaCtrl = TextEditingController(text: e?.area ?? '');
    _hoursCtrl = TextEditingController(text: e?.hours ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _sortOrderCtrl = TextEditingController(text: '${e?.sortOrder ?? 0}');
    _category =
        e?.category ?? widget.controller.selectedCategory ?? ServiceCategory.doctors;
    _customCategoryId =
        e?.customCategoryId ?? widget.controller.selectedCustomCategoryId ?? '';
    _zone =
        e?.zone ?? widget.controller.selectedZone ?? ServiceZone.ezbetElBorg;
    _is24h = e?.is24h ?? false;
    _verified = e?.verified ?? true;
    _featured = e?.featured ?? false;
    _imageUrl = e?.imageUrl ?? '';
    _mapUrl = e?.mapUrl ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subCtrl.dispose();
    _phoneCtrl.dispose();
    _waCtrl.dispose();
    _areaCtrl.dispose();
    _hoursCtrl.dispose();
    _notesCtrl.dispose();
    _sortOrderCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });

    final id = widget.existing?.id ??
        'srv-${DateTime.now().millisecondsSinceEpoch}';
    final hoursText = _hoursCtrl.text.trim();
    final sortOrder =
        (int.tryParse(_sortOrderCtrl.text.trim()) ?? 0).clamp(0, 9999);
    final item = ServiceItem(
      id: id,
      name: _nameCtrl.text.trim(),
      category: _category,
      customCategoryId: _customCategoryId,
      subcategory: _subCtrl.text.trim(),
      zone: _zone,
      phone: _phoneCtrl.text.trim(),
      whatsapp: _waCtrl.text.trim(),
      area: _areaCtrl.text.trim(),
      mapUrl: _mapUrl,
      hours: hoursText.isEmpty && _is24h ? '24 ساعة' : hoursText,
      notes: _notesCtrl.text.trim(),
      is24h: _is24h,
      verified: _verified,
      featured: _featured,
      sortOrder: sortOrder,
      imageUrl: _imageUrl,
      isSynced: true,
    );

    try {
      await widget.controller.saveServiceOnline(item);
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'تم تحديث «${item.name}» ونشره للجميع'
                  : 'تمت إضافة «${item.name}» ونشره للجميع',
            ),
          ),
        );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'حدث خطأ غير متوقع أثناء الحفظ.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final customCats = widget.controller.allCustomCategories;
        final hasSelectedCustom = _customCategoryId.isNotEmpty &&
            customCats.any((e) => e.id == _customCategoryId);
        final selectedKey = hasSelectedCustom
            ? 'custom:$_customCategoryId'
            : 'cat:${_category.id}';
        final activeCustom = hasSelectedCustom
            ? widget.controller.customCategoryById(_customCategoryId)
            : null;
        final previewIcon = activeCustom?.icon ?? _category.icon;
        final previewColor =
            activeCustom?.color ?? _category.accentColor(theme.brightness);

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
                      _isEditing ? 'تعديل بيانات الخدمة' : 'إضافة خدمة جديدة للجميع',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تُحفظ التعديلات مباشرةً في السحابة وتظهر فوراً لكل مستخدمي التطبيق.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ImageInputField(
                      initialUrl: _imageUrl,
                      fallbackIcon: previewIcon,
                      accentColor: previewColor,
                      label: 'لوجو أو صورة النشاط / الشخص (اختياري)',
                      onChanged: (v) => _imageUrl = v,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: 'اسم الخدمة أو المكان *',
                        counterText: '',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<ServiceZone>(
                      initialValue: _zone,
                      decoration: const InputDecoration(
                        labelText: 'المدينة / المنطقة',
                      ),
                      items: ServiceZone.values
                          .map(
                            (z) => DropdownMenuItem(value: z, child: Text(z.label)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _zone = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey('cat-$selectedKey-${customCats.length}'),
                      initialValue: selectedKey,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'القسم / المجال *',
                      ),
                      items: [
                        for (final cc in customCats)
                          DropdownMenuItem(
                            value: 'custom:${cc.id}',
                            child: Row(
                              children: [
                                Icon(cc.icon, size: 18, color: cc.color),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    cc.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        for (final cat in ServiceCategory.values)
                          DropdownMenuItem(
                            value: 'cat:${cat.id}',
                            child: Row(
                              children: [
                                Icon(
                                  widget.controller.categoryIcon(cat),
                                  size: 18,
                                  color: widget.controller.categoryColor(
                                    cat,
                                    theme.brightness,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    widget.controller.categoryTitle(cat),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          if (val.startsWith('custom:')) {
                            _customCategoryId = val.substring('custom:'.length);
                          } else if (val.startsWith('cat:')) {
                            _customCategoryId = '';
                            _category = ServiceCategoryMeta.fromId(
                              val.substring('cat:'.length),
                            );
                          }
                        });
                      },
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => showCategoryEditorSheet(
                          context,
                          controller: widget.controller,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text(
                          'إضافة مجال أو مهنة جديدة',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                TextFormField(
                  controller: _subCtrl,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'التخصص أو التصنيف الفرعي *',
                    hintText: 'مثال: باطنة، مأكولات بحرية، سباك',
                    counterText: '',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'التخصص مطلوب' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _phoneCtrl,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف (اختياري للمعالم والأماكن)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _waCtrl,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم واتساب (اختياري)',
                    hintText: '01000000000',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _areaCtrl,
                  maxLength: 240,
                  decoration: const InputDecoration(
                    labelText: 'العنوان أو المنطقة *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'العنوان مطلوب' : null,
                ),
                const SizedBox(height: 10),
                MapLocationField(
                  initialMapUrl: _mapUrl,
                  onChanged: (v) => _mapUrl = v,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _hoursCtrl,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'مواعيد العمل (اختياري)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('متاح 24 ساعة'),
                  value: _is24h,
                  onChanged: (v) => setState(() => _is24h = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('بيانات موثّقة'),
                  subtitle: const Text('تُظهر علامة التوثيق وتزيل وسم «تجريبي»'),
                  value: _verified,
                  onChanged: (v) => setState(() => _verified = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('عرض ضمن المميزين وأعلى الفئة'),
                  subtitle: const Text(
                    'المميز يتقدّم على غير المميز تلقائياً لو بدون رقم ترتيب',
                  ),
                  value: _featured,
                  onChanged: (v) => setState(() => _featured = v),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _sortOrderCtrl,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'ترتيب الظهور داخل الفئة (أولوية)',
                    hintText: '0 تلقائي • 1 الأول • 2 الثاني • 3 الثالث',
                    helperText:
                        'الرقم الأصغر (1 ثم 2 ثم 3) يظهر أولاً فوق الجميع — اتركه 0 للترتيب العادي',
                    prefixIcon: Icon(Icons.vertical_align_top_rounded),
                  ),
                  validator: (v) {
                    final raw = (v ?? '').trim();
                    if (raw.isEmpty) return null;
                    final n = int.tryParse(raw);
                    if (n == null || n < 0 || n > 9999) {
                      return 'اكتب رقماً صحيحاً بين 0 و 9999';
                    }
                    return null;
                  },
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final entry in const [
                      (0, 'تلقائي (0)'),
                      (1, 'الأول #1'),
                      (2, 'الثاني #2'),
                      (3, 'الثالث #3'),
                    ])
                      ChoiceChip(
                        label: Text(
                          entry.$2,
                          style: const TextStyle(fontSize: 12),
                        ),
                        visualDensity: VisualDensity.compact,
                        selected: (int.tryParse(_sortOrderCtrl.text.trim()) ??
                                0) ==
                            entry.$1,
                        onSelected: (_) => setState(
                          () => _sortOrderCtrl.text = '${entry.$1}',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  maxLength: 600,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات إضافية (اختياري)',
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error,
                    style: TextStyle(
                      color: scheme.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_rounded),
                      label: Text(
                        _isEditing ? 'حفظ التعديلات ونشرها' : 'إضافة ونشر للجميع',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
