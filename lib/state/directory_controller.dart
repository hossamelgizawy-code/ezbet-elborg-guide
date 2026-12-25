import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/admin_entry.dart';
import '../models/custom_category.dart';
import '../models/news_item.dart';
import '../models/service_item.dart';
import '../services/cloud_directory_service.dart';

class DirectoryController extends ChangeNotifier {
  DirectoryController({this._cloudBackend});

  static const String _kFavsKey = 'ezbet_favs_v1';
  static const String _kCustomKey = 'ezbet_custom_items_v1';
  static const String _kSyncedKey = 'ezbet_synced_items_v1';
  static const String _kCategoriesKey = 'dalilak_categories_v1';
  static const String _kNewsKey = 'dalilak_news_v1';
  static const String _kSettingsKey = 'dalilak_settings_v1';
  static const String _kSheetUrlKey = 'ezbet_sheet_csv_url_v1';
  static const String _kLastSyncKey = 'ezbet_last_sync_v1';
  static const String _kDarkModeKey = 'ezbet_dark_mode_v1';

  final CloudDirectoryBackend? _cloudBackend;
  StreamSubscription<List<ServiceItem>>? _cloudSub;
  StreamSubscription<List<CustomCategoryItem>>? _catSub;
  StreamSubscription<List<NewsItem>>? _newsSub;
  StreamSubscription<AppDisplaySettings?>? _settingsSub;
  StreamSubscription<List<AdminEntry>>? _adminsSub;
  StreamSubscription<bool>? _selfAdminSub;
  StreamSubscription<CloudUser?>? _authSub;

  List<ServiceItem> _baseItems = const [];
  List<ServiceItem> _cloudItems = const [];
  List<ServiceItem> _syncedItems = const [];
  List<ServiceItem> _customItems = const [];
  List<CustomCategoryItem> _customCategories = const [];
  List<NewsItem> _newsItems = const [];
  List<AdminEntry> _admins = const [];
  AppDisplaySettings _appSettings = const AppDisplaySettings();
  final Set<String> _favoriteIds = {};

  CloudUser? _currentUser;
  bool _isListedAdmin = false;
  bool _isLoaded = false;
  bool _isSyncing = false;
  bool _isLiveConnected = false;
  bool _isAuthBusy = false;
  bool _isDarkMode = false;
  String _sheetUrl = '';
  String _lastSyncText = '';
  String _syncError = '';

  // Filters
  String _searchQuery = '';
  ServiceZone? _selectedZone;
  ServiceCategory? _selectedCategory;
  String? _selectedCustomCategoryId;
  String _selectedSubcategory = 'all';
  bool _only24h = false;
  bool _onlyVerified = false;

  bool get isLoaded => _isLoaded;
  bool get isSyncing => _isSyncing;
  bool get isLiveConnected => _isLiveConnected;
  bool get hasCloudBackend => _cloudBackend != null;
  bool get isAuthBusy => _isAuthBusy;
  bool get isDarkMode => _isDarkMode;
  CloudUser? get currentUser => _currentUser;

  /// True strictly when signed in with the verified Super Owner account.
  bool get isOwnerSignedIn => _currentUser?.isOwner ?? false;

  /// True when signed in as the Super Owner OR an active co-admin listed in `/admins`.
  bool get isAdminSignedIn =>
      isOwnerSignedIn ||
      ((_currentUser?.emailVerified ?? false) && _isListedAdmin);

  List<AdminEntry> get allAdmins => List.unmodifiable(_admins);

  AppDisplaySettings get appSettings => _appSettings;
  String get appName => _appSettings.appName;
  String get appSubtitle => _appSettings.appSubtitle;
  bool get tickerEnabled => _appSettings.tickerEnabled;
  String get adminPhone => _appSettings.adminPhone;
  String get adminWhatsApp => _appSettings.cleanAdminWhatsApp;
  bool get hasAdminPhone => _appSettings.hasAdminPhone;
  bool get hasAdminWhatsApp => _appSettings.hasAdminWhatsApp;

