import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';

import '../catalog.dart';
import '../fawaid.dart';
import '../main.dart' show shellTab;
import '../store.dart';
import '../ui.dart';
import '../update.dart';
import 'book.dart';
import 'fawaid.dart';
import 'more.dart';
import 'readers.dart' show ReadersFawaidScreen, MyPage, quoted;
import '../cloud.dart';
import 'extras.dart';
import 'glance.dart';
import 'review.dart';
import 'study.dart';
import 'reader.dart';
import 'scholar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.i,
      builder: (context, _) {
        final recent = Store.i.recent.where(Catalog.byId.containsKey).take(12).toList();
        final lastHl = Store.i.highlights.isEmpty ? null : Store.i.highlights.first;
        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
            const _Header(),
            ValueListenableBuilder<int>(
              valueListenable: Updates.newer,
              builder: (context, n, _) => n == 0
                  ? const SizedBox.shrink()
                  : _Banner(
                      icon: Icons.system_update_rounded,
                      title: 'نسخة جديدة من التطبيق',
                      text: 'اضغط لتحميل النسخة ${Ar.num(n)} وتثبيتها فوق القديمة.',
                      onTap: () => openLink(apkUrl),
                    ),
            ),
            // not on an iPhone's browser, nor in the pictures made for the stores (?shots)
            if (kIsWeb && defaultTargetPlatform != TargetPlatform.iOS && !Uri.base.queryParameters.containsKey('shots'))
              _Banner(
                icon: Icons.android_rounded,
                title: 'حمّل تطبيق أندرويد',
                text: 'لتقرأ الكتب وتبحث فيها بلا إنترنت بعد تحميلها.',
                onTap: () => openLink(apkUrl),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Pulse(
                low: 0.98,
                child: Glass(
                  radius: 30,
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => shellTab.value = 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                      child: Row(children: [
                        Icon(Icons.search_rounded, color: C.accent(context)),
                        const SizedBox(width: 10),
                        Expanded(child: Text('ابحث في كتب العلماء…', style: TextStyle(fontSize: 16, color: C.muted(context)))),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            // the readers' sayings first: the heart of the app
            const _ReadersHero(),
            // four living cards: where you were, what to review, your plan, the sayings
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _Doors(recent: recent),
            ),
            if (Store.i.recent.isNotEmpty && Store.i.idleDays() >= 3 && Catalog.byId[Store.i.recent.first] != null)
              _Banner(
                icon: Icons.schedule_rounded,
                title: 'استأنف قراءتك',
                text: 'لم تفتح «${Catalog.byId[Store.i.recent.first]!.shortName}» منذ ${Ar.num(Store.i.idleDays())} أيام.',
                onTap: () => openReader(context, Catalog.byId[Store.i.recent.first]!, Store.i.lastPg[Store.i.recent.first] ?? 1),
              ),
            for (final e in Store.i.pagesRead.entries)
                if (Catalog.byId[e.key] != null && Store.i.readShare(e.key, Catalog.byId[e.key]!.pages) >= 0.9 && Store.i.readShare(e.key, Catalog.byId[e.key]!.pages) < 1)
                  _Banner(
                    icon: Icons.flag_rounded,
                    title: 'قاربتَ على الختم',
                    text: 'بقي على «${Catalog.byId[e.key]!.shortName}» ${Ar.num(Catalog.byId[e.key]!.pages - e.value.length)} صفحات.',
                    onTap: () => openReader(context, Catalog.byId[e.key]!, Store.i.lastPg[e.key] ?? 1),
                  ),
            if (Store.i.dailyMinutes >= 0 && !Store.i.readToday() && (DateTime.now().hour * 60 + DateTime.now().minute) >= Store.i.dailyMinutes)
              _Banner(icon: Icons.alarm_rounded, title: 'وقت قراءتك اليومي', text: 'لم تقرأ اليوم بعد، ولو صفحة واحدة.', onTap: () => openLastBook(context)),
            if (rateReminderDue())
              _Banner(icon: Icons.thumb_up_alt_outlined, title: 'قيّم التطبيق', text: 'تقييمك يعين على وصول المكتبة إلى غيرك.', onTap: () => rateApp(context)),
            if (Fawaid.today() != null) ...[
              SectionTitle('الفوائد المنتقاة', onMore: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FawaidScreen()))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: FaidaCard(Fawaid.today()!, title: 'فائدة اليوم')),
            ],
            if (recent.isNotEmpty) ...[
              const SectionTitle('أكمل القراءة'),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: recent.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) => _ContinueCard(Catalog.byId[recent[i]]!),
                ),
              ),
            ],
            const SectionTitle('استكشف'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _Explore([
                _Tool(Icons.flag_rounded, 'خطة ختم كتاب', 'كتاب تقسّمه على أيام', Tone.green, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlansScreen()))),
                _Tool(Icons.account_tree_rounded, 'الفهرس الموضوعي', 'المسائل مرتّبة بالأبواب', Tone.teal, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TopicIndexScreen()))),
                _Tool(Icons.quiz_rounded, 'الفتاوى بالأسئلة', 'سؤال وجواب من كتب العلماء', Tone.blue, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TopicIndexScreen(fatawa: true)))),
                _Tool(Icons.edit_note_rounded, 'دفتر البحث', 'اجمع النقول تحت عنوان', Tone.plum, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotebooksScreen()))),
                _Tool(Icons.record_voice_over_rounded, 'تسميع المتون', 'تُخفى الكلمات ثم تكشفها', Tone.gold, () async {
                  final b = await pickBook(context);
                  if (b != null && context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => MemorizeScreen(b)));
                }),
                _Tool(Icons.category_rounded, 'المكتبة حسب العلم', 'العقيدة والفقه والحديث…', Tone.brick, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SciencesScreen()))),
                _Tool(Icons.collections_bookmark_rounded, 'قوائمي للكتب', 'كتب تجمعها لغرض', Tone.blue, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShelvesScreen()))),
                _Tool(Icons.school_rounded, 'منهج طالب العلم', 'الكتب على ترتيب الطلب', Tone.green, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MinhajScreen()))),
                _Tool(Icons.insights_rounded, 'إحصاءات القراءة', 'أسبوعك مقارنة بما قبله', Tone.plum, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen()))),
                _Tool(Icons.history_rounded, 'الاطلاع السريع', 'سجلّ ما قرأتَ وفعلتَ', Tone.teal, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuickGlanceScreen()))),
                _Tool(Icons.alarm_rounded, 'وقت القراءة', Store.i.dailyMinutes >= 0 ? dailyText() : 'تذكير يومي بوردك', Tone.gold, () => setDailyReminder(context)),
                _Tool(Icons.shuffle_rounded, 'افتح لي صفحة', 'صفحة من كتاب لا تعرفه', Tone.brick, () => openRandomPage(context)),
              ]),
            ),
            SectionTitle('العلماء', onMore: null),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LayoutBuilder(builder: (context, c) {
                final cols = c.maxWidth > 900 ? 4 : c.maxWidth > 560 ? 3 : 2;
                final w = (c.maxWidth - (cols - 1) * 10) / cols;
                return Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final s in Catalog.people) SizedBox(width: w, child: _ScholarCard(s)),
                ]);
              }),
            ),
            if (Catalog.sections.isNotEmpty) ...[
              SectionTitle('أقسام الكتب', onMore: null),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LayoutBuilder(builder: (context, c) {
                  final cols = c.maxWidth > 900 ? 4 : c.maxWidth > 560 ? 3 : 2;
                  final w = (c.maxWidth - (cols - 1) * 10) / cols;
                  return Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final s in Catalog.sections) SizedBox(width: w, child: _ScholarCard(s)),
                  ]);
                }),
              ),
            ],
            if (lastHl != null && Catalog.byId[lastHl.book] != null) ...[
              SectionTitle('من مظلّلاتك', onMore: () => shellTab.value = 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SoftCard(
                  onTap: () => openReader(context, Catalog.byId[lastHl.book]!, lastHl.pg),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: hlColor(lastHl.color), borderRadius: BorderRadius.circular(6)),
                      child: Text(lastHl.text, maxLines: 5, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: bookFont, fontSize: 18, height: 1.8, color: C.ink(context))),
                    ),
                    const SizedBox(height: 10),
                    Text('${Catalog.byId[lastHl.book]!.shortName} · ${lastHl.label}', style: TextStyle(fontSize: 13.5, color: C.muted(context))),
                  ]),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 0),
              child: Text(
                Catalog.totalBooks > 0
                    ? '${Ar.books(Catalog.totalBooks)} · النصوص من مكتبة «تراث»'
                    : 'النصوص من مكتبة «تراث»',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: C.muted(context)),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 3))],
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.asset('assets/brand/icon.png', fit: BoxFit.cover)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text('مكتبة العلماء السلفية', style: TextStyle(fontFamily: bookFont, fontSize: 25, fontWeight: FontWeight.w700, color: C.ink(context), height: 1.4)),
            ),
            Text(Hijri.today(), style: TextStyle(fontSize: 13.5, color: C.muted(context))),
          ]),
        ),
        const SizedBox(width: 8),
        GlassCircle(Icons.settings_rounded, tip: 'الإعدادات', onTap: () => shellTab.value = 3),
      ]),
    );
  }
}

