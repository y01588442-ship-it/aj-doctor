import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'store.dart';

class UpdateChecker {
  static bool _checkedThisSession = false;

  static int _compareVersions(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  static Future<Map<String, dynamic>?> _fetchUpdateInfo(ClinicStore? store) async {
    // 1) Primary source: Firestore doc published directly from Aaj Admin (Telegram link)
    try {
      final db = store?.firestore;
      if (db != null) {
        final snap = await db.collection('smilecare_app_config').doc('latest').get().timeout(const Duration(seconds: 6));
        if (snap.exists && snap.data() != null) {
          return snap.data()!;
        }
      }
    } catch (_) {}

    // 2) Fallback: GitHub Pages version.json
    try {
      final uri = Uri.parse('${AppConst.versionCheckUrl}?t=${DateTime.now().millisecondsSinceEpoch}');
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> check(BuildContext context, {ClinicStore? store, bool manual = false}) async {
    if (!manual && _checkedThisSession) return;
    _checkedThisSession = true;
    try {
      final data = await _fetchUpdateInfo(store);
      if (data == null) {
        if (manual && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذّر التحقق من التحديثات حالياً، تأكد من الاتصال بالإنترنت.')),
          );
        }
        return;
      }
      final latest = (data['latest_version'] ?? '').toString().trim();
      final downloadUrl = (data['download_url'] ?? '').toString().trim();
      final notes = (data['notes'] ?? '').toString().trim();
      final forceUpdate = data['force_update'] == true;

      if (latest.isEmpty || _compareVersions(latest, AppConst.appVersion) <= 0) {
        if (manual && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('أنت تستخدم أحدث إصدار من تطبيق عَاج (v${AppConst.appVersion}).')),
          );
        }
        return;
      }

      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: !forceUpdate,
        builder: (ctx) => PopScope(
          canPop: !forceUpdate,
          child: AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              forceUpdate ? '🚨 تحديث مهم مطلوب (v$latest)' : '✨ تحديث جديد متوفر (v$latest)',
              style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.silverText, fontSize: 16),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'إصدارك الحالي: v${AppConst.appVersion}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w700),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(notes, style: const TextStyle(fontSize: 13, color: AppColors.silverText, height: 1.45)),
                ],
              ],
            ),
            actions: [
              if (!forceUpdate)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('لاحقاً'),
                ),
              if (downloadUrl.isNotEmpty)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.obsidian,
                    foregroundColor: const Color(0xFF38BDF8),
                  ),
                  icon: const Icon(Icons.system_update, size: 18),
                  label: const Text('تحديث الآن', style: TextStyle(fontWeight: FontWeight.w900)),
                  onPressed: () {
                    if (!forceUpdate) Navigator.pop(ctx);
                    launchUrl(Uri.parse(downloadUrl), mode: LaunchMode.externalApplication);
                  },
                ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تحقق من اتصال الإنترنت ثم أعد المحاولة.')),
        );
      }
    }
  }
}