  /// Owner-added new professions/categories (excludes `builtin-*` override docs).
  List<CustomCategoryItem> get allCustomCategories => _customCategories
      .where((c) => !isBuiltinCategoryOverrideId(c.id))
      .toList(growable: false);

  /// Visible owner-added categories shown in the home grid and dropdowns.
  List<CustomCategoryItem> get activeCustomCategories => _customCategories
      .where((c) => !isBuiltinCategoryOverrideId(c.id) && c.active)
      .toList(growable: false);

  CustomCategoryItem? customCategoryById(String id) {
    final clean = id.trim();
    if (clean.isEmpty || isBuiltinCategoryOverrideId(clean)) return null;
    for (final c in _customCategories) {
      if (c.id == clean) return c;
    }
    return null;
  }

  /// Optional owner override doc stored under `/categories/builtin-<cat.id>`.
  CustomCategoryItem? builtinCategoryOverride(ServiceCategory cat) {
    final targetId = builtinCategoryDocId(cat.id);
    for (final c in _customCategories) {
      if (c.id == targetId) return c;
    }
    return null;
  }

  String categoryTitle(ServiceCategory cat) {
    final ov = builtinCategoryOverride(cat);
    if (ov != null && ov.title.trim().isNotEmpty) return ov.title.trim();
    return cat.title;
  }

  String categoryShortTitle(ServiceCategory cat) {
    final ov = builtinCategoryOverride(cat);
    if (ov != null && ov.shortTitle.trim().isNotEmpty) {
      return ov.shortTitle.trim();
    }
    return cat.shortTitle;
  }

  String categorySubtitle(ServiceCategory cat) {
    final ov = builtinCategoryOverride(cat);
    if (ov != null && ov.subtitle.trim().isNotEmpty) return ov.subtitle.trim();
    return cat.subtitle;
  }

  IconData categoryIcon(ServiceCategory cat) {
    final ov = builtinCategoryOverride(cat);
    if (ov != null && ov.iconKey != 'category') return ov.icon;
    return cat.icon;
  }

  Color categoryColor(ServiceCategory cat, Brightness brightness) {
    final ov = builtinCategoryOverride(cat);
    if (ov != null) {
      final defaultLightHex = colorToHex(cat.accentColor(Brightness.light));
      if (ov.colorHex.toUpperCase() != defaultLightHex) {
        return ov.color;
      }
    }
    return cat.accentColor(brightness);
  }

  bool isBuiltinCategoryVisible(ServiceCategory cat) =>
      builtinCategoryOverride(cat)?.active ?? true;

  List<ServiceCategory> get visibleBuiltinCategories => ServiceCategory.values
      .where(isBuiltinCategoryVisible)
      .toList(growable: false);

  List<NewsItem> get allNewsItems => List.unmodifiable(_newsItems);

  /// Active news/offers for the bottom ticker (respects selected zone while
  /// keeping national announcements visible everywhere).
  List<NewsItem> get activeTickerNews {
    final active = _newsItems.where((n) => n.active).toList();
    if (active.isEmpty) {
      return [
        NewsItem(
          id: 'default-welcome',
          title:
              'أهلاً بكم في تطبيق $appName — خدمات عزبة البرج ورأس البر والشيخ ضرغام',
          body:
              'يمكنك إضافة أو إعلان افتتاح جديد أو عرض خاص عبر التواصل مع إدارة التطبيق.',
          type: NewsType.general,
          zone: ServiceZone.national,
          phone: adminPhone,
          whatsapp: adminWhatsApp,
          active: true,
          createdAt: '2026-12-23T00:00:00Z',
        ),
      ];
    }
    final z = _selectedZone;
    if (z == null) return active;
    final filtered =
        active.where((n) => n.zone == z || n.zone == ServiceZone.national).toList();
    return filtered.isNotEmpty ? filtered : active;
  }

