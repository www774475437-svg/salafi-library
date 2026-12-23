import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../bios.dart';
import '../fawaid.dart';
import '../catalog.dart';
import '../store.dart';
import '../text.dart';
import '../turath.dart';
import '../ui.dart';
import '../update.dart' show shotsMode;
import 'book.dart';

class ScholarScreen extends StatefulWidget {
  final Scholar scholar;
  const ScholarScreen(this.scholar, {super.key});
  @override
  State<ScholarScreen> createState() => _ScholarScreenState();
}

class _ScholarScreenState extends State<ScholarScreen> {
  String q = '';
  String cat = '';
  int sort = 0; // 0 by name, 1 biggest first, 2 smallest first

  @override
  Widget build(BuildContext context) {
    final s = widget.scholar;
    final cats = <String, int>{};
    for (final b in s.books) {
      if (b.catName.isNotEmpty) cats[b.catName] = (cats[b.catName] ?? 0) + 1;
    }
    final catList = cats.keys.toList()..sort((a, b) => cats[b]!.compareTo(cats[a]!));
    final nq = norm(q);
    var books = s.books.where((b) => (cat.isEmpty || b.catName == cat) && (nq.isEmpty || norm(b.name).contains(nq))).toList();
    if (sort == 1) books.sort((a, b) => b.pages.compareTo(a.pages));
    if (sort == 2) books.sort((a, b) => a.pages.compareTo(b.pages));

    return Scaffold(
      appBar: AppBar(
        title: Text(s.short),
        actions: [
          Builder(
            builder: (btn) => IconButton(
              tooltip: 'الترتيب',
              icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
              onPressed: () async {
                final v = await showGlassMenuFrom<int>(btn, [
                  for (final (i, name) in const ['حسب الاسم', 'الأكبر أولًا', 'الأصغر أولًا'].indexed) MenuItem(i, name, sort == i ? CupertinoIcons.checkmark_alt : null),
                ]);
                if (v != null) setState(() => sort = v);
              },
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Store.i,
        builder: (context, _) => ListView(padding: const EdgeInsets.only(bottom: 40), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Row(children: [
              ScholarMark(s.short, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, style: TextStyle(fontFamily: bookFont, fontSize: 21, fontWeight: FontWeight.w700, height: 1.5, color: C.ink(context))),
                  Text(s.collection ? Ar.books(s.books.length) : '${s.deathText} · ${Ar.books(s.books.length)}', style: TextStyle(fontSize: 14, color: C.muted(context))),
                ]),
              ),
            ]),
          ),
          if (scholarBio[s.key] != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: SoftCard(
                child: Text(scholarBio[s.key]!, style: TextStyle(fontSize: 15, height: 1.8, color: C.ink(context))),
              ),
            ),
          if (Fawaid.all.any((f) => f.scholar.key == s.key))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: SoftCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('من فوائده', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.gold(context))),
                  for (final f in Fawaid.all.where((f) => f.scholar.key == s.key).take(3)) ...[
                    const SizedBox(height: 10),
                    Text('«${f.text}»', maxLines: 5, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: bookFont, fontSize: 16.5, height: 1.8, color: C.ink(context))),
                    Text(f.source, style: TextStyle(fontSize: 12.5, color: C.muted(context))),
                  ],
                ]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن كتاب…',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: C.card(context),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: C.line(context))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: C.line(context))),
              ),
            ),
          ),
          if (catList.length > 1)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                children: [
                  _chip('الكل', cat.isEmpty, () => setState(() => cat = '')),
                  for (final c in catList) _chip('$c (${Ar.num(cats[c]!)})', cat == c, () => setState(() => cat = c)),
                ],
              ),
            ),
          if (s.books.isEmpty)
            const EmptyNote(Icons.hourglass_empty_rounded, 'تُضاف كتب هذا العالم مع التحديث القادم بإذن الله.')
          else if (books.isEmpty)
            const EmptyNote(Icons.search_off_rounded, 'لا يوجد كتاب بهذا الاسم.')
          else
            for (final b in Store.i.sortBooks(books)) BookTile(b),
        ]),
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: on,
          onSelected: (_) => tap(),
          showCheckmark: false,
          shape: StadiumBorder(side: BorderSide(color: C.line(context))),
        ),
      );
}