/// The four big cards at the top of the home page.
class _Doors extends StatelessWidget {
  final List<int> recent;
  const _Doors({required this.recent});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    final last = recent.isEmpty ? null : Catalog.byId[recent.first];
    final lastPg = last == null ? 0 : (s.lastPg[last.id] ?? 1);
    final due = s.dueReviews().length;
    final plan = s.plans.entries.where((e) => Catalog.byId[e.key] != null).toList();
    final planBook = plan.isEmpty ? null : Catalog.byId[plan.first.key];
    Widget pair(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
    return Column(children: [
      pair(
        Door(
          icon: Icons.menu_book_rounded,
          title: 'أكمل القراءة',
          line: last == null ? 'اختر كتابًا' : last.shortName,
          note: last == null ? 'كل كتب العلماء بين يديك' : 'صفحة ${Ar.num(lastPg)} من ${Ar.num(last.pages)}',
          tone: Tone.blue,
          art: last == null
              ? null
              : SizedBox(
                  width: 64,
                  height: 64,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        value: last.pages == 0 ? 0 : (lastPg / last.pages).clamp(0.0, 1.0),
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Tone.blue.withValues(alpha: 0.15),
                        color: Tone.blue,
                      ),
                    ),
                    Text('${Ar.num(last.pages == 0 ? 0 : (lastPg * 100 ~/ last.pages))}٪',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Tone.blue)),
                  ]),
                ),
          onTap: () async {
            if (last != null) {
              openReader(context, last, lastPg);
            } else {
              final b = await pickBook(context);
              if (b != null && context.mounted) openReader(context, b, 1);
            }
          },
        ),
        Door(
          icon: Icons.autorenew_rounded,
          title: 'احفظ وراجِع',
          line: due > 0 ? '${Ar.num(due)} للمراجعة الآن' : 'لا مراجعة الآن',
          note: 'ما حفظتَه يعود إليك في أوقات متباعدة',
          tone: Tone.gold,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReviewScreen())),
        ),
      ),
      const SizedBox(height: 12),
      pair(
        Door(
          icon: Icons.flag_rounded,
          title: 'خطة الختم',
          line: planBook == null ? 'ابدأ خطة' : planBook.shortName,
          note: planBook == null ? 'كتاب تقسّمه على أيام فتختمه' : 'وردك اليوم ينتظرك',
          tone: Tone.green,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlansScreen())),
        ),
        Door(
          icon: Icons.lightbulb_rounded,
          title: 'الفوائد المنتقاة',
          line: 'من كلام العلماء',
          note: 'كل فائدة تفتح موضعها في الكتاب',
          tone: Tone.plum,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FawaidScreen())),
        ),
      ),
    ]);
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final VoidCallback onTap;
  const _Banner({required this.icon, required this.title, required this.text, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return SoftCard(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      color: C.accent(context).withValues(alpha: 0.10),
      onTap: onTap,
      child: Row(children: [
        RoundIcon(icon, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.accent(context))),
            const SizedBox(height: 2),
            Text(text, style: TextStyle(fontSize: 13.5, color: C.ink(context), height: 1.5)),
          ]),
        ),
        Icon(Icons.chevron_left_rounded, color: C.accent(context)),
      ]),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final BookInfo book;
  const _ContinueCard(this.book);
  @override
  Widget build(BuildContext context) {
    final pg = Store.i.lastPg[book.id] ?? 1;
    final frac = book.pages > 0 ? (pg / book.pages).clamp(0.0, 1.0) : 0.0;
    return SizedBox(
      width: 230,
      child: SoftCard(
        onTap: () => openReader(context, book, pg),
        onLongPress: () => openBook(context, book),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ScholarMark(book.scholar.short, size: 32),
            const SizedBox(width: 8),
            Expanded(child: Text(book.scholar.short, style: TextStyle(fontSize: 13.5, color: C.muted(context)), maxLines: 1)),
            if (Store.i.downloaded.contains(book.id)) Icon(Icons.download_done_rounded, size: 18, color: C.accent(context)),
          ]),
          const SizedBox(height: 10),
          Text(book.shortName,
              maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: bookFont, fontSize: 17, height: 1.5, fontWeight: FontWeight.w700, color: C.ink(context))),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: frac, minHeight: 5, backgroundColor: C.soft(context), color: C.gold(context)),
          ),
          const SizedBox(height: 5),
          Text('${Ar.num(pg)} من ${Ar.num(book.pages)}', style: TextStyle(fontSize: 12.5, color: C.muted(context))),
        ]),
      ),
    );
  }
}

