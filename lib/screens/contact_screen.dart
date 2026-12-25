import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/service_item.dart';
import '../services/cloud_directory_service.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import '../widgets/admin_manager_sheet.dart';
import '../widgets/category_manager_sheet.dart';
import '../widgets/news_editor_sheet.dart';
import '../widgets/service_editor_sheet.dart';
import 'manage_screen.dart';

enum _RequestType { add, edit, remove }

extension _RequestTypeMeta on _RequestType {
  String get label {
    switch (this) {
      case _RequestType.add:
        return 'إضافة خدمة جديدة';
      case _RequestType.edit:
        return 'تعديل بيانات';
      case _RequestType.remove:
        return 'طلب حذف';
    }
  }
}

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key, required this.controller});

  final DirectoryController controller;

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();

  _RequestType _requestType = _RequestType.add;
  String _selectedCatKey = 'cat:${ServiceCategory.doctors.id}';
  String _selectedCatLabel = ServiceCategory.doctors.title;
  ServiceZone _selectedZone = ServiceZone.ezbetElBorg;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _areaCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  String _buildRequestMessage() {
    final buf = StringBuffer()
      ..writeln('طلب من تطبيق ${AppConfig.appName}')
      ..writeln('نوع الطلب: ${_requestType.label}')
      ..writeln('المدينة / المنطقة: ${_selectedZone.label}')
      ..writeln('القسم: $_selectedCatLabel')
      ..writeln('الاسم: ${_nameCtrl.text.trim()}');
    if (_phoneCtrl.text.trim().isNotEmpty) {
      buf.writeln('الهاتف: ${_phoneCtrl.text.trim()}');
    }
    if (_areaCtrl.text.trim().isNotEmpty) {
      buf.writeln('العنوان: ${_areaCtrl.text.trim()}');
    }
    if (_detailsCtrl.text.trim().isNotEmpty) {
      buf.writeln('التفاصيل: ${_detailsCtrl.text.trim()}');
    }
    return buf.toString().trim();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;
    final msg = _buildRequestMessage();
    if (widget.controller.hasAdminWhatsApp) {
      await LauncherHelper.openWhatsApp(
        context,
        widget.controller.adminWhatsApp,
        message: msg,
      );
    } else {
      await LauncherHelper.copyText(
        context,
        msg,
        message: 'تم نسخ طلبك — أرسله لإدارة التطبيق عبر واتساب أو الهاتف',
      );
    }
  }

  void _openManageScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('إدارة الدليل المباشرة')),
          body: ManageScreen(controller: widget.controller),
        ),
      ),
    );
  }

  Future<void> _promptAdminLogin() async {
    final c = widget.controller;
    if (c.isAdminSignedIn) {
      _openManageScreen();
      return;
    }

    final shouldSignIn = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('دخول مالك التطبيق'),
        content: const Text(
          'سجّل الدخول بحساب Google المخصص لمالك التطبيق لإضافة وتعديل وحذف الخدمات مباشرةً من داخل التطبيق. جميع التعديلات تظهر فوراً لكل المستخدمين، ولا يمكن لأي حساب آخر التعديل.',
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('تسجيل الدخول بـ Google'),
          ),
        ],
      ),
    );

    if (shouldSignIn != true || !mounted) return;

    try {
      final user = await c.signInOwner();
      if (!mounted || user == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'تم تفعيل وضع الإدارة — يمكنك الآن الإضافة والتعديل والحذف مباشرةً',
            ),
          ),
        );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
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
                          'تواصل واقترح',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'جميع البيانات تُراجع وتُدار حصرياً عبر إدارة الدليل',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: c.isAdminSignedIn ? 'إدارة الدليل' : 'دخول الإدارة',
                    onPressed: c.isAuthBusy ? null : _promptAdminLogin,
                    icon: Icon(
                      c.isAdminSignedIn
                          ? Icons.verified_user_rounded
                          : Icons.lock_outline_rounded,
                      color: c.isAdminSignedIn
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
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
              if (c.isAdminSignedIn) ...[
                Card(
                  color: scheme.primaryContainer.withValues(alpha: 0.45),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                c.isOwnerSignedIn
                                    ? 'وضع المالك الأساسي مفعّل'
                                    : 'وضع المشرف مفعّل',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          c.isOwnerSignedIn
                              ? 'حساب المالك: ${c.currentUser?.email ?? AppConfig.ownerEmail} — لديك كامل الصلاحيات (الخدمات، الأقسام، الأخبار، الإعدادات، والمشرفين).'
                              : 'حساب المشرف: ${c.currentUser?.email ?? ''} — يمكنك إضافة وتعديل الخدمات والأقسام والأخبار مباشرةً.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => showServiceEditorSheet(
                            context,
                            controller: c,
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'إضافة خدمة جديدة للجميع',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () => showNewsManagerSheet(
                                  context,
                                  controller: c,
                                ),
                                icon: const Icon(Icons.campaign_rounded, size: 18),
                                label: const Text(
                                  'الأخبار والعروض',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () => showCategoryManagerSheet(
                                  context,
                                  controller: c,
                                ),
                                icon: const Icon(Icons.category_rounded, size: 18),
                                label: const Text(
                                  'المجالات والمهن',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (c.isOwnerSignedIn) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () => showAppSettingsSheet(
                                    context,
                                    controller: c,
                                  ),
                                  icon: const Icon(Icons.badge_outlined, size: 18),
                                  label: const Text(
                                    'الاسم والرقم',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () => showAdminManagerSheet(
                                    context,
                                    controller: c,
                                  ),
                                  icon: const Icon(
                                    Icons.admin_panel_settings_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'إدارة المشرفين',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _openManageScreen,
                                icon: const Icon(Icons.tune_rounded, size: 18),
                                label: const Text('لوحة الإدارة'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => c.signOutOwner(),
                                icon: const Icon(Icons.logout_rounded, size: 18),
                                label: const Text('تسجيل خروج'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              // Direct Contact Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.support_agent_rounded,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'التواصل المباشر مع الإدارة',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (c.hasAdminPhone || c.hasAdminWhatsApp) ...[
                        const Text(
                          'للاستفسار أو إضافة نشاطك التجاري أو تصحيح/حذف أي رقم:',
                          style: TextStyle(fontSize: 13),
                        ),
                        if (c.hasAdminPhone) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              c.adminPhone,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (c.hasAdminPhone)
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () => LauncherHelper.callPhone(
                                    context,
                                    c.adminPhone,
                                  ),
                                  icon: const Icon(Icons.call_rounded),
                                  label: const Text('اتصال'),
                                ),
                              ),
                            if (c.hasAdminPhone && c.hasAdminWhatsApp)
                              const SizedBox(width: 10),
                            if (c.hasAdminWhatsApp)
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () => LauncherHelper.openWhatsApp(
                                    context,
                                    c.adminWhatsApp,
                                    message:
                                        'أهلاً، أرغب في التواصل مع إدارة ${c.appName}',
                                  ),
                                  icon: const Icon(Icons.chat_rounded),
                                  label: const Text('واتساب'),
                                ),
                              ),
                          ],
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest.withValues(
                              alpha: 0.5,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'سيتم إضافة رقم الهاتف والواتساب الرسمي لإدارة الدليل قريباً قبل الإطلاق العام. (يمكنك ضبطهما من ملف lib/config/app_config.dart)',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Official Read-only Sync Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.sync_rounded, color: scheme.primary),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'تحديث بيانات الدليل',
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
                        'يحصل التطبيق على أحدث الأرقام المعتمدة من الإدارة فقط، ثم يحتفظ بها على جهازك للعمل بدون إنترنت.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      if (c.lastSyncText.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'آخر تحديث ناجح: ${c.lastSyncText}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (c.syncError.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          c.syncError,
                          style: TextStyle(fontSize: 12, color: scheme.error),
                        ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: c.isSyncing
                            ? null
                            : () async {
                                final ok = c.hasCloudBackend
                                    ? await c.syncFromCloud()
                                    : (AppConfig.hasOfficialSheet ||
                                              c.sheetUrl.isNotEmpty)
                                          ? await c.syncFromGoogleSheet(
                                              c.sheetUrl,
                                            )
                                          : false;
                                if (!context.mounted) return;
                                if (ok) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'تم تحديث بيانات الدليل بنجاح',
                                        ),
                                      ),
                                    );
                                } else if (!c.hasCloudBackend &&
                                    !AppConfig.hasOfficialSheet &&
                                    c.sheetUrl.isEmpty) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'التطبيق يستخدم حالياً البيانات المدمجة المعتمدة.',
                                        ),
                                      ),
                                    );
                                }
                              },
                        icon: c.isSyncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.cloud_download_outlined),
                        label: const Text('تحديث الدليل الآن'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Submit Request for Owner Review (Does NOT mutate directory directly!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'اقترح خدمة أو اطلب تعديل / حذف',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'أرسل بياناتك لتراجعها الإدارة وتضيفها رسمياً للجميع.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _RequestType.values
                              .map(
                                (t) => ChoiceChip(
                                  label: Text(t.label),
                                  selected: _requestType == t,
                                  onSelected: (_) =>
                                      setState(() => _requestType = t),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<ServiceZone>(
                          initialValue: _selectedZone,
                          decoration: const InputDecoration(
                            labelText: 'المدينة / المنطقة',
                          ),
                          items: ServiceZoneMeta.selectableZones
                              .map(
                                (z) => DropdownMenuItem(
                                  value: z,
                                  child: Text(z.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedZone = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('req-cat-$_selectedCatKey-${c.activeCustomCategories.length}'),
                          initialValue: c.activeCustomCategories
                                      .any((cc) => 'custom:${cc.id}' == _selectedCatKey) ||
                                  ServiceCategory.values
                                      .any((cat) => 'cat:${cat.id}' == _selectedCatKey)
                              ? _selectedCatKey
                              : 'cat:${ServiceCategory.doctors.id}',
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'القسم / المجال'),
                          items: [
                            for (final cc in c.activeCustomCategories)
                              DropdownMenuItem(
                                value: 'custom:${cc.id}',
                                child: Text(cc.title, overflow: TextOverflow.ellipsis),
                              ),
                            for (final cat in ServiceCategory.values)
                              DropdownMenuItem(
                                value: 'cat:${cat.id}',
                                child: Text(
                                  c.categoryTitle(cat),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _selectedCatKey = v;
                              if (v.startsWith('custom:')) {
                                final id = v.substring('custom:'.length);
                                _selectedCatLabel =
                                    c.customCategoryById(id)?.title ?? id;
                              } else if (v.startsWith('cat:')) {
                                _selectedCatLabel = c.categoryTitle(
                                  ServiceCategoryMeta.fromId(
                                    v.substring('cat:'.length),
                                  ),
                                );
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم الخدمة أو المكان *',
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
                            labelText: 'رقم الهاتف (اختياري)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _areaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'العنوان / المنطقة (اختياري)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _detailsCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'تفاصيل أو سبب الطلب (اختياري)',
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _submitRequest,
                          icon: Icon(
                            AppConfig.hasAdminWhatsApp
                                ? Icons.send_rounded
                                : Icons.copy_rounded,
                          ),
                          label: Text(
                            AppConfig.hasAdminWhatsApp
                                ? 'إرسال الطلب للإدارة عبر واتساب'
                                : 'تجهيز ونسخ رسالة الطلب للإدارة',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: _promptAdminLogin,
                  icon: const Icon(Icons.lock_outline_rounded, size: 16),
                  label: const Text(
                    'دخول الإدارة (خاص بمالك التطبيق)',
                    style: TextStyle(fontSize: 12),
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
