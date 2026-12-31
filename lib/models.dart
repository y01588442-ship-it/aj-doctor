import 'package:flutter/material.dart';

/// ثيم التيتانيوم الليلي والأزرق الجليدي الحقيقي (Full Dark Matte Titanium & Ice-Cyan Glass)
class AppColors {
  static const ivory = Color(0xFF11151C);      // خلفية التيتانيوم الداكن المطفي
  static const card = Color(0xFF18202B);       // بطاقات الزجاج الداكن
  static const obsidian = Color(0xFF0E141D);   // حاويات التيتانيوم العميق
  static const gold = Color(0xFF38BDF8);       // أزرق جليدي مضيء (Ice-Cyan)
  static const goldSoft = Color(0xFF172838);   // خلفية زجاجية جليدية ناعمة
  static const goldText = Color(0xFF7DD3FC);   // نص أزرق جليدي واضح
  static const border = Color(0xFF2B3A4D);     // حافة تيتانيوم معدنية رفيعة
  static const muted = Color(0xFF94A3B8);      // نص ثانوي فضي هادئ
  static const emerald = Color(0xFF10B981);    // أخضر زمردي
  static const rose = Color(0xFFF43F5E);       // وردي تنبيهي
  static const titaniumBg = Color(0xFF11151C);
  static const titaniumCard = Color(0xFF18202B);
  static const titaniumBorder = Color(0xFF2B3A4D);
  static const iceCyan = Color(0xFF38BDF8);
  static const silverText = Color(0xFFE2E8F0);
}

class AppConst {
  static const designerWa = '963938666608';
  static const appVersion = '2.0.0';
  static const versionCheckUrl = 'https://y01588442-ship-it.github.io/aj-doctor/version.json';
  static const deletePatientPin = '112255';
  static const monthlyPriceLabel = '5\$';
  static const bookingBaseUrl = 'https://y01588442-ship-it.github.io/aj-doctor/booking.html';
  static const privacyUrl = 'https://y01588442-ship-it.github.io/aj-doctor/privacy-policy.html';
  static const webAppUrl = 'https://y01588442-ship-it.github.io/aj-doctor/app/';

  static const firebaseApiKey = 'AIzaSyBBh3S-OifCLLlcWoD-W5IEq48EsVDLNiI';
  static const firebaseAuthDomain = 'aaaj-d58be.firebaseapp.com';
  static const firebaseProjectId = 'aaaj-d58be';
  static const firebaseStorageBucket = 'aaaj-d58be.firebasestorage.app';
  static const firebaseSenderId = '771894630545';
  static const firebaseAppId = '1:771894630545:android:902e547bd10be764aa4730';
}

class ToothProcMeta {
  final String key;
  final String label;
  final Color bg;
  final Color stroke;
  final bool custom;
  const ToothProcMeta({
    required this.key,
    required this.label,
    required this.bg,
    required this.stroke,
    this.custom = false,
  });
}

const List<ToothProcMeta> kBuiltInProcedures = [
  ToothProcMeta(key: 'healthy', label: 'سليم', bg: Color(0xFFFFFDF9), stroke: Color(0xFF6E7A78)),
  ToothProcMeta(key: 'caries', label: 'نخر / تسوس', bg: Color(0xFFFEF2F2), stroke: Color(0xFFDC2626)),
  ToothProcMeta(key: 'filling', label: 'حشوة', bg: Color(0xFFEFF6FF), stroke: Color(0xFF2563EB)),
  ToothProcMeta(key: 'post_core', label: 'وتد حشوة', bg: Color(0xFFEDE9FE), stroke: Color(0xFF6D28D9)),
  ToothProcMeta(key: 'rct', label: 'علاج عصب', bg: Color(0xFFF5F3FF), stroke: Color(0xFF7C3AED)),
  ToothProcMeta(key: 'retreat', label: 'إعادة معالجة', bg: Color(0xFFFCE7F3), stroke: Color(0xFFBE185D)),
  ToothProcMeta(key: 'crown', label: 'تاج / تلبيس', bg: Color(0xFFFFFBEB), stroke: Color(0xFFB45309)),
  ToothProcMeta(key: 'crown_porcelain', label: 'تاج خزفي', bg: Color(0xFFFEF3C7), stroke: Color(0xFFD97706)),
  ToothProcMeta(key: 'crown_zircon', label: 'تاج زيركون', bg: Color(0xFFF1F5F9), stroke: Color(0xFF475569)),
  ToothProcMeta(key: 'denture', label: 'تعويضات متحركة', bg: Color(0xFFE0F2FE), stroke: Color(0xFF0369A1)),
  ToothProcMeta(key: 'extract', label: 'قلع / مفقود', bg: Color(0xFFE8E4DA), stroke: Color(0xFF475569)),
  ToothProcMeta(key: 'implant', label: 'زراعة', bg: Color(0xFFECFDF5), stroke: Color(0xFF059669)),
  ToothProcMeta(key: 'scaling', label: 'تنظيف لثة', bg: Color(0xFFECFEFF), stroke: Color(0xFF0284C7)),
];

final RegExp reSyPhone = RegExp(r'^09\d{8}$');

String normDigits(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

String? validateRealSyrianTripleName(String raw) {
  final s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  final parts = s.split(' ').where((e) => e.isNotEmpty).toList();
  if (parts.length != 3) {
    return 'يجب إدخال الاسم الثلاثي العربي فقط (الاسم + اسم الأب + الكنية).';
  }
  final bannedTitles = ['دكتور', 'دكتورة', 'طبيب', 'مهندس', 'أستاذ', 'استاذ', 'شيخ', 'سيد', 'مدام'];
  final bannedFake = ['تجربة', 'تست', 'وهمي', 'مجهول', 'فلان', 'اسم', 'بدون', 'ادمن', 'مستخدم', 'اختبار'];
  final arWord = RegExp(r'^[\u0621-\u064A]{2,15}$');
  for (final w in parts) {
    if (!arWord.hasMatch(w)) return 'الاسم يجب أن يتكوّن من أحرف عربية فقط دون أرقام أو رموز.';
    if (bannedTitles.contains(w)) return 'يرجى كتابة الاسم الثلاثي فقط دون ألقاب مثل ($w).';
    if (bannedFake.contains(w)) return 'يرجى إدخال اسم عربي سوري حقيقي وليس ($w).';
    if (RegExp(r'(.)\1\1').hasMatch(w)) return 'الاسم يحتوي على أحرف مكررة بشكل غير صحيح.';
  }
  if (parts.toSet().length != 3) {
    return 'لا يُسمح بتكرار نفس الكلمة داخل الاسم الثلاثي.';
  }
  return null;
}

String waUrl(String phone, String text) {
  var p = normDigits(phone);
  if (p.startsWith('09')) p = '963${p.substring(1)}';
  return 'https://wa.me/$p?text=${Uri.encodeComponent(text)}';
}

String fmtNum(num n) {
  final s = n.round().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final pos = s.length - i;
    buf.write(s[i]);
    if (pos > 1 && pos % 3 == 1 && s[i] != '-') buf.write(',');
  }
  return buf.toString();
}