class _ScholarCard extends StatelessWidget {
  final Scholar s;
  const _ScholarCard(this.s);
  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ScholarScreen(s))),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ScholarMark(s.short, size: 46),
        const SizedBox(height: 10),
        Text(s.short, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.ink(context))),
        const SizedBox(height: 2),
        Text(s.collection ? 'قسم' : s.deathText, style: TextStyle(fontSize: 13, color: C.muted(context))),
        const SizedBox(height: 8),
        Tag(s.books.isEmpty ? 'قريبًا' : Ar.books(s.books.length), color: C.accent(context)),
      ]),
    );
  }
}


/// One tool of «استكشف»: a coloured square, its name, and a quiet line under it.
class _Tool {
  final IconData icon;
  final String name, note;
  final Color tone;
  final VoidCallback tap;
  const _Tool(this.icon, this.name, this.note, this.tone, this.tap);
}

/// The tools two by two (three or four on a wide screen), each card tinted with its own colour.
class _Explore extends StatelessWidget {
  final List<_Tool> tools;
  const _Explore(this.tools);
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 900 ? 4 : c.maxWidth > 560 ? 3 : 2;
      final w = (c.maxWidth - (cols - 1) * 12) / cols;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final t in tools)
          SizedBox(
            width: w,
            child: SoftCard(
              onTap: t.tap,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              color: Color.alphaBlend(t.tone.withValues(alpha: C.dark(context) ? 0.14 : 0.06), C.card(context)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: t.tone, borderRadius: BorderRadius.circular(12)),
                  child: Icon(t.icon, color: Colors.white, size: 23),
                ),
                const SizedBox(height: 10),
                Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: C.ink(context))),
                const SizedBox(height: 3),
                Text(t.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: C.muted(context))),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// «فوائد القرّاء» at the top of the home page: the newest saying a reader published,
