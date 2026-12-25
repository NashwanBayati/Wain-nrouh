import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'firebase_options.dart';

/// ربط Firebase: تسجيل رقم الموبايل + حفظ البيانات في Firestore.
/// كل الدوال محمية بـ try/catch حتى يبقى التطبيق شغال حتى لو انقطع الاتصال.
class FirebaseService {
  static bool ready = false;

  static Future<void> init() async {
    try {
      final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: isAndroid ? AppFirebaseConfig.androidApiKey : AppFirebaseConfig.apiKey,
          authDomain: kIsWeb ? AppFirebaseConfig.authDomain : null,
          projectId: AppFirebaseConfig.projectId,
          storageBucket: AppFirebaseConfig.storageBucket,
          messagingSenderId: AppFirebaseConfig.messagingSenderId,
          appId: isAndroid ? AppFirebaseConfig.androidAppId : AppFirebaseConfig.appId,
        ),
      );
      ready = true;
    } catch (_) {
      ready = false;
    }
  }

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static User? get currentUser => ready ? FirebaseAuth.instance.currentUser : null;

  /// إرسال رمز التحقق لرقم عراقي بصيغة +9647xxxxxxxx
  static Future<void> sendOtp(
    String phoneE164, {
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onError,
    required void Function(UserCredential credential) onAutoVerified,
  }) async {
    if (!ready) {
      onError('Firebase غير مهيأ بعد');
      return;
    }
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phoneE164,
      verificationCompleted: (credential) async {
        final result = await FirebaseAuth.instance.signInWithCredential(credential);
        onAutoVerified(result);
      },
      verificationFailed: (e) => onError(e.message ?? 'فشل إرسال الرمز'),
      codeSent: (verificationId, _) => onCodeSent(verificationId),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  static Future<UserCredential> verifyOtp(String verificationId, String smsCode) {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  /// إنشاء/قراءة ملف المستخدم مع نوع الحساب (visitor/owner)
  static Future<String> ensureUserProfile(String phone, String accountType) async {
    final user = currentUser;
    if (!ready || user == null) return accountType;
    try {
      final ref = _db.collection('users').doc(user.uid);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({
          'phone': phone,
          'accountType': accountType,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return accountType;
      }
      return (snap.data()?['accountType'] as String?) ?? accountType;
    } catch (_) {
      return accountType;
    }
  }

  static Future<bool> sendAdminMessage(String fromType, String phone, String text) async {
    if (!ready || currentUser == null) return false;
    try {
      await _db.collection('adminMessages').add({
        'fromUid': currentUser!.uid,
        'fromType': fromType,
        'phone': phone,
        'text': text,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> submitRestaurant(Map<String, dynamic> data) async {
    if (!ready || currentUser == null) return false;
    try {
      await _db.collection('restaurants').add({
        ...data,
        'ownerUid': currentUser!.uid,
        'status': 'pending',
        'featured': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestAd(String restaurantName, String phone, String details) async {
    if (!ready || currentUser == null) return false;
    try {
      await _db.collection('adRequests').add({
        'restaurantName': restaurantName,
        'ownerUid': currentUser!.uid,
        'phone': phone,
        'details': details,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> loadSettings() async {
    if (!ready) return null;
    try {
      final snap = await _db.collection('settings').doc('app').get();
      return snap.data();
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> loadPublishedRestaurants() async {
    if (!ready) return [];
    try {
      final snap = await _db
          .collection('restaurants')
          .where('status', isEqualTo: 'published')
          .get();
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {
      return [];
    }
  }
}

// --- إضافات: تعليقات، إعجاب، صور، موقع ---
extension FirebaseServiceExtras on FirebaseService {
  static Future<bool> addComment(String restaurantId, String text) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return false;
    try {
      await FirebaseFirestore.instance
          .collection('restaurants').doc(restaurantId)
          .collection('comments').add({
        'uid': FirebaseService.currentUser!.uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) { return false; }
  }

  static Future<List<String>> loadComments(String restaurantId) async {
    if (!FirebaseService.ready) return [];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('restaurants').doc(restaurantId)
          .collection('comments')
          .orderBy('createdAt', descending: true).limit(50).get();
      return snap.docs.map((d) => (d.data()['text'] as String?) ?? '').where((t) => t.isNotEmpty).toList();
    } catch (_) { return []; }
  }

  static Future<bool> toggleLike(String restaurantId, bool like) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return false;
    try {
      final ref = FirebaseFirestore.instance
          .collection('restaurants').doc(restaurantId)
          .collection('likes').doc(FirebaseService.currentUser!.uid);
      if (like) {
        await ref.set({'createdAt': FieldValue.serverTimestamp()});
      } else {
        await ref.delete();
      }
      return true;
    } catch (_) { return false; }
  }

  static Future<int> likeCount(String restaurantId) async {
    if (!FirebaseService.ready) return 0;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('restaurants').doc(restaurantId)
          .collection('likes').count().get();
      return snap.count ?? 0;
    } catch (_) { return 0; }
  }

  static Future<void> saveUserLocation(double lat, double lng) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users').doc(FirebaseService.currentUser!.uid)
          .set({'lat': lat, 'lng': lng, 'locationUpdatedAt': FieldValue.serverTimestamp()},
              SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<String?> uploadRestaurantPhoto(Uint8List bytes, String fileName) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return null;
    try {
      final ref = FirebaseStorage.instance
          .ref('restaurants/${FirebaseService.currentUser!.uid}/$fileName');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } catch (_) { return null; }
  }

  static Future<void> signOut() async {
    if (!FirebaseService.ready) return;
    try { await FirebaseAuth.instance.signOut(); } catch (_) {}
  }
}

// --- تقييم، إشعارات، أماكن تاريخية ---
extension FirebaseServiceMore on FirebaseService {
  static Future<bool> rateRestaurant(String restaurantId, int stars) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return false;
    try {
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId)
          .collection('ratings').doc(FirebaseService.currentUser!.uid)
          .set({'stars': stars, 'createdAt': FieldValue.serverTimestamp()});
      return true;
    } catch (_) { return false; }
  }

  static Future<double> averageRating(String restaurantId) async {
    if (!FirebaseService.ready) return 0;
    try {
      final snap = await FirebaseFirestore.instance.collection('restaurants')
          .doc(restaurantId).collection('ratings').get();
      if (snap.docs.isEmpty) return 0;
      final total = snap.docs.fold<num>(0, (a, d) => a + ((d.data()['stars'] as num?) ?? 0));
      return total / snap.docs.length;
    } catch (_) { return 0; }
  }

  static Future<List<Map<String, dynamic>>> loadNotifications() async {
    if (!FirebaseService.ready) return [];
    try {
      final snap = await FirebaseFirestore.instance.collection('notifications')
          .orderBy('createdAt', descending: true).limit(30).get();
      return snap.docs.map((d) => d.data()).toList();
    } catch (_) { return []; }
  }

  static Future<bool> saveHistoricalPlace(Map<String, dynamic> data) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return false;
    try {
      await FirebaseFirestore.instance.collection('historicalPlaces').add({
        ...data,
        'createdBy': FirebaseService.currentUser!.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) { return false; }
  }

  static Future<List<Map<String, dynamic>>> loadHistoricalPlaces() async {
    if (!FirebaseService.ready) return [];
    try {
      final snap = await FirebaseFirestore.instance.collection('historicalPlaces').get();
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) { return []; }
  }
}

// --- صلاحية المطعم (الأدمن) ---
extension FirebaseServiceValidity on FirebaseService {
  static Future<bool> setRestaurantValidity(String restaurantId, DateTime validUntil) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return false;
    try {
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId)
          .update({'validUntil': Timestamp.fromDate(validUntil)});
      return true;
    } catch (_) { return false; }
  }

  static Future<bool> deleteRestaurant(String restaurantId) async {
    if (!FirebaseService.ready || FirebaseService.currentUser == null) return false;
    try {
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId).delete();
      return true;
    } catch (_) { return false; }
  }
}

// --- تسجيل بسيط بدون SMS ---
extension FirebaseServiceSimple on FirebaseService {
  static Future<bool> simpleRegister(String name, String phone, String accountType) async {
    if (!FirebaseService.ready) return false;
    try {
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      final uid = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'displayName': name,
        'phone': phone,
        'accountType': accountType,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) { return false; }
  }
}
