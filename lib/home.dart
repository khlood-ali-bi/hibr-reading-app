// ============================================================
// الصفحة الرئيسية، والشريط السفلي الذي ينقل بين الصفحات الخمس.
//   Tabs      الشريط السفلي
//   Home      الرئيسية: بطاقة الكتاب، والهدف، والأقسام، وصفوف الكتب
//   BookRow   صف كتب يتحرك أفقيًا
//   Tile      كتاب واحد في القائمة: غلاف واسم ومؤلف
// ============================================================

import 'dart:math';

import 'package:flutter/material.dart';

import 'book.dart';
import 'book_page.dart';
import 'discover.dart';
import 'look.dart';
import 'main.dart';
import 'mine.dart';
import 'reader.dart';
import 'sections.dart';
import 'shelf.dart';

// StatefulWidget: واجهة لها شيء يتغير، وهو هنا رقم الصفحة المفتوحة.
/// الشريط السفلي: خمس صفحات
class Tabs extends StatefulWidget {
  const Tabs(this.shelf, {super.key});
  final Shelf shelf;
  @override
  State<Tabs> createState() => _TabsState();
}

class _TabsState extends State<Tabs> {
  // 0 الرئيسية، 1 الأقسام، 2 البحث، 3 رفّي، 4 حسابي.
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    // IndexedStack يبقي الصفحات الخمس حية، فلا يضيع مكانك عند التنقل. و SafeArea تتجنب نتوء الكاميرا.
    body: SafeArea(
      bottom: false,
      child: IndexedStack(
        index: tab,
        children: [
          Home(widget.shelf, go: (i) => setState(() => tab = i)),
          Sections(widget.shelf),
          Discover(widget.shelf),
          Mine(widget.shelf),
          Me(widget.shelf),
        ],
      ),
    ),
    // setState تغيّر الرقم وتعيد الرسم.
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'الرئيسية',
        ),
        NavigationDestination(
          icon: Icon(Icons.grid_view_outlined),
          selectedIcon: Icon(Icons.grid_view_rounded),
          label: 'الأقسام',
        ),
        NavigationDestination(icon: Icon(Icons.search_rounded), label: 'بحث'),
        NavigationDestination(
          icon: Icon(Icons.favorite_border_rounded),
          selectedIcon: Icon(Icons.favorite_rounded),
          label: 'رفّي',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'حسابي',
        ),
      ],
    ),
  );
}

// Navigator.push يفتح صفحة فوق الحالية، وزر الرجوع يزيلها.
void open(BuildContext context, Shelf shelf, Book b, [String tag = '']) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BookPage(shelf, b, tag: tag)));
// مثل open لكنها تفتح صفحة القراءة مباشرة.
void readNow(BuildContext context, Shelf shelf, Book b) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Reader(shelf, b)));

class Home extends StatelessWidget {
  const Home(this.shelf, {super.key, required this.go});
  final Shelf shelf;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) {
    // رقم يتغير كل يوم، ومنه نختار كتاب اليوم وجملة اليوم. وعلامة % باقي القسمة.
    final n = shelf.today.difference(DateTime(2026)).inDays.abs();
    // إذا كان هناك كتاب مفتوح نعرضه، وإلا نعرض كتاب اليوم.
    final now = shelf.current, star = now ?? shelf.free[n % min(6, shelf.free.length)];
    final novels = [
      for (final b in shelf.catalog)
        if (b.category == 'رواية') b,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 30),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Text(
            appName,
            style: TextStyle(
              fontFamily: 'ArefRuqaa',
              fontSize: 34,
              height: 1.5,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        // ترتيب الأجزاء هنا هو ترتيبها في الشاشة. لتغييره انقل السطر.
        _Hero(shelf, star, reading: now != null),
        _Goal(shelf),
        Heading('الأقسام', action: 'الكل', onTap: () => go(1)),
        _Sections(shelf),
        // صفّان بكود واحد: لكل صف عنوان وأقسامه.
        for (final (title, list) in [
          ('روايات مجانية', ['رواية', 'رومانسي', 'مغامرات']),
          ('قصص قصيرة وحكايات', ['قصص', 'حكايات وتراث', 'فروسية وأبطال', 'أدب']),
        ]) ...[
          Heading(title),
          BookRow(shelf, [
            for (final b in shelf.free)
              if (b != star && list.contains(b.category)) b,
          ], tag: title),
        ],
        _Line(shelf, n),
        Heading(
          'روايات من الدليل',
          action: 'المزيد',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => SectionPage(shelf, 'رواية')),
          ),
        ),
        BookRow(
          shelf,
          [
            for (var i = 0; i < 12 && novels.isNotEmpty; i++)
              novels[(n * 37 + i * 101) % novels.length],
          ],
          tag: 'n',
          width: 112,
        ),
      ],
    );
  }
}

