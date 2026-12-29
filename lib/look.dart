// ============================================================
// شكل التطبيق: الألوان والخطوط، والأجزاء المرسومة التي تتكرر في الصفحات.
// لتغيير لون التطبيق كله غيّر السطر الأول من الألوان (pink) فقط.
//   theme    ألوان وخطوط التطبيق، للفاتح والداكن
//   unit     كتابة العدد بالعربي الصحيح: كتابان، 7 كتب، 11 كتابًا
//   Cover    غلاف الكتاب
//   Heading  عنوان قسم
//   Empty    رسالة تظهر عندما لا يوجد شيء
// ============================================================

import 'package:flutter/material.dart';

import 'book.dart';

// اللون يُكتب 0xFF ثم رمزه الست عشري، مثل E0447C للوردي.
const pink = Color(0xFFE0447C),
    deep = Color(0xFF8E1B4B),
    wine = Color(0xFF3B0D22),
    petal = Color(0xFFFFF5F8),
    blush = Color(0xFFFCDDE7);

// نفس الدالة تصنع الشكل الفاتح والداكن. علامة ? : تعني: إذا داكن خذ الأول، وإلا الثاني.
ThemeData theme(Brightness b) {
  final dark = b == Brightness.dark;
  final s = ColorScheme.fromSeed(seedColor: pink, brightness: b).copyWith(
    primary: dark ? const Color(0xFFFF8DB3) : const Color(0xFFC92C66),
    onPrimary: dark ? wine : Colors.white,
    surface: dark ? const Color(0xFF1C0D14) : petal,
    onSurface: dark ? const Color(0xFFFCE8EE) : wine,
    onSurfaceVariant: dark ? const Color(0xFFD3AFBD) : const Color(0xFF7C5364),
    surfaceContainer: dark ? const Color(0xFF2B1620) : Colors.white,
    secondaryContainer: dark ? const Color(0xFF54213A) : blush,
    onSecondaryContainer: dark ? const Color(0xFFFFD9E5) : deep,
    outlineVariant: dark ? const Color(0xFF4B2A38) : const Color(0xFFF2D3DD),
  );
  const label = TextStyle(fontFamily: 'Almarai', fontSize: 16, fontWeight: FontWeight.w700);
  return ThemeData(
    colorScheme: s,
    fontFamily: 'Almarai',
    scaffoldBackgroundColor: s.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: s.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Almarai',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: s.onSurface,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: s.surfaceContainer,
      indicatorColor: s.secondaryContainer,
      height: 72,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontFamily: 'Almarai', fontSize: 13, fontWeight: FontWeight.w700),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52), textStyle: label),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        textStyle: label,
        side: BorderSide(color: s.outlineVariant),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: label)),
    chipTheme: ChipThemeData(
      labelStyle: TextStyle(fontFamily: 'Almarai', fontSize: 15, color: s.onSurface),
      side: BorderSide(color: s.outlineVariant),
      backgroundColor: s.surfaceContainer,
      selectedColor: s.primary,
      showCheckmark: false,
      shape: const StadiumBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: wine,
      contentTextStyle: label.copyWith(color: Colors.white, fontWeight: FontWeight.w400),
    ),
  );
}

