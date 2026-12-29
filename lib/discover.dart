// ============================================================
// صفحة البحث: خانة كتابة، وتحتها أزرار تصفية، ثم النتائج.
// النتائج تتغير مع كل حرف، لأن setState تعيد الرسم ومعه البحث.
// البحث نفسه في shelf.dart (دالة search)، وهذه الصفحة تعرض النتيجة.
// ============================================================

import 'package:flutter/material.dart';

import 'look.dart';
import 'sections.dart';
import 'shelf.dart';

/// البحث في الكتب المجانية ودليل الكتب
class Discover extends StatefulWidget {
  const Discover(this.shelf, {super.key});
  final Shelf shelf;
  @override
  State<Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<Discover> {
  // TextEditingController يمسك النص المكتوب في الخانة.
  final word = TextEditingController();
  // null تعني كل الأقسام.
  String? category;
  bool onlyFree = false;

  // عند إغلاق الصفحة نحرر ما حجزناه من الذاكرة.
  @override
  void dispose() {
    word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final counts = widget.shelf.sections;
    final cats = {...icons.keys.where(counts.containsKey), ...counts.keys}; // الروايات والقصص أولًا
    // ننادي البحث بالكلمة والقسم وخيار «مجاني».
    final found = widget.shelf.search(word.text, category: category, onlyFree: onlyFree);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          sliver: SliverToBoxAdapter(
            child: TextField(
              // onChanged تعمل بعد كل حرف.
              controller: word,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'اسم الكتاب أو المؤلف',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: s.surfaceContainer,
                suffixIcon: word.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'مسح',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(word.clear),
                      ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: s.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: s.primary, width: 2),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                // لكل زر ثلاثة أشياء: اسمه، وهل هو مختار، وماذا يفعل.
                for (final (name, on, tap) in [
                  ('مجاني', onlyFree, () => onlyFree = !onlyFree),
                  for (final c in cats)
                    (c, c == category, () => category = c == category ? null : c),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(name, style: TextStyle(color: on ? s.onPrimary : null)),
                      selected: on,
                      onSelected: (_) => setState(tap),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          sliver: SliverToBoxAdapter(
            child: Text(
              unit(found.length, 'كتاب واحد', 'كتابان', 'كتب', 'كتابًا'),
              style: TextStyle(fontSize: 15, color: s.onSurfaceVariant),
            ),
          ),
        ),
        // لا نتائج؟ رسالة واضحة. وإلا شبكة الكتب.
        if (found.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Empty(
              Icons.search_off_rounded,
              'لا توجد نتيجة',
              'جرّب جزءًا من الاسم، أو ألغِ التصفية.',
            ),
          )
        else
          BookGrid(widget.shelf, found, tag: 'd'),
      ],
    );
  }
}
