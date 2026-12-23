import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'notify.dart';

/// Something the reader kept: a bookmark (فاصلة), a highlight (تظليل) or a quote (اقتباس).
class Kept {
  final String id;
  final int book;
  final int pg;
  final String text; // the highlighted / quoted words (empty for a bookmark)
  int color; // which of the reader's colours
  final String label; // «ج١ ص٢٥»
  final int at;
  String note;
  String topic; // the subject a quote is filed under («العقيدة», «الفقه»…)
  Kept({required this.id, required this.book, required this.pg, this.text = '', this.color = 0, this.label = '', required this.at, this.note = '', this.topic = ''});

  Map<String, dynamic> toJson() => {'id': id, 'b': book, 'p': pg, 't': text, 'c': color, 'l': label, 'a': at, 'n': note, if (topic.isNotEmpty) 'tp': topic};
  static Kept fromJson(Map<String, dynamic> j) => Kept(
        id: j['id'] as String,
        book: (j['b'] as num).toInt(),
        pg: (j['p'] as num).toInt(),
        text: (j['t'] as String?) ?? '',
        color: (j['c'] as num?)?.toInt() ?? 0,
        label: (j['l'] as String?) ?? '',
        at: (j['a'] as num?)?.toInt() ?? 0,
        note: (j['n'] as String?) ?? '',
        topic: (j['tp'] as String?) ?? '',
      );
}

/// Subjects a quote can be filed under.
const quoteTopics = ['العقيدة', 'الفقه', 'التزكية', 'التفسير', 'الحديث', 'السيرة والتاريخ', 'الآداب والأخلاق', 'طلب العلم', 'الرقائق والمواعظ', 'الأذكار والدعاء', 'الأسرة والتربية', 'الدعوة والمنهج'];

/// Days between two reviews of a kept item, as it is remembered better.
const reviewDays = [1, 3, 7, 14, 30, 90, 180];

/// A highlight colour the reader can name («طرائف», «فوائد»…).
class HlColor {
  int value; // 0xRRGGBB
  String name;
  HlColor(this.value, this.name);
}

/// Colours offered when the reader adds a new one.
const hlPalette = [0xFFD54F, 0xEF5350, 0x66BB6A, 0x64B5F6, 0xFFA726, 0xBA68C8, 0xF48FB1, 0x4DB6AC, 0xA1887F, 0x90A4AE, 0xDCE775, 0x4DD0E1];

/// How many highlight colours a reader may keep at once.
const maxColors = 10;

Color hlColor(int c) {
  final cs = Store.i.colors;
  return Color(0xFF000000 | cs[c < 0 || c >= cs.length ? 0 : c].value).withValues(alpha: 0.45);
}

Color hlSolid(int c) => hlColor(c).withValues(alpha: 1);

String hlName(int c) {
  final cs = Store.i.colors;
  return cs[c < 0 || c >= cs.length ? 0 : c].name;
}

class Store extends ChangeNotifier {
  Store._();
  static final i = Store._();
  SharedPreferences? _p;

  // settings
  int themeMode = 0; // 0 like the phone, 1 light, 2 dark
  double fontSize = 22;
  String readFont = 'Amiri';
  int paper = 0; // 0 white, 1 cream, 2 night
  bool tashkeel = true;
  int readMode = 0; // 0 pages like the printed book, 1 one continuous text
  bool hideFoot = false; // the text alone, without the footnotes
  bool keepOn = true; // the screen stays lit while reading
  bool volKeys = false; // the volume buttons turn the pages
  bool reviewNotify = false; // a notification when saved items are due for review
  bool faidaNotify = true; // the saying of the day as an alert
  int faidaMinutes = 8 * 60; // its time, minutes after midnight
  bool backNotify = true; // a word after three days away
  bool publishQuotes = true; // a quote with a topic also goes to «فوائد القرّاء» when signed in
  int sleepMinutes = 0; // while reading, the screen may sleep after this many minutes (0 = off)
  int firstRun = 0; // when the app was first opened (for the later «rate the app» reminder)
  final Map<String, int> pdfOffset = {}; // "book:vol" → scanned page minus printed page

