import 'package:cloud_firestore/cloud_firestore.dart' show DocumentSnapshot;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../catalog.dart';
import '../cloud.dart';
import '../fawaid.dart';
import '../store.dart';
import '../ui.dart';
import 'quote_image.dart';
import 'reader.dart';

/// The publisher shown on the sample sayings (the developer, as the app names him).
const samplePublisher = 'أبو عبد الرحمن أحمد الأثري';

/// After a quote is saved with a topic: it also goes to «فوائد القرّاء» when he is signed in.
Future<void> publishQuote(BuildContext context, BookInfo b, int pg, String text, String label, String topic) async {
  final c = Cloud.i;
  if (!Store.i.publishQuotes || !c.signedIn) return;
  final err = await c.publish(
    text: text,
    book: b.id,
    pg: pg,
    src: '${b.shortName} (صـ $label)',
    scholar: b.scholar.collection ? '' : '${b.scholar.short} ${b.scholar.honorific}',
    topic: topic,
  );
  if (context.mounted) toast(context, err ?? 'ونُشر في «فوائد القرّاء»');
}

/// The saying between «», unless it already has them.
String quoted(String t) {
  final x = t.trim();
  return x.startsWith('«') ? x : '«$x»';
}

/// The samples shown while nobody has published yet, or when there is no internet.
List<Post> _samples() => [
      for (final (i, f) in Fawaid.all.take(4).indexed)
        Post(
          id: 'sample$i',
          uid: '',
          name: samplePublisher,
          text: f.text,
          src: f.source,
          scholar: f.raw ? '' : '${f.scholar.short} ${f.scholar.honorific}',
          topic: '',
          book: f.book,
          pg: f.pg,
          at: 0,
          likes: 0,
        ),
    ];

void openProfile(BuildContext context, String uid) {
  if (uid.isEmpty) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(uid: uid)));
}

/// «فوائد القرّاء»: what the readers quoted from the books, their pages, and the people they follow.
class ReadersFawaidScreen extends StatelessWidget {
  const ReadersFawaidScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF15120F),
        appBar: AppBar(
          backgroundColor: const Color(0xFF15120F),
          foregroundColor: const Color(0xFFF3E9CF),
          titleTextStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFFF3E9CF)),
          title: const Text('فوائد القرّاء'),
          actions: [
            IconButton(tooltip: 'ابحث برقم القارئ', icon: const Icon(Icons.person_search_rounded), onPressed: () => _findByNumber(context)),
          ],
          bottom: const TabBar(
            labelColor: Color(0xFFE1C478),
            unselectedLabelColor: Color(0x99F3E9CF),
            indicatorColor: Color(0xFFE1C478),
            dividerColor: Colors.transparent,
            tabs: [Tab(text: 'الجديد'), Tab(text: 'من أتابعهم'), Tab(text: 'صفحتي')],
          ),
        ),
        body: const TabBarView(children: [_Latest(), _Following(), MyPage(dark: true)]),
      ),
    );
  }
}

Future<void> _findByNumber(BuildContext context) async {
  final ctl = TextEditingController();
  final pid = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('ابحث برقم القارئ'),
      content: TextField(
        controller: ctl,
        autofocus: true,
        keyboardType: TextInputType.number,
        maxLength: 7,
        decoration: const InputDecoration(hintText: 'الرقم الشخصي من سبعة أرقام'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('ابحث')),
      ],
    ),
  );
  if (pid == null || !context.mounted) return;
  final digits = pid.trim().split('').map((ch) {
    final i = '٠١٢٣٤٥٦٧٨٩'.indexOf(ch);
    return i < 0 ? ch : '$i';
  }).join();
  if (!RegExp(r'^\d{7}$').hasMatch(digits)) {
    toast(context, 'الرقم الشخصي سبعة أرقام');
    return;
  }
  final uid = await Cloud.i.uidOfPid(digits);
  if (!context.mounted) return;
  uid == null ? toast(context, 'لا يوجد قارئ بهذا الرقم') : openProfile(context, uid);
}

class _Latest extends StatefulWidget {
  const _Latest();
  @override
  State<_Latest> createState() => _LatestState();
}

