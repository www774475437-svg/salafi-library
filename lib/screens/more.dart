import 'dart:math';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../catalog.dart';
import '../files/files.dart';
import '../store.dart';
import '../turath.dart';
import '../ui.dart';
import '../update.dart';
import 'reader.dart';
import 'scholar.dart' show BookTile;

/// Opens a page at random from the whole library.
void openRandomPage(BuildContext context) {
  final books = Catalog.byId.values.where((b) => b.pages > 0).toList();
  if (books.isEmpty) return;
  final r = Random();
  final b = books[r.nextInt(books.length)];
  openReader(context, b, 1 + r.nextInt(b.pages));
}

void shareApp() => Share.share('مكتبة العلماء السلفية: كتب العلماء للقراءة والبحث بلا إنترنت\n$siteUrl');

/// Asked for now and then; does nothing until the app is in the store.
void rateApp(BuildContext context) {
  if (storeUrl.isEmpty) {
    toast(context, 'التقييم يتوفّر قريبًا بإذن الله');
  } else {
    openLink(storeUrl);
  }
}

/// True on the days the reader may be reminded to rate the app:
/// after a week, a month, three months, six months and a year.
bool rateReminderDue() {
  if (storeUrl.isEmpty || Store.i.firstRun == 0) return false;
  final days = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(Store.i.firstRun)).inDays;
  return const [7, 30, 90, 180, 365].any((d) => days >= d && days < d + 3);
}

/// Downloaded books and the room each takes on the phone.
class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key});
  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  final Map<int, int> sizes = {};
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  Future<void> _measure() async {
    for (final id in Store.i.downloaded.toList()) {
      sizes[id] = await BookFiles.size(id);
    }
    if (mounted) setState(() => loaded = true);
  }

  String _mb(int bytes) => bytes < 1024 * 1024 ? '${Ar.num((bytes / 1024).ceil())} ك.ب' : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} م.ب';

  Future<void> _delete(int id) async {
    await BookFiles.delete(id);
    Store.i.setDownloaded(id, false);
    sizes.remove(id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ids = Store.i.downloaded.toList()..sort((a, b) => (sizes[b] ?? 0).compareTo(sizes[a] ?? 0));
    final total = sizes.values.fold<int>(0, (a, b) => a + b);
    return Scaffold(
      appBar: AppBar(title: const Text('الكتب المحمّلة ومساحتها')),
      body: !loaded
          ? const Center(child: CircularProgressIndicator())
          : ids.isEmpty
              ? const EmptyNote(Icons.download_rounded, 'لم تحمّل كتابًا بعد.')
              : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
                  SoftCard(
                    child: Row(children: [
                      Expanded(
                        child: Text('${Ar.books(ids.length)} · ${_mb(total)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.ink(context))),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_sweep_outlined),
                        label: const Text('احذف الكل'),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              content: const Text('تُحذف كل الكتب المحمّلة من الجوال؟ مظلّلاتك وملاحظاتك تبقى، وتستطيع تحميل الكتب مرة أخرى.'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('احذف الكل')),
                              ],
                            ),
                          );
                          if (ok != true) return;
                          for (final id in ids) {
                            await _delete(id);
                          }
                        },
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  for (final id in ids)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(Catalog.byId[id]?.shortName ?? 'كتاب $id', maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(_mb(sizes[id] ?? 0)),
                        trailing: IconButton(tooltip: 'احذف من الجوال', icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _delete(id)),
                      ),
                    ),
                ]),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(padding: const EdgeInsets.only(top: 8, bottom: 30), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 18, offset: Offset(0, 6))],
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset('assets/brand/icon.png', fit: BoxFit.cover)),
            ),
            const SizedBox(height: 14),
            Text('مكتبة العلماء السلفية', style: TextStyle(fontFamily: bookFont, fontSize: 26, fontWeight: FontWeight.w700, color: C.ink(context))),
            const SizedBox(height: 4),
            Text('كتب العلماء للقراءة والبحث والتظليل والاقتباس، بلا إنترنت بعد تحميلها.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, height: 1.7, color: C.muted(context))),
          ]),
        ),
        GroupCard(children: [
          GroupTile(icon: CupertinoIcons.number, color: Tint.navy, title: 'الإصدار', subtitle: appBuild > 0 ? 'نسخة ${Ar.num(appBuild)}' : 'نسخة الموقع'),
          GroupTile(icon: CupertinoIcons.book_fill, color: Tint.brown, title: 'كتب المكتبة', subtitle: '${Ar.books(Catalog.totalBooks)} لـ ${Ar.num(Catalog.people.length)} عالمًا'),
          GroupTile(icon: CupertinoIcons.archivebox_fill, color: Tint.green, title: 'المحفوظ منها في مخازن المكتبة', subtitle: Ar.books(Turath.hosted.length)),
        ]),
        GroupCard(children: [
          GroupTile(icon: CupertinoIcons.person_fill, color: Tint.blue, title: 'المطوّر', subtitle: developerName),
          GroupTile(icon: CupertinoIcons.paperplane_fill, color: Tint.cyan, title: 'تواصل مع المطوّر', subtitle: 'تيليجرام', onTap: () => openLink(contactUrl)),
          GroupTile(icon: CupertinoIcons.square_stack_3d_up_fill, color: Tint.indigo, title: 'مصدر النصوص', subtitle: 'مكتبة «تراث»', onTap: () => openLink('https://app.turath.io')),
        ]),
      ]),
    );
  }
}

/// «منهج طالب العلم»: books in steps. Empty until its books are chosen.
class MinhajScreen extends StatelessWidget {
  const MinhajScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final sec = Catalog.sections.where((s) => s.key == 'minhaj');
    final books = sec.isEmpty ? <BookInfo>[] : sec.first.books;
    return Scaffold(
      appBar: AppBar(title: const Text('منهج طالب العلم')),
      body: books.isEmpty
          ? const EmptyNote(Icons.school_outlined, 'يتوفّر قريبًا بإذن الله.')
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 110), children: [
              SoftCard(
                child: Text('رتّبنا الكتب بالتدرّج، فابدأ بالأول ثم ما بعده. تُحمَّل كلها للقراءة بلا إنترنت.',
                    style: TextStyle(fontSize: 15, height: 1.7, color: C.muted(context))),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < books.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 10, 6, 2),
                  child: Text('${Ar.num(i + 1)}.', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: C.accent(context))),
                ),
                BookTile(books[i]),
              ],
            ]),
    );
  }
}

/// Books the reader put aside to read later.
class ReadLaterList extends StatelessWidget {
  const ReadLaterList({super.key});
  @override
  Widget build(BuildContext context) {
    final books = Store.i.readLater.map((id) => Catalog.byId[id]).whereType<BookInfo>().toList();
    return books.isEmpty
        ? const EmptyNote(Icons.watch_later_outlined, 'افتح صفحة أي كتاب واضغط «سأقرؤه لاحقًا»، فيظهر هنا.')
        : ListView(padding: const EdgeInsets.only(top: 6, bottom: 110), children: [for (final b in books) BookTile(b)]);
  }
}

