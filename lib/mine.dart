// ============================================================
// صفحتان: «رفّي» (Mine) و «حسابي» (Me).
//   رفّي    خمسة تبويبات: المفضلة، أقرؤه الآن، أريد قراءته، أنهيته، المُعارة
//   حسابي   أرقام القراءة، والهدف اليومي، والمظهر، والاقتباسات، وعن التطبيق
// ============================================================

import 'package:flutter/material.dart';

import 'book.dart';
import 'look.dart';
import 'main.dart';
import 'sections.dart';
import 'shelf.dart';

/// رفّي: المفضلة وما أقرؤه وما أنهيته وما أعرته
class Mine extends StatelessWidget {
  const Mine(this.shelf, {super.key});
  final Shelf shelf;

  @override
  Widget build(BuildContext context) {
    // تجمع الكتب التي لها حالة واحدة.
    List<Book> by(Status v) => shelf.all([
      for (final e in shelf.status.entries)
        if (e.value == v) e.key,
    ]);
    // يربط أسماء التبويبات بمحتواها. الترتيب في القائمتين يجب أن يتطابق.
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelStyle: TextStyle(fontFamily: 'Almarai', fontSize: 17, fontWeight: FontWeight.w700),
            padding: EdgeInsets.symmetric(horizontal: 8),
            tabs: [
              Tab(text: 'المفضلة'),
              Tab(text: 'أقرؤه الآن'),
              Tab(text: 'أريد قراءته'),
              Tab(text: 'أنهيته'),
              Tab(text: 'المُعارة'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _Grid(
                  shelf,
                  shelf.all(shelf.favorites),
                  'v',
                  const Empty(
                    Icons.favorite_border_rounded,
                    'لا توجد كتب مفضلة',
                    'اضغط القلب في صفحة أي كتاب ليظهر هنا.',
                  ),
                ),
                _Grid(
                  shelf,
                  by(Status.reading),
                  'r',
                  const Empty(
                    Icons.auto_stories_outlined,
                    'لا يوجد كتاب مفتوح',
                    'ابدأ أي كتاب مجاني، ونحفظ لك مكانك.',
                  ),
                ),
                _Grid(
                  shelf,
                  by(Status.want),
                  'w',
                  const Empty(
                    Icons.bookmark_add_outlined,
                    'القائمة فارغة',
                    'اختر «أريد قراءته» في صفحة الكتاب.',
                  ),
                ),
                _Grid(
                  shelf,
                  by(Status.done),
                  'e',
                  const Empty(
                    Icons.emoji_events_outlined,
                    'أول كتاب ينتظرك',
                    'الكتب التي تنهيها تظهر هنا.',
                  ),
                ),
                _loans(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // المُعار مرتب من أقرب موعد، والمتأخر يظهر بالأحمر.
  Widget _loans(BuildContext context) {
    final s = Theme.of(context).colorScheme,
        list = shelf.openLoans.toList()..sort((a, b) => a.due.compareTo(b.due));
    if (list.isEmpty)
      return const Empty(
        Icons.outbox_rounded,
        'لا توجد كتب مُعارة',
        'أعرت كتابًا ورقيًا؟ سجله من صفحة الكتاب حتى تتذكر موعده.',
      );
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final l in list)
          () {
            // n سالب يعني أن موعد الرجوع فات.
            final b = shelf.book(l.bookId), n = shelf.daysLeft(l), late = n < 0;
            if (b == null) return const SizedBox();
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                children: [
                  Cover(b, width: 62, tag: 'l'),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        Text('عند ${l.person}', style: const TextStyle(fontSize: 15, height: 1.7)),
                        Text(
                          n == 0
                              ? 'يرجع اليوم'
                              : '${late ? 'متأخر' : 'باقي'} ${unit(n.abs(), 'يوم', 'يومان', 'أيام', 'يومًا')}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: late ? FontWeight.w700 : FontWeight.w400,
                            color: late ? s.error : s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(onPressed: () => shelf.giveBack(l), child: const Text('رجع')),
                ],
              ),
            );
          }(),
      ],
    );
  }
}

// شبكة كتب، أو رسالة إذا كانت القائمة فارغة.
class _Grid extends StatelessWidget {
  const _Grid(this.shelf, this.books, this.tag, this.empty);
  final Shelf shelf;
  final List<Book> books;
  final String tag;
  final Widget empty;
  @override
  Widget build(BuildContext context) => books.isEmpty
      ? empty
      : CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            BookGrid(shelf, books, tag: tag),
          ],
        );
}

/// حسابي: الأرقام والاقتباسات والإعدادات
class Me extends StatelessWidget {
  const Me(this.shelf, {super.key});
  final Shelf shelf;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme,
        // نعد الكتب التي حالتها «أنهيته».
        done = shelf.status.values
            .where((v) => v == Status.done)
            .length;
    // رقم كبير وتحته وصفه، نستخدمه ثلاث مرات.
    Widget number(String v, String t) => Expanded(
      child: Column(
        children: [
          Text(
            v,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          Text(t, style: const TextStyle(fontSize: 14, height: 1.6, color: Colors.white)),
        ],
      ),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 30),
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
          decoration: BoxDecoration(color: deep, borderRadius: BorderRadius.circular(24)),
          child: Row(
            children: [
              number('${shelf.streak}', 'أيام متتالية'),
              number(count(shelf.totalMinutes), 'دقيقة قراءة'),
              number('$done', 'كتب أنهيتها'),
            ],
          ),
        ),
        const Heading('الهدف اليومي'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // اختيار الهدف: 5 أو 10 أو 15 أو 30 أو 60 دقيقة.
              for (final g in [5, 10, 15, 30, 60])
                ChoiceChip(
                  label: Text(
                    minutesText(g),
                    style: TextStyle(color: g == shelf.goal ? s.onPrimary : null),
                  ),
                  selected: g == shelf.goal,
                  onSelected: (_) => shelf.set(goal: g),
                ),
            ],
          ),
        ),
        const Heading('المظهر'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('فاتح'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('داكن'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
              ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
            ],
            selected: {shelf.mode},
            showSelectedIcon: false,
            onSelectionChanged: (v) => shelf.set(mode: v.first),
          ),
        ),
        const Heading('اقتباساتي'),
        if (shelf.quotes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'حدد أي جملة أثناء القراءة، ثم اختر «احفظ اقتباسًا».',
              style: TextStyle(fontSize: 16, height: 1.6, color: s.onSurfaceVariant),
            ),
          ),
        // كل اقتباس ومعه زر حذف.
        for (final q in shelf.quotes)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '«${q.text}»',
                        style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.7),
                      ),
                      Text(
                        shelf.book(q.bookId)?.title ?? '',
                        style: TextStyle(fontSize: 14, color: s.primary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'حذف الاقتباس',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => shelf.removeQuote(q),
                ),
              ],
            ),
          ),
        const Heading('عن التطبيق'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            '$appName\nتصميم وبرمجة: خلود علي\n\nنصوص الكتب المجانية من ويكي مصدر العربية، وهي من الملك العام، وبعض الترجمات برخصة المشاع الإبداعي ومذكورة في صفحة كتابها. لوحات الأغلفة للرسام بيير جوزيف ريدوتيه من ويكيميديا كومنز. دليل الكتب: Jamalon Arabic Books Dataset من Kaggle.\n\nبياناتك محفوظة في جوالك فقط.',
            style: TextStyle(fontSize: 16, height: 1.8, color: s.onSurfaceVariant),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: OutlinedButton(
            onPressed: () => showLicensePage(context: context, applicationName: appName),
            child: const Text('التراخيص'),
          ),
        ),
      ],
    );
  }
}
