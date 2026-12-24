import 'package:material_ui/material_ui.dart';

import '../models/news_item.dart';
import '../models/service_item.dart';
import '../services/cloud_directory_service.dart';
import '../state/directory_controller.dart';
import 'image_input_field.dart';

/// Opens a sheet for the owner to add, edit, toggle, or delete ticker news/offers.
Future<void> showNewsManagerSheet(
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
    builder: (ctx) => _NewsManagerContent(controller: controller),
  );
}

Future<void> showNewsEditorSheet(
  BuildContext context, {
  required DirectoryController controller,
  NewsItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _NewsEditorContent(
      controller: controller,
      existing: existing,
    ),
  );
}

Future<void> showAppSettingsSheet(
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
    builder: (ctx) => _AppSettingsContent(controller: controller),
  );
}

class _NewsManagerContent extends StatelessWidget {
  const _NewsManagerContent({required this.controller});

  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.allNewsItems;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.78,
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
                          'إدارة شريط الأخبار والعروض',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => showNewsEditorSheet(
                          context,
                          controller: controller,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('جديد'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'أضف أخبار افتتاحات جديدة أو عروض خصم أو تنبيهات مهمة لتظهر فوراً في الشريط السفلي لكل المستخدمين.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Text(
                              'لا توجد أخبار منشورة حالياً. اضغط «جديد» لإضافة أول خبر.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.separated(
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (ctx, i) {
                              final item = items[i];
                              final color = item.type.badgeColor(theme.brightness);
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  leading: Icon(item.type.icon, color: color),
                                  title: Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      decoration: item.active
                                          ? null
                                          : TextDecoration.lineThrough,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${item.type.label} • ${item.zone.label}'
                                    '${item.active ? "" : " (مخفي)"}',
                                    style: const TextStyle(fontSize: 11.5),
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
                                        onPressed: () => showNewsEditorSheet(
                                          context,
                                          controller: controller,
                                          existing: item,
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
                                            await controller.deleteNewsItemOnline(
                                              item.id,
                                            );
                                          } on CloudOperationException catch (e) {
                                            if (ctx.mounted) {
                                              ScaffoldMessenger.of(ctx)
                                                  .showSnackBar(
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
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NewsEditorContent extends StatefulWidget {
  const _NewsEditorContent({required this.controller, this.existing});

  final DirectoryController controller;
  final NewsItem? existing;

  @override
  State<_NewsEditorContent> createState() => _NewsEditorContentState();
}

class _NewsEditorContentState extends State<_NewsEditorContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _waCtrl;
  late NewsType _type;
  late ServiceZone _zone;
  late bool _active;
  late String _imageUrl;
  bool _saving = false;
  String _error = '';

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _bodyCtrl = TextEditingController(text: e?.body ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _waCtrl = TextEditingController(text: e?.whatsapp ?? '');
    _type = e?.type ?? NewsType.opening;
    _zone = e?.zone ?? ServiceZone.ezbetElBorg;
    _active = e?.active ?? true;
    _imageUrl = e?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _phoneCtrl.dispose();
    _waCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final item = NewsItem(
      id: widget.existing?.id ?? 'news-${DateTime.now().millisecondsSinceEpoch}',
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      type: _type,
      zone: _zone,
      phone: _phoneCtrl.text.trim(),
      whatsapp: _waCtrl.text.trim(),
      imageUrl: _imageUrl,
      active: _active,
      createdAt: widget.existing?.createdAt ?? nowIso,
    );

    try {
      await widget.controller.saveNewsItemOnline(item);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEditing ? 'تم تحديث الخبر ونشره' : 'تم نشر الخبر في الشريط فوراً',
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
                  _isEditing ? 'تعديل خبر / عرض' : 'إضافة خبر أو عرض جديد',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                ImageInputField(
                  initialUrl: _imageUrl,
                  fallbackIcon: _type.icon,
                  accentColor: _type.badgeColor(theme.brightness),
                  label: 'صورة أو لوجو المعلن / الافتتاح (اختياري)',
                  onChanged: (v) => _imageUrl = v,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  maxLength: 140,
                  decoration: const InputDecoration(
                    labelText: 'عنوان مختصر يظهر بالشريط *',
                    hintText: 'مثال: افتتاح مطعم جديد بشارع الفنار بخصم 20%',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'العنوان مطلوب' : null,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<NewsType>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'نوع الخبر'),
                  items: NewsType.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _type = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ServiceZone>(
                  initialValue: _zone,
                  decoration: const InputDecoration(labelText: 'المدينة / النطاق'),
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
                TextFormField(
                  controller: _bodyCtrl,
                  maxLines: 3,
                  maxLength: 600,
                  decoration: const InputDecoration(
                    labelText: 'التفاصيل عند الضغط على الشريط (اختياري)',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneCtrl,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم اتصال بالعرض / المكان (اختياري)',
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
                    labelText: 'واتساب (اختياري)',
                    counterText: '',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار في الشريط الآن'),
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
                      : const Icon(Icons.publish_rounded),
                  label: Text(_isEditing ? 'حفظ التعديلات' : 'نشر في الشريط'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppSettingsContent extends StatefulWidget {
  const _AppSettingsContent({required this.controller});

  final DirectoryController controller;

  @override
  State<_AppSettingsContent> createState() => _AppSettingsContentState();
}

class _AppSettingsContentState extends State<_AppSettingsContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _subCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _waCtrl;
  late bool _tickerEnabled;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final s = widget.controller.appSettings;
    _nameCtrl = TextEditingController(text: s.appName);
    _subCtrl = TextEditingController(text: s.appSubtitle);
    _phoneCtrl = TextEditingController(text: s.adminPhone);
    _waCtrl = TextEditingController(text: s.adminWhatsApp);
    _tickerEnabled = s.tickerEnabled;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subCtrl.dispose();
    _phoneCtrl.dispose();
    _waCtrl.dispose();
    super.dispose();
  }

  String? _validatePhone(String? v) {
    final val = (v ?? '').trim();
    if (val.isEmpty) return null;
    if (!RegExp(r'^[0-9+() -]{5,40}$').hasMatch(val)) {
      return 'اكتب رقم هاتف صحيح بأرقام فقط';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    final phone = _phoneCtrl.text.trim();
    final rawWa = _waCtrl.text.trim();
    final normalizedWa = normalizeAdminWhatsApp(rawWa.isEmpty ? phone : rawWa);
    try {
      await widget.controller.saveAppSettingsOnline(
        AppDisplaySettings(
          appName: _nameCtrl.text.trim(),
          appSubtitle: _subCtrl.text.trim(),
          tickerEnabled: _tickerEnabled,
          adminPhone: phone,
          adminWhatsApp: normalizedWa,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'تم تحديث اسم التطبيق ورقم التواصل لجميع المستخدمين فوراً',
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
                  'إعدادات التطبيق ورقم التواصل',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'أي تعديل هنا (اسم التطبيق، الوصف، رقم الاتصال أو الواتساب) يظهر فوراً لكل المستخدمين بدون بناء إصدار جديد. (أما الاسم تحت أيقونة الهاتف نفسه فيتغير عند بناء إصدار جديد فقط.)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameCtrl,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'اسم التطبيق داخل الواجهة *',
                    hintText: 'مثال: دليلك',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _subCtrl,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'الوصف المختصر تحت الاسم',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phoneCtrl,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم اتصال الإدارة (للإعلانات والتواصل)',
                    hintText: '01554440979',
                    prefixIcon: Icon(Icons.call_rounded),
                  ),
                  validator: _validatePhone,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _waCtrl,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم واتساب الإدارة (اتركه فارغاً لاستخدام نفس الرقم)',
                    hintText: '201554440979 أو 01554440979',
                    prefixIcon: Icon(Icons.chat_rounded),
                  ),
                  validator: _validatePhone,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تفعيل شريط الأخبار السفلي'),
                  value: _tickerEnabled,
                  onChanged: (v) => setState(() => _tickerEnabled = v),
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
                  label: const Text('حفظ ونشر للجميع'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