  // reading
  final Map<int, int> lastPg = {};
  /// Pages the reader marked as read: book id → page numbers.
  final Map<int, Set<int>> pagesRead = {};
  /// How books are listed: 0 as in the index, 1 last read, 2 by size, 3 by name.
  int bookSort = 0;
  /// How quotes are listed: 0 newest first, 1 as saved, 2 by book, 3 by author.
  int quoteSort = 0;
  /// Named lists of books: name → book ids.
  final Map<String, List<int>> shelves = {};
  /// Pages turned per day, keyed by [dayKey].
  final Map<String, int> dayPages = {};
  /// The daily reading time in minutes after midnight; -1 when not set.
  int dailyMinutes = -1;
  final List<int> recent = [];
  /// What was searched for, newest first; the pinned ones stay.
  final List<String> searches = [];
  final Set<String> pinnedSearches = {};
  /// The books kept open, to move between them from the reader.
  final List<int> openBooks = [];
  /// The reader's selection bar: the buttons hidden, and the order of the rest (by their names).
  final Set<String> hiddenTools = {};
  final Set<String> blocked = {}; // readers whose sayings he chose not to see
  final List<String> toolOrder = [];
  /// Plans to finish a book: book → [start (ms), days].
  final Map<int, List<int>> plans = {};
  /// Research notebooks: title → entries {k: 'q' quote | 't' own writing, x: text, s: source, b: book, p: page}.
  final Map<String, List<Map<String, dynamic>>> notebooks = {};
  final Set<int> downloaded = {};
  final Set<String> favFawaid = {}; // sayings the reader kept
  final List<int> readLater = []; // books to read later
  final List<Kept> bookmarks = [];
  final List<Kept> highlights = [];
  final List<Kept> quotes = [];
  final List<Kept> notes = [];
  /// The reading log, newest first: {t: ms, k: kind, b: book, p: page, x: text}.
  final List<Map<String, dynamic>> readLog = [];
  /// Items put to review: kept id → [stage, due time in ms].
  final Map<String, List<int>> review = {};
  final List<HlColor> colors = [HlColor(0xFFD54F, 'أصفر'), HlColor(0xEF5350, 'أحمر'), HlColor(0x66BB6A, 'أخضر')];

  ThemeMode get mode => themeMode == 1 ? ThemeMode.light : themeMode == 2 ? ThemeMode.dark : ThemeMode.system;

