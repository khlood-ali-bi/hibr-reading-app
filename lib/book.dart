// ============================================================
// قوالب البيانات (Models): شكل كل معلومة نتعامل معها.
// القالب (class) مثل استمارة فارغة، وكل كتاب نسخة معبأة منها (object).
//   Book    كتاب
//   Chapter فصل
//   Place   المكان الذي توقف عنده القارئ
//   Quote   اقتباس محفوظ
//   Loan    كتاب ورقي معار لشخص
// toJson يحول البيانات إلى نص حتى نحفظها، و fromJson يرجعها كما كانت.
// ============================================================

// required تعني أن المعلومة إجبارية، وما بعده = قيمة نستخدمها إذا لم تصل المعلومة.
/// الكتاب. free يعني أن نصه كامل داخل التطبيق ويُقرأ مجانًا، والباقي بطاقات تعريف من دليل الكتب.
class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    this.publisher = '',
    this.year = 0,
    this.pages = 0,
    this.cover,
    this.about = '',
    this.chapters = const [],
  });
  // final: القيمة لا تتغير بعد إنشاء الكتاب.
  final String id, title, author, category, publisher, about;
  final int year, pages;
  // علامة ? تعني أن القيمة قد تكون فارغة (null)، فبعض الكتب بلا صورة غلاف.
  final String? cover;
  final List<Chapter> chapters;

  // get: قيمة تُحسب عند طلبها. الكتاب مجاني إذا كانت له فصول.
  bool get free => chapters.isNotEmpty;
  // fold يمر على الفصول ويجمع حروفها. و late تعني: احسبها أول مرة نحتاجها فقط.
  late final int length = chapters.fold(0, (s, c) => s + c.length);
  // ceil يقرب إلى الأعلى: 2.1 تصبح 3 دقائق.
  late final int minutes = (length / 900).ceil(); // حوالي 900 حرف في الدقيقة
  // نص مبسط من الاسم والمؤلف، نبحث فيه بدل تبسيط الاسم في كل مرة.
  late final String searchKey = '${plain(title)}\n${plain(author)}';
}

/// اسم الفصل وعدد حروفه. نص الفصل نفسه يُقرأ من ملفه عند فتح الكتاب فقط.
class Chapter {
  const Chapter(this.title, this.length);
  final String title;
  final int length;
}

/// مكان القارئ: رقم الفصل، ثم رقم الحرف داخله. الحرف ثابت حتى لو تغير حجم الخط.
class Place {
  const Place(this.chapter, this.offset);
  final int chapter, offset;
  List<int> toJson() => [chapter, offset];
  factory Place.fromJson(List j) => Place(j[0], j[1]);
}

// اقتباس: من أي كتاب، والنص، واليوم.
class Quote {
  Quote(this.bookId, this.text, this.day);
  final String bookId, text, day;
  Map<String, dynamic> toJson() => {'b': bookId, 't': text, 'd': day};
  factory Quote.fromJson(Map j) => Quote(j['b'], j['t'], j['d']);
}

/// كتاب ورقي أعرته لشخص. returned فارغ يعني أنه لم يرجع بعد.
class Loan {
  Loan(this.bookId, this.person, this.due, {this.returned});
  final String bookId, person;
  DateTime due;
  DateTime? returned;
  // الإعارة مفتوحة ما دام تاريخ الرجوع فارغًا.
  bool get open => returned == null;
  Map<String, dynamic> toJson() => {
    'b': bookId,
    'p': person,
    'due': due.toIso8601String(),
    'r': returned?.toIso8601String(),
  };
  factory Loan.fromJson(Map j) => Loan(
    j['b'],
    j['p'],
    DateTime.parse(j['due']),
    returned: j['r'] == null ? null : DateTime.parse(j['r']),
  );
}

// replaceAll يستبدل كل حرف بشبيهه، والمدى 064B إلى 0652 هو الحركات (التشكيل).
/// حتى يجد البحث «الأجنحة» لو كتبنا «الاجنحه»
String plain(String t) => t
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .toLowerCase()
    .trim();