class _LatestState extends State<_Latest> with AutomaticKeepAliveClientMixin {
  final List<Post> posts = [];
  DocumentSnapshot? last;
  bool loading = true, more = true, samples = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool next = false}) async {
    if (next && (!more || loading)) return;
    setState(() => loading = true);
    for (var i = 0; i < 10 && !Cloud.i.ready; i++) {
      await Future.delayed(const Duration(milliseconds: 400));
    }
    final (got, cur) = await Cloud.i.latest(after: next ? last : null);
    if (!mounted) return;
    setState(() {
      if (!next) posts.clear();
      posts.addAll(got);
      last = cur ?? last;
      more = got.length >= 20;
      samples = posts.isEmpty;
      loading = false;
    });
    Cloud.i.checkLiked(got);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (loading && posts.isEmpty) return const Center(child: CircularProgressIndicator(color: Color(0xFFE1C478)));
    final list = samples ? _samples() : [for (final p in posts) if (!Store.i.blocked.contains(p.uid)) p];
    if (list.isEmpty) return const _DarkNote(Icons.forum_outlined, 'لا توجد فوائد بعد.');
    return RefreshIndicator(
      onRefresh: () => _load(),
      child: Feed(posts: list, samples: samples, onEnd: () => _load(next: true)),
    );
  }
}

class _Following extends StatefulWidget {
  const _Following();
  @override
  State<_Following> createState() => _FollowingState();
}

class _FollowingState extends State<_Following> with AutomaticKeepAliveClientMixin {
  List<Post>? posts;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Cloud.i.addListener(_changed);
    _load();
  }

  bool _wasIn = false;
  void _changed() {
    if (Cloud.i.signedIn != _wasIn) _load();
  }

  @override
  void dispose() {
    Cloud.i.removeListener(_changed);
    super.dispose();
  }

  Future<void> _load() async {
    _wasIn = Cloud.i.signedIn;
    if (!Cloud.i.signedIn) {
      if (mounted) setState(() => posts = []);
      return;
    }
    final got = await Cloud.i.ofFollowing();
    if (mounted) setState(() => posts = got);
    Cloud.i.checkLiked(got);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!Cloud.i.signedIn) return const _DarkNote(Icons.group_outlined, 'ادخل بحسابك من «صفحتي»، ثم تابع من تحب من القرّاء لتظهر فوائدهم هنا.');
    if (posts == null) return const Center(child: CircularProgressIndicator(color: Color(0xFFE1C478)));
    if (posts!.isEmpty) return const _DarkNote(Icons.group_outlined, 'لا تتابع أحدًا بعد.\nافتح صفحة قارئ من «الجديد» واضغط «تابِع».');
    return RefreshIndicator(onRefresh: _load, child: Feed(posts: [for (final p in posts!) if (!Store.i.blocked.contains(p.uid)) p]));
  }
}

class _DarkNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const _DarkNote(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 46, color: const Color(0x99E1C478)),
            const SizedBox(height: 14),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.8, color: Color(0xCCF3E9CF))),
          ]),
        ),
      );
}

/// Full-screen sayings, one per screen, swiped up and down.
class Feed extends StatelessWidget {
  final List<Post> posts;
  final bool samples;
  final VoidCallback? onEnd;
  final int start;
  const Feed({super.key, required this.posts, this.samples = false, this.onEnd, this.start = 0});

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: PageController(initialPage: start),
      scrollDirection: Axis.vertical,
      itemCount: posts.length,
      onPageChanged: (i) {
        if (i >= posts.length - 3) onEnd?.call();
      },
      itemBuilder: (_, i) => _FeedPage(post: posts[i], sample: samples),
    );
  }
}

class _FeedPage extends StatelessWidget {
  final Post post;
  final bool sample;
  const _FeedPage({required this.post, this.sample = false});

