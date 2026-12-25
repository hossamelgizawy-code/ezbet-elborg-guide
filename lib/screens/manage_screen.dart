import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../services/launcher_helper.dart';
import '../state/directory_controller.dart';
import '../widgets/service_editor_sheet.dart';

class ManageScreen extends StatefulWidget {
  const ManageScreen({super.key, required this.controller});

  final DirectoryController controller;

  @override
  State<ManageScreen> createState() => _ManageScreenState();
}

class _ManageScreenState extends State<ManageScreen> {
  late final TextEditingController _sheetUrlCtrl;

  @override
  void initState() {
    super.initState();
    _sheetUrlCtrl = TextEditingController(text: widget.controller.sheetUrl);
  }

  @override
  void dispose() {
    _sheetUrlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = widget.controller;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final isAdmin = c.isAdminSignedIn;
        final isDark = theme.brightness == Brightness.dark;
        final okColor =
            isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // Live Cloud Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isAdmin
                              ? Icons.verified_user_rounded
                              : Icons.cloud_outlined,
                          color: isAdmin ? okColor : scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isAdmin
                                ? 'الإدارة المباشرة مفعّلة (Firebase)'
                                : 'حالة الاتصال بالسحابة',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isAdmin
                          ? (c.isOwnerSignedIn
                              ? 'مسجّل الدخول بحساب المالك (${c.currentUser?.email ?? AppConfig.ownerEmail}). أي إضافة أو تعديل أو حذف يُنشر فوراً لكل المستخدمين.'
                              : 'مسجّل الدخول بحساب مشرف معتمد (${c.currentUser?.email ?? ''}). يمكنك إضافة وتعديل وحذف الخدمات والأقسام والأخبار مباشرةً.')
                          : 'سجّل الدخول بحساب المالك أو أحد المشرفين المعتمدين لتفعيل الإضافة والتعديل والحذف المباشر من التطبيق.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'إجمالي الخدمات الحالية: ${c.allItems.length} • '
                      '${c.isLiveConnected ? "متصل مباشرةً بقاعدة البيانات" : "يعمل بالنسخة المخزنة محلياً"}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                    if (c.lastSyncText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'آخر مزامنة: ${c.lastSyncText}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (isAdmin) ...[
                      FilledButton.icon(
                        onPressed: () => showServiceEditorSheet(
                          context,
                          controller: c,
                        ),
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        label: const Text(
                          'إضافة خدمة جديدة ونشرها للجميع',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: c.isSyncing
                                  ? null
                                  : () => c.syncFromCloud(),
                              icon: const Icon(Icons.sync_rounded),
                              label: const Text('تحديث الآن'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await c.signOutOwner();
                                if (context.mounted) {
                                  Navigator.pop(context);
                                }
                              },
                              icon: const Icon(Icons.logout_rounded),
                              label: const Text('تسجيل خروج'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Backup & Export Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.table_chart_outlined,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'نسخة احتياطية (CSV / Google Sheets)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'يمكنك في أي وقت نسخ نسخة كاملة من الدليل كجدول CSV للاحتفاظ بنسخة احتياطية في Google Sheets أو Excel.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => LauncherHelper.copyText(
                        context,
                        c.exportCsvTemplate(),
                        message:
                            'تم نسخ نسخة CSV كاملة (${c.allItems.length} خدمة)',
                      ),
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('نسخ كل البيانات بصيغة CSV'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Legacy optional Google Sheet import
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'استيراد اختياري من رابط Google Sheet CSV',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'يُستخدم فقط كنسخة احتياطية في حال عدم توفر الاتصال بالسحابة.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _sheetUrlCtrl,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'رابط CSV المنشور (اختياري)',
                        hintText:
                            'https://docs.google.com/spreadsheets/...output=csv',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: c.isSyncing
                          ? null
                          : () async {
                              final ok = await c.syncFromGoogleSheet(
                                _sheetUrlCtrl.text,
                              );
                              if (ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تم استيراد البيانات بنجاح'),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: const Text('استيراد من CSV'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // About & Cache reset
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'عن البيانات والأمان',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'قواعد أمان Firestore تسمح للجميع بقراءة الدليل فقط، بينما تمنع أي إضافة أو تعديل أو حذف إلا من حساب المالك الموثّق. البطاقات الموسومة بـ «تجريبي» هي نماذج للاستبدال بالبيانات الفعلية من داخل التطبيق مباشرةً.',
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
                                  'تم مسح الذاكرة المؤقتة المحلية بنجاح',
                                ),
                              ),
                            );
                          }
                        },
                        icon: Icon(Icons.restore_rounded, color: scheme.error),
                        label: Text(
                          'مسح الذاكرة المؤقتة المحلية',
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
