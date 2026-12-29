import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models.dart';
import 'store.dart';
import 'alerts.dart';
import 'screens/auth_gate.dart';
import 'screens/home_shell.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (_) {}
  }

  bool fbReady = false;
  FirebaseFirestore? dataDb;
  try {
    final dataApp = await Firebase.initializeApp(
      name: 'aaj_data',
      options: const FirebaseOptions(
        apiKey: AppConst.firebaseApiKey,
        authDomain: AppConst.firebaseAuthDomain,
        projectId: AppConst.firebaseProjectId,
        storageBucket: AppConst.firebaseStorageBucket,
        messagingSenderId: AppConst.firebaseSenderId,
        appId: AppConst.firebaseAppId,
      ),
    );
    dataDb = FirebaseFirestore.instanceFor(app: dataApp);
    fbReady = true;
  } catch (_) {}

  await AlertsService.init();
  final store = ClinicStore();
  await store.init(fbReady, db: dataDb);
  runApp(AajClinicApp(store: store));
}

class AajClinicApp extends StatelessWidget {
  final ClinicStore store;
  const AajClinicApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.titaniumBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.iceCyan,
        onPrimary: AppColors.titaniumBg,
        secondary: Color(0xFF0EA5E9),
        surface: AppColors.titaniumCard,
        onSurface: AppColors.silverText,
        error: AppColors.rose,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.titaniumBg,
        foregroundColor: AppColors.silverText,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.titaniumCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.iceCyan.withOpacity(0.28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF131923),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.titaniumBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.titaniumBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.iceCyan, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.iceCyan,
          foregroundColor: AppColors.titaniumBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textTheme: GoogleFonts.tajawalTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: AppColors.silverText,
        displayColor: Colors.white,
      ),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'عَاج — إدارة عيادة الأسنان',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: baseTheme,
      home: AnimatedBuilder(
        animation: store,
        builder: (_, __) {
          if (store.currentDoc == null) return AuthGateScreen(store: store);
          if (store.isSuspended) return SuspendedGateScreen(store: store);
          if (!store.isSubscribed) return SubscriptionGateScreen(store: store);
          return HomeShellScreen(store: store);
        },
      ),
    );
  }
}


class SuspendedGateScreen extends StatelessWidget {
  final ClinicStore store;
  const SuspendedGateScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final doc = store.currentDoc ?? {};
    final reason = store.suspendReason;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.rose, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.block_rounded, color: AppColors.rose, size: 58),
                    const SizedBox(height: 12),
                    const Text(
                      'تم إيقاف الحساب',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.rose),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'مرحباً ${doc['name'] ?? ''}، تم إيقاف هذا الحساب من قبل الإدارة ولا يمكن تجاوز هذه الشاشة.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: AppColors.silverText, height: 1.5),
                    ),
                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.rose.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          'السبب: $reason',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.rose),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'لإعادة التفعيل أو الاستفسار تواصل عبر واتساب:',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.chat, size: 18),
                      label: const Text('التواصل عبر واتساب', style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: () => launchUrl(
                        Uri.parse(waUrl(AppConst.designerWa, 'مرحباً، حسابي في تطبيق عَاج (${doc['phone'] ?? ''}) تم إيقافه وأرجو إعادة التفعيل.')),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => store.logout(),
                      child: const Text('تسجيل الخروج من هذا الجهاز', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