  Future<void> load() async {
    try {
      _p = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    final p = _p!;
    themeMode = p.getInt('themeMode') ?? 0;
    fontSize = p.getDouble('fontSize') ?? 22;
    readFont = p.getString('readFont') ?? 'Amiri';
    paper = p.getInt('paper') ?? 0;
    tashkeel = p.getBool('tashkeel') ?? true;
    readMode = p.getInt('readMode') ?? 0;
    hideFoot = p.getBool('hideFoot') ?? false;
    keepOn = p.getBool('keepOn') ?? true;
    volKeys = p.getBool('volKeys') ?? false;
    sleepMinutes = p.getInt('sleepMinutes') ?? 0;
    reviewNotify = p.getBool('reviewNotify') ?? false;
    faidaNotify = p.getBool('faidaNotify') ?? true;
    faidaMinutes = p.getInt('faidaMinutes') ?? 8 * 60;
    backNotify = p.getBool('backNotify') ?? true;
    publishQuotes = p.getBool('publishQuotes') ?? true;
    firstRun = p.getInt('firstRun') ?? 0;
    if (firstRun == 0) {
      firstRun = DateTime.now().millisecondsSinceEpoch;
      p.setInt('firstRun', firstRun);
    }
    try {
      final lp = jsonDecode(p.getString('lastPg') ?? '{}') as Map<String, dynamic>;
      lp.forEach((k, v) => lastPg[int.parse(k)] = (v as num).toInt());
      bookSort = p.getInt('bookSort') ?? 0;
      quoteSort = p.getInt('quoteSort') ?? 0;
      dailyMinutes = p.getInt('dailyMinutes') ?? -1;
      (jsonDecode(p.getString('shelves') ?? '{}') as Map<String, dynamic>).forEach((k, v) {
        shelves[k] = [for (final e in (v as List)) (e as num).toInt()];
      });
      (jsonDecode(p.getString('dayPages') ?? '{}') as Map<String, dynamic>).forEach((k, v) => dayPages[k] = (v as num).toInt());
      (jsonDecode(p.getString('pagesRead') ?? '{}') as Map<String, dynamic>).forEach((k, v) {
        pagesRead[int.parse(k)] = {for (final e in (v as List)) (e as num).toInt()};
      });
      recent.addAll((jsonDecode(p.getString('recent') ?? '[]') as List).map((e) => (e as num).toInt()));
      searches.addAll(p.getStringList('searches') ?? const []);
      openBooks.addAll((p.getStringList('openBooks') ?? const []).map(int.parse));
      hiddenTools.addAll(p.getStringList('hiddenTools') ?? const []);
      blocked.addAll(p.getStringList('blocked') ?? const []);
      toolOrder.addAll(p.getStringList('toolOrder') ?? const []);
      (jsonDecode(p.getString('plans') ?? '{}') as Map<String, dynamic>).forEach((k, v) => plans[int.parse(k)] = (v as List).map((e) => (e as num).toInt()).toList());
      (jsonDecode(p.getString('notebooks') ?? '{}') as Map<String, dynamic>).forEach((k, v) => notebooks[k] = (v as List).map((e) => Map<String, dynamic>.from(e as Map)).toList());
      pinnedSearches.addAll(p.getStringList('pinnedSearches') ?? const []);
      (jsonDecode(p.getString('pdfOffset') ?? '{}') as Map<String, dynamic>).forEach((k, v) => pdfOffset[k] = (v as num).toInt());
      downloaded.addAll((jsonDecode(p.getString('downloaded') ?? '[]') as List).map((e) => (e as num).toInt()));
      favFawaid.addAll((jsonDecode(p.getString('favFawaid') ?? '[]') as List).map((e) => '$e'));
      readLater.addAll((jsonDecode(p.getString('readLater') ?? '[]') as List).map((e) => (e as num).toInt()));
      lastReadAt = p.getInt('lastReadAt') ?? 0;
      (jsonDecode(p.getString('review') ?? '{}') as Map<String, dynamic>).forEach((k, v) {
        final l = (v as List).map((e) => (e as num).toInt()).toList();
        if (l.length == 2) review[k] = l;
      });
      bookmarks.addAll(_list('bookmarks'));
      highlights.addAll(_list('highlights'));
      quotes.addAll(_list('quotes'));
      notes.addAll(_list('notes'));
      readLog.addAll((jsonDecode(p.getString('readLog') ?? '[]') as List).map((e) => Map<String, dynamic>.from(e as Map)));
      final cs = jsonDecode(p.getString('colors') ?? '[]') as List;
      if (cs.isNotEmpty) {
        colors
          ..clear()
          ..addAll(cs.map((e) => HlColor(((e as Map)['v'] as num).toInt(), '${e['n']}')));
      }
    } catch (_) {}
  }

  List<Kept> _list(String key) {
    try {
      return (jsonDecode(_p?.getString(key) ?? '[]') as List).map((e) => Kept.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  void _save() {
    final p = _p;
    if (p == null) return;
    p.setInt('themeMode', themeMode);
    p.setDouble('fontSize', fontSize);
    p.setString('readFont', readFont);
    p.setInt('paper', paper);
    p.setBool('tashkeel', tashkeel);
    p.setInt('readMode', readMode);
    p.setBool('hideFoot', hideFoot);
    p.setBool('keepOn', keepOn);
    p.setBool('volKeys', volKeys);
    p.setInt('sleepMinutes', sleepMinutes);
    p.setBool('reviewNotify', reviewNotify);
    p.setBool('faidaNotify', faidaNotify);
    p.setInt('faidaMinutes', faidaMinutes);
    p.setBool('backNotify', backNotify);
    p.setBool('publishQuotes', publishQuotes);
    p.setString('readLater', jsonEncode(readLater));
    p.setInt('lastReadAt', lastReadAt);
    p.setString('review', jsonEncode(review));
    p.setString('pdfOffset', jsonEncode(pdfOffset));
    p.setString('lastPg', jsonEncode(lastPg.map((k, v) => MapEntry('$k', v))));
    p.setInt('bookSort', bookSort);
    p.setInt('quoteSort', quoteSort);
    p.setInt('dailyMinutes', dailyMinutes);
    p.setString('shelves', jsonEncode(shelves));
    p.setString('dayPages', jsonEncode(dayPages));
    p.setString('pagesRead', jsonEncode(pagesRead.map((k, v) => MapEntry('$k', v.toList()))));
    p.setString('recent', jsonEncode(recent));
    p.setStringList('searches', searches);
    p.setStringList('openBooks', [for (final b in openBooks) '$b']);
    p.setStringList('hiddenTools', hiddenTools.toList());
    p.setStringList('blocked', blocked.toList());
    p.setStringList('toolOrder', toolOrder);
    p.setString('plans', jsonEncode(plans.map((k, v) => MapEntry('$k', v))));
    p.setString('notebooks', jsonEncode(notebooks));
    p.setStringList('pinnedSearches', pinnedSearches.toList());
    p.setString('downloaded', jsonEncode(downloaded.toList()));
    p.setString('favFawaid', jsonEncode(favFawaid.toList()));
    p.setString('bookmarks', jsonEncode(bookmarks.map((e) => e.toJson()).toList()));
    p.setString('highlights', jsonEncode(highlights.map((e) => e.toJson()).toList()));
    p.setString('quotes', jsonEncode(quotes.map((e) => e.toJson()).toList()));
    p.setString('notes', jsonEncode(notes.map((e) => e.toJson()).toList()));
    p.setString('readLog', jsonEncode(readLog));
    p.setString('colors', jsonEncode([for (final c in colors) {'v': c.value, 'n': c.name}]));
  }

  void setBlocked(String uid, bool on) {
    on ? blocked.add(uid) : blocked.remove(uid);
    changed();
  }

  void changed() {
    _save();
    notifyListeners();
  }

  void setSettings({int? themeMode, double? fontSize, String? readFont, int? paper, bool? tashkeel, int? readMode, bool? hideFoot, bool? keepOn, bool? volKeys, int? sleepMinutes, bool? reviewNotify, bool? publishQuotes, bool? faidaNotify, int? faidaMinutes, bool? backNotify}) {
    if (publishQuotes != null) this.publishQuotes = publishQuotes;
    if (reviewNotify != null) this.reviewNotify = reviewNotify;
    if (faidaNotify != null) this.faidaNotify = faidaNotify;
    if (faidaMinutes != null) this.faidaMinutes = faidaMinutes;
    if (backNotify != null) this.backNotify = backNotify;
    if (reviewNotify != null || faidaNotify != null || faidaMinutes != null || backNotify != null) Notify.later();
    if (sleepMinutes != null) this.sleepMinutes = sleepMinutes;
    if (hideFoot != null) this.hideFoot = hideFoot;
    if (keepOn != null) this.keepOn = keepOn;
    if (volKeys != null) this.volKeys = volKeys;
    if (readMode != null) this.readMode = readMode;
    if (themeMode != null) this.themeMode = themeMode;
    if (fontSize != null) this.fontSize = fontSize.clamp(15, 40).toDouble();
    if (readFont != null) this.readFont = readFont;
    if (paper != null) this.paper = paper;
    if (tashkeel != null) this.tashkeel = tashkeel;
    changed();
  }

  /// Remembers where the reader stopped (saved quietly, no rebuild of the whole app).
  /// When the reader last opened a book (ms since the epoch); 0 if never.
  int lastReadAt = 0;

  /// Days since the last reading, 0 if never read or read today.
  int idleDays() => lastReadAt == 0 ? 0 : DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastReadAt)).inDays;

  /// The day key used for counting: year-month-day.
  static String dayKey([DateTime? d]) {
    final t = d ?? DateTime.now();
    return '${t.year}-${t.month}-${t.day}';
  }

  /// Counts one page turned today.
  void countPage() {
    final k = dayKey();
    final first = (dayPages[k] ?? 0) == 0;
    dayPages[k] = (dayPages[k] ?? 0) + 1;
    if (first) Notify.later(); // he has read today: today's reading alert is not needed
  }

  bool readToday() => (dayPages[dayKey()] ?? 0) > 0;

  /// Books in the order chosen in «الترتيب».
  List<BookInfo> sortBooks(List<BookInfo> books) {
    final out = [...books];
    switch (bookSort) {
      case 1:
        int rank(BookInfo b) {
          final i = recent.indexOf(b.id);
          return i < 0 ? 1 << 20 : i;
        }
        out.sort((a, b) => rank(a).compareTo(rank(b)));
      case 2:
        out.sort((a, b) => b.pages.compareTo(a.pages));
      case 3:
        out.sort((a, b) => a.shortName.compareTo(b.shortName));
    }
    return out;
  }

  void setBookSort(int v) {
    bookSort = v;
    changed();
  }

  void setQuoteSort(int v) {
    quoteSort = v;
    changed();
  }

  void setDailyMinutes(int m) {
    dailyMinutes = m;
    Notify.later();
    changed();
  }

  void createShelf(String name) {
    shelves.putIfAbsent(name, () => []);
    changed();
  }

  void deleteShelf(String name) {
    shelves.remove(name);
    changed();
  }

  void toggleShelf(String name, int book) {
    final l = shelves.putIfAbsent(name, () => []);
    if (!l.remove(book)) l.add(book);
    changed();
  }

  void closeBook(int book) {
    openBooks.remove(book);
    changed();
  }

  void setTools(List<String> order, Set<String> hidden) {
    toolOrder
      ..clear()
      ..addAll(order);
    hiddenTools
      ..clear()
      ..addAll(hidden);
    changed();
  }

  void setPlan(int book, int days) {
    final t = DateTime.now();
    plans[book] = [DateTime(t.year, t.month, t.day).millisecondsSinceEpoch, days];
    changed();
  }

  void removePlan(int book) {
    plans.remove(book);
    changed();
  }

  void createNotebook(String name) {
    notebooks.putIfAbsent(name, () => []);
    changed();
  }

  void deleteNotebook(String name) {
    notebooks.remove(name);
    changed();
  }

  void addToNotebook(String name, Map<String, dynamic> entry) {
    notebooks[name]?.add(entry);
    changed();
  }

  void removeFromNotebook(String name, int i) {
    notebooks[name]?.removeAt(i);
    changed();
  }

  void moveInNotebook(String name, int from, int to) {
    final l = notebooks[name];
    if (l == null) return;
    if (to > from) to--;
    l.insert(to, l.removeAt(from));
    changed();
  }

  void addSearch(String q) {
    searches.remove(q);
    searches.insert(0, q);
    // unpinned ones beyond the latest 30 are dropped
    var free = 0;
    searches.removeWhere((s) => !pinnedSearches.contains(s) && ++free > 30);
    changed();
  }

  void removeSearch(String q) {
    searches.remove(q);
    pinnedSearches.remove(q);
    changed();
  }

  void togglePinSearch(String q) {
    if (!pinnedSearches.remove(q)) pinnedSearches.add(q);
    changed();
  }

  /// Adds one entry to the reading log (kept to the latest 500).
  void logEvent(String kind, int book, int pg, [String text = '']) {
    readLog.insert(0, {'t': now(), 'k': kind, 'b': book, 'p': pg, 'x': text.length > 160 ? text.substring(0, 160) : text});
    if (readLog.length > 500) readLog.removeRange(500, readLog.length);
  }

  /// Today's entries of the reading log, newest first.
  List<Map<String, dynamic>> logToday() {
    final k = dayKey();
    return [for (final e in readLog) if (dayKey(DateTime.fromMillisecondsSinceEpoch(e['t'] as int)) == k) e];
  }

  void readAt(int book, int pg) {
    countPage();
    logEvent('open', book, pg);
    if (!openBooks.contains(book)) {
      openBooks.insert(0, book);
      if (openBooks.length > 8) openBooks.removeLast();
    }
    lastReadAt = DateTime.now().millisecondsSinceEpoch;
    lastPg[book] = pg;
    recent.remove(book);
    recent.insert(0, book);
    if (recent.length > 30) recent.removeLast();
    _save();
  }

  int offsetFor(int book, String vol) => pdfOffset['$book:$vol'] ?? pdfOffset['$book:'] ?? 0;

  void setOffset(int book, String vol, int off) {
    pdfOffset['$book:$vol'] = off;
    pdfOffset['$book:'] = off;
    changed();
  }

  void forgetRecent(int book) {
    recent.remove(book);
    changed();
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  static int now() => DateTime.now().millisecondsSinceEpoch;

  bool isBookmarked(int book, int pg) => bookmarks.any((b) => b.book == book && b.pg == pg);

  void toggleBookmark(int book, int pg, String label) {
    final i = bookmarks.indexWhere((b) => b.book == book && b.pg == pg);
    if (i >= 0) {
      bookmarks.removeAt(i);
    } else {
      bookmarks.insert(0, Kept(id: newId(), book: book, pg: pg, label: label, at: now()));
    }
    changed();
  }

  Kept addHighlight(int book, int pg, String text, int color, String label) {
    final k = Kept(id: newId(), book: book, pg: pg, text: text.trim(), color: color, label: label, at: now());
    highlights.insert(0, k);
    logEvent('hl', book, pg, text);
    changed();
    return k;
  }

  Kept addQuote(int book, int pg, String text, String label, {String topic = ''}) {
    final k = Kept(id: newId(), book: book, pg: pg, text: text.trim(), label: label, at: now(), topic: topic);
    quotes.insert(0, k);
    logEvent('quote', book, pg, text);
    changed();
    return k;
  }

  Kept addNote(int book, int pg, String text, String note, String label) {
    final k = Kept(id: newId(), book: book, pg: pg, text: text.trim(), label: label, at: now(), note: note.trim());
    notes.insert(0, k);
    changed();
    return k;
  }

  /// Adds a colour (at most six). Returns its number, or -1.
  int addColor(int value, String name) {
    if (colors.length >= maxColors) return -1;
    colors.add(HlColor(value, name.trim().isEmpty ? 'لون ${colors.length + 1}' : name.trim()));
    changed();
    return colors.length - 1;
  }

  /// Removes a colour. Its highlights move to the first colour, the later colours close up.
  void removeColor(int c) {
    if (c < 0 || c >= colors.length || colors.length <= 1) return;
    colors.removeAt(c);
    for (final h in highlights) {
      if (h.color == c) {
        h.color = 0;
      } else if (h.color > c) {
        h.color--;
      }
    }
    changed();
  }

  void renameColor(int c, String name) {
    if (c < 0 || c >= colors.length || name.trim().isEmpty) return;
    colors[c].name = name.trim();
    changed();
  }

  bool isReview(String id) => review.containsKey(id);

  bool isPageRead(int book, int pg) => pagesRead[book]?.contains(pg) ?? false;

  /// Marks a page as read, or takes the mark away.
  void togglePageRead(int book, int pg) {
    final set = pagesRead.putIfAbsent(book, () => <int>{});
    if (!set.remove(pg)) {
      set.add(pg);
      logEvent('read', book, pg);
    }
    if (set.isEmpty) pagesRead.remove(book);
    changed();
  }

  /// The share of a book marked as read, from 0 to 1.
  double readShare(int book, int total) => total <= 0 ? 0 : ((pagesRead[book]?.length ?? 0) / total).clamp(0.0, 1.0);

  /// Puts a kept item to review (or takes it out). New items are due tomorrow.
  /// Sets the phone's reminder for the next time something is due for review (or removes it).
  void scheduleReviewReminder() => Notify.later();

  void toggleReview(Kept k) {
    if (review.remove(k.id) == null) review[k.id] = [0, now() + reviewDays[0] * 86400000];
    scheduleReviewReminder();
    changed();
  }

  /// The kept items whose review is due now, oldest due first.
  List<Kept> dueReviews() {
    final all = [...highlights, ...quotes, ...notes];
    final t = now();
    final out = <MapEntry<Kept, int>>[];
    for (final k in all) {
      final r = review[k.id];
      if (r != null && r[1] <= t && k.text.isNotEmpty) out.add(MapEntry(k, r[1]));
    }
    out.sort((a, b) => a.value.compareTo(b.value));
    return [for (final e in out) e.key];
  }

  /// After a review: remembered moves to a later stage, forgotten starts again.
  void answerReview(String id, bool remembered) {
    final r = review[id];
    if (r == null) return;
    final stage = remembered ? (r[0] + 1).clamp(0, reviewDays.length - 1) : 0;
    review[id] = [stage, now() + reviewDays[stage] * 86400000];
    scheduleReviewReminder();
    changed();
  }

  void remove(Kept k) {
    review.remove(k.id);
    notes.remove(k);
    bookmarks.remove(k);
    highlights.remove(k);
    quotes.remove(k);
    changed();
  }

  void setDownloaded(int book, bool on) {
    if (on) {
      downloaded.add(book);
    } else {
      downloaded.remove(book);
    }
    changed();
  }

  void toggleFaida(String key) {
    if (!favFawaid.remove(key)) favFawaid.add(key);
    changed();
  }

  void toggleLater(int book) {
    if (!readLater.remove(book)) readLater.insert(0, book);
    changed();
  }

  void setTopic(Kept k, String topic) {
    k.topic = topic;
    changed();
  }

  List<Kept> highlightsOn(int book, int pg) => highlights.where((h) => h.book == book && h.pg == pg).toList();

  /// Highlights, quotes and notes as plain readable text, to share or print.
  String exportText(String Function(int book) nameOf) {
    final out = StringBuffer('من مكتبتي في «مكتبة العلماء السلفية»\n');
    void part(String title, List<Kept> list) {
      if (list.isEmpty) return;
      out.write('\n━━ $title (${list.length}) ━━\n');
      for (final k in list) {
        out.write('\n«${k.text}»\n');
        if (k.note.isNotEmpty) out.write('ملاحظتي: ${k.note}\n');
        out.write('[${nameOf(k.book)} · ${k.label}]\n');
      }
    }

    part('المظلّلات', highlights);
    part('الاقتباسات', quotes);
    part('الملاحظات', notes);
    return out.toString();
  }

  /// Everything personal as one text (to keep a copy or move to a new phone).
  String backup() => jsonEncode({
        'v': 1,
        'lastPg': lastPg.map((k, v) => MapEntry('$k', v)),
        'recent': recent,
        'favFawaid': favFawaid.toList(),
        'readLater': readLater,
        'pagesRead': pagesRead.map((k, v) => MapEntry('$k', v.toList())),
        'bookmarks': bookmarks.map((e) => e.toJson()).toList(),
        'highlights': highlights.map((e) => e.toJson()).toList(),
        'quotes': quotes.map((e) => e.toJson()).toList(),
        'notes': notes.map((e) => e.toJson()).toList(),
        'colors': [for (final c in colors) {'v': c.value, 'n': c.name}],
        'review': review,
        'plans': plans.map((k, v) => MapEntry('$k', v)),
        'notebooks': notebooks,
        'searches': searches,
        'pinnedSearches': pinnedSearches.toList(),
        'shelves': shelves,
      });

  /// Adds a copy made by [backup] (nothing already here is removed).
  int restore(String text) {
    final j = jsonDecode(text.trim()) as Map<String, dynamic>;
    var n = 0;
    void addAll(List<Kept> into, String key) {
      for (final e in (j[key] as List? ?? const [])) {
        final k = Kept.fromJson(e as Map<String, dynamic>);
        if (into.any((x) => x.id == k.id)) continue;
        into.add(k);
        n++;
      }
      into.sort((a, b) => b.at.compareTo(a.at));
    }

    addAll(bookmarks, 'bookmarks');
    addAll(highlights, 'highlights');
    addAll(quotes, 'quotes');
    addAll(notes, 'notes');
    (j['review'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      final l = (v as List).map((e) => (e as num).toInt()).toList();
      if (!review.containsKey(k) && l.length == 2) review[k] = l;
    });
    final cs = j['colors'] as List? ?? const [];
    for (var i = colors.length; i < cs.length && i < maxColors; i++) {
      colors.add(HlColor(((cs[i] as Map)['v'] as num).toInt(), '${cs[i]['n']}'));
    }
    (j['lastPg'] as Map<String, dynamic>? ?? {}).forEach((k, v) => lastPg.putIfAbsent(int.parse(k), () => (v as num).toInt()));
    (j['pagesRead'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      pagesRead.putIfAbsent(int.parse(k), () => {for (final e in (v as List)) (e as num).toInt()});
    });
    favFawaid.addAll((j['favFawaid'] as List? ?? const []).map((e) => '$e'));
    for (final r in (j['readLater'] as List? ?? const [])) {
      final b = (r as num).toInt();
      if (!readLater.contains(b)) readLater.add(b);
    }
    for (final r in (j['recent'] as List? ?? const [])) {
      final b = (r as num).toInt();
      if (!recent.contains(b)) recent.add(b);
    }
    (j['plans'] as Map<String, dynamic>? ?? {}).forEach((k, v) => plans.putIfAbsent(int.parse(k), () => (v as List).map((e) => (e as num).toInt()).toList()));
    (j['notebooks'] as Map<String, dynamic>? ?? {}).forEach((k, v) => notebooks.putIfAbsent(k, () => (v as List).map((e) => Map<String, dynamic>.from(e as Map)).toList()));
    for (final q in (j['searches'] as List? ?? const [])) {
      if (!searches.contains('$q')) searches.add('$q');
    }
    pinnedSearches.addAll((j['pinnedSearches'] as List? ?? const []).map((e) => '$e'));
    (j['shelves'] as Map<String, dynamic>? ?? {}).forEach((k, v) => shelves.putIfAbsent(k, () => (v as List).map((e) => (e as num).toInt()).toList()));
    changed();
    return n;
  }
}
