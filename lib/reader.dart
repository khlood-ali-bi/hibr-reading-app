// ============================================================
// صفحة القراءة، وهي أصعب جزء في التطبيق.
// الفكرة: نص الفصل طويل، والشاشات مختلفة، والخط يكبر ويصغر.
// لذلك نحسب بأنفسنا أين تنتهي كل صفحة (دالة paginate)، ونحفظ مكان القارئ
// برقم الحرف وليس برقم الصفحة، فلا يضيع مكانه إذا كبّر الخط.
// يوجد أيضًا: عداد وقت القراءة، والفصول، ولون الصفحة والخط، وحفظ الاقتباس.
// ============================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'book.dart';
import 'shelf.dart';

/// ألوان صفحة القراءة: (الاسم، الخلفية، النص)
const papers = [
  ('أبيض', Color(0xFFFFFFFF), Color(0xFF241018)),
  ('وردي', Color(0xFFFFEDF3), Color(0xFF3B0D22)),
  ('كريمي', Color(0xFFF8EFDD), Color(0xFF33261A)),
  ('ليلي', Color(0xFF160B10), Color(0xFFE3CDD5)),
];

/// يقسم نص الفصل إلى صفحات بحسب مقاس الشاشة وحجم الخط، ويرجع بداية كل صفحة
List<int> paginate(String text, TextStyle style, Size size) {
  // TextPainter يقيس النص قبل عرضه: أين ينكسر كل سطر وكم ارتفاعه.
  final p = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.justify,
  )..layout(maxWidth: size.width);
  // starts: رقم أول حرف في كل صفحة. الصفحة الأولى تبدأ من 0.
  final starts = [0], lines = p.computeLineMetrics();
  var top = 0.0, y = 0.0;
  // نجمع ارتفاع الأسطر، وعندما لا يتسع السطر نبدأ منه صفحة جديدة.
  for (final l in lines) {
    if (y + l.height - top > size.height && y > top) {
      final at = p
          .getLineBoundary(p.getPositionForOffset(Offset(size.width - 1, y + l.height / 2)))
          .start;
      if (at > starts.last) starts.add(at);
      top = y;
    }
    y += l.height;
  }
  p.dispose();
  return starts;
}

class Reader extends StatefulWidget {
  const Reader(this.shelf, this.book, {super.key, this.chapter});
  final Shelf shelf;
  final Book book;
  final int? chapter;
  @override
  State<Reader> createState() => _ReaderState();
}

// WidgetsBindingObserver يخبرنا إذا خرج القارئ من التطبيق أو رجع.
class _ReaderState extends State<Reader> with WidgetsBindingObserver {
  Shelf get shelf => widget.shelf;
  Book get book => widget.book;
  // null حتى يكتمل تحميل نص الكتاب.
  List<String>? texts;
  late int chapter, offset;
  List<int> starts = [0];
  Object? _key; // نعيد التقسيم فقط عندما يتغير الفصل أو الخط أو المقاس
  // يتحكم في تقليب الصفحات.
  PageController? pages;
  bool bars = true, active = true;
  Timer? clock;

  // initState تعمل مرة واحدة عند فتح الصفحة.
  @override
  void initState() {
    super.initState();
    // نرجع إلى آخر مكان، والكتاب المنتهي يبدأ من أوله.
    final p = shelf.status[book.id] == Status.done ? null : shelf.places[book.id];
    chapter = widget.chapter ?? p?.chapter ?? 0;
    offset = widget.chapter == null || widget.chapter == p?.chapter ? p?.offset ?? 0 : 0;
    WidgetsBinding.instance.addObserver(this);
    // then: بعد وصول النص خزّنه وأعد الرسم. و mounted تتأكد أن الصفحة لم تُغلق.
    Shelf.chaptersOf(book).then((t) {
      if (mounted) setState(() => texts = t);
    });
    // كل 10 ثوانٍ نضيف 10 ثوانٍ إلى وقت القراءة، ولا نحسب وقت الخروج من التطبيق.
    clock = Timer.periodic(const Duration(seconds: 10), (_) {
      if (active && texts != null) shelf.addSeconds(10);
    });
  }

  // resumed تعني أن التطبيق ظاهر أمام القارئ.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) => active = s == AppLifecycleState.resumed;

