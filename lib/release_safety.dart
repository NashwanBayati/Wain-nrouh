import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const privacyUrl = 'https://nashwanbayati.github.io/Wain-nrouh/privacy.html';
const supportEmail = 'viterp.iq@outlook.com';
const contentRules = 'انشر معلومات وصوراً تملك حق استخدامها فقط. يُمنع الاحتيال والتحرش والتهديد والكراهية والمحتوى الجنسي أو العنيف ونشر بيانات الآخرين الخاصة. تستطيع الإدارة مراجعة المحتوى وإزالته وحظر المسيء.';

bool get nativeAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<bool> confirmContentRules(BuildContext context) async =>
    await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('قواعد النشر'),
      content: const SingleChildScrollView(child: Text(contentRules)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('أوافق وأتابع')),
      ],
    )) ?? false;

Future<bool> openSupportEmail(String subject, String body) async {
  final uri = Uri(scheme:'mailto', path:supportEmail,
      query:'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}');
  try { return await launchUrl(uri, mode: LaunchMode.externalApplication); }
  catch (_) { return false; }
}

// Device-local blocking works for visitors as well as signed-in users and
// does not publish other users' IDs or alter server data.
class ContentBlocks extends ChangeNotifier {
  final Set<String> _blocked = {};
  static const _key = 'wain_blocked_content_users_v1';
  bool blocks(String? uid) => uid != null && uid.isNotEmpty && _blocked.contains(uid);
  int get count => _blocked.length;
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _blocked.addAll(prefs.getStringList(_key) ?? const []);
      notifyListeners();
    } catch (_) {}
  }
  Future<void> block(String uid) async {
    if (uid.isEmpty || blocks(uid)) return;
    final prefs = await SharedPreferences.getInstance();
    final next = {..._blocked, uid};
    if (!await prefs.setStringList(_key, next.toList())) throw StateError('Block was not saved');
    _blocked.add(uid);
    notifyListeners();
  }
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_key)) throw StateError('Block list was not cleared');
    _blocked.clear();
    notifyListeners();
  }
}
final contentBlocks = ContentBlocks();