/// بطاقة الكتاب الحالي، أو كتاب اليوم
class _Hero extends StatelessWidget {
  const _Hero(this.shelf, this.b, {required this.reading});
  final Shelf shelf;
  final Book b;
  final bool reading;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Material(
      color: pink,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(context, shelf, b, 'h'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Cover(b, width: 118, tag: 'h'),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reading ? 'أكمل القراءة' : 'كتاب اليوم',
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      b.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.6),
                    ),
                    const SizedBox(height: 14),
                    if (reading) ...[
                      LinearProgressIndicator(
                        value: shelf.progress(b),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                        color: Colors.white,
                        backgroundColor: Colors.white38,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 8),
                        child: Text(
                          '${(shelf.progress(b) * 100).round()}%',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'قراءة ${minutesText(b.minutes)}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: deep,
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: () => readNow(context, shelf, b),
                      child: Text(reading ? 'أكمل' : 'اقرأ الآن'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// الدائرة تعرض دقائق اليوم، والدوائر الصغيرة تعرض آخر سبعة أيام.
/// هدف اليوم، وآخر سبعة أيام
class _Goal extends StatelessWidget {
  const _Goal(this.shelf);
  final Shelf shelf;
  static const names = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme, done = shelf.minutesOn(shelf.today), t = shelf.today;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 72,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: shelf.goalProgress,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: s.secondaryContainer,
                ),
                Center(
                  child: Text(
                    '$done',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: s.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shelf.goalProgress >= 1
                      ? 'اكتمل هدف اليوم'
                      : 'هدف اليوم ${minutesText(shelf.goal)}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // من ستة أيام مضت حتى اليوم. علامة الصح تعني أنه قرأ دقيقة على الأقل.
                    for (var i = 6; i >= 0; i--)
                      () {
                        final d = DateTime(t.year, t.month, t.day - i),
                            read = shelf.minutesOn(d) >= 1;
                        return Column(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: read ? s.primary : s.secondaryContainer,
                              child: read
                                  ? Icon(Icons.check_rounded, size: 17, color: s.onPrimary)
                                  : null,
                            ),
                            Text(
                              names[d.weekday - 1],
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.7,
                                fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w400,
                                color: i == 0 ? s.primary : s.onSurfaceVariant,
                              ),
                            ),
                          ],
                        );
                      }(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// عرض أفقي: يظهر القسم فقط إذا كانت فيه كتب.
/// أقسام سريعة في الرئيسية
class _Sections extends StatelessWidget {
  const _Sections(this.shelf);
  final Shelf shelf;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme, have = shelf.sections;
    return SizedBox(
      height: 104,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final c in icons.keys)
            if (have.containsKey(c))
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => SectionPage(shelf, c)),
                ),
                child: SizedBox(
                  width: 88,
                  child: Column(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: s.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(icons[c], size: 30, color: s.primary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        c,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// جملة من كتاب مجاني، تتغير كل يوم
class _Line extends StatelessWidget {
  const _Line(this.shelf, this.n);
  final Shelf shelf;
  final int n;
  static const lines = [
    ('ajniha', 'سلمى كرامة هي التي علمتني عبادة الجمال بجمالها.'),
    ('kalila', 'والعقل مكتسب بالتجارب والأدب.'),
  ];
  @override
  Widget build(BuildContext context) {
    final (id, text) = lines[n % lines.length];
    final b = shelf.book(id), s = Theme.of(context).colorScheme;
    if (b == null) return const SizedBox();
    return InkWell(
      onTap: () => open(context, shelf, b),
      child: Container(
        margin: const EdgeInsets.only(top: 30),
        padding: const EdgeInsets.fromLTRB(28, 26, 28, 24),
        color: s.secondaryContainer,
        child: Column(
          children: [
            Text(
              '«$text»',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 25,
                height: 1.7,
                color: s.onSecondaryContainer,
              ),
            ),
            Text(
              '${b.author}، ${b.title}',
              style: TextStyle(fontSize: 15, height: 2, color: s.onSecondaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

// ListView.separated يبني ما يظهر في الشاشة فقط، فيبقى سريعًا مع آلاف الكتب.
/// صف كتب يتحرك بالإصبع
class BookRow extends StatelessWidget {
  const BookRow(this.shelf, this.books, {super.key, required this.tag, this.width = 132});
  final Shelf shelf;
  final List<Book> books;
  final String tag;
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: width * 1.5 + 66,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      clipBehavior: Clip.none,
      itemCount: books.length,
      separatorBuilder: (_, _) => const SizedBox(width: 16),
      itemBuilder: (context, i) => Tile(shelf, books[i], tag: tag, width: width),
    ),
  );
}

// Semantics يقرأ اسم الكتاب لقارئ الشاشة، ليستخدمه الكفيف.
class Tile extends StatelessWidget {
  const Tile(this.shelf, this.b, {super.key, this.tag = '', this.width = 132});
  final Shelf shelf;
  final Book b;
  final String tag;
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Semantics(
      button: true,
      label: '${b.title}، ${b.author}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => open(context, shelf, b, tag),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Cover(b, width: width, tag: tag),
            const SizedBox(height: 10),
            Text(
              b.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w700),
            ),
            Text(
              b.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
