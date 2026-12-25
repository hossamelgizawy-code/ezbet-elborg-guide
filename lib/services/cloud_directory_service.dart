import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/admin_entry.dart';
import '../models/custom_category.dart';
import '../models/news_item.dart';
import '../models/service_item.dart';

/// Lightweight representation of a signed-in user for UI and tests.
class CloudUser {
  const CloudUser({
    required this.uid,
    required this.email,
    required this.emailVerified,
    this.displayName = '',
  });

  final String uid;
  final String email;
  final bool emailVerified;
  final String displayName;

  bool get isOwner =>
      emailVerified &&
      email.trim().toLowerCase() == AppConfig.ownerEmail.trim().toLowerCase();
}

/// Abstract backend so unit/widget tests can run without live Firebase access.
abstract class CloudDirectoryBackend {
  Stream<List<ServiceItem>> watchServices();
  Future<List<ServiceItem>> fetchServices();
  Stream<List<CustomCategoryItem>> watchCategories();
  Stream<List<NewsItem>> watchNews();
  Stream<AppDisplaySettings?> watchAppSettings();
  Stream<List<AdminEntry>> watchAdmins();
  Stream<bool> watchIsListedAdmin(String email);
  Stream<CloudUser?> get authStateChanges;
  CloudUser? get currentUser;
  Future<CloudUser?> signInWithGoogle();
  Future<void> signOut();
  Future<void> saveService(ServiceItem item);
  Future<void> deleteService(String id);
  Future<void> saveCustomCategory(CustomCategoryItem item);
  Future<void> deleteCustomCategory(String id);
  Future<void> saveNewsItem(NewsItem item);
  Future<void> deleteNewsItem(String id);
  Future<void> saveAppSettings(AppDisplaySettings settings);
  Future<void> saveAdmin(AdminEntry entry);
  Future<void> deleteAdmin(String email);
}