  /// Active commercial ad/offer/opening items shown in the HomeScreen banner slot.
  /// Returns an empty list when none exist so the banner displays a house self-ad.
  List<NewsItem> get activeAdBanners {
    final promos = _newsItems
        .where(
          (n) =>
              n.active &&
              (n.type == NewsType.offer || n.type == NewsType.opening),
        )
        .toList();
    if (promos.isEmpty) return const [];
    final z = _selectedZone;
    if (z == null) return promos;
    final filtered = promos
        .where((n) => n.zone == z || n.zone == ServiceZone.national)
        .toList();
    return filtered.isNotEmpty ? filtered : promos;
  }

  String get sheetUrl =>
      _sheetUrl.isNotEmpty ? _sheetUrl : AppConfig.officialSheetCsvUrl;
  String get lastSyncText => _lastSyncText;
  String get syncError => _syncError;

  String get searchQuery => _searchQuery;
  ServiceZone? get selectedZone => _selectedZone;
  ServiceCategory? get selectedCategory => _selectedCategory;
  String? get selectedCustomCategoryId => _selectedCustomCategoryId;
  String get selectedSubcategory => _selectedSubcategory;
  bool get only24h => _only24h;
  bool get onlyVerified => _onlyVerified;

  List<ServiceItem> get customItems => List.unmodifiable(_customItems);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  /// All available services: live Firestore data when available, otherwise
  /// cached cloud/sheet data or bundled offline JSON, plus any local preview items.
  List<ServiceItem> get allItems {
    final source = _cloudItems.isNotEmpty
        ? _cloudItems
        : (_syncedItems.isNotEmpty ? _syncedItems : _baseItems);
    if (_customItems.isEmpty) return source;
    final seenIds = source.map((e) => e.id).toSet();
    final uniqueCustom = _customItems.where((e) => !seenIds.contains(e.id));
    return [...uniqueCustom, ...source];
  }

  /// Items visible in the currently selected zone (national hotlines always show).
  List<ServiceItem> get zoneItems {
    final z = _selectedZone;
    if (z == null) return allItems;
    return allItems
        .where((i) => i.zone == z || i.zone == ServiceZone.national)
        .toList();
  }

  List<ServiceItem> get emergencyQuickList => allItems
      .where((i) => i.category == ServiceCategory.emergency)
      .take(6)
      .toList();

  List<ServiceItem> get featuredItems {
    final list = zoneItems
        .where((i) => i.sortOrder > 0 || i.featured || i.isCustom)
        .toList()
      ..sort(compareServiceItems);
    return list.take(6).toList();
  }

  List<ServiceItem> get favoriteItems =>
      allItems.where((i) => _favoriteIds.contains(i.id)).toList();

  int countForCategory(ServiceCategory cat) =>
      zoneItems.where((i) => i.category == cat && i.customCategoryId.isEmpty).length;

  int countForCustomCategory(String customCatId) =>
      zoneItems.where((i) => i.customCategoryId == customCatId).length;

  int countForZone(ServiceZone zone) =>
      allItems.where((i) => i.zone == zone).length;

  List<String> get availableSubcategories {
    final customId = _selectedCustomCategoryId;
    if (customId != null) {
      final subs = zoneItems
          .where((i) => i.customCategoryId == customId && i.subcategory.isNotEmpty)
          .map((i) => i.subcategory)
          .toSet()
          .toList();
      subs.sort();
      return subs;
    }
    final cat = _selectedCategory;
    if (cat == null) return const [];
    final subs = zoneItems
        .where((i) => i.category == cat && i.customCategoryId.isEmpty && i.subcategory.isNotEmpty)
        .map((i) => i.subcategory)
        .toSet()
        .toList();
    subs.sort();
    return subs;
  }