class BookTile extends StatelessWidget {
  final BookInfo b;
  const BookTile(this.b, {super.key});
  @override
  Widget build(BuildContext context) {
    final read = Store.i.lastPg[b.id];
    return SoftCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: () => openBook(context, b),
      child: Row(children: [
        Container(
          width: 42,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: const LinearGradient(colors: [Color(0xFF23466E), Color(0xFF2F5F94)], begin: Alignment.topRight, end: Alignment.bottomLeft),
            border: Border.all(color: C.gold(context).withValues(alpha: 0.7)),
          ),
          child: Icon(Store.i.downloaded.contains(b.id) ? Icons.download_done_rounded : Icons.menu_book_rounded, color: const Color(0xFFF1DFA8), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.shortName, style: TextStyle(fontFamily: bookFont, fontSize: 17, fontWeight: FontWeight.w700, height: 1.5, color: C.ink(context))),
            const SizedBox(height: 2),
            Wrap(spacing: 6, runSpacing: 4, children: [
              Tag(b.vols > 1 ? '${Ar.num(b.vols)} مجلدات · ${Ar.pages(b.pages)}' : Ar.pages(b.pages)),
              if (b.edition.isNotEmpty) Tag(b.edition),
              if (read != null) Tag('وصلت ${Ar.num(read)}', color: C.gold(context)),
            ]),
          ]),
        ),
      ]),
    );
  }
}


/// The scholars the reader can open here. The website reads only the books kept in the stores,
/// so a scholar none of whose books is there yet is left for the phone apps.
List<Scholar> shownScholars() =>
    kIsWeb && !shotsMode ? Catalog.people.where((s) => s.books.isEmpty || s.books.any((b) => Turath.hosted.contains(b.id))).toList() : Catalog.people;

/// All the scholars, by their age, with a search by name.
class ScholarsScreen extends StatefulWidget {
  const ScholarsScreen({super.key});
  @override
  State<ScholarsScreen> createState() => _ScholarsScreenState();
}

class _ScholarsScreenState extends State<ScholarsScreen> {
  final _ctl = TextEditingController();
  int era = -1; // all

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _ctl.text.trim();
    final all = shownScholars().where((s) => q.isEmpty || s.name.contains(q) || s.short.contains(q)).toList();
    Widget row(Scholar s) => InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ScholarScreen(s))),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 10),
            child: Row(children: [
              ScholarMark(s.short, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: C.ink(context))),
                  const SizedBox(height: 2),
                  Text('${s.deathText} · ${s.books.isEmpty ? 'قريبًا' : Ar.books(s.books.length)}', style: TextStyle(fontSize: 13, color: C.muted(context))),
                ]),
              ),
              Icon(CupertinoIcons.chevron_left, size: 18, color: C.muted(context)),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('العلماء')),
      body: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: SearchPill(controller: _ctl, hint: 'ابحث عن عالم', autofocus: false, onChanged: (_) => setState(() {})),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: LensTabs(
            items: const ['الكل', 'المتقدمون', 'أئمة الدعوة', 'المعاصرون'],
            selected: era + 1,
            onChanged: (i) => setState(() => era = i - 1),
          ),
        ),
        for (var e = 0; e < Scholar.eras.length; e++)
          if ((era < 0 || era == e) && all.any((s) => s.era == e))
            GroupCard(
              title: Scholar.eras[e],
              children: [for (final s in all.where((s) => s.era == e).toList()..sort((a, b) => (a.death ?? 9999).compareTo(b.death ?? 9999))) row(s)],
            ),
        if (all.isEmpty) const EmptyNote(Icons.search_off_rounded, 'لا عالم بهذا الاسم في المكتبة'),
      ]),
    );
  }
}
