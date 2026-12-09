import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../catalog.dart';
import '../cloud.dart';
import '../store.dart';
import '../ui.dart';
import '../update.dart';
import 'colors.dart';
import '../files/files.dart';
import 'fawaid.dart' show PendingFawaidScreen;
import 'more.dart';
import 'extras.dart' show setDailyReminder, dailyText;
import 'readers.dart' show MyPage;
import 'reader.dart' show showReadingLook;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([Store.i, Cloud.i]),
        builder: (context, _) {
          final st = Store.i;
          final c = Cloud.i;
          void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
          void part(String title, List<Widget> Function(BuildContext) rows) => go(_Part(title: title, rows: rows));
          final theme = ['كالجوال', 'نهاري', 'ليلي'][st.themeMode.clamp(0, 2)];
          return ListView(padding: const EdgeInsets.fromLTRB(0, 18, 0, 120), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
              child: Text('الإعدادات', style: TextStyle(fontFamily: bookFont, fontSize: 27, fontWeight: FontWeight.w700, color: C.ink(context))),
            ),
            // the account first: his page, his name and his number
            _Card(children: [
              _Tile(
                icon: c.signedIn ? Icons.person_rounded : Icons.login_rounded,
                tone: Tone.blue,
                title: c.signedIn ? (c.me?.name ?? 'صفحتي') : 'ادخل بحسابك',
                sub: c.signedIn
                    ? (c.me == null ? 'صفحتك في «فوائد القرّاء»' : 'الرقم الشخصي ${Ar.num(int.tryParse(c.me!.pid) ?? 0)}')
                    : 'بحساب جوجل${Cloud.onApple ? ' أو Apple' : ''}، لتنشر فوائدك وتتابع القرّاء',
                onTap: () => go(const _MyPageScreen()),
              ),
            ]),
            _Card(title: 'القراءة', children: [
              _Tile(icon: Icons.palette_rounded, tone: Tone.plum, title: 'المظهر', sub: '$theme · الخط ${Ar.num(st.fontSize.round())}', onTap: () => part('المظهر', _look)),
              _Tile(
                icon: Icons.chrome_reader_mode_rounded,
                tone: Tone.blue,
                title: 'صفحة القراءة',
                sub: st.hideFoot ? 'الحواشي مخفية · أزرار التحديد' : 'الحواشي · أزرار التحديد · الشاشة',
                onTap: () => part('صفحة القراءة', _reading),
              ),
              if (!kIsWeb)
                _Tile(
                  icon: Icons.notifications_active_rounded,
                  tone: Tone.brick,
                  title: 'التنبيهات',
                  sub: 'وقت القراءة اليومي ومواعيد المراجعة',
                  onTap: () => part('التنبيهات', _alerts),
                ),
            ]),
            _Card(title: 'بياناتي', children: [
              _Tile(icon: Icons.cloud_upload_rounded, tone: Tone.gold, title: 'النسخ الاحتياطي', sub: 'احفظ مظلّلاتك واقتباساتك وأرجعها', onTap: () => part('النسخ الاحتياطي', _backup)),
              if (BookFiles.supported)
                _Tile(
                  icon: Icons.sd_storage_rounded,
                  tone: Tone.teal,
                  title: 'الكتب المحمّلة',
                  sub: '${Ar.books(st.downloaded.length)} على الجوال',
                  onTap: () => go(const StorageScreen()),
                ),
            ]),
            _Card(title: 'عام', children: [
              _Tile(
                icon: Icons.info_rounded,
                tone: Tone.blue,
                title: 'عن التطبيق',
                sub: 'نسخة ${Ar.num(appBuild)} · ${Ar.books(Catalog.totalBooks)}',
                onTap: () => go(const AboutScreen()),
              ),
              _Tile(icon: Icons.ios_share_rounded, tone: Tone.green, title: 'شارك التطبيق', sub: 'الدالّ على الخير كفاعله', onTap: shareApp),
              _Tile(icon: Icons.star_rounded, tone: Tone.gold, title: 'قيّم التطبيق', sub: 'تقييمك يوصل المكتبة إلى غيرك', onTap: () => rateApp(context)),
              _Tile(icon: Icons.send_rounded, tone: Tone.teal, title: 'تواصل مع المطوّر', sub: developerName, onTap: () => openLink(contactUrl),
                  // hidden door: a long press opens the developer's review page
                  onLongPress: () => go(const PendingFawaidScreen())),
              if (kIsWeb)
                _Tile(icon: Icons.android_rounded, tone: Tone.green, title: 'تطبيق أندرويد', sub: 'للقراءة والبحث بلا إنترنت', onTap: () => openLink(apkUrl))
              else
                _Tile(icon: Icons.public_rounded, tone: Tone.plum, title: 'موقع المكتبة', sub: 'افتح المكتبة في المتصفح', onTap: () => openLink(siteUrl)),
              _Tile(icon: Icons.library_books_rounded, tone: Tone.brick, title: 'مصدر النصوص', sub: 'مكتبة «تراث»', onTap: () => openLink('https://app.turath.io')),
            ]),
          ]);
        },
      ),
    );
  }

  List<Widget> _look(BuildContext context) {
    final st = Store.i;
    return [
      _Card(title: 'لون التطبيق', children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, icon: Icon(Icons.brightness_auto_rounded), label: Text('كالجوال')),
              ButtonSegment(value: 1, icon: Icon(Icons.light_mode_rounded), label: Text('نهاري')),
              ButtonSegment(value: 2, icon: Icon(Icons.dark_mode_rounded), label: Text('ليلي')),
            ],
            selected: {st.themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (s) => st.setSettings(themeMode: s.first),
          ),
        ),
      ]),
      _Card(title: 'الكتاب', children: [
        _Tile(icon: Icons.text_fields_rounded, tone: Tone.blue, title: 'الخط ولون الصفحة', sub: 'حجم الخط ${Ar.num(st.fontSize.round())} · ${st.readFont == 'Amiri' ? 'أميري' : 'تجوّل'}', onTap: () => showReadingLook(context)),
        _Tile(icon: Icons.border_color_rounded, tone: Tone.gold, title: 'ألوان التظليل وأسماؤها', sub: [for (final c in st.colors) c.name].join('، '), onTap: () => showColorsSheet(context)),
        _Switch(icon: Icons.font_download_rounded, tone: Tone.plum, title: 'إظهار التشكيل في الكتب', value: st.tashkeel, onChanged: (v) => st.setSettings(tashkeel: v)),
      ]),
    ];
  }

  List<Widget> _reading(BuildContext context) {
    final st = Store.i;
    return [
      _Card(title: 'النص', children: [
        _Switch(icon: Icons.notes_rounded, tone: Tone.blue, title: 'إخفاء الحواشي', sub: 'يظهر المتن وحده', value: st.hideFoot, onChanged: (v) => st.setSettings(hideFoot: v)),
        _Tile(
          icon: Icons.tune_rounded,
          tone: Tone.teal,
          title: 'أزرار شريط التحديد',
          sub: 'اختر ما يظهر منها ورتّبها بالسحب',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ToolsScreen())),
        ),
      ]),
      if (!kIsWeb)
        _Card(title: 'الجوال', children: [
          _Switch(icon: Icons.light_mode_rounded, tone: Tone.gold, title: 'الشاشة لا تنطفئ أثناء القراءة', value: st.keepOn, onChanged: (v) => st.setSettings(keepOn: v)),
          _Tile(
            icon: Icons.bedtime_rounded,
            tone: Tone.plum,
            title: 'مؤقت إطفاء الشاشة',
            sub: st.sleepMinutes == 0 ? 'معطّل' : 'بعد ${Ar.num(st.sleepMinutes)} دقيقة من بدء القراءة',
            onTap: () => _pickSleep(context),
          ),
          _Switch(icon: Icons.volume_up_rounded, tone: Tone.green, title: 'تقليب الصفحات بزرّي الصوت', sub: 'الأسفل للتالية، والأعلى للسابقة', value: st.volKeys, onChanged: (v) => st.setSettings(volKeys: v)),
        ]),
    ];
  }

  List<Widget> _alerts(BuildContext context) {
    final st = Store.i;
    return [
      _Card(children: [
        _Tile(
          icon: Icons.alarm_rounded,
          tone: Tone.blue,
          title: 'وقت القراءة اليومي',
          sub: st.dailyMinutes >= 0 ? dailyText() : 'لم يُحدَّد',
          onTap: () => setDailyReminder(context),
        ),
        _Switch(
          icon: Icons.autorenew_rounded,
          tone: Tone.gold,
          title: 'تنبيه بموعد المراجعة',
          sub: 'حين يحين موعد ما حفظتَه في «احفظ وراجِع»',
          value: st.reviewNotify,
          onChanged: (v) => st.setSettings(reviewNotify: v),
        ),
      ]),
    ];
  }

  List<Widget> _backup(BuildContext context) {
    final st = Store.i;
    return [
      _Card(title: 'ملف', children: [
        _Tile(icon: Icons.save_alt_rounded, tone: Tone.blue, title: 'احفظ نسخة كملف', sub: 'في التنزيلات أو الملفات، أو أرسلها لنفسك', onTap: () => _saveFile(context)),
        _Tile(icon: Icons.restore_rounded, tone: Tone.green, title: 'استعادة من ملف', sub: 'اختر ملف النسخة، فيُضاف كل ما فيه', onTap: () => _restoreFile(context)),
      ]),
      _Card(title: 'نص', children: [
        _Tile(
          icon: Icons.copy_all_rounded,
          tone: Tone.gold,
          title: 'انسخ مكتبتي نصًّا',
          sub: 'الصقه في ملاحظة أو رسالة لنفسك',
          onTap: () {
            Clipboard.setData(ClipboardData(text: st.backup()));
            toast(context, 'نُسخت مكتبتك، الصقها في ملاحظة أو رسالة لنفسك');
          },
        ),
        _Tile(icon: Icons.content_paste_go_rounded, tone: Tone.teal, title: 'أرجع نسخة من نص', sub: 'الصق النص الذي نسخته من قبل', onTap: () => _restore(context)),
      ]),
      _Card(title: 'مشاركة', children: [
        _Tile(
          icon: Icons.ios_share_rounded,
          tone: Tone.plum,
          title: 'شارك مظلّلاتي وملاحظاتي',
          sub: 'نص مرتّب بالمصادر، ترسله أو تطبعه',
          onTap: () {
            if (st.highlights.isEmpty && st.quotes.isEmpty && st.notes.isEmpty) {
              toast(context, 'ليس في مكتبتك شيء بعد');
              return;
            }
            Share.share(st.exportText((id) => Catalog.byId[id]?.shortName ?? 'كتاب'));
          },
        ),
      ]),
    ];
  }

  Future<void> _pickSleep(BuildContext context) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('مؤقت إطفاء الشاشة'),
        children: [
          for (final m in const [0, 15, 30, 60])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, m),
              child: Text(m == 0 ? 'معطّل' : '${Ar.num(m)} دقيقة'),
            ),
        ],
      ),
    );
    if (picked != null) Store.i.setSettings(sleepMinutes: picked);
  }

  /// Saves everything personal as a JSON file, and opens the share sheet so it can be saved to Downloads.
  Future<void> _saveFile(BuildContext context) async {
    try {
      final name = 'salafi-backup-${Store.dayKey()}.json';
      final bytes = Uint8List.fromList(utf8.encode(Store.i.backup()));
      await Share.shareXFiles([XFile.fromData(bytes, mimeType: 'application/json', name: name)], fileNameOverrides: [name], subject: 'نسخة احتياطية من مكتبة العلماء السلفية');
    } catch (_) {
      if (context.mounted) toast(context, 'تعذّر حفظ الملف');
    }
  }

  /// Restores from a backup file chosen by the reader. Nothing already here is removed.
  Future<void> _restoreFile(BuildContext context) async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json'], withData: true);
      final bytes = picked?.files.single.bytes;
      if (bytes == null || !context.mounted) return;
      final n = Store.i.restore(utf8.decode(bytes));
      toast(context, 'أُرجع ${Ar.num(n)} عنصرًا');
    } catch (_) {
      if (context.mounted) toast(context, 'هذا الملف ليس نسخة احتياطية صحيحة');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('أرجع نسخة'),
        content: TextField(controller: ctl, maxLines: 6, decoration: const InputDecoration(hintText: 'الصق النص هنا')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('أرجع')),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty || !context.mounted) return;
    try {
      final n = Store.i.restore(text);
      toast(context, 'أُرجع ${Ar.num(n)} عنصرًا');
    } catch (_) {
      toast(context, 'النص غير صحيح');
    }
  }
}