  @override
  Widget build(BuildContext context) {
    final f = post;
    final size = f.text.length < 120 ? 27.0 : f.text.length < 260 ? 23.0 : 19.0;
    const cream = Color(0xFFF3E9CF);
    const gold = Color(0xFFE1C478);
    return ListenableBuilder(
      listenable: Cloud.i,
      builder: (context, _) {
        final liked = Cloud.i.liked(f.id);
        final badge = Cloud.i.verified.contains(f.uid);
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF15120F), Color(0xFF2A211A)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
          ),
          child: SafeArea(
            top: false,
            child: Stack(children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(84, 30, 24, 130),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Text(
                        quoted(f.text),
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: bookFont, fontSize: size, height: 1.9, color: cream),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 10,
                bottom: 120,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _SideBtn(
                    icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    label: Ar.num(f.likes),
                    color: liked ? const Color(0xFFE57373) : cream,
                    onTap: () {
                      if (sample) return toast(context, 'هذه عيّنة، والإعجاب على فوائد القرّاء');
                      if (!Cloud.i.signedIn) return toast(context, 'ادخل بحسابك من «صفحتي» لتُعجَب بالفوائد');
                      Cloud.i.like(f, !liked);
                    },
                  ),
                  const SizedBox(height: 18),
                  _SideBtn(icon: Icons.image_outlined, label: 'صورة', color: cream, onTap: () => showQuoteImage(context, text: f.text, scholar: f.scholar, source: f.src)),
                  const SizedBox(height: 18),
                  _SideBtn(
                    icon: Icons.copy_rounded,
                    label: 'نسخ',
                    color: cream,
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: f.shareText));
                      toast(context, 'نُسخت الفائدة مع مصدرها');
                    },
                  ),
                  const SizedBox(height: 18),
                  _SideBtn(icon: Icons.share_rounded, label: 'مشاركة', color: cream, onTap: () => Share.share(f.shareText)),
                  const SizedBox(height: 18),
                  _SideBtn(
                    icon: Icons.menu_book_rounded,
                    label: 'المصدر',
                    color: cream,
                    onTap: () {
                      final b = f.book > 0 ? Catalog.byId[f.book] : null;
                      b != null ? openReader(context, b, f.pg) : toast(context, 'المصدر: ${f.src}');
                    },
                  ),
                  if (!sample && f.uid != Cloud.i.uid) ...[
                    const SizedBox(height: 18),
                    _SideBtn(icon: Icons.flag_outlined, label: 'إبلاغ', color: cream, onTap: () => reportPost(context, f)),
                  ],
                  if (Cloud.i.isDev && !sample) ...[
                    const SizedBox(height: 18),
                    _SideBtn(icon: Icons.delete_outline_rounded, label: 'حذف', color: cream, onTap: () => _delete(context, f)),
                  ],
                ]),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 22,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (f.scholar.isNotEmpty)
                    Text(f.scholar, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: gold)),
                  const SizedBox(height: 4),
                  Text(f.src, style: const TextStyle(fontSize: 12.5, color: Color(0xB3F3E9CF))),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: sample ? null : () => openProfile(context, f.uid),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (f.topic.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x66E1C478))),
                            child: Text(f.topic, style: const TextStyle(fontSize: 12, color: gold)),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Text(sample ? 'اقتبسه ${f.name}' : f.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: cream)),
                        if (badge) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF64B5F6))],
                        const SizedBox(width: 8),
                        _Avatar(f.name, size: 30),
                      ]),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, Post p) async {
    final ok = await confirm(context, 'حذف هذه الفائدة؟', 'تُحذف من «فوائد القرّاء» عند الجميع.');
    if (ok != true || !context.mounted) return;
    final done = await Cloud.i.deletePost(p);
    if (context.mounted) toast(context, done ? 'حُذفت' : 'تعذّر الحذف');
  }
}

const reportReasons = ['كلام مسيء أو غير لائق', 'ليس من كتب أهل العلم', 'المصدر خطأ', 'خطأ في النص', 'تكرار أو إزعاج', 'سبب آخر'];

