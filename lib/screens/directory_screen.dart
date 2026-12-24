import 'package:material_ui/material_ui.dart';

import '../models/service_item.dart';
import '../state/directory_controller.dart';
import '../widgets/service_card.dart';
import '../widgets/service_detail_sheet.dart';
import '../widgets/service_editor_sheet.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({
    super.key,
    required this.controller,
    this.focusSearchNotifier,
  });

  final DirectoryController controller;
  final ValueNotifier<int>? focusSearchNotifier;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.controller.searchQuery;
    widget.focusSearchNotifier?.addListener(_onFocusRequested);
  }

  void _onFocusRequested() {
    if (mounted) _focusNode.requestFocus();
  }

  @override
  void dispose() {
    widget.focusSearchNotifier?.removeListener(_onFocusRequested);
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = c.filteredItems;
    final subs = c.availableSubcategories;

    return Column(
      children: [
        Material(
          color: theme.appBarTheme.backgroundColor,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'دليل الخدمات',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      if (c.isAdminSignedIn) ...[
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => showServiceEditorSheet(
                            context,
                            controller: c,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'إضافة',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        '${items.length} نتيجة',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchCtrl,
                    focusNode: _focusNode,
                    onChanged: c.setSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم، التخصص، الشارع أو الرقم...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'مسح البحث',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                c.setSearchQuery('');
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Zone / town filter chips
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('كل المناطق'),
                          selected: c.selectedZone == null,
                          onSelected: (_) => c.setZone(null),
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 6),
                        for (final z in ServiceZoneMeta.selectableZones) ...[
                          ChoiceChip(
                            label: Text(z.label),
                            selected: c.selectedZone == z,
                            onSelected: (_) => c.setZone(z),
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Category filter chips
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('الكل'),
                          selected: c.selectedCategory == null &&
                              c.selectedCustomCategoryId == null,
                          onSelected: (_) => c.setCategory(null),
                        ),
                        const SizedBox(width: 6),
                        for (final cc in c.activeCustomCategories) ...[
                          ChoiceChip(
                            avatar: Icon(cc.icon, size: 16, color: cc.color),
                            label: Text(cc.title),
                            selected: c.selectedCustomCategoryId == cc.id,
                            onSelected: (_) => c.setCustomCategory(cc.id),
                          ),
                          const SizedBox(width: 6),
                        ],
                        for (final cat in c.visibleBuiltinCategories) ...[
                          ChoiceChip(
                            avatar: Icon(c.categoryIcon(cat), size: 16),
                            label: Text(c.categoryTitle(cat)),
                            selected: c.selectedCustomCategoryId == null &&
                                c.selectedCategory == cat,
                            onSelected: (_) => c.setCategory(cat),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Subcategory + toggles row
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        FilterChip(
                          label: const Text('متاح 24 ساعة'),
                          selected: c.only24h,
                          onSelected: c.setOnly24h,
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          label: const Text('موثّق فقط'),
                          selected: c.onlyVerified,
                          onSelected: c.setOnlyVerified,
                          visualDensity: VisualDensity.compact,
                        ),
                        if (subs.length > 1) ...[
                          const SizedBox(width: 10),
                          ChoiceChip(
                            label: const Text('كل التخصصات'),
                            selected: c.selectedSubcategory == 'all',
                            onSelected: (_) => c.setSubcategory('all'),
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 6),
                          for (final sub in subs) ...[
                            ChoiceChip(
                              label: Text(sub),
                              selected: c.selectedSubcategory == sub,
                              onSelected: (_) => c.setSubcategory(sub),
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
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
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'لا توجد خدمات مطابقة للبحث',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'جرّب كلمة بحث أخرى أو امسح الفلاتر الحالية.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            c.clearFilters();
                          },
                          child: const Text('إعادة عرض كل الخدمات'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ServiceCard(
                      item: item,
                      customCategory: c.customCategoryById(item.customCategoryId),
                      categoryTitle: c.categoryTitle(item.category),
                      categoryIcon: c.categoryIcon(item.category),
                      categoryColor: c.categoryColor(
                        item.category,
                        theme.brightness,
                      ),
                      isFavorite: c.isFavorite(item.id),
                      onTap: () => showServiceDetailSheet(
                        context,
                        item: item,
                        controller: c,
                      ),
                      onToggleFavorite: () => c.toggleFavorite(item.id),
                      onEdit: c.isAdminSignedIn
                          ? () => showServiceEditorSheet(
                              context,
                              controller: c,
                              existing: item,
                            )
                          : null,
                      onDelete: c.isAdminSignedIn
                          ? () => confirmAndDeleteService(
                              context,
                              controller: c,
                              item: item,
                            )
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