/// The buttons of the reader's selection bar: shown or hidden, and their order.
class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});
  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  static const all = ['انسخ الآية', 'نسخ', 'نسخ بالمصدر', 'اقتباس', 'اقتبس المظلّل', 'مشاركة', 'مشاركة صورة', 'ملاحظة', 'المعجم', 'أصل النقل'];
  late final List<String> order = [...Store.i.toolOrder.where(all.contains), ...all.where((t) => !Store.i.toolOrder.contains(t))];
  late final Set<String> hidden = {...Store.i.hiddenTools};

  void _save() => Store.i.setTools(order, hidden);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أزرار شريط التحديد')),
      body: ReorderableListView(
        padding: const EdgeInsets.only(bottom: 30),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
          child: Text('هذه الأزرار تظهر حين تحدّد نصًّا في القراءة. أطفئ ما لا تستعمله، واسحب لتغيير الترتيب. الألوان والإغلاق ثابتان.',
              style: TextStyle(fontSize: 13.5, height: 1.7, color: C.muted(context))),
        ),
        onReorder: (a, b) => setState(() {
          if (b > a) b--;
          order.insert(b, order.removeAt(a));
          _save();
        }),
        children: [
          for (final t in order)
            SwitchListTile(
              key: ValueKey(t),
              secondary: const Icon(Icons.drag_handle_rounded),
              title: Text(t),
              value: !hidden.contains(t),
              onChanged: (v) => setState(() {
                v ? hidden.remove(t) : hidden.add(t);
                _save();
              }),
            ),
        ],
      ),
    );
  }
}

