// ============================================================
// الاختبارات: كود يفحص التطبيق تلقائيًا بدل تجربة كل شيء باليد.
// التشغيل:  flutter test
// كل اختبار ثلاث خطوات: نجهز بيانات، ننفذ عملية، ثم expect تقارن النتيجة بالمتوقع.
//   test         يفحص المنطق فقط
//   testWidgets  يفتح الواجهة ويضغط أزرارها كأنه مستخدم
// ============================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hibr/book.dart';
import 'package:hibr/look.dart';
import 'package:hibr/main.dart';
import 'package:hibr/reader.dart';
import 'package:hibr/sections.dart';
import 'package:hibr/shelf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late Shelf s;
  late Book novel, card;

  // setUp تعمل قبل كل اختبار، فيبدأ كل اختبار ببيانات نظيفة.
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // نثبت التاريخ حتى لا تختلف النتيجة من يوم إلى آخر.
    now = DateTime(2026, 12, 27, 20);
    s = Shelf(now: () => now);
    // كتابان تجريبيان صغيران: رواية مجانية وبطاقة من الدليل.
    novel = Book(
      id: 'a',
      title: 'الأجنحة المتكسرة',
      author: 'جبران خليل جبران',
      category: 'رواية',
      chapters: const [Chapter('١', 100), Chapter('٢', 300)],
    );
    card = Book(id: 'c0', title: 'فن الطبخ', author: 'مؤلف', category: 'أسرة وأطفال');
    s.setBooks([novel], [card]);
  });

  test('البحث يتجاهل الهمزة والتاء المربوطة', () {
    expect(s.search('الاجنحه'), [novel]);
    expect(s.search('جبران'), [novel]);
    expect(s.search('', onlyFree: true), [novel]);
    expect(s.search('', category: 'أسرة وأطفال'), [card]);
    expect(s.search('شيء غير موجود'), isEmpty);
  });
  test('عدد الكتب في كل قسم', () => expect(s.sections, {'رواية': 1, 'أسرة وأطفال': 1}));
  test('المفضلة تضيف وتزيل', () {
    expect(s.toggleFavorite(novel), isTrue);
    expect(s.all(s.favorites), [novel]);
    expect(s.toggleFavorite(novel), isFalse);
    expect(s.favorites, isEmpty);
  });
  test('التقييم: ضغطة ثانية على النجمة نفسها تلغيه', () {
    s.rate(novel, 4);
    expect(s.ratings['a'], 4);
    s.rate(novel, 4);
    expect(s.ratings, isEmpty);
  });
  test('مكان القراءة والتقدم', () {
    expect(s.progress(novel), 0);
    s.moveTo(novel, const Place(1, 100));
    expect(s.progress(novel), 0.5);
    expect(s.current, novel);
    s.finish(novel);
    expect(s.progress(novel), 1);
    expect(s.current, isNull);
  });
  test('الأيام المتتالية لا تنكسر قبل نهاية اليوم', () {
    for (final d in [24, 25, 26]) {
      now = DateTime(2026, 12, d);
      s.addSeconds(120);
    }
    now = DateTime(2026, 12, 27, 9);
    expect(s.streak, 3);
    s.addSeconds(60);
    expect(s.streak, 4);
    now = DateTime(2026, 12, 29);
    expect(s.streak, 0);
  });
  test('هدف اليوم', () {
    s.set(goal: 10);
    s.addSeconds(300);
    expect(s.goalProgress, 0.5);
    s.addSeconds(900);
    expect(s.goalProgress, 1);
  });
  test('الاقتباس لا يتكرر', () {
    s.addQuote(novel, ' جملة ');
    s.addQuote(novel, 'جملة');
    s.addQuote(novel, '  ');
    expect(s.quotes.single.text, 'جملة');
  });
  test('الإعارة: اسم مطلوب، ومرة واحدة فقط', () {
    expect(() => s.lend(card, ' '), throwsA(isA<ShelfError>()));
    s.lend(card, 'سارة', days: 7);
    expect(s.daysLeft(s.loans.first), 7);
    expect(() => s.lend(card, 'منى'), throwsA(isA<ShelfError>()));
    s.giveBack(s.loans.first);
    expect(s.openLoans, isEmpty);
    s.lend(card, 'منى');
  });
  test('الحفظ ثم القراءة يرجعان كل شيء', () {
    s
      ..toggleFavorite(novel)
      ..moveTo(novel, const Place(1, 7))
      ..rate(card, 5)
      ..addSeconds(600)
      ..addQuote(novel, 'جملة')
      ..lend(card, 'سارة')
      ..set(goal: 30, fontSize: 24, paper: 2, amiri: false, mode: ThemeMode.dark);
    final t = Shelf()..read(jsonDecode(jsonEncode(s)));
    expect(jsonEncode(t), jsonEncode(s));
    expect(t.places['a']!.offset, 7);
  });
  test('صيغ العدد بالعربي', () {
    expect([1, 2, 7, 11, 103].map((n) => unit(n, 'كتاب واحد', 'كتابان', 'كتب', 'كتابًا')), [
      'كتاب واحد',
      'كتابان',
      '7 كتب',
      '11 كتابًا',
      '103 كتب',
    ]);
    expect(minutesText(60), 'ساعة');
  });

  test('كل كتاب مجاني: نصه وغلافه موجودان، وأطوال الفصول صحيحة', () async {
    final f = Shelf();
    await f.load();
    expect(f.free.length, greaterThanOrEqualTo(12));
    expect(f.catalog.length, 7686);
    for (final b in f.free) {
      final texts = await Shelf.chaptersOf(b);
      expect(texts.map((t) => t.length), b.chapters.map((c) => c.length), reason: b.title);
      expect(
        texts.any((t) => RegExp(r'[{}\[\]<>|]|={2,}|&#').hasMatch(t)),
        isFalse,
        reason: 'بقايا رموز في ${b.title}',
      );
      expect((await rootBundle.load(b.cover!)).lengthInBytes, greaterThan(5000));
    }
    expect(f.sections.keys.where((c) => !icons.containsKey(c)), isEmpty);
    expect(
      (await Shelf.chaptersOf(f.book('ajniha')!))
          .any((t) => t.contains('سلمى كرامة هي التي علمتني عبادة الجمال بجمالها')),
      isTrue,
    );
    expect(
      (await Shelf.chaptersOf(f.book('kalila')!))
          .any((t) => t.contains('والعقل مكتسب بالتجارب والأدب')),
      isTrue,
    );
  });
  test('تقسيم الصفحات يغطي النص كاملًا وكل صفحة تتسع في الشاشة', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await (FontLoader('Amiri')..addFont(rootBundle.load('fonts/Amiri-Regular.ttf'))).load();
    const size = Size(320, 560);
    for (final id in ['ajniha', 'tawq', 'suhrab']) {
      final texts = await Shelf.chaptersOf(Book(id: id, title: '', author: '', category: ''));
      for (final text in texts.take(4)) {
        for (final font in [16.0, 21.0, 32.0]) {
          final style = TextStyle(fontFamily: 'Amiri', fontSize: font, height: 1.95);
          final p = paginate(text, style, size);
          expect(p.first, 0);
          for (var i = 0; i < p.length; i++) {
            final end = i + 1 < p.length ? p[i + 1] : text.length;
            expect(end, greaterThan(p[i]));
            final t = TextPainter(
              text: TextSpan(text: text.substring(p[i], end).trimRight(), style: style),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
            )..layout(maxWidth: 320);
            expect(t.height, lessThanOrEqualTo(size.height + 1), reason: '$id خط $font صفحة $i');
          }
        }
      }
    }
  });
  testWidgets('التطبيق يفتح، والأقسام والمفضلة تعمل', (t) async {
    final shelf = Shelf();
    await t.runAsync(shelf.load);
    await t.binding.setSurfaceSize(const Size(400, 850));
    await t.pumpWidget(ReaderApp(shelf));
    await t.pump();
    expect(find.text('اقرأ الآن'), findsOneWidget);
    await t.tap(find.text('الأقسام').last);
    await t.pump();
    await t.tap(find.byType(SectionCard).first);
    await t.pumpAndSettle();
    expect(find.text('اقرأها كاملة مجانًا'), findsOneWidget);
    await t.tap(find.byType(Cover).first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('إضافة إلى المفضلة'));
    await t.pump();
    expect(shelf.favorites.length, 1);
    expect(t.takeException(), isNull);
  });
}