  // نوقف العداد ونحرر الذاكرة عند الخروج.
  @override
  void dispose() {
    clock?.cancel();
    pages?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // تنقل إلى فصل وحرف. _key = null يجبر الصفحة على إعادة التقسيم.
  void goTo(int c, int o) => setState(() {
    chapter = c;
    offset = o;
    _key = null;
  });

  bool get first => chapter == 0;
  bool get last => chapter == book.chapters.length - 1;

  // تعمل بعد كل تقليبة، وفيها أربع حالات: الفصل السابق، نهاية الكتاب، الفصل التالي، أو صفحة عادية.
  void turned(int i) {
    final page = i - (first ? 0 : 1);
    if (page < 0) {
      goTo(chapter - 1, texts![chapter - 1].length - 1);
    } else if (page >= starts.length) {
      if (last) {
        shelf.finish(book);
        return;
      }
      goTo(chapter + 1, 0);
    } else {
      setState(() => offset = starts[page]);
    }
    shelf.moveTo(book, Place(chapter, offset));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: shelf,
    builder: (context, _) {
      final (_, back, front) = papers[shelf.paper];
      final style = TextStyle(
        fontFamily: shelf.amiri ? 'Amiri' : 'Almarai',
        fontSize: shelf.fontSize,
        height: shelf.amiri ? 1.95 : 1.85,
        color: front,
        letterSpacing: 0,
      );
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: shelf.paper == 3 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: back,
          body: texts == null
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: Column(
                    children: [
                      _top(context, front),
                      Expanded(child: _pages(style, front)),
                      _bottom(front),
                    ],
                  ),
                ),
        ),
      );
    },
  );

  // الشريط العلوي. يختفي بضغطة وسط الصفحة ليقرأ القارئ براحة.
  Widget _top(BuildContext context, Color front) => SizedBox(
    height: 54,
    child: AnimatedOpacity(
      opacity: bars ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: !bars,
        child: Row(
          children: [
            IconButton(
              tooltip: 'رجوع',
              color: front,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Text(
                book.chapters[chapter].title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: front),
              ),
            ),
            IconButton(
              tooltip: 'الفصول',
              color: front,
              icon: const Icon(Icons.format_list_bulleted_rounded),
              onPressed: _chapters,
            ),
            IconButton(
              tooltip: 'شكل الصفحة',
              color: front,
              icon: const Icon(Icons.text_fields_rounded),
              onPressed: _look,
            ),
          ],
        ),
      ),
    ),
  );

  // LayoutBuilder يعطينا المساحة المتاحة، ومنها نحسب التقسيم.
  Widget _pages(TextStyle style, Color front) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth.clamp(0, 680) - 48, box.maxHeight - 8),
          key = (chapter, style.fontSize, style.fontFamily, size),
          text = texts![chapter];
      // المفتاح نفسه؟ لا نحسب من جديد. الحساب ثقيل، فنفعله عند الحاجة فقط.
      if (_key != key) {
        _key = key;
        starts = paginate(text, style, size);
        final page = starts.lastIndexWhere((s) => s <= offset).clamp(0, starts.length - 1);
        pages?.dispose();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        }); // ليظهر عدد الصفحات الجديد
        pages = PageController(initialPage: page + (first ? 0 : 1));
      }
      // التقليب بالضغط: موجب للتالية، وسالب للسابقة.
      void turn(int by) => by > 0
          ? pages!.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut)
          : pages!.previousPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
      // منطقة شفافة عرضها 64 على طرف الشاشة تستقبل الضغط.
      Widget edge(int by) => PositionedDirectional(
        start: by < 0 ? 0 : null,
        end: by > 0 ? 0 : null,
        top: 0,
        bottom: 0,
        width: 64,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => turn(by),
          child: Semantics(button: true, label: by > 0 ? 'الصفحة التالية' : 'الصفحة السابقة'),
        ),
      );
      return Stack(
        children: [
          PageView.builder(
            key: ObjectKey(pages),
            controller: pages,
            onPageChanged: turned,
            itemCount: starts.length + (first ? 0 : 1) + 1,
            itemBuilder: (context, i) {
              // في غير الفصل الأول توجد صفحة فارغة قبل البداية، نستخدمها للرجوع إلى الفصل السابق.
              final n = i - (first ? 0 : 1);
              if (n < 0) return const SizedBox();
              if (n == starts.length) return last ? _end(front) : const SizedBox();
              // نهاية الصفحة هي بداية التالية، وآخر صفحة تنتهي بنهاية النص.
              final end = n + 1 < starts.length ? starts[n + 1] : text.length;
              return Center(
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  // نص يمكن تحديده. أضفنا إلى قائمته زر «احفظ اقتباسًا».
                  child: SelectableText(
                    text.substring(starts[n], end).trimRight(),
                    style: style,
                    textAlign: TextAlign.justify,
                    textScaler: TextScaler.noScaling,
                    scrollPhysics: const NeverScrollableScrollPhysics(),
                    onTap: () => setState(() => bars = !bars),
                    contextMenuBuilder: (context, e) => AdaptiveTextSelectionToolbar.buttonItems(
                      anchors: e.contextMenuAnchors,
                      buttonItems: [
                        ContextMenuButtonItem(
                          label: 'احفظ اقتباسًا',
                          onPressed: () {
                            shelf.addQuote(
                              book,
                              e.textEditingValue.selection.textInside(e.textEditingValue.text),
                            );
                            e.hideToolbar();
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                duration: Duration(seconds: 2),
                                content: Text('حُفظ في «اقتباساتي»'),
                              ),
                            );
                          },
                        ),
                        ...e.contextMenuButtonItems,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          edge(1),
          edge(-1), // ضغطة على طرف الشاشة تقلب الصفحة
        ],
      );
    },
  );

  // تظهر بعد آخر صفحة في الكتاب.
  Widget _end(Color front) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'تم الكتاب',
            style: TextStyle(fontFamily: 'ArefRuqaa', fontSize: 52, height: 1.6, color: front),
          ),
          Text(
            book.title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, color: front),
          ),
          const SizedBox(height: 26),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('العودة إلى صفحة الكتاب'),
          ),
        ],
      ),
    ),
  );

  // خط التقدم، ورقم الصفحة، والنسبة المئوية.
  Widget _bottom(Color front) {
    final p = shelf.progress(book), page = starts.lastIndexWhere((s) => s <= offset) + 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: p,
            minHeight: 3,
            borderRadius: BorderRadius.circular(2),
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: front.withValues(alpha: .15),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'صفحة $page من ${starts.length} في الفصل',
                style: TextStyle(fontSize: 13, color: front),
              ),
              Text('${(p * 100).round()}%', style: TextStyle(fontSize: 13, color: front)),
            ],
          ),
        ],
      ),
    );
  }

  // showModalBottomSheet: لوحة ترتفع من أسفل الشاشة، وفيها الفصول.
  void _chapters() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => FractionallySizedBox(
      heightFactor: .7,
      child: ListView.builder(
        itemCount: book.chapters.length,
        itemBuilder: (_, i) => ListTile(
          selected: i == chapter,
          title: Text(book.chapters[i].title, style: const TextStyle(fontSize: 17)),
          leading: Text('${i + 1}', style: const TextStyle(fontSize: 16)),
          onTap: () {
            Navigator.pop(sheet);
            goTo(i, 0);
            shelf.moveTo(book, Place(i, 0));
          },
        ),
      ),
    ),
  );

  // لوحة شكل الصفحة: الحجم واللون والخط. التغيير يظهر فورًا خلفها.
  void _look() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => ListenableBuilder(
      listenable: shelf,
      builder: (context, _) {
        final s = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('أ', style: TextStyle(fontSize: 17)),
                  Expanded(
                    child: Slider(
                      value: shelf.fontSize,
                      min: 16,
                      max: 32,
                      divisions: 8,
                      label: '${shelf.fontSize.round()}',
                      semanticFormatterCallback: (v) => 'حجم الخط ${v.round()}',
                      onChanged: (v) => shelf.set(fontSize: v),
                    ),
                  ),
                  const Text('أ', style: TextStyle(fontSize: 30)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (i, (name, back, front)) in papers.indexed)
                    InkWell(
                      onTap: () => shelf.set(paper: i),
                      borderRadius: BorderRadius.circular(14),
                      child: Column(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: back,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                width: i == shelf.paper ? 3 : 1,
                                color: i == shelf.paper ? s.primary : s.outlineVariant,
                              ),
                            ),
                            child: Text(
                              'ن',
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 28,
                                height: 1.2,
                                color: front,
                              ),
                            ),
                          ),
                          Text(name, style: const TextStyle(fontSize: 14, height: 2)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('أميري', style: TextStyle(fontFamily: 'Amiri', fontSize: 19)),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('المراعي', style: TextStyle(fontFamily: 'Almarai', fontSize: 16)),
                  ),
                ],
                selected: {shelf.amiri},
                showSelectedIcon: false,
                onSelectionChanged: (v) => shelf.set(amiri: v.first),
              ),
            ],
          ),
        );
      },
    ),
  );
}