/// «إبلاغ»: tells the developer, and offers to stop seeing the reader at once.
Future<void> reportPost(BuildContext context, Post p) async {
  if (!Cloud.i.signedIn) {
    toast(context, 'ادخل بحسابك من «صفحتي» لتبلّغ عن فائدة');
    return;
  }
  final reason = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('الإبلاغ عن هذه الفائدة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
        for (final r in reportReasons) ListTile(leading: const Icon(Icons.flag_outlined), title: Text(r), onTap: () => Navigator.pop(c, r)),
      ]),
    ),
  );
  if (reason == null || !context.mounted) return;
  final ok = await Cloud.i.report(p, reason);
  if (!context.mounted) return;
  if (!ok) {
    toast(context, 'تعذّر الإبلاغ، تحقّق من الإنترنت');
    return;
  }
  final block = await confirm(context, 'وصل بلاغك إلى المطوّر', 'هل تريد أيضًا حجب ${p.name} فلا تظهر لك فوائده؟');
  if (block == true) {
    Store.i.setBlocked(p.uid, true);
    if (context.mounted) toast(context, 'حُجب ${p.name}');
  }
}

Future<bool?> confirm(BuildContext context, String title, String text) => showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نعم')),
        ],
      ),
    );

class _SideBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SideBtn({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Pulse(
      low: 0.85,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 28, color: color),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 11.5, color: color.withValues(alpha: 0.85))),
        ]),
      ),
    );
  }
}

/// A round mark with the first letter of the reader's name.
class _Avatar extends StatelessWidget {
  final String name;
  final double size;
  const _Avatar(this.name, {this.size = 40});
  @override
  Widget build(BuildContext context) {
    final t = name.trim();
    final letter = t.isEmpty ? '؟' : t.characters.first;
    const tones = [Tone.blue, Tone.gold, Tone.green, Tone.plum, Tone.teal, Tone.brick];
    final tone = tones[t.hashCode.abs() % tones.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: tone, border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: size > 50 ? 3 : 1.5)),
      child: Text(letter, style: TextStyle(color: Colors.white, fontSize: size * 0.45, fontWeight: FontWeight.w700, height: 1.2)),
    );
  }
}

// ------------------------------------------------------------------ a reader's page

class ProfileScreen extends StatelessWidget {
  final String uid;
  const ProfileScreen({super.key, required this.uid});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('صفحة القارئ')),
      body: _ProfileBody(uid: uid),
    );
  }
}

