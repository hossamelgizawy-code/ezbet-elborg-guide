import 'package:material_ui/material_ui.dart';

import '../models/service_item.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';

class ManageScreen extends StatefulWidget {
  const ManageScreen({super.key, required this.controller});

  final DirectoryController controller;

  @override
  State<ManageScreen> createState() => _ManageScreenState();
}

class _ManageScreenState extends State<ManageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _subCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late final TextEditingController _sheetUrlCtrl;

  ServiceCategory _selectedCat = ServiceCategory.doctors;
  bool _is24h = false;

  @override
  void initState() {
    super.initState();
    _sheetUrlCtrl = TextEditingController(text: widget.controller.sheetUrl);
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
    _sheetUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final item = ServiceItem(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      category: _selectedCat,
      subcategory: _subCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      whatsapp: _waCtrl.text.trim(),
      area: _areaCtrl.text.trim(),
      hours: _hoursCtrl.text.trim().isEmpty
          ? (_is24h ? '24 ساعة' : '')
          : _hoursCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      is24h: _is24h,
      verified: false,
      isCustom: true,
    );
    await widget.controller.addCustomItem(item);
    if (!mounted) return;
    _formKey.currentState!.reset();
    _nameCtrl.clear();
    _subCtrl.clear();
    _phoneCtrl.clear();
    _waCtrl.clear();
    _areaCtrl.clear();
    _hoursCtrl.clear();
    _notesCtrl.clear();
    setState(() => _is24h = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('تمت إضافة الخدمة إلى الدليل وحفظها')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = widget.controller;

    return Column(
      children: [
        Material(
          color: theme.appBarTheme.backgroundColor,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إدارة وتحديث الدليل',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'أضف خدمات عزبة البرج أو اربط Google Sheet للتحديث التلقائي',
                          style: theme.textTheme.bodySmall?.copyWith(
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
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Add service card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'إضافة خدمة جديدة',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المكان أو الخدمة *',
                            hintText: 'مثال: صيدلية النيل — د. أحمد',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<ServiceCategory>(
                          initialValue: _selectedCat,
                          decoration: const InputDecoration(labelText: 'القسم'),
                          items: ServiceCategory.values
                              .map(
                                (cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(cat.title),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedCat = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _subCtrl,
                          decoration: const InputDecoration(
                            labelText: 'التخصص أو التصنيف الفرعي *',
                            hintText: 'مثال: أطفال، مأكولات بحرية، مدني',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف *',
                            hintText: '01000000000',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _waCtrl,
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'واتساب (اختياري)',
                            hintText: '01000000000',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _areaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'المنطقة أو العنوان *',
                            hintText: 'مثال: شارع الفنار — أمام البريد',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _hoursCtrl,
                          decoration: const InputDecoration(
                            labelText: 'مواعيد العمل (اختياري)',
                            hintText: 'مثال: يومياً 12 ظ – 12 ص',
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('متاح 24 ساعة'),
                          value: _is24h,
                          onChanged: (v) => setState(() => _is24h = v),
                        ),
                        TextFormField(
                          controller: _notesCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'ملاحظات إضافية (اختياري)',
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _submit,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'حفظ وإضافة إلى الدليل',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Google Sheets live sync card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cloud_sync_rounded, color: scheme.primary),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'مزامنة البيانات من Google Sheet',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'بدلاً من تعديل الكود أو إصدار نسخة جديدة كل مرة، انشر جدول Google Sheet كملف CSV وضع رابطه هنا لتحديث الأرقام لكل المستخدمين.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _sheetUrlCtrl,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'رابط CSV المنشور من Google Sheets',
                          hintText: 'https://docs.google.com/spreadsheets/...output=csv',
                        ),
                      ),
                      if (c.syncError.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          c.syncError,
                          style: TextStyle(fontSize: 12, color: scheme.error),
                        ),
                      ],
                      if (c.lastSyncText.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'آخر مزامنة ناجحة: ${c.lastSyncText}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: c.isSyncing
                                  ? null
                                  : () async {
                                      final ok = await c.syncFromGoogleSheet(
                                        _sheetUrlCtrl.text,
                                      );
                                      if (ok && context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'تم تحديث بيانات الدليل وحفظها للعمل بدون إنترنت',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                              icon: c.isSyncing
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync_rounded),
                              label: const Text('تحديث الآن'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () => LauncherHelper.copyText(
                              context,
                              c.exportCsvTemplate(),
                              message:
                                  'تم نسخ جدول CSV — الصقه في Google Sheets مباشرة',
                            ),
                            icon: const Icon(Icons.table_chart_outlined),
                            label: const Text('نسخ القالب'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              if (c.customItems.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'الخدمات المضافة على هذا الجهاز (${c.customItems.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final item in c.customItems) ...[
                  Card(
                    child: ListTile(
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${item.category.title} • ${item.phone}'),
                      trailing: IconButton(
                        tooltip: 'حذف',
                        icon: Icon(Icons.delete_outline, color: scheme.error),
                        onPressed: () => c.deleteCustomItem(item.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],

              const SizedBox(height: 14),
              // About & Reset
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'عن البيانات داخل التطبيق',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'أرقام الطوارئ القومية وبعض الجهات المحلية (مثل مكتب بريد عزبة البرج، هندسة الكهرباء، التموين، التأمينات) موثّقة من الأدلة العامة الرسمية. البطاقات الموسومة بـ «تجريبي» هي نماذج للاستبدال بالبيانات الفعلية لمدينتك.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () async {
                            await c.resetToDefaults();
                            _sheetUrlCtrl.clear();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'تمت استعادة البيانات الافتراضية للتطبيق',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: Icon(Icons.restore_rounded, color: scheme.error),
                          label: Text(
                            'استعادة البيانات الافتراضية',
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