class CloudOperationException implements Exception {
  const CloudOperationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FirebaseCloudDirectoryBackend implements CloudDirectoryBackend {
  FirebaseCloudDirectoryBackend({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore =
           firestore ??
           FirebaseFirestore.instanceFor(
             app: Firebase.app(),
             databaseId: AppConfig.firebaseDatabaseId,
           ),
       _auth = auth ?? FirebaseAuth.instance {
    // Keep Firestore offline cache enabled for instant startup without internet.
    _firestore.settings = const Settings(persistenceEnabled: true);
  }

  static const String _servicesCollection = 'services';
  static const String _categoriesCollection = 'categories';
  static const String _newsCollection = 'news';
  static const String _settingsCollection = 'settings';
  static const String _adminsCollection = 'admins';
  static const String _appSettingsDoc = 'app';

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _servicesRef =>
      _firestore.collection(_servicesCollection);

  CollectionReference<Map<String, dynamic>> get _categoriesRef =>
      _firestore.collection(_categoriesCollection);

  CollectionReference<Map<String, dynamic>> get _newsRef =>
      _firestore.collection(_newsCollection);

  DocumentReference<Map<String, dynamic>> get _appSettingsRef =>
      _firestore.collection(_settingsCollection).doc(_appSettingsDoc);

  CollectionReference<Map<String, dynamic>> get _adminsRef =>
      _firestore.collection(_adminsCollection);

  CloudUser? _mapUser(User? user) {
    if (user == null) return null;
    return CloudUser(
      uid: user.uid,
      email: user.email ?? '',
      emailVerified: user.emailVerified,
      displayName: user.displayName ?? '',
    );
  }

  void _requireOwner() {
    final user = currentUser;
    if (user == null || !user.isOwner) {
      throw const CloudOperationException(
        'هذا الإجراء مخصص لحساب المالك الأساسي فقط.',
      );
    }
  }

  void _requireVerifiedUser() {
    final user = currentUser;
    if (user == null || !user.emailVerified) {
      throw const CloudOperationException(
        'يلزم تسجيل الدخول بحساب المالك أو أحد المشرفين المعتمدين لإجراء هذا التعديل.',
      );
    }
  }

  void _logFirestoreError({
    required Object error,
    required String operationType,
    required String path,
  }) {
    final user = _auth.currentUser;
    final info = {
      'error': error.toString(),
      'operationType': operationType,
      'path': path,
      'authInfo': {
        'userId': user?.uid,
        'email': user?.email,
        'emailVerified': user?.emailVerified,
      },
    };
    debugPrint('FirestoreErrorInfo: ${jsonEncode(info)}');
  }

  List<ServiceItem> _mapServices(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final items = <ServiceItem>[];
    for (final doc in snapshot.docs) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      data['isSynced'] = true;
      items.add(ServiceItem.fromJson(data));
    }
    return items;
  }

  List<CustomCategoryItem> _mapCategories(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final items = <CustomCategoryItem>[];
    for (final doc in snapshot.docs) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      items.add(CustomCategoryItem.fromJson(data));
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  List<NewsItem> _mapNews(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final items = <NewsItem>[];
    for (final doc in snapshot.docs) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      items.add(NewsItem.fromJson(data));
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Stream<List<ServiceItem>> watchServices() {
    return _servicesRef.snapshots().map(_mapServices);
  }

  @override
  Stream<List<CustomCategoryItem>> watchCategories() {
    return _categoriesRef.snapshots().map(_mapCategories);
  }

  @override
  Stream<List<NewsItem>> watchNews() {
    return _newsRef.snapshots().map(_mapNews);
  }

  @override
  Stream<AppDisplaySettings?> watchAppSettings() {
    return _appSettingsRef.snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return null;
      return AppDisplaySettings.fromJson(data);
    });
  }

  @override
  Stream<List<AdminEntry>> watchAdmins() {
    return _adminsRef.snapshots().map((snapshot) {
      final list = <AdminEntry>[];
      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['email'] = doc.id;
        list.add(AdminEntry.fromJson(data));
      }
      list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
      return list;
    });
  }

  @override
  Stream<bool> watchIsListedAdmin(String email) {
    final clean = normalizeAdminEmail(email);
    if (clean.isEmpty) return Stream.value(false);
    return _adminsRef.doc(clean).snapshots().map((snap) {
      final data = snap.data();
      return snap.exists && data != null && data['active'] == true;
    });
  }

  @override
  Future<List<ServiceItem>> fetchServices() async {
    try {
      final snap = await _servicesRef.get(
        const GetOptions(source: Source.serverAndCache),
      );
      return _mapServices(snap);
    } on FirebaseException catch (e) {
      _logFirestoreError(
        error: e,
        operationType: 'list',
        path: _servicesCollection,
      );
      throw const CloudOperationException(
        'تعذّر تحميل أحدث البيانات من السحابة. تأكد من اتصالك بالإنترنت.',
      );
    }
  }

  @override
  Stream<CloudUser?> get authStateChanges =>
      _auth.authStateChanges().map(_mapUser);

  @override
  CloudUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<CloudUser?> signInWithGoogle() async {
    try {
      final provider = GoogleAuthProvider()..setCustomParameters({
        'prompt': 'select_account',
      });
      final cred = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      final user = _mapUser(cred.user);
      if (user == null) return null;
      if (!user.isOwner) {
        final cleanEmail = normalizeAdminEmail(user.email);
        bool allowed = false;
        if (user.emailVerified && cleanEmail.isNotEmpty) {
          try {
            final snap = await _adminsRef
                .doc(cleanEmail)
                .get(const GetOptions(source: Source.server));
            allowed = snap.exists && snap.data()?['active'] == true;
          } on FirebaseException catch (e) {
            _logFirestoreError(
              error: e,
              operationType: 'get',
              path: '$_adminsCollection/$cleanEmail',
            );
            allowed = false;
          }
        }
        if (!allowed) {
          await _auth.signOut();
          throw CloudOperationException(
            'الحساب (${user.email}) غير مصرح له بإدارة الدليل. تسجيل الدخول مخصص للمالك أو المشرفين المعتمدين فقط.',
          );
        }
      }
      return user;
    } on CloudOperationException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'canceled' ||
          e.code == 'web-context-canceled' ||
          e.code == 'popup-closed-by-user') {
        return null;
      }
      debugPrint('FirebaseAuthException (${e.code}): ${e.message}');
      throw CloudOperationException(
        'تعذّر إتمام تسجيل الدخول بحساب Google (${e.code}).',
      );
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      throw const CloudOperationException(
        'تعذّر فتح شاشة تسجيل الدخول بحساب Google على هذا الجهاز.',
      );
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> saveService(ServiceItem item) async {
    _requireVerifiedUser();
    final cleanId = item.id.trim();
    final path = '$_servicesCollection/$cleanId';
    try {
      final payload = item.copyWith(id: cleanId).toFirestoreJson();
      await _servicesRef.doc(cleanId).set(payload);
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'write', path: path);
      if (e.code == 'permission-denied') {
        throw const CloudOperationException(
          'تم رفض الصلاحية من خادم الأمان. تأكد أن حسابك مفعّل كمالك أو مشرف.',
        );
      }
      throw const CloudOperationException(
        'تعذّر حفظ الخدمة على السحابة. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  @override
  Future<void> deleteService(String id) async {
    _requireVerifiedUser();
    final cleanId = id.trim();
    final path = '$_servicesCollection/$cleanId';
    try {
      await _servicesRef.doc(cleanId).delete();
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'delete', path: path);
      if (e.code == 'permission-denied') {
        throw const CloudOperationException(
          'تم رفض صلاحية الحذف. تأكد أن حسابك مفعّل كمالك أو مشرف.',
        );
      }
      throw const CloudOperationException(
        'تعذّر حذف الخدمة من السحابة. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  @override
  Future<void> saveCustomCategory(CustomCategoryItem item) async {
    _requireVerifiedUser();
    final cleanId = item.id.trim();
    final path = '$_categoriesCollection/$cleanId';
    try {
      final payload = item.copyWith(id: cleanId).toFirestoreJson();
      await _categoriesRef.doc(cleanId).set(payload);
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'write', path: path);
      throw const CloudOperationException(
        'تعذّر حفظ القسم على السحابة. تحقق من الإنترنت وصلاحية الحساب.',
      );
    }
  }

  @override
  Future<void> deleteCustomCategory(String id) async {
    _requireVerifiedUser();
    final cleanId = id.trim();
    final path = '$_categoriesCollection/$cleanId';
    try {
      await _categoriesRef.doc(cleanId).delete();
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'delete', path: path);
      throw const CloudOperationException(
        'تعذّر حذف القسم من السحابة. تحقق من الإنترنت وصلاحية الحساب.',
      );
    }
  }

  @override
  Future<void> saveNewsItem(NewsItem item) async {
    _requireVerifiedUser();
    final cleanId = item.id.trim();
    final path = '$_newsCollection/$cleanId';
    try {
      final payload = item.copyWith(id: cleanId).toFirestoreJson();
      await _newsRef.doc(cleanId).set(payload);
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'write', path: path);
      throw const CloudOperationException(
        'تعذّر حفظ الخبر على السحابة. تحقق من الإنترنت وصلاحية الحساب.',
      );
    }
  }

  @override
  Future<void> deleteNewsItem(String id) async {
    _requireVerifiedUser();
    final cleanId = id.trim();
    final path = '$_newsCollection/$cleanId';
    try {
      await _newsRef.doc(cleanId).delete();
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'delete', path: path);
      throw const CloudOperationException(
        'تعذّر حذف الخبر من السحابة. تحقق من الإنترنت وصلاحية الحساب.',
      );
    }
  }

  @override
  Future<void> saveAppSettings(AppDisplaySettings settings) async {
    _requireOwner();
    final path = '$_settingsCollection/$_appSettingsDoc';
    try {
      await _appSettingsRef.set(settings.toFirestoreJson());
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'write', path: path);
      throw const CloudOperationException(
        'تعذّر حفظ إعدادات التطبيق على السحابة. تحقق من الإنترنت.',
      );
    }
  }

  @override
  Future<void> saveAdmin(AdminEntry entry) async {
    _requireOwner();
    final cleanEmail = normalizeAdminEmail(entry.email);
    final path = '$_adminsCollection/$cleanEmail';
    try {
      final payload = entry.copyWith(email: cleanEmail).toFirestoreJson();
      await _adminsRef.doc(cleanEmail).set(payload);
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'write', path: path);
      throw const CloudOperationException(
        'تعذّر حفظ حساب المشرف على السحابة. تأكد من صحة البريد الإلكتروني والإنترنت.',
      );
    }
  }

  @override
  Future<void> deleteAdmin(String email) async {
    _requireOwner();
    final cleanEmail = normalizeAdminEmail(email);
    final path = '$_adminsCollection/$cleanEmail';
    try {
      await _adminsRef.doc(cleanEmail).delete();
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'delete', path: path);
      throw const CloudOperationException(
        'تعذّر حذف حساب المشرف من السحابة. تحقق من الإنترنت.',
      );
    }
  }
}
