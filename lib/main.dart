// ============================================================
// ملف البداية: أول ملف يعمل عند فتح التطبيق.
// وظيفته ثلاث خطوات:
//   1) يجهز «الرف» (Shelf) الذي يحمل كل البيانات.
//   2) يضبط اللغة العربية والألوان.
//   3) يعرض شاشة الاسم، ثم الصفحات بعد انتهاء التحميل.
// ============================================================

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'home.dart';
import 'look.dart';
import 'shelf.dart';

const appName = 'حبر ورواية';

// main: نقطة البداية. كل تطبيق Dart يبدأ من هنا.
void main() {
  // يجهز فلاتر قبل أن نقرأ أي ملف أو بيانات محفوظة.
  WidgetsFlutterBinding.ensureInitialized();
  // runApp يعرض أول واجهة. وعلامة ..load() تعني: أنشئ الرف وابدأ تحميله فورًا.
  runApp(ReaderApp(Shelf()..load()));
}

// StatelessWidget: واجهة لا تحتفظ بشيء يتغير داخلها، والبيانات كلها في shelf.
class ReaderApp extends StatelessWidget {
  const ReaderApp(this.shelf, {super.key});
  final Shelf shelf;

  // build: ترسم الواجهة. ListenableBuilder يعيد الرسم كلما نادى الرف notifyListeners.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: shelf,
    builder: (context, _) => MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ), // السحب بالماوس أيضًا
      // العربية تجعل الاتجاه من اليمين إلى اليسار تلقائيًا.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // لونان جاهزان: فاتح وداكن. والقارئ يختار من صفحة «حسابي».
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: shelf.mode,
      // اكتمل التحميل؟ اعرض الصفحات. لم يكتمل؟ اعرض شاشة الاسم.
      home: shelf.ready ? Tabs(shelf) : const _Splash(),
    ),
  );
}

// شاشة الترحيب. الشرطة السفلية _ قبل الاسم تعني: خاص بهذا الملف فقط.
class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: pink,
    body: Center(
      child: Text(
        appName,
        style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 56, color: Colors.white),
      ),
    ),
  );
}
