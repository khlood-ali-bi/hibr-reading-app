// ============================================================
// صفحة الأقسام، وصفحة القسم الواحد.
//   icons       رمز كل قسم
//   Sections    شبكة الأقسام الملونة
//   SectionCard بطاقة قسم واحد
//   SectionPage كتب قسم واحد
//   BookGrid    شبكة أغلفة، نستخدمها أيضًا في البحث وفي «رفّي»
// ============================================================

import 'package:flutter/material.dart';

import 'book.dart';
import 'home.dart';
import 'look.dart';
import 'shelf.dart';

/// رمز كل قسم. قسم جديد بلا رمز يأخذ رمز الكتاب.
const icons = {
  'رواية': Icons.auto_stories_rounded,
  'قصص': Icons.nights_stay_rounded,
  'حكايات وتراث': Icons.castle_rounded,
  'رومانسي': Icons.favorite_rounded,
  'مغامرات': Icons.sailing_rounded,
  'فروسية وأبطال': Icons.shield_rounded,
  'أدب': Icons.history_edu_rounded,
  'مسرح': Icons.theater_comedy_rounded,
  'سيرة': Icons.person_rounded,
  'فنون': Icons.palette_rounded,
  'تاريخ': Icons.account_balance_rounded,
  'أسرة وأطفال': Icons.child_care_rounded,
  'إسلاميات': Icons.mosque_rounded,
  'فلسفة': Icons.psychology_rounded,
  'علوم': Icons.science_rounded,
  'اقتصاد': Icons.trending_up_rounded,
  'سياسة': Icons.public_rounded,
  'إعلام': Icons.campaign_rounded,
  'رياضة وتسلية': Icons.sports_esports_rounded,
  'قانون': Icons.gavel_rounded,
};
const _tones = [
  (pink, Colors.white),
  (blush, deep),
  (deep, Colors.white),
  (Color(0xFFF6EDE4), deep),
  (Color(0xFFF7A9C1), wine),
  (wine, Color(0xFFFFC2D5)),
];

/// كل الأقسام: الأدبية أولًا، ثم المعرفة
class Sections extends StatelessWidget {
  const Sections(this.shelf, {super.key});
  final Shelf shelf;

  @override
  Widget build(BuildContext context) {
    final counts = shelf.sections;
    // أول ثمانية أقسام أدبية، ونأخذ منها الموجود فقط.
    final stories = [
      for (final c in icons.keys.take(8))
        if (counts.containsKey(c)) c,
    ];
    // باقي الأقسام مرتبة من الأكثر كتبًا إلى الأقل.
    final rest = counts.keys.where((c) => !stories.contains(c)).toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    // دالة داخل دالة: نرسم الشبكتين بالكود نفسه.
    Widget grid(List<String> list, int from) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 230,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 108,
        ),
        itemCount: list.length,
        itemBuilder: (context, i) =>
            SectionCard(shelf, list[i], counts[list[i]]!, _tones[(i + from) % _tones.length]),
      ),
    );
    // Sliver: أجزاء تتحرك معًا في تمرير واحد، عنوان ثم شبكة ثم عنوان ثم شبكة.
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: Heading('روايات وحكايات')),
        grid(stories, 0),
        const SliverToBoxAdapter(child: Heading('معرفة وحياة')),
        grid(rest, 3),
        const SliverToBoxAdapter(child: SizedBox(height: 30)),
      ],
    );
  }
}

// InkWell يعطي أثر الضغط، وعند الضغط تفتح صفحة القسم.
class SectionCard extends StatelessWidget {
  const SectionCard(this.shelf, this.name, this.n, this.tone, {super.key});
  final Shelf shelf;
  final String name;
  final int n;
  final (Color, Color) tone;
  @override
  Widget build(BuildContext context) {
    final (back, front) = tone;
    return Material(
      color: back,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => SectionPage(shelf, name)),
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -14,
              bottom: -16,
              child: Icon(
                icons[name] ?? Icons.menu_book_rounded,
                size: 86,
                color: front.withValues(alpha: .28),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: front,
                    ),
                  ),
                  Text(
                    unit(n, 'كتاب واحد', 'كتابان', 'كتب', 'كتابًا'),
                    style: TextStyle(fontSize: 14, height: 1.6, color: front),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// كتب قسم واحد: المجانية في الأعلى
class SectionPage extends StatelessWidget {
  const SectionPage(this.shelf, this.name, {super.key});
  final Shelf shelf;
  final String name;

  @override
  Widget build(BuildContext context) {
    // المجانية أولًا، ثم كتب الدليل.
    final free = shelf.search('', category: name, onlyFree: true),
        rest = [
          for (final b in shelf.catalog)
            if (b.category == name) b,
        ];
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: CustomScrollView(
        slivers: [
          if (free.isNotEmpty) ...[
            const SliverToBoxAdapter(child: Heading('اقرأها كاملة مجانًا')),
            BookGrid(shelf, free, tag: 'sf'),
          ],
          if (rest.isNotEmpty) ...[
            const SliverToBoxAdapter(child: Heading('من دليل الكتب')),
            BookGrid(shelf, rest, tag: 'sc'),
          ],
        ],
      ),
    );
  }
}

/// شبكة أغلفة تناسب عرض الشاشة
class BookGrid extends StatelessWidget {
  const BookGrid(this.shelf, this.books, {super.key, required this.tag});
  final Shelf shelf;
  final List<Book> books;
  final String tag;
  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    // نقيس عرض الشاشة ثم نحسب عدد الأعمدة: من 2 في الجوال إلى 8 في الشاشة الكبيرة.
    sliver: SliverLayoutBuilder(
      builder: (context, box) {
        final n = (box.crossAxisExtent / 125).floor().clamp(2, 8),
            w = (box.crossAxisExtent - 16 * (n - 1)) / n;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: n,
            crossAxisSpacing: 16,
            mainAxisSpacing: 12,
            mainAxisExtent: w * 1.5 + 66,
          ),
          itemCount: books.length,
          itemBuilder: (context, i) => Tile(shelf, books[i], tag: tag, width: w),
        );
      },
    ),
  );
}
