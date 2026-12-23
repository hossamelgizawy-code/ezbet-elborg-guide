import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/service_item.dart';
import '../services/cloud_directory_service.dart';

class DirectoryController extends ChangeNotifier {
  DirectoryController({this._cloudBackend});

  static const String _kFavsKey = 'ezbet_favs_v1';
  static const String _kCustomKey = 'ezbet_custom_items_v1';
  static const String _kSyncedKey = 'ezbet_synced_items_v1';
  static const String _kSheetUrlKey = 'ezbet_sheet_csv_url_v1';
  static const String _kLastSyncKey = 'ezbet_last_sync_v1';
  static const String _kDarkModeKey = 'ezbet_dark_mode_v1';

  final CloudDirectoryBackend? _cloudBackend;
  StreamSubscription<List<ServiceItem>>? _cloudSub;
  StreamSubscription<CloudUser?>? _authSub;

  List<ServiceItem> _baseItems = const [];
  List<ServiceItem> _cloudItems = const [];
  List<ServiceItem> _syncedItems = const [];
  List<ServiceItem> _customItems = const [];
  final Set<String> _favoriteIds = {};

  CloudUser? _currentUser;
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
  bool get isAdminSignedIn => _currentUser?.isOwner ?? false;

  String get sheetUrl =>
      _sheetUrl.isNotEmpty ? _sheetUrl : AppConfig.officialSheetCsvUrl;
  String get lastSyncText => _lastSyncText;
  String get syncError => _syncError;

  String get searchQuery => _searchQuery;
  ServiceZone? get selectedZone => _selectedZone;
  ServiceCategory? get selectedCategory => _selectedCategory;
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

  List<ServiceItem> get featuredItems => zoneItems
      .where((i) => i.featured || i.isCustom)
      .take(6)
      .toList();

  List<ServiceItem> get favoriteItems =>
      allItems.where((i) => _favoriteIds.contains(i.id)).toList();

  int countForCategory(ServiceCategory cat) =>
      zoneItems.where((i) => i.category == cat).length;

  int countForZone(ServiceZone zone) =>
      allItems.where((i) => i.zone == zone).length;

  List<String> get availableSubcategories {
    final cat = _selectedCategory;
    if (cat == null) return const [];
    final subs = zoneItems
        .where((i) => i.category == cat && i.subcategory.isNotEmpty)
        .map((i) => i.subcategory)
        .toSet()
        .toList();
    subs.sort();
    return subs;
  }

  List<ServiceItem> get filteredItems {
    final q = normalizeArabic(_searchQuery);
    return zoneItems.where((item) {
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (_selectedSubcategory != 'all' &&
          item.subcategory != _selectedSubcategory) {
        return false;
      }
      if (_only24h && !item.is24h) return false;
      if (_onlyVerified && !item.verified) return false;
      if (q.isNotEmpty) {
        final haystack = normalizeArabic(
          [
            item.name,
            item.category.title,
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
    }).toList();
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

    _isLoaded = true;
    notifyListeners();

    _attachCloudListeners();
  }

  void _attachCloudListeners() {
    final backend = _cloudBackend;
    if (backend == null) return;

    _currentUser = backend.currentUser;
    _authSub?.cancel();
    _authSub = backend.authStateChanges.listen(
      (user) {
        _currentUser = user;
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

  String _formatNow() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _cloudSub?.cancel();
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