class _ProfileBody extends StatefulWidget {
  final String uid;
  final List<Widget> extra; // his own page: account buttons under the head
  const _ProfileBody({super.key, required this.uid, this.extra = const []});
  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  Profile? p;
  (int, int, int, int)? n;
  List<Post>? posts;
  bool missing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = Cloud.i;
    final pf = c.profile(widget.uid, fresh: true);
    final cn = c.counts(widget.uid);
    final ps = c.of(widget.uid);
    await c.loadFollowing();
    final got = await pf;
    final counts = await cn;
    final list = await ps;
    if (!mounted) return;
    setState(() {
      p = got;
      n = counts;
      posts = list;
      missing = got == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (missing) return const EmptyNote(Icons.person_off_outlined, 'تعذّر فتح هذه الصفحة.\nتحقّق من الإنترنت.');
    if (p == null) return const Center(child: CircularProgressIndicator());
    final pr = p!;
    final c = Cloud.i;
    final mine = c.uid == pr.uid;
    Widget stat(int v, String label, {VoidCallback? onTap}) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                Text(Ar.num(v), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: C.ink(context))),
                Text(label, style: TextStyle(fontSize: 12.5, color: C.muted(context))),
              ]),
            ),
          ),
        );
    final counts = n ?? (0, 0, 0, 0);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final follows = c.following.contains(pr.uid);
          final badge = pr.verified || c.verified.contains(pr.uid);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 110), children: [
            SoftCard(
              child: Column(children: [
                _Avatar(pr.name, size: 78),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(child: Text(pr.name, textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: C.ink(context)))),
                  if (badge) ...[const SizedBox(width: 6), const Icon(Icons.verified_rounded, color: Color(0xFF1E88E5), size: 21)],
                ]),
                const SizedBox(height: 2),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: pr.pid));
                    toast(context, 'نُسخ الرقم الشخصي');
                  },
                  child: Text('الرقم الشخصي: ${Ar.num(int.tryParse(pr.pid) ?? 0)}', style: TextStyle(fontSize: 13.5, color: C.muted(context))),
                ),
                if (pr.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(pr.bio, textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, height: 1.7, color: C.ink(context))),
                ],
                const SizedBox(height: 14),
                Row(children: [
                  stat(counts.$3, 'فوائده'),
                  stat(counts.$4, 'الإعجابات'),
                  stat(counts.$1, 'المتابِعون', onTap: () => _people(context, pr, true)),
                  stat(counts.$2, 'يتابع', onTap: () => _people(context, pr, false)),
                ]),
                if (!mine) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: follows
                        ? OutlinedButton.icon(onPressed: () => _follow(context, pr, false), icon: const Icon(Icons.check_rounded), label: const Text('تتابعه'))
                        : FilledButton.icon(onPressed: () => _follow(context, pr, true), icon: const Icon(Icons.person_add_alt_rounded), label: const Text('تابِع')),
                  ),
                ],
                if (!mine)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () async {
                        final on = !Store.i.blocked.contains(pr.uid);
                        if (on) {
                          final ok = await confirm(context, 'حجب ${pr.name}؟', 'لن تظهر لك فوائده بعد الآن، ويمكنك رفع الحجب من صفحته متى شئت.');
                          if (ok != true) return;
                        }
                        Store.i.setBlocked(pr.uid, on);
                        if (context.mounted) toast(context, on ? 'حُجب، ولن تظهر لك فوائده' : 'رُفع الحجب');
                        setState(() {});
                      },
                      icon: Icon(Store.i.blocked.contains(pr.uid) ? Icons.visibility_rounded : Icons.block_rounded, size: 18),
                      label: Text(Store.i.blocked.contains(pr.uid) ? 'رفع الحجب' : 'حجب هذا القارئ'),
                    ),
                  ),
                if (c.isDev && !mine) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await c.setVerified(pr.uid, !badge);
                          if (context.mounted) toast(context, ok ? (badge ? 'أُزيلت علامة التوثيق' : 'وُثّق الحساب') : 'تعذّر');
                          _load();
                        },
                        icon: const Icon(Icons.verified_outlined),
                        label: Text(badge ? 'إزالة التوثيق' : 'توثيق'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await c.setBanned(pr.uid, !pr.banned);
                          if (context.mounted) toast(context, ok ? (pr.banned ? 'رُفع الإيقاف' : 'أُوقف نشره') : 'تعذّر');
                          _load();
                        },
                        icon: const Icon(Icons.block_rounded),
                        label: Text(pr.banned ? 'رفع الإيقاف' : 'إيقاف النشر'),
                      ),
                    ),
                  ]),
                ],
              ]),
            ),
            ...widget.extra,
            const SizedBox(height: 6),
            SectionTitle(mine ? 'ما نشرتُه' : 'فوائده', onMore: null),
            if (posts == null)
              const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
            else if (posts!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(mine ? 'لم تنشر شيئًا بعد. اقتبس من أي كتاب واختر له موضوعًا فيُنشر هنا.' : 'لم ينشر شيئًا بعد.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.8, color: C.muted(context))),
              )
            else
              for (final (i, x) in posts!.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(backgroundColor: const Color(0xFF15120F), appBar: AppBar(backgroundColor: const Color(0xFF15120F), foregroundColor: const Color(0xFFF3E9CF)), body: Feed(posts: posts!, start: i)))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(quoted(x.text), maxLines: 5, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: bookFont, fontSize: 17, height: 1.8, color: C.ink(context))),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: Text(x.src, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: C.muted(context)))),
                        if (x.topic.isNotEmpty) Tag(x.topic, color: C.accent(context)),
                        const SizedBox(width: 8),
                        Icon(Icons.favorite_rounded, size: 15, color: C.muted(context)),
                        const SizedBox(width: 3),
                        Text(Ar.num(x.likes), style: TextStyle(fontSize: 12.5, color: C.muted(context))),
                        if (mine || c.isDev) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'حذف',
                            icon: Icon(Icons.delete_outline_rounded, size: 20, color: C.muted(context)),
                            onPressed: () async {
                              final ok = await confirm(context, 'حذف هذه الفائدة؟', 'تُحذف من «فوائد القرّاء» ولا تُحذف من اقتباساتك.');
                              if (ok != true) return;
                              if (await c.deletePost(x)) _load();
                            },
                          ),
                        ],
                      ]),
                    ]),
                  ),
                ),
          ]);
        },
      ),
    );
  }

  Future<void> _follow(BuildContext context, Profile pr, bool on) async {
    if (!Cloud.i.signedIn) {
      toast(context, 'ادخل بحسابك من «صفحتي» لتتابع القرّاء');
      return;
    }
    final ok = await Cloud.i.setFollow(pr.uid, on);
    if (!ok && context.mounted) toast(context, 'تعذّر، تحقّق من الإنترنت');
    final r = await Cloud.i.counts(pr.uid);
    if (mounted) setState(() => n = r);
  }

  void _people(BuildContext context, Profile pr, bool followers) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _PeopleScreen(of: pr, followers: followers)));
  }
}

