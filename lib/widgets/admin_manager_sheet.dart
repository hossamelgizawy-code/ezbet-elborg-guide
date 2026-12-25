import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/admin_entry.dart';
import '../services/cloud_directory_service.dart';
import '../state/directory_controller.dart';

Future<void> showAdminManagerSheet(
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
    builder: (ctx) => _AdminManagerContent(controller: controller),
  );
}

class _AdminManagerContent extends StatefulWidget {
  const _AdminManagerContent({required this.controller});

  final DirectoryController controller;

  @override
  State<_AdminManagerContent> createState() => _AdminManagerContentState();
}

class _AdminManagerContentState extends State<_AdminManagerContent> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _labelCtrl = TextEditingController();
  bool _saving = false;
  String _error = '';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _addAdmin() async {
    if (!_formKey.currentState!.validate()) return;
    final cleanEmail = normalizeAdminEmail(_emailCtrl.text);
    if (cleanEmail == normalizeAdminEmail(AppConfig.ownerEmail)) {
      setState(() => _error = 'هذا الإيميل هو المالك الأساسي بالفعل.');
      return;
    }

    setState(() {
      _saving = true;
      _error = '';
    });

    final existing = widget.controller.allAdmins
        .where((e) => e.email == cleanEmail)
        .firstOrNull;
    final entry = AdminEntry(
      email: cleanEmail,
      label: _labelCtrl.text.trim().isEmpty
          ? (existing?.label ?? '')
          : _labelCtrl.text.trim(),
      active: true,
      addedAt: existing?.addedAt ?? DateTime.now().toUtc().toIso8601String(),
    );

    try {
      await widget.controller.saveAdminOnline(entry);
      if (!mounted) return;
      _emailCtrl.clear();
      _labelCtrl.clear();
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('تمت إضافة المشرف: $cleanEmail')),
        );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  Future<void> _toggleAdmin(AdminEntry entry, bool active) async {
    try {
      await widget.controller.saveAdminOnline(entry.copyWith(active: active));
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _confirmDelete(AdminEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المشرف؟'),
        content: Text(
          'سيتم سحب صلاحية الإدارة فوراً من:\n${entry.email}',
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
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.controller.deleteAdminOnline(entry.email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حذف المشرف: ${entry.email}')),
      );
    } on CloudOperationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final admins = c.allAdmins;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.84,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'إدارة المشرفين (Admins)',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'أضف إيميل خاص بالتطبيق أو أي مشرف تاني لإضافة وتعديل الخدمات والأقسام والأخبار. المالك الأساسي وحده يقدر يضيف/يحذف مشرفين أو يغيّر اسم التطبيق ورقم التواصل.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Pinned Super Owner card
                    Card(
                      margin: EdgeInsets.zero,
                      color: scheme.primary.withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: scheme.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: scheme.primary.withValues(alpha: 0.16),
                          child: Icon(
                            Icons.verified_user_rounded,
                            color: scheme.primary,
                          ),
                        ),
                        title: const Text(
                          AppConfig.ownerEmail,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: const Text(
                          'المالك الأساسي • كامل الصلاحيات (لا يمكن حذفه)',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Add new co-admin form
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            maxLength: 120,
                            decoration: const InputDecoration(
                              labelText: 'إيميل Gmail للمشرف الجديد *',
                              hintText: 'dalilak.app@gmail.com',
                              prefixIcon: Icon(Icons.alternate_email_rounded),
                              counterText: '',
                            ),
                            validator: (v) {
                              if (v == null || !isValidAdminEmail(v)) {
                                return 'اكتب بريد إلكتروني صحيح';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _labelCtrl,
                            maxLength: 80,
                            decoration: const InputDecoration(
                              labelText: 'اسم / وصف اختياري',
                              hintText: 'مثال: إيميل التطبيق الرسمي أو مشرف رأس البر',
                              prefixIcon: Icon(Icons.badge_outlined),
                              counterText: '',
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
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: _saving ? null : _addAdmin,
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.person_add_rounded),
                            label: const Text('إضافة مشرف جديد'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    Text(
                      'المشرفون المضافون (${admins.length})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (admins.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'لا يوجد مشرفون إضافيون حالياً.\nأضف أي إيميل Gmail من النموذج بالأعلى وسيتمكن من تسجيل الدخول فوراً.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (final admin in admins) ...[
                        Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: Icon(
                              admin.active
                                  ? Icons.admin_panel_settings_rounded
                                  : Icons.pause_circle_outline_rounded,
                              color: admin.active
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            title: Text(
                              admin.email,
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                decoration: admin.active
                                    ? null
                                    : TextDecoration.lineThrough,
                              ),
                            ),
                            subtitle: Text(
                              admin.label.isNotEmpty
                                  ? '${admin.label} • ${admin.active ? "مفعّل" : "متوقف مؤقتاً"}'
                                  : (admin.active ? 'مفعّل' : 'متوقف مؤقتاً'),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: admin.active,
                                  onChanged: (v) => _toggleAdmin(admin, v),
                                ),
                                IconButton(
                                  tooltip: 'حذف المشرف',
                                  onPressed: () => _confirmDelete(admin),
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: scheme.error,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
