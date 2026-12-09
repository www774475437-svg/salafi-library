import 'package:flutter/foundation.dart' show kIsWeb;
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
            if (kIsWeb)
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
            // four living cards: where you were, what to review, your plan, the sayings
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _Doors(recent: recent),
            ),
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
            // the tools, gathered by what they are for, in small tiles
            _ToolGroup('القراءة', Tone.blue, [
              _Tool(Icons.flag_outlined, 'خطة ختم كتاب', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlansScreen()))),
              _Tool(Icons.collections_bookmark_outlined, 'قوائمي للكتب', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShelvesScreen()))),
              _Tool(Icons.category_outlined, 'المكتبة حسب العلم', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SciencesScreen()))),
              _Tool(Icons.school_outlined, 'منهج طالب العلم', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MinhajScreen()))),
              _Tool(Icons.alarm_rounded, 'وقت القراءة', () => setDailyReminder(context), note: Store.i.dailyMinutes >= 0 ? dailyText() : ''),
              _Tool(Icons.shuffle_rounded, 'افتح لي صفحة', () => openRandomPage(context)),
            ]),
            _ToolGroup('البحث والفهارس', Tone.teal, [
              _Tool(Icons.account_tree_outlined, 'الفهرس الموضوعي', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TopicIndexScreen()))),
              _Tool(Icons.quiz_outlined, 'الفتاوى بالأسئلة', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TopicIndexScreen(fatawa: true)))),
              _Tool(Icons.edit_note_rounded, 'دفتر البحث', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotebooksScreen()))),
            ]),
            _ToolGroup('الحفظ والمراجعة', Tone.gold, [
              _Tool(Icons.autorenew_rounded, 'احفظ وراجِع', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReviewScreen())),
                  note: Store.i.dueReviews().isEmpty ? '' : '${Ar.num(Store.i.dueReviews().length)} للمراجعة'),
              _Tool(Icons.record_voice_over_outlined, 'تسميع المتون', () async {
                final b = await pickBook(context);
                if (b != null && context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => MemorizeScreen(b)));
              }),
            ]),
            _ToolGroup('متابعتي', Tone.plum, [
              _Tool(Icons.history_rounded, 'الاطلاع السريع', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuickGlanceScreen()))),
              _Tool(Icons.insights_outlined, 'إحصاءات القراءة', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen()))),
              _Tool(Icons.sort_rounded, 'الترتيب', () => showSortSheet(context)),
            ]),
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


/// One tool of the home page: an icon and a short name, and a small note under it when there is one.
class _Tool {
  final IconData icon;
  final String name;
  final VoidCallback tap;
  final String note;
  const _Tool(this.icon, this.name, this.tap, {this.note = ''});
}

/// A titled group of tools, three to a row on a phone.
class _ToolGroup extends StatelessWidget {
  final String title;
  final Color tone;
  final List<_Tool> tools;
  const _ToolGroup(this.title, this.tone, this.tools);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(title, onMore: null),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth > 900 ? 6 : c.maxWidth > 560 ? 4 : 3;
          final w = (c.maxWidth - (cols - 1) * 10) / cols;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final t in tools)
              SizedBox(
                width: w,
                height: 122,
                child: SoftCard(
                  onTap: t.tap,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  color: Color.alphaBlend(tone.withValues(alpha: C.dark(context) ? 0.12 : 0.05), C.card(context)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        ToneIcon(t.icon, tone, size: 44),
                        const SizedBox(height: 8),
                        Text(t.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w700, color: C.ink(context))),
                        if (t.note.isNotEmpty)
                          Text(t.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: tone)),
                      ]),
                ),
              ),
          ]);
        }),
      ),
    ]);
  }
}