class _PeopleScreen extends StatelessWidget {
  final Profile of;
  final bool followers;
  const _PeopleScreen({required this.of, required this.followers});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(followers ? 'متابِعو ${of.name}' : 'من يتابعهم ${of.name}')),
      body: FutureBuilder<List<Profile>>(
        future: Cloud.i.people(of.uid, followers: followers),
        builder: (context, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final list = s.data!;
          if (list.isEmpty) return EmptyNote(Icons.group_outlined, followers ? 'لا متابِعين بعد.' : 'لا يتابع أحدًا بعد.');
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final x = list[i];
              return SoftCard(
                onTap: () => openProfile(context, x.uid),
                child: Row(children: [
                  _Avatar(x.name, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(x.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.ink(context))),
                      Text('الرقم ${Ar.num(int.tryParse(x.pid) ?? 0)}', style: TextStyle(fontSize: 12.5, color: C.muted(context))),
                    ]),
                  ),
                  if (x.verified || Cloud.i.verified.contains(x.uid)) const Icon(Icons.verified_rounded, color: Color(0xFF1E88E5), size: 20),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------------------ «صفحتي»: the account

/// His own page: sign in, or his profile with the account buttons.
class MyPage extends StatelessWidget {
  final bool dark;
  const MyPage({super.key, this.dark = false});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: dark ? buildTheme(Brightness.dark) : Theme.of(context),
      child: Builder(
        builder: (context) => Material(
          color: dark ? const Color(0xFF15120F) : Colors.transparent,
          child: ListenableBuilder(
            listenable: Cloud.i,
            builder: (context, _) {
              final c = Cloud.i;
              if (!c.signedIn) return const SignInPanel();
              if (c.me == null) return const Center(child: CircularProgressIndicator());
              return _ProfileBody(key: ValueKey(c.uid), uid: c.uid, extra: [const SizedBox(height: 12), const AccountButtons()]);
            },
          ),
        ),
      ),
    );
  }
}

class SignInPanel extends StatefulWidget {
  const SignInPanel({super.key});
  @override
  State<SignInPanel> createState() => _SignInPanelState();
}

class _SignInPanelState extends State<SignInPanel> {
  bool busy = false;

  Future<void> _go(bool apple) async {
    setState(() => busy = true);
    final err = await Cloud.i.signIn(apple: apple);
    if (!mounted) return;
    setState(() => busy = false);
    if (err != null) toast(context, err);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(20, 30, 20, 110), children: [
      Center(child: ToneIcon(Icons.person_rounded, Tone.blue, size: 78)),
      const SizedBox(height: 16),
      Text('صفحتك في المكتبة', textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: C.ink(context))),
      const SizedBox(height: 8),
      Text(
        'ادخل بحسابك لتنشر ما تقتبسه في «فوائد القرّاء»، وتُعجَب بفوائد غيرك، وتتابع من تحب، ويكون لك رقم شخصي يجدك به غيرك.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14.5, height: 1.8, color: C.muted(context)),
      ),
      const SizedBox(height: 22),
      if (busy)
        const Center(child: CircularProgressIndicator())
      else ...[
        if (Cloud.onApple) ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52)),
            onPressed: () => _go(true),
            icon: const Icon(Icons.apple_rounded, size: 26),
            label: const Text('الدخول بحساب Apple', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () => _go(false),
          icon: const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
          label: const Text('الدخول بحساب جوجل', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ],
      const SizedBox(height: 18),
      Text('بالدخول تتعهّد ألا تنشر إلا ما في كتب أهل العلم بمصدره. ولا يُقبل في «فوائد القرّاء» كلام مسيء أو خارج عن الكتب: يُحذف، ويُوقف صاحبه عن النشر. ولكل قارئ أن يبلّغ عن أي فائدة، وأن يحجب من شاء.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.7, color: C.muted(context))),
      const SizedBox(height: 8),
      Text('لا يُطلب منك شيء غير الدخول، ويمكنك تغيير اسمك الظاهر بعده.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.7, color: C.muted(context))),
    ]);
  }
}