// تضيف فاصلة كل ثلاثة أرقام: 7686 تصبح 7,686.
String count(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
// قواعد العدد: 1 مفرد، 2 مثنى، من 3 إلى 10 جمع، وما بعدها تمييز منصوب.
String unit(int n, String one, String two, String few, String many) => n == 1
    ? one
    : n == 2
    ? two
    : n % 100 >= 3 && n % 100 <= 10
    ? '${count(n)} $few'
    : '${count(n)} $many';
// أقل من ساعة نكتب الدقائق، وأكثر نقربها إلى ساعات.
String minutesText(int n) => n < 60
    ? unit(n, 'دقيقة', 'دقيقتان', 'دقائق', 'دقيقة')
    : unit((n / 60).round(), 'ساعة', 'ساعتان', 'ساعات', 'ساعة');

/// غلاف الكتاب: لوحة ورد للكتب المجانية، ونقش مرسوم بالكود لكتب الدليل
class Cover extends StatelessWidget {
  const Cover(this.book, {super.key, this.width = 120, this.tag = ''});
  final Book book;
  final double width;
  final String tag; // يميز الغلاف نفسه في أكثر من قائمة عند الانتقال

  @override
  Widget build(BuildContext context) {
    // ارتفاع الغلاف = العرض × 1.5 مثل الكتاب الحقيقي. وبلا صورة نرسم غلافًا بالكود.
    final h = width * 1.5, face = book.cover == null ? _drawn(h) : _painted(h);
    // Hero: حركة انتقال، فيطير الغلاف من القائمة إلى صفحة الكتاب. ويحتاج tag لا يتكرر.
    return Hero(
      tag: '$tag${book.id}',
      child: Container(
        width: width,
        height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: const BorderRadiusDirectional.horizontal(
            start: Radius.circular(3),
            end: Radius.circular(9),
          ).resolve(TextDirection.rtl),
          boxShadow: [
            BoxShadow(
              color: wine.withValues(alpha: .22),
              blurRadius: width * .11,
              offset: Offset(0, width * .05),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          child: Stack(
            fit: StackFit.expand,
            children: [
              face,
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: width * .055,
                child: ColoredBox(color: Colors.black.withValues(alpha: .13)),
              ), // كعب الكتاب
            ],
          ),
        ),
      ),
    );
  }

  // جزء صغير نستخدمه مرتين، لذلك وضعناه في دالة بدل تكراره.
  Widget _title(Color c, {double size = .125, int lines = 3, String font = 'ArefRuqaa'}) => Text(
    book.title,
    textAlign: TextAlign.center,
    maxLines: lines,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: font,
      fontWeight: FontWeight.w700,
      fontSize: width * size,
      height: 1.35,
      color: c,
    ),
  );
  Widget _author(Color c) => Text(
    book.author,
    textAlign: TextAlign.center,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: width * .073, height: 1.4, color: c),
  );

  // غلاف فيه لوحة ورد، وتحتها شريط باسم الكتاب. Stack يضع العناصر فوق بعضها.
  Widget _painted(double h) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(book.cover!, fit: BoxFit.cover, cacheWidth: 520),
      Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: double.infinity,
          color: deep,
          padding: EdgeInsets.fromLTRB(width * .06, width * .05, width * .09, width * .06),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [_title(Colors.white, size: .135, lines: 2), _author(blush)],
          ),
        ),
      ),
    ],
  );

  // ستة أزواج ألوان: (الخلفية، الكتابة).
  static const _tones = [
    (Color(0xFFE0447C), Colors.white),
    (Color(0xFFFBD3DF), deep),
    (Color(0xFF8E1B4B), Color(0xFFFFD6E2)),
    (Color(0xFFF6EDE4), deep),
    (Color(0xFFF08AAB), wine),
    (Color(0xFF3B0D22), Color(0xFFFFA9C4)),
  ];
  // غلاف مرسوم بالكود. نحول الاسم إلى رقم ثابت، فيأخذ كل كتاب شكله ولونه دائمًا.
  Widget _drawn(double h) {
    final n = book.title.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xFFFFFF);
    final (back, front) = _tones[n % _tones.length];
    return CustomPaint(
      painter: _Pattern(n ~/ 7 % 4, back, front),
      child: Padding(
        padding: EdgeInsets.fromLTRB(width * .09, h * .1, width * .13, h * .07),
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: _title(front, size: .118, lines: 4, font: 'Almarai'),
              ),
            ),
            _author(front),
          ],
        ),
      ),
    );
  }
}

// CustomPainter: لوحة نرسم عليها بأنفسنا بدل استخدام صورة.
class _Pattern extends CustomPainter {
  _Pattern(this.kind, this.back, this.front);
  final int kind;
  final Color back, front;

  // Canvas هي الورقة، و Paint هو القلم: لونه وسمكه.
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = back);
    final p = Paint()..color = front.withValues(alpha: .2),
        line = Paint()
          ..color = front.withValues(alpha: .32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.width * .011;
    final w = s.width, h = s.height;
    // switch يختار نقشًا واحدًا من أربعة بحسب الرقم.
    switch (kind) {
      case 0: // قوس
        for (var i = 0; i < 4; i++) {
          c.drawArc(
            Rect.fromCenter(
              center: Offset(w * .48, h * .86),
              width: w * (.92 - i * .2),
              height: w * (.92 - i * .2),
            ),
            3.1416,
            3.1416,
            false,
            line,
          );
        }
      case 1: // بتلات
        for (var i = 0; i < 8; i++) {
          c
            ..save()
            ..translate(w * .48, h * .68)
            ..rotate(i * .7854);
          c.drawOval(Rect.fromLTWH(-w * .055, -w * .27, w * .11, w * .25), p);
          c.restore();
        }
      case 2: // شبكة نجوم
        for (var y = 0; y < 3; y++) {
          for (var x = 0; x < 4; x++) {
            final o = Offset(w * (.16 + x * .215), h * (.56 + y * .125)),
                r = Rect.fromCenter(center: o, width: w * .1, height: w * .1);
            c.drawRect(r, line);
            c
              ..save()
              ..translate(o.dx, o.dy)
              ..rotate(.7854)
              ..drawRect(Rect.fromCenter(center: Offset.zero, width: w * .1, height: w * .1), line)
              ..restore();
          }
        }
      default: // أمواج حرير
        for (var i = 0; i < 6; i++) {
          final y = h * (.58 + i * .055),
              path = Path()
                ..moveTo(0, y)
                ..cubicTo(w * .3, y - h * .07, w * .6, y + h * .07, w, y - h * .01);
          c.drawPath(path, line);
        }
    }
  }

  // نعيد الرسم فقط إذا تغير النقش أو اللون، وهذا يخفف على الجوال.
  @override
  bool shouldRepaint(_Pattern o) => o.kind != kind || o.back != back;
}

/// عنوان قسم، ومعه زر اختياري
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.action, this.onTap});
  final String text;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(20, 26, 10, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
        ),
        if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
      ],
    ),
  );
}

// بدل صفحة بيضاء: رمز وعنوان وجملة تشرح ماذا يفعل القارئ.
class Empty extends StatelessWidget {
  const Empty(this.icon, this.title, this.text, {super.key});
  final IconData icon;
  final String title, text;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 60, color: s.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.6, color: s.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
