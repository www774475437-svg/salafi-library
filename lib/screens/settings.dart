import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons, CupertinoDatePicker, CupertinoDatePickerMode, CupertinoTheme, CupertinoThemeData, CupertinoTextThemeData;
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../catalog.dart';
import '../cloud.dart';
import '../notify.dart';
import '../store.dart';
import '../ui.dart';
import '../update.dart';
import 'colors.dart';
import '../files/files.dart';
import 'fawaid.dart' show PendingFawaidScreen;
import 'more.dart';
import 'readers.dart' show MyPage, confirm;
import 'reader.dart' show showReadingLook;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([Store.i, Cloud.i, Notify.i]),
        builder: (context, _) {
          final st = Store.i;
          final c = Cloud.i;
          void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
          void part(String title, List<Widget> Function(BuildContext) rows) => go(_Part(title: title, rows: rows));
          return ListView(padding: const EdgeInsets.only(bottom: 130), children: [
            const PageHead(title: 'الإعدادات'),
            // the account first: his page, his name and his number
            _AccountCard(onOpen: () => go(const _MyPageScreen())),
            GroupCard(title: 'المظهر', children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: LensTabs(
                  items: const ['حسب الجهاز', 'فاتح', 'ليلي'],
                  selected: st.themeMode.clamp(0, 2),
                  onChanged: (i) => st.setSettings(themeMode: i),
                ),
              ),
              GroupTile(
                icon: CupertinoIcons.textformat_size, color: Tint.blue,
                title: 'الخط ولون الصفحة',
                subtitle: 'حجم الخط ${Ar.num(st.fontSize.round())} · ${st.readFont == 'Amiri' ? 'أميري' : 'تجوّل'}',
                onTap: () => showReadingLook(context),
              ),
              GroupTile(
                icon: CupertinoIcons.pencil_outline, color: Tint.yellow,
                title: 'ألوان التظليل وأسماؤها',
                subtitle: [for (final c in st.colors) c.name].join('، '),
                onTap: () => showColorsSheet(context),
              ),
              GroupTile(
                icon: CupertinoIcons.textformat_abc, color: Tint.indigo,
                title: 'إظهار التشكيل في الكتب',
                trailing: Switch(value: st.tashkeel, onChanged: (v) => st.setSettings(tashkeel: v)),
              ),
            ]),
            if (Notify.supported || shotsMode) ..._alerts(context),
            GroupCard(title: 'القراءة', children: [
              GroupTile(
                icon: CupertinoIcons.text_alignright, color: Tint.grey,
                title: 'إخفاء الحواشي',
                subtitle: 'يظهر المتن وحده',
                trailing: Switch(value: st.hideFoot, onChanged: (v) => st.setSettings(hideFoot: v)),
              ),
              GroupTile(
                icon: CupertinoIcons.slider_horizontal_3, color: Tint.navy,
                title: 'أزرار شريط التحديد',
                subtitle: 'اختر ما يظهر منها ورتّبها بالسحب',
                onTap: () => go(const ToolsScreen()),
              ),
              if (_android) ...[
                GroupTile(
                  icon: CupertinoIcons.sun_max_fill, color: Tint.orange,
                  title: 'الشاشة لا تنطفئ أثناء القراءة',
                  trailing: Switch(value: st.keepOn, onChanged: (v) => st.setSettings(keepOn: v)),
                ),
                Builder(
                  builder: (rowCtx) => GroupTile(
                    icon: CupertinoIcons.moon_fill, color: Tint.indigo,
                    title: 'مؤقت إطفاء الشاشة',
                    subtitle: st.sleepMinutes == 0 ? 'معطّل' : 'بعد ${Ar.num(st.sleepMinutes)} دقيقة من بدء القراءة',
                    onTap: () async {
                      final m = await showGlassMenuFrom<int>(rowCtx, [
                        for (final m in const [0, 15, 30, 60]) MenuItem(m, m == 0 ? 'معطّل' : '${Ar.num(m)} دقيقة', st.sleepMinutes == m ? CupertinoIcons.checkmark_alt : null),
                      ]);
                      if (m != null) st.setSettings(sleepMinutes: m);
                    },
                  ),
                ),
                GroupTile(
                  icon: CupertinoIcons.speaker_2_fill, color: Tint.pink,
                  title: 'تقليب الصفحات بزرّي الصوت',
                  subtitle: 'الأسفل للتالية، والأعلى للسابقة',
                  trailing: Switch(value: st.volKeys, onChanged: (v) => st.setSettings(volKeys: v)),
                ),
              ],
            ]),
            GroupCard(title: 'مكتبتي', children: [
              GroupTile(
                icon: CupertinoIcons.cloud_upload_fill, color: Tint.cyan,
                title: 'النسخ الاحتياطي',
                subtitle: 'احفظ مظلّلاتك واقتباساتك وأرجعها',
                onTap: () => part('النسخ الاحتياطي', _backup),
              ),
              if (BookFiles.supported)
                GroupTile(
                  icon: CupertinoIcons.arrow_down_circle_fill, color: Tint.green,
                  title: 'الكتب المحمّلة',
                  subtitle: '${Ar.books(st.downloaded.length)} على الجوال',
                  onTap: () => go(const StorageScreen()),
                ),
              if (c.signedIn)
                GroupTile(
                  icon: CupertinoIcons.quote_bubble_fill, color: Tint.navy,
                  title: 'انشر اقتباساتي',
                  subtitle: 'ما تقتبسه وتختار له موضوعًا يُنشر في «فوائد القرّاء»',
                  trailing: Switch(value: st.publishQuotes, onChanged: (v) => st.setSettings(publishQuotes: v)),
                ),
            ]),
            GroupCard(title: 'التطبيق', children: [
              GroupTile(icon: CupertinoIcons.square_arrow_up_fill, color: Tint.blue, title: 'شارك التطبيق', subtitle: 'الدالّ على الخير كفاعله', onTap: shareApp),
              GroupTile(icon: CupertinoIcons.hand_thumbsup_fill, color: Tint.yellow, title: 'قيّم التطبيق', subtitle: 'تقييمك يوصل المكتبة إلى غيرك', onTap: () => rateApp(context)),
              // hidden door: a long press opens the developer's review page
              GroupTile(
                icon: CupertinoIcons.paperplane_fill,
                color: Tint.cyan,
                title: 'تواصل مع المطوّر',
                subtitle: developerName,
                onTap: () => openLink(contactUrl),
                onLongPress: () => go(const PendingFawaidScreen()),
              ),
              if (kIsWeb)
                GroupTile(icon: CupertinoIcons.device_phone_portrait, color: Tint.green, title: 'تطبيق أندرويد', subtitle: 'للقراءة والبحث بلا إنترنت', onTap: () => openLink(apkUrl))
              else
                GroupTile(icon: CupertinoIcons.globe, color: Tint.indigo, title: 'موقع المكتبة', subtitle: 'افتح المكتبة في المتصفح', onTap: () => openLink(siteUrl)),
              GroupTile(icon: CupertinoIcons.lock_shield_fill, color: Tint.grey, title: 'سياسة الخصوصية', onTap: () => openLink('${siteUrl}privacy.html')),
              GroupTile(icon: CupertinoIcons.book_fill, color: Tint.brown, title: 'مصدر النصوص', subtitle: 'مكتبة «تراث»', onTap: () => openLink('https://app.turath.io')),
              GroupTile(
                icon: CupertinoIcons.info_circle_fill, color: Tint.navy,
                title: 'عن التطبيق',
                subtitle: Ar.books(Catalog.totalBooks),
                onTap: () => go(const AboutScreen()),
              ),
            ]),
            if (c.signedIn)
              GroupCard(children: [
                GroupTile(
                  icon: CupertinoIcons.square_arrow_right, color: Tint.grey,
                  title: 'الخروج من الحساب',
                  subtitle: c.user?.email ?? '',
                  onTap: () async {
                    final ok = await confirm(context, 'الخروج من الحساب؟', 'تبقى اقتباساتك ومظلّلاتك على جوالك.');
                    if (ok == true) await c.signOut();
                  },
                ),
                GroupTile(
                  icon: CupertinoIcons.trash_fill,
                  color: kRed,
                  titleColor: const Color(0xFFFF3B30),
                  title: 'احذف حسابي',
                  subtitle: 'يُحذف حسابك وما نشرته، وتبقى مكتبتك على جوالك',
                  onTap: () => go(const _MyPageScreen()),
                ),
              ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Text(
                'مكتبة العلماء السلفية${versionText.isEmpty ? '' : ' · $versionText'}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: C.muted(context)),
              ),
            ),
          ]);
        },
      ),
    );
  }

  /// The alerts, each with its own switch; the phone is asked once, when the first is turned on.
  List<Widget> _alerts(BuildContext context) {
    final st = Store.i;
    Future<bool> allow() async {
      if (Notify.i.allowed && Notify.asked) return true;
      final ok = await Notify.ask();
      if (!ok && context.mounted) toast(context, 'الإشعارات مغلقة لهذا التطبيق في إعدادات الجوال', bad: true);
      return ok;
    }

    return [
      GroupCard(title: 'الإشعارات', children: [
        if (!Notify.i.allowed && !Notify.asked)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: SoftButton(label: 'فعّل الإشعارات', icon: CupertinoIcons.bell_fill, height: 48, onTap: allow),
          )
        else if (!Notify.i.allowed)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(children: [
              Icon(CupertinoIcons.bell_slash_fill, size: 20, color: C.muted(context)),
              const SizedBox(width: 10),
              Expanded(child: Text('الإشعارات مغلقة لهذا التطبيق. افتحها من إعدادات الجوال لتصلك.', style: TextStyle(fontSize: 13.5, height: 1.6, color: C.muted(context)))),
            ]),
          ),
        GroupTile(
          icon: CupertinoIcons.lightbulb_fill, color: Tint.yellow,
          title: 'فائدة اليوم',
          subtitle: 'قول من أقوال العلماء كل يوم، الساعة ${clockText(st.faidaMinutes)}',
          trailing: Switch(
            value: st.faidaNotify && Notify.i.allowed,
            onChanged: (v) async {
              if (v && !await allow()) return;
              st.setSettings(faidaNotify: v);
            },
          ),
          onTap: () async {
            final m = await pickClock(context, st.faidaMinutes, title: 'وقت فائدة اليوم');
            if (m != null) st.setSettings(faidaMinutes: m);
          },
        ),
        GroupTile(
          icon: CupertinoIcons.alarm_fill, color: Tint.orange,
          title: 'وقت القراءة اليومي',
          subtitle: st.dailyMinutes >= 0 ? 'يذكّرك الساعة ${clockText(st.dailyMinutes)} إن لم تقرأ' : 'اختر وقتًا يذكّرك فيه التطبيق',
          trailing: Switch(
            value: st.dailyMinutes >= 0 && Notify.i.allowed,
            onChanged: (v) async {
              if (!v) return st.setDailyMinutes(-1);
              if (!await allow() || !context.mounted) return;
              final m = await pickClock(context, 21 * 60, title: 'وقت القراءة اليومي');
              if (m != null) st.setDailyMinutes(m);
            },
          ),
          onTap: () async {
            final m = await pickClock(context, st.dailyMinutes >= 0 ? st.dailyMinutes : 21 * 60, title: 'وقت القراءة اليومي');
            if (m == null) return;
            await allow();
            st.setDailyMinutes(m);
          },
        ),
        GroupTile(
          icon: CupertinoIcons.arrow_2_circlepath, color: Tint.green,
          title: 'موعد المراجعة',
          subtitle: 'حين يحين موعد ما حفظتَه في «احفظ وراجِع»',
          trailing: Switch(
            value: st.reviewNotify && Notify.i.allowed,
            onChanged: (v) async {
              if (v && !await allow()) return;
              st.setSettings(reviewNotify: v);
            },
          ),
        ),
        GroupTile(
          icon: CupertinoIcons.book_fill, color: Tint.indigo,
          title: 'تذكير العودة',
          subtitle: 'كلمة بعد ثلاثة أيام بلا قراءة',
          trailing: Switch(
            value: st.backNotify && Notify.i.allowed,
            onChanged: (v) async {
              if (v && !await allow()) return;
              st.setSettings(backNotify: v);
            },
          ),
        ),
      ]),
    ];
  }

  List<Widget> _backup(BuildContext context) {
    final st = Store.i;
    return [
      GroupCard(title: 'ملف', children: [
        GroupTile(icon: CupertinoIcons.arrow_down_doc_fill, color: Tint.blue, title: 'احفظ نسخة كملف', subtitle: 'في التنزيلات أو الملفات، أو أرسلها لنفسك', onTap: () => _saveFile(context)),
        GroupTile(icon: CupertinoIcons.arrow_counterclockwise_circle_fill, color: Tint.green, title: 'استعادة من ملف', subtitle: 'اختر ملف النسخة، فيُضاف كل ما فيه', onTap: () => _restoreFile(context)),
      ]),
      GroupCard(title: 'نص', children: [
        GroupTile(
          icon: CupertinoIcons.doc_on_doc_fill, color: Tint.orange,
          title: 'انسخ مكتبتي نصًّا',
          subtitle: 'الصقه في ملاحظة أو رسالة لنفسك',
          onTap: () {
            Clipboard.setData(ClipboardData(text: st.backup()));
            toast(context, 'نُسخت مكتبتك، الصقها في ملاحظة أو رسالة لنفسك');
          },
        ),
        GroupTile(icon: CupertinoIcons.doc_on_clipboard_fill, color: Tint.mint, title: 'أرجع نسخة من نص', subtitle: 'الصق النص الذي نسخته من قبل', onTap: () => _restore(context)),
      ]),
      GroupCard(title: 'مشاركة', children: [
        GroupTile(
          icon: CupertinoIcons.square_arrow_up_fill, color: Tint.blue,
          title: 'شارك مظلّلاتي وملاحظاتي',
          subtitle: 'نص مرتّب بالمصادر، ترسله أو تطبعه',
          onTap: () {
            if (st.highlights.isEmpty && st.quotes.isEmpty && st.notes.isEmpty) {
              toast(context, 'ليس في مكتبتك شيء بعد', bad: true);
              return;
            }
            Share.share(st.exportText((id) => Catalog.byId[id]?.shortName ?? 'كتاب'));
          },
        ),
      ]),
    ];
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

/// The reader's own card at the top of the settings: his name and number, or the way in.
class _AccountCard extends StatelessWidget {
  final VoidCallback onOpen;
  const _AccountCard({required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final c = Cloud.i;
    final name = c.me?.name ?? '';
    final pid = c.me == null ? 0 : (int.tryParse(c.me!.pid) ?? 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Pulse(
        low: 0.98,
        child: Container(
          decoration: BoxDecoration(
            color: C.card(context),
            borderRadius: BorderRadius.circular(26),
            boxShadow: C.dark(context) ? null : const [BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 5))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                child: Row(children: [
                  if (c.signedIn && name.isNotEmpty)
                    NameCircle(name, size: 58)
                  else
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: C.accent(context).withValues(alpha: 0.12)),
                      child: Icon(CupertinoIcons.person_fill, size: 28, color: C.accent(context)),
                    ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.signedIn ? (name.isEmpty ? 'صفحتي' : name) : 'ادخل بحسابك',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: C.ink(context))),
                      const SizedBox(height: 3),
                      Text(
                        c.signedIn
                            ? (pid > 0 ? 'الرقم الشخصي ${Ar.num(pid)} · صفحتي في «فوائد القرّاء»' : 'صفحتك في «فوائد القرّاء»')
                            : 'بحساب ${Cloud.onApple ? 'Apple أو ' : ''}Google، لتنشر فوائدك وتتابع القرّاء',
                        maxLines: 2,
                        style: TextStyle(fontSize: 13, height: 1.5, color: C.muted(context)),
                      ),
                    ]),
                  ),
                  Icon(CupertinoIcons.chevron_left, size: 18, color: C.muted(context)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A time of the day as the phone writes it: 8:05 ص.
String clockText(int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m < 10 ? '0$m' : '$m'} ${h < 12 ? 'ص' : 'م'}';
}

/// The iPhone's own wheel for choosing a time; gives the minutes after midnight.
Future<int?> pickClock(BuildContext context, int initial, {required String title}) {
  var at = initial.clamp(0, 1439);
  return showModalBottomSheet<int>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.ink(ctx))),
          SizedBox(
            height: 190,
            child: CupertinoTheme(
              data: CupertinoThemeData(brightness: Theme.of(ctx).brightness, textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: TextStyle(fontFamily: uiFont, fontSize: 21, color: C.ink(ctx)))),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: DateTime(2026, 1, 1, at ~/ 60, at % 60),
                onDateTimeChanged: (d) => at = d.hour * 60 + d.minute,
              ),
            ),
          ),
          const SizedBox(height: 6),
          SoftButton(label: 'تم', onTap: () => Navigator.pop(ctx, at)),
        ]),
      ),
    ),
  );
}