/// Edit name, messages to the developer, sign out, delete the account.
class AccountButtons extends StatelessWidget {
  const AccountButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Cloud.i;
    Widget row(IconData icon, Color tone, String title, String sub, VoidCallback onTap) => ListTile(
          leading: ToneIcon(icon, tone, size: 38),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub),
          trailing: Icon(Icons.chevron_left_rounded, color: C.muted(context)),
          onTap: onTap,
        );
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(children: [
        row(Icons.edit_rounded, Tone.blue, 'اسمك ونبذة عنك', 'ما يراه القرّاء في صفحتك', () => _edit(context)),
        row(Icons.mail_rounded, Tone.teal, c.isDev ? 'رسائل القرّاء' : 'راسل المطوّر', c.isDev ? 'ما وصلك منهم، وردّك عليه' : 'ثلاث رسائل في اليوم', () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesScreen()));
        }),
        if (c.isDev)
          row(Icons.flag_rounded, Tone.brick, 'البلاغات', 'ما أبلغ عنه القرّاء من الفوائد', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
          }),
        SwitchListTile(
          secondary: const ToneIcon(Icons.campaign_rounded, Tone.gold, size: 38),
          title: const Text('انشر اقتباساتي', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('ما تقتبسه وتختار له موضوعًا يُنشر في «فوائد القرّاء»'),
          value: Store.i.publishQuotes,
          onChanged: (v) {
            Store.i.setSettings(publishQuotes: v);
            c.notifyListeners();
          },
        ),
        row(Icons.logout_rounded, Tone.plum, 'الخروج من الحساب', c.user?.email ?? '', () async {
          final ok = await confirm(context, 'الخروج من الحساب؟', 'تبقى اقتباساتك ومظلّلاتك على جوالك.');
          if (ok == true) await c.signOut();
        }),
        row(Icons.delete_forever_rounded, Tone.brick, 'احذف حسابي', 'يُحذف حسابك وما نشرته، وتبقى مكتبتك على جوالك', () async {
          final ok = await confirm(context, 'حذف حسابك نهائيًّا؟', 'تُحذف صفحتك ورقمك الشخصي وكل ما نشرته في «فوائد القرّاء»، ولا يمكن إرجاعها.');
          if (ok != true) return;
          await c.deleteAccount();
          if (context.mounted) toast(context, 'حُذف حسابك');
        }),
      ]),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final c = Cloud.i;
    final name = TextEditingController(text: c.me?.name ?? '');
    final bio = TextEditingController(text: c.me?.bio ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('اسمك ونبذة عنك'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'الاسم الظاهر')),
          TextField(controller: bio, maxLength: 160, maxLines: 3, decoration: const InputDecoration(labelText: 'نبذة قصيرة (اختياري)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    final done = await c.rename(name.text, bio: bio.text);
    if (context.mounted) toast(context, done ? 'حُفظ' : 'تعذّر الحفظ');
  }
}