  List<ServiceItem> get filteredItems {
    final q = normalizeArabic(_searchQuery);
    return zoneItems.where((item) {
      if (_selectedCustomCategoryId != null) {
        if (item.customCategoryId != _selectedCustomCategoryId) return false;
      } else if (_selectedCategory != null) {
        if (item.category != _selectedCategory || item.customCategoryId.isNotEmpty) {
          return false;
        }
      }
      if (_selectedSubcategory != 'all' &&
          item.subcategory != _selectedSubcategory) {
        return false;
      }
      if (_only24h && !item.is24h) return false;
      if (_onlyVerified && !item.verified) return false;
      if (q.isNotEmpty) {
        final customCat = customCategoryById(item.customCategoryId);
        final haystack = normalizeArabic(
          [
            item.name,
            customCat?.title ?? categoryTitle(item.category),
            if (customCat == null) item.category.title,
            item.subcategory,
            item.zone.label,
            item.area,
            item.phone,
            item.notes,
          ].join(' '),
        );
        return haystack.contains(q);
      }
      return true;
    }).toList()
      ..sort(compareServiceItems);
  }

  Future<void> init({String? overrideAssetJson}) async {
    try {
      final rawAsset =
          overrideAssetJson ??
          await rootBundle.loadString('assets/data/services.json');
      final decoded = jsonDecode(rawAsset) as List<dynamic>;
      _baseItems = decoded
          .whereType<Map<String, dynamic>>()
          .map(ServiceItem.fromJson)
          .toList();
    } catch (_) {
      _baseItems = const [];
    }

    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_kDarkModeKey) ?? false;
    _sheetUrl = prefs.getString(_kSheetUrlKey) ?? AppConfig.officialSheetCsvUrl;
    _lastSyncText = prefs.getString(_kLastSyncKey) ?? '';

    final favList = prefs.getStringList(_kFavsKey);
    _favoriteIds
      ..clear()
      ..addAll(favList ?? const ['em-123', 'gov-post', 'gov-hospital']);

    _customItems = _decodeList(prefs.getString(_kCustomKey));
    _syncedItems = _decodeList(prefs.getString(_kSyncedKey));
    _customCategories = _decodeCategories(prefs.getString(_kCategoriesKey));
    _newsItems = _decodeNewsList(prefs.getString(_kNewsKey));
    _appSettings = _decodeSettings(prefs.getString(_kSettingsKey));

    _isLoaded = true;
    notifyListeners();

