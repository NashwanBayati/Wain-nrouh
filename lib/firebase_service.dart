import 'dart:async';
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

  static User? get verifiedUser {
    final user = currentUser;
    return user != null && !user.isAnonymous && (user.phoneNumber?.isNotEmpty ?? false)
        ? user : null;
  }

  static Stream<User?> get authChanges => ready
      ? FirebaseAuth.instance.authStateChanges()
      : Stream<User?>.value(null);

  // The profile can be created shortly after Firebase emits authStateChanges.
  // Refresh listeners then (and never reuse a profile from another UID).
  static final _profileRefresh = StreamController<void>.broadcast();
  static Stream<void> get profileChanges => _profileRefresh.stream;

  /// Use the platform-specific Firebase phone verification flow.
  /// No account is considered verified until Firebase has authenticated it.
  static Future<PhoneCodeSession> requestPhoneCode(String phoneE164) async {
    if (!ready) throw StateError('Firebase unavailable');
    final auth = FirebaseAuth.instance;
    if (kIsWeb) {
      final result = await auth.signInWithPhoneNumber(phoneE164);
      return PhoneCodeSession((code) async { await result.confirm(code); });
    }
    final session = Completer<PhoneCodeSession>();
    await auth.verifyPhoneNumber(
      phoneNumber: phoneE164,
      verificationCompleted: (credential) {
        if (!session.isCompleted) {
          session.complete(PhoneCodeSession(
            (_) async { await auth.signInWithCredential(credential); },
            requiresCode: false,
          ));
        }
      },
      verificationFailed: (error) {
        if (!session.isCompleted) session.completeError(error);
      },
      codeSent: (verificationId, _) {
        if (!session.isCompleted) {
          session.complete(PhoneCodeSession((code) async {
            await auth.signInWithCredential(PhoneAuthProvider.credential(
              verificationId: verificationId, smsCode: code,
            ));
          }));
        }
      },
      codeAutoRetrievalTimeout: (_) {
        if (!session.isCompleted) session.completeError(TimeoutException('Phone verification'));
      },
    );
    return session.future.timeout(const Duration(seconds: 90));
  }

  static Future<bool> _isPhoneSession(User user) async {
    try {
      final result = await user.getIdTokenResult();
      return currentUser?.uid == user.uid && result.signInProvider == 'phone';
    } catch (_) { return false; }
  }

  /// Read ordinary user roles only; no client user-profile field is ever
  /// trusted as evidence of administrator privileges.
  static Future<String?> readVerifiedRole() async {
    final user = verifiedUser;
    if (user == null || !await _isPhoneSession(user)) return null;
    try {
      final snap = await _db.collection('users').doc(user.uid)
          .get(const GetOptions(source: Source.server));
      if (verifiedUser?.uid != user.uid) return null;
      final role = snap.data()?['accountType'];
      return role == 'visitor' || role == 'owner'
          ? role as String : null;
    } catch (_) {
      return null;
    }
  }

  /// Only a currently Google-authenticated, verified email and an active
  /// server-controlled registry document can authorize administration.
  static Future<bool> isVerifiedAdmin() async {
    final user = currentUser;
    final email = user?.email?.trim().toLowerCase();
    if (user == null || user.isAnonymous || email == null || email.isEmpty || !user.emailVerified) {
      return false;
    }
    try {
      final token = await user.getIdTokenResult();
      if (token.signInProvider != 'google.com' || currentUser?.uid != user.uid) return false;
      final snap = await _db.collection('adminEmails').doc(email)
          .get(const GetOptions(source: Source.server));
      return currentUser?.uid == user.uid && snap.data()?['active'] == true;
    } catch (_) { return false; }
  }

  static bool get googleAdminAvailableOnPlatform => kIsWeb;

  /// Use the Firebase-supported web popup. Native OAuth requires separate
  /// platform configuration; until configured, use the browser admin page.
  /// Never link an old anonymous profile to the new Google identity.
  static Future<bool> signInGoogleAdmin() async {
    if (!ready || !googleAdminAvailableOnPlatform) return false;
    final auth = FirebaseAuth.instance;
    try {
      final provider = GoogleAuthProvider();
      provider.setCustomParameters({'prompt': 'select_account'});
      final result = await auth.signInWithPopup(provider);
      if (await isVerifiedAdmin()) return true;
      // Do not keep a Google account that is not authorized by the registry.
      if (result.user?.uid != null && auth.currentUser?.uid == result.user!.uid) {
        await auth.signOut();
      }
      return false;
    } catch (_) { return false; }
  }

  /// Create a normal account only; preserve existing server-managed roles.
  /// The phone is derived from the verified Firebase identity, not user input.
  static Future<String?> ensureVerifiedUserProfile(String displayName, String requestedRole) async {
    final user = verifiedUser;
    if (user == null || !['owner', 'visitor'].contains(requestedRole) || !await _isPhoneSession(user)) return null;
    try {
      final role = await _db.runTransaction<String>((transaction) async {
        final ref = _db.collection('users').doc(user.uid);
        final snap = await transaction.get(ref);
        if (verifiedUser?.uid != user.uid) throw StateError('Account changed');
        if (snap.exists) {
          final role = snap.data()?['accountType'];
          if (role != 'visitor' && role != 'owner') {
            throw StateError('Unknown account role');
          }
          transaction.update(ref, {'phone': user.phoneNumber!});
          return role as String;
        }
        transaction.set(ref, {
          'phone': user.phoneNumber!,
          'displayName': displayName,
          'accountType': requestedRole,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return requestedRole;
      });
      if (verifiedUser?.uid != user.uid) return null;
      _profileRefresh.add(null);
      return role;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, Set<String>>?> loadFavorites(String uid) async {
    final user = verifiedUser;
    if (user == null || user.uid != uid || !await _isPhoneSession(user)) return null;
    try {
      final snap = await _db.collection('users').doc(uid).get();
      if (verifiedUser?.uid != uid || !snap.exists) return null;
      Set<String> read(String field) {
        final value = snap.data()?[field];
        return value is List ? value.whereType<String>().toSet() : <String>{};
      }
      return {'restaurants': read('favoriteRestaurants'), 'evenings': read('favoriteEvenings')};
    } catch (_) { return null; }
  }

  static Future<bool> updateFavorite(String uid, String id, {required bool evening, required bool add}) async {
    final user = verifiedUser;
    if (user == null || user.uid != uid || id.isEmpty || !await _isPhoneSession(user)) return false;
    try {
      await _db.collection('users').doc(uid).update({
        (evening ? 'favoriteEvenings' : 'favoriteRestaurants'):
            add ? FieldValue.arrayUnion([id]) : FieldValue.arrayRemove([id]),
      });
      return verifiedUser?.uid == uid;
    } catch (_) { return false; }
  }

  static Future<bool> sendAdminMessage(String fromType, String phone, String text) async {
    if (!ready || verifiedUser == null) return false;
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

  static Future<Map<String,Set<String>>?> loadOutingLists(String uid) async {
    final user=verifiedUser;
    if(user==null||user.uid!=uid||!await _isPhoneSession(user))return null;
    try {
      final doc=await _db.collection('users').doc(uid).get(const GetOptions(source:Source.server));
      if(verifiedUser?.uid!=uid||!doc.exists)return null;
      final raw=doc.data()?['outingLists'];
      return {for(final key in ['want','visited','family','occasion','upcoming'])key:raw is Map&&raw[key] is List?(raw[key] as List).whereType<String>().toSet():<String>{}};
    } catch (_) { return null; }
  }
  static Future<bool> updateOutingList(String uid,String key,String id,bool add) async {
    final user=verifiedUser;
    if(user==null||user.uid!=uid||!['want','visited','family','occasion','upcoming'].contains(key)||!await _isPhoneSession(user))return false;
    try {
      await _db.collection('users').doc(uid).update({'outingLists.$key':add?FieldValue.arrayUnion([id]):FieldValue.arrayRemove([id])});
      return verifiedUser?.uid==uid;
    }catch(_){return false;}
  }

  static Future<bool> requestAccountDeletion() async {
    final user = verifiedUser;
    if (user == null || !await _isPhoneSession(user)) return false;
    try {
      final inbox = _db.collection('adminMessages');
      final pending = await inbox.where('fromUid', isEqualTo: user.uid)
          .where('fromType', isEqualTo: 'طلب حذف الحساب').limit(1)
          .get(const GetOptions(source: Source.server));
      if (verifiedUser?.uid != user.uid) return false;
      if (pending.docs.isNotEmpty) return true;
      // Use a random document ID: a malicious client cannot reserve another
      // account's predictable ID. Administration also deduplicates by UID.
      await inbox.add({
        'fromUid': user.uid,
        'fromType': 'طلب حذف الحساب',
        'phone': user.phoneNumber!,
        'text': 'أطلب حذف حسابي والبيانات المرتبطة به. يرجى التحقق وإكمال الطلب.',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return verifiedUser?.uid == user.uid;
    } catch (_) { return false; }
  }

  static Future<bool> reportContent(String details) async {
    final user = verifiedUser;
    if (user == null || !await _isPhoneSession(user) || verifiedUser?.uid != user.uid) return false;
    if (details.trim().isEmpty || details.length > 2000) return false;
    return sendAdminMessage('بلاغ محتوى', user.phoneNumber!, details);
  }

  static Future<bool> submitRestaurant(Map<String, dynamic> data) async {
    if (!ready || verifiedUser == null) return false;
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
    if (!ready || verifiedUser == null) return false;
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
      return snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
    } catch (_) {
      return [];
    }
  }
}

class WainComment {
  const WainComment(this.id, this.uid, this.text);
  final String id, uid, text;
}

// --- إضافات: تعليقات، إعجاب، صور، موقع ---
extension FirebaseServiceExtras on FirebaseService {
  static Future<bool> addComment(String restaurantId, String text) async {
    if (!FirebaseService.ready || FirebaseService.verifiedUser == null) return false;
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

  static Future<List<WainComment>> loadComments(String restaurantId) async {
    if (!FirebaseService.ready) return [];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('restaurants').doc(restaurantId)
          .collection('comments')
          .orderBy('createdAt', descending: true).limit(50).get();
      return snap.docs.map((d) => WainComment(d.id,
          d.data()['uid'] is String ? d.data()['uid'] as String : '',
          d.data()['text'] is String ? d.data()['text'] as String : ''))
          .where((c) => c.text.isNotEmpty).toList();
    } catch (_) { return []; }
  }

  static Future<bool> toggleLike(String restaurantId, bool like) async {
    if (!FirebaseService.ready || FirebaseService.verifiedUser == null) return false;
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
    if (!FirebaseService.ready || FirebaseService.verifiedUser == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users').doc(FirebaseService.currentUser!.uid)
          .set({'lat': lat, 'lng': lng, 'locationUpdatedAt': FieldValue.serverTimestamp()},
              SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<String?> uploadRestaurantPhoto(Uint8List bytes, String fileName) async {
    final user = FirebaseService.currentUser;
    if (user == null || !(await FirebaseService._isPhoneSession(user) || await FirebaseService.isVerifiedAdmin())) return null;
    if (FirebaseService.currentUser?.uid != user.uid) return null;
    try {
      final ref = FirebaseStorage.instance
          .ref('restaurants/${user.uid}/$fileName');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } catch (_) { return null; }
  }

  static Future<bool> signOut() async {
    if (!FirebaseService.ready) return false;
    try { await FirebaseAuth.instance.signOut(); return true; } catch (_) { return false; }
  }
}

// --- تقييم، إشعارات، أماكن تاريخية ---
extension FirebaseServiceMore on FirebaseService {
  static Future<bool> rateRestaurant(String restaurantId, int stars) async {
    if (!FirebaseService.ready || FirebaseService.verifiedUser == null) return false;
    try {
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId)
          .collection('ratings').doc(FirebaseService.currentUser!.uid)
          .set({'stars': stars, 'createdAt': FieldValue.serverTimestamp()});
      return true;
    } catch (_) { return false; }
  }

  static Future<bool> rateExperience(String restaurantId, Map<String,int> scores) async {
    final user = FirebaseService.verifiedUser;
    if (!FirebaseService.ready || user == null || scores.length != 6 || scores.values.any((v) => v < 1 || v > 5)) return false;
    try {
      final stars = (scores.values.reduce((a,b)=>a+b)/scores.length).round();
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId)
        .collection('ratings').doc(user.uid).set({'stars':stars,'aspects':scores,'createdAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
      return FirebaseService.verifiedUser?.uid == user.uid;
    } catch (_) { return false; }
  }
  static Future<Map<String,double>> averageExperience(String restaurantId) async {
    if (!FirebaseService.ready) return {};
    try {
      final rows = await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId).collection('ratings').get();
      final totals = <String,int>{}, counts = <String,int>{};
      for(final row in rows.docs){final aspects=row.data()['aspects'];if(aspects is! Map)continue;
        for(final key in ['food','clean','service','price','mood','family']){final v=aspects[key];if(v is int&&v>=1&&v<=5){totals[key]=(totals[key]??0)+v;counts[key]=(counts[key]??0)+1;}}}
      return {for(final k in totals.keys)k:totals[k]!/counts[k]!};
    } catch (_) { return {}; }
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
    if (!await FirebaseService.isVerifiedAdmin()) return false;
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
      return snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
    } catch (_) { return []; }
  }
}

// --- صلاحية المطعم (الأدمن) ---
extension FirebaseServiceValidity on FirebaseService {
  static Future<bool> setRestaurantValidity(String restaurantId, DateTime validUntil) async {
    if (!await FirebaseService.isVerifiedAdmin()) return false;
    try {
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId)
          .update({'validUntil': Timestamp.fromDate(validUntil)});
      return true;
    } catch (_) { return false; }
  }

  static Future<bool> deleteRestaurant(String restaurantId) async {
    if (!await FirebaseService.isVerifiedAdmin()) return false;
    try {
      await FirebaseFirestore.instance.collection('restaurants').doc(restaurantId).delete();
      return true;
    } catch (_) { return false; }
  }
}

// --- رسائل الإدارة والرد عليها ---
extension FirebaseServiceMessages on FirebaseService {
  /// Admin inbox: real user messages from Firestore, newest first.
  static Future<List<Map<String, dynamic>>> loadAdminMessages() async {
    if (!await FirebaseService.isVerifiedAdmin()) return [];
    try {
      final snap = await FirebaseFirestore.instance.collection('adminMessages')
          .orderBy('createdAt', descending: true).limit(100).get();
      return snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
    } catch (_) { return []; }
  }

  /// Admin reply stored on the message itself, so the sender sees it in-app.
  static Future<bool> replyAdminMessage(String id, String text) async {
    if (!await FirebaseService.isVerifiedAdmin() || id.isEmpty || text.trim().isEmpty) return false;
    try {
      await FirebaseFirestore.instance.collection('adminMessages').doc(id).update({
        'replyText': text.trim(),
        'replyAt': FieldValue.serverTimestamp(),
        'read': true,
      });
      return true;
    } catch (_) { return false; }
  }

  static Future<bool> markAdminMessageRead(String id) async {
    if (!await FirebaseService.isVerifiedAdmin() || id.isEmpty) return false;
    try {
      await FirebaseFirestore.instance.collection('adminMessages').doc(id)
          .update({'read': true});
      return true;
    } catch (_) { return false; }
  }

  /// The signed-in user's own messages with any admin replies.
  /// Sorted client-side to avoid needing a composite Firestore index.
  static Future<List<Map<String, dynamic>>> loadMyAdminMessages() async {
    final user = FirebaseService.verifiedUser;
    if (user == null) return [];
    try {
      final snap = await FirebaseFirestore.instance.collection('adminMessages')
          .where('fromUid', isEqualTo: user.uid).limit(50).get();
      final rows = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      int millis(Map<String, dynamic> row) {
        final value = row['createdAt'];
        return value is Timestamp ? value.millisecondsSinceEpoch : 0;
      }
      rows.sort((a, b) => millis(b).compareTo(millis(a)));
      return rows;
    } catch (_) { return []; }
  }
}

/// A Firebase-backed SMS confirmation, or an automatically verified native credential.
class PhoneCodeSession {
  PhoneCodeSession(this.confirm, {this.requiresCode = true});
  final Future<void> Function(String) confirm;
  final bool requiresCode;
}

/// Review photographs are staged privately and become visible only after a
/// verified administrator approves an immutable image. No download token or
/// arbitrary external image URL is written to the public document.
class ExperiencePhotoService {
  static const maxBytes = 3 * 1024 * 1024;
  static CollectionReference<Map<String,dynamic>> get _photos => FirebaseFirestore.instance.collection('experiencePhotos');
  static Reference _image(String id) => FirebaseStorage.instance.ref('experiencePhotos/$id/image');
  static String? imageContentType(Uint8List bytes) {
    if(bytes.length < 12 || bytes.length >= maxBytes) return null;
    if(bytes[0]==255&&bytes[1]==216&&bytes[2]==255) return 'image/jpeg';
    if(bytes[0]==137&&bytes[1]==80&&bytes[2]==78&&bytes[3]==71&&bytes[4]==13&&bytes[5]==10&&bytes[6]==26&&bytes[7]==10) return 'image/png';
    if(String.fromCharCodes(bytes.take(4))=='RIFF'&&String.fromCharCodes(bytes.skip(8).take(4))=='WEBP') return 'image/webp';
    return null;
  }
  static Future<bool> submit(String restaurantId, Uint8List bytes) async {
    final user=FirebaseService.verifiedUser;
    final type=imageContentType(bytes);
    if(!FirebaseService.ready||user==null||type==null)return false;
    final doc=_photos.doc();
    try {
      await doc.set({'restaurantId':restaurantId,'uid':user.uid,'status':'pending','ready':false,'createdAt':FieldValue.serverTimestamp()});
      if(FirebaseService.verifiedUser?.uid!=user.uid)return false;
      await _image(doc.id).putData(bytes,SettableMetadata(contentType:type));
      if(FirebaseService.verifiedUser?.uid!=user.uid)return false;
      await doc.update({'ready':true});
      return true;
    } catch (_) {
      // Best-effort removal; a failed staged upload never becomes public.
      if(FirebaseService.verifiedUser?.uid==user.uid){try{await _image(doc.id).delete();}catch(_){}try{await doc.delete();}catch(_){}}
      return false;
    }
  }
  static List<Map<String,dynamic>> _rows(QuerySnapshot<Map<String,dynamic>> snap)=>snap.docs.map((d)=>{...d.data(),'id':d.id}).toList();
  static Future<List<Map<String,dynamic>>> listApproved(String restaurantId) async {
    if(!FirebaseService.ready)return [];
    final result=await _photos.where('restaurantId',isEqualTo:restaurantId).where('status',isEqualTo:'approved').limit(40).get();
    return _rows(result);
  }
  static Future<List<Map<String,dynamic>>> listMine(String restaurantId) async {
    final uid=FirebaseService.verifiedUser?.uid;
    if(!FirebaseService.ready||uid==null)return [];
    final rows=_rows(await _photos.where('restaurantId',isEqualTo:restaurantId).where('uid',isEqualTo:uid).limit(40).get());
    return FirebaseService.verifiedUser?.uid==uid?rows:[];
  }
  static Future<List<Map<String,dynamic>>> pending() async {
    if(!await FirebaseService.isVerifiedAdmin())throw StateError('Admin not verified');
    return _rows(await _photos.where('status',isEqualTo:'pending').where('ready',isEqualTo:true).limit(50).get(const GetOptions(source:Source.server)));
  }
  static Future<Uint8List?> download(String id) async {try{return await _image(id).getData(maxBytes);}catch(_){return null;}}
  static Future<bool> approve(String id) async {
    if(!await FirebaseService.isVerifiedAdmin())return false;
    try{await _photos.doc(id).update({'status':'approved'});return true;}catch(_){return false;}
  }
  static Future<bool> remove(String id) async {
    if(!FirebaseService.ready||FirebaseService.currentUser==null)return false;
    try {
      try{await _image(id).delete();}on FirebaseException catch(e){if(e.code!='object-not-found')rethrow;}
      await _photos.doc(id).delete();return true;
    }catch(_){return false;}
  }
}