// ------------------------------------------------------------------ messages

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Msg>? list;
  int left = 0;
  final ctl = TextEditingController();
  bool sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = Cloud.i;
    final got = c.isDev ? await c.inbox() : await c.myMessages();
    final l = c.isDev ? 0 : await c.messagesLeft();
    if (mounted) {
      setState(() {
        list = got;
        left = l;
      });
    }
  }

  Future<void> _send() async {
    setState(() => sending = true);
    final err = await Cloud.i.sendMessage(ctl.text);
    if (!mounted) return;
    setState(() => sending = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    ctl.clear();
    toast(context, 'وصلت رسالتك إلى المطوّر');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final dev = Cloud.i.isDev;
    return Scaffold(
      appBar: AppBar(title: Text(dev ? 'رسائل القرّاء' : 'راسل المطوّر')),
      body: Column(children: [
        Expanded(
          child: list == null
              ? const Center(child: CircularProgressIndicator())
              : list!.isEmpty
                  ? EmptyNote(Icons.mail_outline_rounded, dev ? 'لا رسائل بعد.' : 'لم ترسل شيئًا بعد.\nاكتب سؤالك أو اقتراحك أو خطأً وجدته.')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        itemCount: list!.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final m = list![i];
                          return SoftCard(
                            onTap: dev ? () => _reply(m) : null,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if (dev)
                                InkWell(
                                  onTap: () => openProfile(context, m.uid),
                                  child: Text('${m.name} · ${Ar.num(int.tryParse(m.pid) ?? 0)}',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.accent(context))),
                                ),
                              Text(m.text, style: TextStyle(fontSize: 15, height: 1.7, color: C.ink(context))),
                              if (m.reply.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: C.accent(context).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                                  child: Text('ردّ المطوّر: ${m.reply}', style: TextStyle(fontSize: 14, height: 1.7, color: C.ink(context))),
                                ),
                              ],
                            ]),
                          );
                        },
                      ),
                    ),
        ),
        if (!dev)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(left > 0 ? 'بقي لك اليوم ${Ar.num(left)} من ثلاث رسائل' : 'بلغتَ ثلاث رسائل اليوم',
                    style: TextStyle(fontSize: 12.5, color: C.muted(context))),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: ctl,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(hintText: 'اكتب رسالتك…', counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  sending
                      ? const SizedBox(width: 40, height: 40, child: CircularProgressIndicator())
                      : IconButton.filled(onPressed: left > 0 ? _send : null, icon: const Icon(Icons.send_rounded)),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> _reply(Msg m) async {
    final ctl = TextEditingController(text: m.reply);
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('الردّ على ${m.name}'),
        content: TextField(controller: ctl, maxLines: 5, decoration: const InputDecoration(hintText: 'ردّك')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('أرسل')),
        ],
      ),
    );
    if (text == null) return;
    final ok = await Cloud.i.reply(m, text);
    if (mounted) toast(context, ok ? 'أُرسل الردّ' : 'تعذّر');
    _load();
  }
}


/// The developer's list of reports: the saying, who reported it and why; delete it or dismiss the report.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Doc>? list;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final got = await Cloud.i.reports();
    if (mounted) setState(() => list = got);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البلاغات')),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : list!.isEmpty
              ? const EmptyNote(Icons.flag_outlined, 'لا بلاغات.')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                    itemCount: list!.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final r = list![i];
                      return SoftCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${r['reason']}', style: TextStyle(fontWeight: FontWeight.w800, color: C.accent(context))),
                          const SizedBox(height: 4),
                          Text(quoted('${r['text']}'), maxLines: 6, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: bookFont, fontSize: 16, height: 1.8, color: C.ink(context))),
                          const SizedBox(height: 6),
                          Text('نشرها: ${r['authorName']} · أبلغ: ${r['name']}', style: TextStyle(fontSize: 12.5, color: C.muted(context))),
                          Row(children: [
                            TextButton.icon(
                              onPressed: () async {
                                await Cloud.i.deletePostId('${r['post']}');
                                await Cloud.i.closeReport('${r['id']}');
                                if (context.mounted) toast(context, 'حُذفت الفائدة');
                                _load();
                              },
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('احذف الفائدة'),
                            ),
                            TextButton(onPressed: () => openProfile(context, '${r['author']}'), child: const Text('صفحة الناشر')),
                            const Spacer(),
                            TextButton(
                              onPressed: () async {
                                await Cloud.i.closeReport('${r['id']}');
                                _load();
                              },
                              child: const Text('تجاهل'),
                            ),
                          ]),
                        ]),
                      );
                    },
                  ),
                ),
    );
  }
}