    _attachCloudListeners();
  }

  void _attachCloudListeners() {
    final backend = _cloudBackend;
    if (backend == null) return;

    _currentUser = backend.currentUser;
    _syncAdminStreamsForUser(_currentUser);
    _authSub?.cancel();
    _authSub = backend.authStateChanges.listen(
      (user) {
        _currentUser = user;
        _syncAdminStreamsForUser(user);
        notifyListeners();
      },
      onError: (Object err) {
        debugPrint('Auth stream error: $err');
      },
    );

    _cloudSub?.cancel();
    _cloudSub = backend.watchServices().listen(
      (items) {
        if (items.isEmpty) return;
        _cloudItems = items;
        _isLiveConnected = true;
        _syncError = '';
        _lastSyncText = _formatNow();
        notifyListeners();
        _cacheItems(items);
      },
      onError: (Object err) {
        _isLiveConnected = false;
        debugPrint('Firestore stream error: $err');
        notifyListeners();
      },
    );

    _catSub?.cancel();
    _catSub = backend.watchCategories().listen(
      (items) {
        _customCategories = items;
        notifyListeners();
        _cacheCategories(items);
      },
      onError: (Object err) {
        debugPrint('Categories stream error: $err');
      },
    );

    _newsSub?.cancel();
    _newsSub = backend.watchNews().listen(
      (items) {
        _newsItems = items;
        notifyListeners();
        _cacheNews(items);
      },
      onError: (Object err) {
        debugPrint('News stream error: $err');
      },
    );

    _settingsSub?.cancel();
    _settingsSub = backend.watchAppSettings().listen(
      (settings) {
        if (settings == null) return;
        _appSettings = settings;
        notifyListeners();
        _cacheSettings(settings);
      },
      onError: (Object err) {
        debugPrint('Settings stream error: $err');
      },
    );
  }

  Future<void> _cacheCategories(List<CustomCategoryItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCategoriesKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  List<CustomCategoryItem> _decodeCategories(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(CustomCategoryItem.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCustomCategoryOnline(CustomCategoryItem item) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.saveCustomCategory(item);
    final idx = _customCategories.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      final updated = [..._customCategories];
      updated[idx] = item;
      _customCategories = updated;
    } else {
      _customCategories = [..._customCategories, item];
    }
    notifyListeners();
    await _cacheCategories(_customCategories);
  }

  Future<void> deleteCustomCategoryOnline(String id) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.deleteCustomCategory(id);
    _customCategories = _customCategories.where((e) => e.id != id).toList();
    if (_selectedCustomCategoryId == id) _selectedCustomCategoryId = null;
    notifyListeners();
    await _cacheCategories(_customCategories);
  }

  Future<void> _cacheItems(List<ServiceItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastSyncKey, _lastSyncText);
      await prefs.setString(
        _kSyncedKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Ignore cache write errors so UI stays responsive.
    }
  }

  Future<void> _cacheNews(List<NewsItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kNewsKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _cacheSettings(AppDisplaySettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));
    } catch (_) {}
  }

  List<NewsItem> _decodeNewsList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(NewsItem.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  AppDisplaySettings _decodeSettings(String? raw) {
    if (raw == null || raw.isEmpty) return const AppDisplaySettings();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AppDisplaySettings.fromJson(map);
    } catch (_) {
      return const AppDisplaySettings();
    }
  }

  Future<void> saveNewsItemOnline(NewsItem item) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.saveNewsItem(item);
    final idx = _newsItems.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      final updated = [..._newsItems];
      updated[idx] = item;
      _newsItems = updated;
    } else {
      _newsItems = [item, ..._newsItems];
    }
    notifyListeners();
    await _cacheNews(_newsItems);
  }

  Future<void> deleteNewsItemOnline(String id) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.deleteNewsItem(id);
    _newsItems = _newsItems.where((e) => e.id != id).toList();
    notifyListeners();
    await _cacheNews(_newsItems);
  }

  Future<void> saveAppSettingsOnline(AppDisplaySettings settings) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.saveAppSettings(settings);
    _appSettings = settings;
    notifyListeners();
    await _cacheSettings(settings);
  }

  void _syncAdminStreamsForUser(CloudUser? user) {
    final backend = _cloudBackend;
    _adminsSub?.cancel();
    _adminsSub = null;
    _selfAdminSub?.cancel();
    _selfAdminSub = null;

    if (backend == null || user == null || !user.emailVerified) {
      _admins = const [];
      _isListedAdmin = false;
      return;
    }

    if (user.isOwner) {
      _isListedAdmin = false;
      _adminsSub = backend.watchAdmins().listen(
        (list) {
          _admins = list;
          notifyListeners();
        },
        onError: (Object err) {
          debugPrint('Admins stream error: $err');
        },
      );
    } else {
      _admins = const [];
      _selfAdminSub = backend.watchIsListedAdmin(user.email).listen(
        (allowed) {
          _isListedAdmin = allowed;
          notifyListeners();
        },
        onError: (Object err) {
          debugPrint('Self admin check error: $err');
          _isListedAdmin = false;
          notifyListeners();
        },
      );
    }
  }

  Future<void> saveAdminOnline(AdminEntry entry) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.saveAdmin(entry);
    final cleanEmail = normalizeAdminEmail(entry.email);
    final normalized = entry.copyWith(email: cleanEmail);
    final idx = _admins.indexWhere((e) => e.email == cleanEmail);
    if (idx >= 0) {
      final updated = [..._admins];
      updated[idx] = normalized;
      _admins = updated;
    } else {
      _admins = [..._admins, normalized];
    }
    notifyListeners();
  }

  Future<void> deleteAdminOnline(String email) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    final cleanEmail = normalizeAdminEmail(email);
    await backend.deleteAdmin(cleanEmail);
    _admins = _admins.where((e) => e.email != cleanEmail).toList();
    notifyListeners();
  }

  String _formatNow() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _cloudSub?.cancel();
    _catSub?.cancel();
    _newsSub?.cancel();
    _settingsSub?.cancel();
    _adminsSub?.cancel();
    _selfAdminSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }

  List<ServiceItem> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ServiceItem.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setZone(ServiceZone? zone) {
    if (_selectedZone == zone) return;
    _selectedZone = zone;
    _selectedSubcategory = 'all';
    notifyListeners();
  }

  void setCategory(ServiceCategory? category) {
    _selectedCategory = category;
    _selectedCustomCategoryId = null;
    _selectedSubcategory = 'all';
    notifyListeners();
  }

  void setCustomCategory(String customCategoryId) {
    _selectedCategory = null;
    _selectedCustomCategoryId = customCategoryId;
    _selectedSubcategory = 'all';
    notifyListeners();
  }

  void setSubcategory(String sub) {
    if (_selectedSubcategory == sub) return;
    _selectedSubcategory = sub;
    notifyListeners();
  }

  void setOnly24h(bool value) {
    _only24h = value;
    notifyListeners();
  }

  void setOnlyVerified(bool value) {
    _onlyVerified = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedZone = null;
    _selectedCategory = null;
    _selectedCustomCategoryId = null;
    _selectedSubcategory = 'all';
    _only24h = false;
    _onlyVerified = false;
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkModeKey, _isDarkMode);
  }

  bool isFavorite(String id) => _favoriteIds.contains(id);

  Future<bool> toggleFavorite(String id) async {
    bool added;
    if (_favoriteIds.contains(id)) {
      _favoriteIds.remove(id);
      added = false;
    } else {
      _favoriteIds.add(id);
      added = true;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavsKey, _favoriteIds.toList());
    return added;
  }

  Future<void> clearFavorites() async {
    _favoriteIds.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavsKey, const []);
  }

  Future<CloudUser?> signInOwner() async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    _isAuthBusy = true;
    notifyListeners();
    try {
      final user = await backend.signInWithGoogle();
      _currentUser = user;
      return user;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOutOwner() async {
    final backend = _cloudBackend;
    if (backend == null) return;
    _isAuthBusy = true;
    notifyListeners();
    try {
      await backend.signOut();
      _currentUser = null;
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  /// Creates or updates a service directly in Cloud Firestore (owner only).
  Future<void> saveServiceOnline(ServiceItem item) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.saveService(item);
    // Update local list optimistically in case the snapshot lags briefly.
    final idx = _cloudItems.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      final updated = [..._cloudItems];
      updated[idx] = item.copyWith(isSynced: true, isCustom: false);
      _cloudItems = updated;
    } else {
      _cloudItems = [item.copyWith(isSynced: true, isCustom: false), ..._cloudItems];
    }
    _isLiveConnected = true;
    _lastSyncText = _formatNow();
    notifyListeners();
    await _cacheItems(_cloudItems);
  }

  /// Deletes a service directly from Cloud Firestore (owner only).
  Future<void> deleteServiceOnline(String id) async {
    final backend = _cloudBackend;
    if (backend == null) {
      throw const CloudOperationException(
        'خدمة السحابة غير مهيأة على هذا التشغيل.',
      );
    }
    await backend.deleteService(id);
    _cloudItems = _cloudItems.where((e) => e.id != id).toList();
    _syncedItems = _syncedItems.where((e) => e.id != id).toList();
    _favoriteIds.remove(id);
    notifyListeners();
    await _cacheItems(allItems);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavsKey, _favoriteIds.toList());
  }

  /// Forces a fresh cloud fetch from Firestore for the "تحديث الدليل الآن" button.
  Future<bool> syncFromCloud() async {
    final backend = _cloudBackend;
    if (backend == null) {
      _syncError = 'التطبيق يعمل حالياً بالبيانات المدمجة المحلية.';
      notifyListeners();
      return false;
    }
    _isSyncing = true;
    _syncError = '';
    notifyListeners();
    try {
      final items = await backend.fetchServices();
      if (items.isNotEmpty) {
        _cloudItems = items;
        _isLiveConnected = true;
        _lastSyncText = _formatNow();
        await _cacheItems(items);
      }
      _isSyncing = false;
      notifyListeners();
      return items.isNotEmpty;
    } on CloudOperationException catch (e) {
      _syncError = e.message;
      _isSyncing = false;
      notifyListeners();
      return false;
    } catch (_) {
      _syncError = 'تعذّر تحديث الدليل حالياً. تأكد من اتصالك بالإنترنت.';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> addCustomItem(ServiceItem item) async {
    _customItems = [item, ..._customItems];
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCustomKey,
      jsonEncode(_customItems.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> deleteCustomItem(String id) async {
    _customItems = _customItems.where((i) => i.id != id).toList();
    _favoriteIds.remove(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kCustomKey,
      jsonEncode(_customItems.map((e) => e.toJson()).toList()),
    );
    await prefs.setStringList(_kFavsKey, _favoriteIds.toList());
  }

  /// Fetches a published Google Sheet CSV export (legacy backup sync option).
  Future<bool> syncFromGoogleSheet(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty ||
        (!trimmed.startsWith('https://') && !trimmed.startsWith('http://'))) {
      _syncError = 'يرجى إدخال رابط CSV صالح يبدأ بـ https://';
      notifyListeners();
      return false;
    }

    _isSyncing = true;
    _syncError = '';
    notifyListeners();

    try {
      final response = await http
          .get(Uri.parse(trimmed))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final body = utf8.decode(response.bodyBytes);
      final parsed = parseServicesCsv(body);
      if (parsed.isEmpty) {
        _syncError = 'تم تحميل الملف لكن لم يتم العثور على صفوف خدمات صالحة.';
        _isSyncing = false;
        notifyListeners();
        return false;
      }

      _syncedItems = parsed;
      _sheetUrl = trimmed;
      _lastSyncText = _formatNow();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSheetUrlKey, _sheetUrl);
      await prefs.setString(_kLastSyncKey, _lastSyncText);
      await prefs.setString(
        _kSyncedKey,
        jsonEncode(_syncedItems.map((e) => e.toJson()).toList()),
      );

      _isSyncing = false;
      notifyListeners();
      return true;
    } catch (e) {
      _syncError = 'تعذّرت المزامنة. تأكد من الإنترنت وصحة رابط CSV المنشور.';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> resetToDefaults() async {
    _customItems = const [];
    _syncedItems = const [];
    _sheetUrl = '';
    _lastSyncText = '';
    _syncError = '';
    _favoriteIds
      ..clear()
      ..addAll(const ['em-123', 'gov-post', 'gov-hospital']);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCustomKey);
    await prefs.remove(_kSyncedKey);
    await prefs.remove(_kSheetUrlKey);
    await prefs.remove(_kLastSyncKey);
    await prefs.setStringList(_kFavsKey, _favoriteIds.toList());
  }

  String exportCsvTemplate() {
    final buffer = StringBuffer()..writeln(ServiceItem.csvHeader);
    for (final item in allItems) {
      buffer.writeln(item.toCsvRow());
    }
    return buffer.toString();
  }
}