/// and the two ways in (all the sayings, and his own page).
class _ReadersHero extends StatefulWidget {
  const _ReadersHero();
  @override
  State<_ReadersHero> createState() => _ReadersHeroState();
}

class _ReadersHeroState extends State<_ReadersHero> {
  Post? newest;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // the cloud may still be starting when the home page first shows
    for (var i = 0; i < 10 && !Cloud.i.ready; i++) {
      await Future.delayed(const Duration(milliseconds: 400));
    }
    final (got, _) = await Cloud.i.latest(n: 1);
    if (mounted && got.isNotEmpty) setState(() => newest = got.first);
  }

  @override
  Widget build(BuildContext context) {
    final f = Fawaid.today();
    final text = newest?.text ?? f?.text ?? 'ما يقتبسه القرّاء من كتب العلماء، فائدة بعد فائدة.';
    final who = newest != null ? 'نشرها ${newest!.name}' : 'فوائد يختارها القرّاء من الكتب';
    const cream = Color(0xFFF3E9CF);
    const gold = Color(0xFFE1C478);
    void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReadersFawaidScreen()));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Pulse(
        low: 0.98,
        child: GestureDetector(
          onTap: open,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF1E3F66), Color(0xFF15120F)]),
              boxShadow: [BoxShadow(color: const Color(0xFF1E3F66).withValues(alpha: 0.30), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.forum_rounded, color: gold, size: 22),
                const SizedBox(width: 8),
                const Expanded(child: Text('فوائد القرّاء', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: cream))),
                Text('الجديد', style: TextStyle(fontSize: 12.5, color: cream.withValues(alpha: 0.7))),
                Icon(Icons.chevron_left_rounded, color: cream.withValues(alpha: 0.7)),
              ]),
              const SizedBox(height: 12),
              Text(quoted(text), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: bookFont, fontSize: 18, height: 1.85, color: cream)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Text(who, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: cream.withValues(alpha: 0.75)))),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: gold, visualDensity: VisualDensity.compact),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('صفحتي')), body: const MyPage()))),
                  icon: const Icon(Icons.person_rounded, size: 18),
                  label: const Text('صفحتي'),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
