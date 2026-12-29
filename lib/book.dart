/// الكتاب. free يعني أن نصه كامل داخل التطبيق ويُقرأ مجانًا، والباقي بطاقات تعريف من دليل الكتب.
class Book {
  Book({required this.id, required this.title, required this.author, required this.category, this.publisher = '', this.year = 0, this.pages = 0, this.cover, this.about = '', this.chapters = const []});
  final String id, title, author, category, publisher, about;
  final int year, pages;
  final String? cover;
  final List<Chapter> chapters;

  bool get free => chapters.isNotEmpty;
  late final int length = chapters.fold(0, (s, c) => s + c.length);
  late final int minutes = (length / 900).ceil(); // حوالي 900 حرف في الدقيقة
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
  bool get open => returned == null;
  Map<String, dynamic> toJson() => {'b': bookId, 'p': person, 'due': due.toIso8601String(), 'r': returned?.toIso8601String()};
  factory Loan.fromJson(Map j) => Loan(j['b'], j['p'], DateTime.parse(j['due']), returned: j['r'] == null ? null : DateTime.parse(j['r']));
}

/// حتى يجد البحث «الأجنحة» لو كتبنا «الاجنحه»
String plain(String t) => t.replaceAll(RegExp('[أإآٱ]'), 'ا').replaceAll('ى', 'ي').replaceAll('ة', 'ه').replaceAll(RegExp('[\u064B-\u0652\u0640]'), '').toLowerCase().trim();
