import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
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
  Stream<CloudUser?> get authStateChanges;
  CloudUser? get currentUser;
  Future<CloudUser?> signInWithGoogle();
  Future<void> signOut();
  Future<void> saveService(ServiceItem item);
  Future<void> deleteService(String id);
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

  static const String _collectionName = 'services';

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _servicesRef =>
      _firestore.collection(_collectionName);

  CloudUser? _mapUser(User? user) {
    if (user == null) return null;
    return CloudUser(
      uid: user.uid,
      email: user.email ?? '',
      emailVerified: user.emailVerified,
      displayName: user.displayName ?? '',
    );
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

  List<ServiceItem> _mapSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final items = <ServiceItem>[];
    for (final doc in snapshot.docs) {
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      data['isSynced'] = true;
      items.add(ServiceItem.fromJson(data));
    }
    return items;
  }

  @override
  Stream<List<ServiceItem>> watchServices() {
    return _servicesRef.snapshots().map(_mapSnapshot);
  }

  @override
  Future<List<ServiceItem>> fetchServices() async {
    try {
      final snap = await _servicesRef.get(
        const GetOptions(source: Source.serverAndCache),
      );
      return _mapSnapshot(snap);
    } on FirebaseException catch (e) {
      _logFirestoreError(
        error: e,
        operationType: 'list',
        path: _collectionName,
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
        await _auth.signOut();
        throw const CloudOperationException(
          'هذا الحساب غير مصرح له بإدارة الدليل. تسجيل الدخول مخصص لحساب مالك التطبيق فقط.',
        );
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
      throw const CloudOperationException(
        'تعذّر إتمام تسجيل الدخول بحساب Google. حاول مرة أخرى.',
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
    final user = currentUser;
    if (user == null || !user.isOwner) {
      throw const CloudOperationException(
        'يلزم تسجيل الدخول بحساب المالك لإضافة أو تعديل الخدمات.',
      );
    }
    final cleanId = item.id.trim();
    final path = '$_collectionName/$cleanId';
    try {
      final payload = item.copyWith(id: cleanId).toFirestoreJson();
      await _servicesRef.doc(cleanId).set(payload);
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'write', path: path);
      if (e.code == 'permission-denied') {
        throw const CloudOperationException(
          'تم رفض الصلاحية من خادم الأمان. تأكد من تسجيل الدخول بحساب المالك وتوافق الحقول.',
        );
      }
      throw const CloudOperationException(
        'تعذّر حفظ الخدمة على السحابة. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }

  @override
  Future<void> deleteService(String id) async {
    final user = currentUser;
    if (user == null || !user.isOwner) {
      throw const CloudOperationException(
        'يلزم تسجيل الدخول بحساب المالك لحذف الخدمات.',
      );
    }
    final cleanId = id.trim();
    final path = '$_collectionName/$cleanId';
    try {
      await _servicesRef.doc(cleanId).delete();
    } on FirebaseException catch (e) {
      _logFirestoreError(error: e, operationType: 'delete', path: path);
      if (e.code == 'permission-denied') {
        throw const CloudOperationException(
          'تم رفض صلاحية الحذف. تأكد من تسجيل الدخول بحساب المالك.',
        );
      }
      throw const CloudOperationException(
        'تعذّر حذف الخدمة من السحابة. تحقق من الإنترنت وحاول مرة أخرى.',
      );
    }
  }
}
