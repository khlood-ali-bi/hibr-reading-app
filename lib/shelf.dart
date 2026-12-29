import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'book.dart';

enum Status { want, reading, done }

/// خطأ مفهوم نعرضه للقارئ كما هو
class ShelfError implements Exception {
  ShelfError(this.message);
  final String message;
}

/// كل منطق التطبيق وبياناته. الشاشات تعرض فقط، وتُعاد عند notifyListeners.
class Shelf extends ChangeNotifier {
  Shelf({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now; // نمرره من الخارج في الاختبارات

  List<Book> free = [], catalog = [];
  final Map<String, Book> _byId = {};
  final Set<String> favorites = {};
  final Map<String, Status> status = {};
  final Map<String, Place> places = {};
  final Map<String, int> ratings = {}, seconds = {}; // seconds: ثواني القراءة في كل يوم
  final List<String> recent = []; // آخر كتاب قُرئ أولًا
  final List<Quote> quotes = [];
  final List<Loan> loans = [];
  int goal = 15; // دقائق في اليوم
  double fontSize = 21;
  int paper = 0; // لون صفحة القراءة
  bool amiri = true;
  ThemeMode mode = ThemeMode.light;
  bool ready = false;

  Book? book(String id) => _byId[id];
  List<Book> all(Iterable<String> ids) => [for (final id in ids) if (_byId[id] != null) _byId[id]!];
  void setBooks(List<Book> f, List<Book> c) {
    free = f;
    catalog = c;
    _byId
      ..clear()
      ..addAll({for (final b in f.followedBy(c)) b.id: b});
  }

  /// اسم كل قسم وعدد كتبه
  Map<String, int> get sections {
    final n = <String, int>{};
    for (final b in free.followedBy(catalog)) {
      n[b.category] = (n[b.category] ?? 0) + 1;
    }
    return n;
  }

  // ---------- البحث ----------
  List<Book> search(String word, {String? category, bool onlyFree = false}) {
    final w = plain(word);
    return [
      for (final b in onlyFree ? free : free.followedBy(catalog))
        if ((category == null || b.category == category) && b.searchKey.contains(w)) b
    ];
  }

  // ---------- المفضلة والحالة والتقييم ----------
  bool toggleFavorite(Book b) {
    final added = favorites.add(b.id);
    if (!added) favorites.remove(b.id);
    _changed();
    return added;
  }

  void setStatus(Book b, Status? s) {
    s == null ? status.remove(b.id) : status[b.id] = s;
    _changed();
  }

  void rate(Book b, int stars) {
    ratings[b.id] == stars ? ratings.remove(b.id) : ratings[b.id] = stars;
    _changed();
  }

  // ---------- القراءة ----------
  void moveTo(Book b, Place p) {
    places[b.id] = p;
    recent
      ..remove(b.id)
      ..insert(0, b.id);
    if (status[b.id] != Status.done) status[b.id] = Status.reading;
    _changed();
  }

  void finish(Book b) {
    status[b.id] = Status.done;
    _changed();
  }

  double progress(Book b) {
    if (status[b.id] == Status.done) return 1;
    final p = places[b.id];
    if (p == null || b.length == 0) return 0;
    final before = b.chapters.take(p.chapter).fold(0, (s, c) => s + c.length);
    return ((before + p.offset) / b.length).clamp(0, 1).toDouble();
  }

  Book? get current => all(recent).where((b) => status[b.id] == Status.reading).firstOrNull;

  // ---------- الهدف اليومي ----------
  static String day(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
  DateTime get today => DateTime(_now().year, _now().month, _now().day);
  int minutesOn(DateTime d) => (seconds[day(d)] ?? 0) ~/ 60;
  double get goalProgress => ((seconds[day(today)] ?? 0) / (goal * 60)).clamp(0, 1).toDouble();
  int get totalMinutes => seconds.values.fold(0, (a, b) => a + b) ~/ 60;

  void addSeconds(int s) {
    seconds[day(today)] = (seconds[day(today)] ?? 0) + s;
    _changed();
  }

  /// أيام القراءة المتتالية. لو لم يقرأ اليوم بعد، نعد حتى أمس ولا نكسر السلسلة.
  int get streak {
    var d = today, n = 0;
    if (minutesOn(d) < 1) d = DateTime(d.year, d.month, d.day - 1);
    while (minutesOn(d) >= 1) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  // ---------- الاقتباسات ----------
  void addQuote(Book b, String text) {
    final t = text.trim();
    if (t.isEmpty || quotes.any((q) => q.text == t)) return;
    quotes.insert(0, Quote(b.id, t, day(today)));
    _changed();
  }

  void removeQuote(Quote q) {
    quotes.remove(q);
    _changed();
  }

  // ---------- الكتب المُعارة ----------
  Iterable<Loan> get openLoans => loans.where((l) => l.open);
  int daysLeft(Loan l) => DateTime.utc(l.due.year, l.due.month, l.due.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

  void lend(Book b, String person, {int days = 14}) {
    if (person.trim().isEmpty) throw ShelfError('اكتب اسم من استعار الكتاب.');
    if (openLoans.any((l) => l.bookId == b.id)) throw ShelfError('هذا الكتاب مُعار الآن.');
    loans.insert(0, Loan(b.id, person.trim(), DateTime(today.year, today.month, today.day + days)));
    _changed();
  }

  void giveBack(Loan l) {
    l.returned = _now();
    _changed();
  }

  // ---------- الإعدادات ----------
  void set({int? goal, double? fontSize, int? paper, bool? amiri, ThemeMode? mode}) {
    this.goal = goal ?? this.goal;
    this.fontSize = (fontSize ?? this.fontSize).clamp(16, 32);
    this.paper = paper ?? this.paper;
    this.amiri = amiri ?? this.amiri;
    this.mode = mode ?? this.mode;
    _changed();
  }

  // ---------- الحفظ والتحميل ----------
  void _changed() {
    notifyListeners();
    save();
  }

  Map<String, dynamic> toJson() => {
        'favorites': favorites.toList(), 'status': {for (final e in status.entries) e.key: e.value.name}, 'places': places, 'ratings': ratings, 'seconds': seconds,
        'recent': recent, 'quotes': quotes, 'loans': loans, 'goal': goal, 'fontSize': fontSize, 'paper': paper, 'amiri': amiri, 'mode': mode.name,
      };

  void read(Map<String, dynamic> j) {
    favorites.addAll((j['favorites'] as List).cast());
    status.addAll({for (final e in (j['status'] as Map).entries) e.key: Status.values.byName(e.value)});
    places.addAll({for (final e in (j['places'] as Map).entries) e.key: Place.fromJson(e.value)});
    ratings.addAll((j['ratings'] as Map).cast());
    seconds.addAll((j['seconds'] as Map).cast());
    recent.addAll((j['recent'] as List).cast());
    quotes.addAll([for (final q in j['quotes']) Quote.fromJson(q)]);
    loans.addAll([for (final l in j['loans']) Loan.fromJson(l)]);
    goal = j['goal'];
    fontSize = (j['fontSize'] as num).toDouble();
    paper = j['paper'];
    amiri = j['amiri'];
    mode = ThemeMode.values.byName(j['mode']);
  }

  Future<void> save() async => (await SharedPreferences.getInstance()).setString('books', jsonEncode(this));

  Future<void> load() async {
    final f = jsonDecode(await rootBundle.loadString('assets/free/index.json')) as List;
    final c = jsonDecode(await rootBundle.loadString('assets/books.json')) as Map<String, dynamic>;
    final publishers = c['publishers'] as List;
    setBooks([
      for (final x in f)
        Book(id: x['id'], title: x['title'], author: x['author'], category: x['category'], about: x['about'], cover: x['cover'], chapters: [for (final h in x['chapters']) Chapter(h[0], h[1])])
    ], [
      for (final (i, x) in (c['books'] as List).indexed) Book(id: 'c$i', title: x[0], author: x[1], category: x[2], publisher: publishers[x[3]], year: x[4], pages: x[5])
    ]);
    final text = (await SharedPreferences.getInstance()).getString('books');
    if (text != null) read(jsonDecode(text));
    ready = true;
    notifyListeners();
  }

  /// نص الفصول، من ملف الكتاب
  static Future<List<String>> chaptersOf(Book b) async => (jsonDecode(await rootBundle.loadString('assets/free/${b.id}.json')) as List).cast();
}
