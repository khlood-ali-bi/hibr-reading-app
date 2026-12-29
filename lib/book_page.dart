// ============================================================
// صفحة الكتاب: الغلاف والتقييم والحالة والنبذة والفصول، ونافذة الإعارة.
// الكتاب المجاني يظهر له زر قراءة، وكتاب الدليل تظهر له جملة عن حقوق الناشر.
// ============================================================

import 'package:flutter/material.dart';

import 'book.dart';
import 'home.dart';
import 'look.dart';
import 'reader.dart';
import 'shelf.dart';

class BookPage extends StatelessWidget {
  const BookPage(this.shelf, this.b, {super.key, this.tag = ''});
  final Shelf shelf;
  final Book b;
  final String tag;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: shelf,
    builder: (context, _) {
      final s = Theme.of(context).colorScheme,
          // نقرأ حالة هذا الكتاب من الرف: مفضل؟ حالته؟ كم قرئ منه؟
          fav = shelf.favorites.contains(
            b.id,
          ),
          st = shelf.status[b.id],
          p = shelf.progress(b);
      // معلومات تختلف بحسب الكتاب: if داخل القائمة تضيف السطر عند تحقق الشرط فقط.
      final facts = [
        if (b.free) ...[
          (unit(b.chapters.length, 'فصل واحد', 'فصلان', 'فصول', 'فصلًا'), 'عدد الفصول'),
          (minutesText(b.minutes), 'وقت القراءة'),
        ],
        if (b.year > 0) ('${b.year}', 'سنة النشر'),
        if (b.pages > 0) (count(b.pages), 'الصفحات'),
        if (!b.free) (b.category, 'التصنيف'),
      ];
      return Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: fav ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
              iconSize: 28,
              // القلب يكبر بحركة خفيفة عندما يتغير.
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                  child: c,
                ),
                child: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(fav),
                  color: s.primary,
                ),
              ),
              // SnackBar: رسالة قصيرة أسفل الشاشة تختفي وحدها.
              onPressed: () {
                final added = shelf.toggleFavorite(b);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      content: Text(added ? 'أُضيف إلى المفضلة' : 'أُزيل من المفضلة'),
                    ),
                  );
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        // نص الزر يتغير بحسب التقدم: ابدأ، أو أكمل، أو اقرأ مرة أخرى.
        bottomNavigationBar: b.free
            ? SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: FilledButton(
                  onPressed: () => readNow(context, shelf, b),
                  child: Text(
                    p > 0 && p < 1
                        ? 'أكمل القراءة، ${(p * 100).round()}%'
                        : p == 1
                        ? 'اقرأ مرة أخرى'
                        : 'اقرأ الآن مجانًا',
                  ),
                ),
              )
            : null,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
          children: [
            Center(child: Cover(b, width: 170, tag: tag)),
            const SizedBox(height: 24),
            Text(
              b.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 27, height: 1.4, fontWeight: FontWeight.w700),
            ),
            Text(
              b.author,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, height: 1.8, color: s.primary),
            ),
            if (b.publisher.isNotEmpty)
              Text(
                b.publisher,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: s.onSurfaceVariant),
              ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // خمس نجوم. النجمة ممتلئة إذا كان التقييم يساويها أو أكبر.
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: 'تقييم $i من 5',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => shelf.rate(b, i),
                    icon: Icon(
                      (shelf.ratings[b.id] ?? 0) >= i
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 31,
                      color: s.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                children: [
                  // indexed يعطينا رقم العنصر مع العنصر، لنضع خطًا فاصلًا قبل الجميع إلا الأول.
                  for (final (i, (v, t)) in facts.indexed) ...[
                    if (i > 0) const VerticalDivider(width: 1),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            v,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(t, style: TextStyle(fontSize: 14, color: s.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (v, t) in [
                  (Status.want, 'أريد قراءته'),
                  (Status.reading, 'أقرؤه الآن'),
                  (Status.done, 'أنهيته'),
                ])
                  ChoiceChip(
                    label: Text(t, style: TextStyle(color: st == v ? s.onPrimary : null)),
                    selected: st == v,
                    onSelected: (on) => shelf.setStatus(b, on ? v : null),
                  ),
                ActionChip(
                  avatar: Icon(Icons.outbox_rounded, size: 19, color: s.primary),
                  label: const Text('أعرته لشخص'),
                  onPressed: () => _lend(context),
                ),
              ],
            ),
            if (b.about.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(b.about, style: const TextStyle(fontSize: 17, height: 1.8)),
              ),
            if (!b.free)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(
                  'هذه بطاقة تعريف بالكتاب. نصه محفوظ لناشره، فلا يُقرأ هنا.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, height: 1.7, color: s.onSurfaceVariant),
                ),
              ),
            if (b.chapters.length > 1) ...[
              const Padding(
                padding: EdgeInsets.only(top: 28, bottom: 6),
                child: Text('الفصول', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              // الضغط على فصل يفتح القراءة من أوله.
              for (final (i, c) in b.chapters.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.title, style: const TextStyle(fontSize: 17)),
                  leading: SizedBox(
                    width: 30,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: s.primary),
                    ),
                  ),
                  trailing: shelf.places[b.id]?.chapter == i
                      ? Icon(Icons.bookmark_rounded, color: s.primary)
                      : null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => Reader(shelf, b, chapter: i)),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );

  // نافذة صغيرة لتسجيل كتاب ورقي أعطيته لشخص.
  void _lend(BuildContext context) {
    final name = TextEditingController();
    var days = 14;
    String? error;
    showDialog<void>(
      context: context,
      // StatefulBuilder يعطي النافذة تحديثًا خاصًا بها دون إعادة رسم الصفحة كلها.
      builder: (context) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: const Text('إعارة الكتاب الورقي'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'اسم المستعير',
                  errorText: error,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final d in [7, 14, 30])
                    ChoiceChip(
                      label: Text(
                        unit(d, 'يوم', 'يومان', 'أيام', 'يومًا'),
                        style: TextStyle(
                          color: d == days ? Theme.of(context).colorScheme.onPrimary : null,
                        ),
                      ),
                      selected: d == days,
                      onSelected: (_) => set(() => days = d),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                // نحاول الحفظ. إذا رفض الرف (اسم فارغ أو كتاب معار) نعرض رسالته تحت الخانة.
                try {
                  shelf.lend(b, name.text, days: days);
                  Navigator.pop(context);
                } on ShelfError catch (e) {
                  set(() => error = e.message);
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