/// A page of the settings, opened from a row of the main list.
class _Part extends StatelessWidget {
  final String title;
  final List<Widget> Function(BuildContext) rows;
  const _Part({required this.title, required this.rows});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListenableBuilder(
          listenable: Store.i,
          builder: (context, _) => ListView(padding: const EdgeInsets.only(top: 4, bottom: 40), children: rows(context)),
        ),
      );
}

class _MyPageScreen extends StatelessWidget {
  const _MyPageScreen();
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('صفحتي')), body: const MyPage());
}

/// A titled white card holding rows, with a thin line between them.
class _Card extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  const _Card({this.title, required this.children});
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) rows.add(Divider(height: 1, thickness: 0.6, indent: 68, endIndent: 16, color: C.line(context)));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            child: Text(title!, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: C.muted(context))),
          ),
        Container(
          decoration: BoxDecoration(
            color: C.card(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: C.line(context).withValues(alpha: 0.7)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: C.dark(context) ? 0.18 : 0.04), blurRadius: 14, offset: const Offset(0, 4))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(type: MaterialType.transparency, child: Column(children: rows)),
        ),
      ]),
    );
  }
}

/// A solid coloured square with a white icon: the mark of each settings row.
class _Square extends StatelessWidget {
  final IconData icon;
  final Color tone;
  const _Square(this.icon, this.tone);
  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: tone, borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, size: 21, color: Colors.white),
      );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color tone;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const _Tile({required this.icon, required this.tone, required this.title, this.sub, this.onTap, this.onLongPress});
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 2, 10, 2),
        leading: _Square(icon, tone),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
        subtitle: sub == null || sub!.isEmpty ? null : Text(sub!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: C.muted(context))),
        trailing: onTap == null ? null : Icon(Icons.chevron_left_rounded, color: C.muted(context)),
        onTap: onTap,
        onLongPress: onLongPress,
      );
}

class _Switch extends StatelessWidget {
  final IconData icon;
  final Color tone;
  final String title;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Switch({required this.icon, required this.tone, required this.title, this.sub, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 2, 10, 2),
        secondary: _Square(icon, tone),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
        subtitle: sub == null ? null : Text(sub!, style: TextStyle(fontSize: 12.5, color: C.muted(context))),
        value: value,
        onChanged: onChanged,
      );
}
