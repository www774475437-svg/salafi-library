import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

typedef Doc = Map<String, dynamic>;

/// One saying published by a reader on «فوائد القرّاء».
String _digits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = ar.indexOf(ch);
    b.write(i < 0 ? ch : '$i');
  }
  return b.toString();
}

class Post {
  final String id, uid, name, text, src, scholar, topic;
  final int book, pg, at;
  int likes;
  Post({
    required this.id,
    required this.uid,
    required this.name,
    required this.text,
    required this.src,
    required this.scholar,
    required this.topic,
    required this.book,
    required this.pg,
    required this.at,
    required this.likes,
  });

  factory Post.from(String id, Doc d) => Post(
        id: id,
        uid: '${d['uid'] ?? ''}',
        name: '${d['name'] ?? 'قارئ'}',
        text: '${d['text'] ?? ''}',
        src: _digits('${d['src'] ?? ''}'), // numbers written 1 2 3, also in posts saved before
        scholar: '${d['scholar'] ?? ''}',
        topic: '${d['topic'] ?? ''}',
        book: (d['book'] as num?)?.toInt() ?? 0,
        pg: (d['pg'] as num?)?.toInt() ?? 0,
        at: (d['at'] as num?)?.toInt() ?? 0,
        likes: (d['likes'] as num?)?.toInt() ?? 0,
      );

  String get shareText => '«$text»\n\n${scholar.isEmpty ? '' : '$scholar\n'}[$src]';
}

/// A reader's page: his name, personal number, and the marks the developer gave him.
class Profile {
  final String uid, name, pid, bio;
  final bool verified, banned;
  final int at;
  const Profile({required this.uid, required this.name, required this.pid, this.bio = '', this.verified = false, this.banned = false, this.at = 0});
  factory Profile.from(String uid, Doc d) => Profile(
        uid: uid,
        name: '${d['name'] ?? 'قارئ'}',
        pid: '${d['pid'] ?? ''}',
        bio: '${d['bio'] ?? ''}',
        verified: d['verified'] == true,
        banned: d['banned'] == true,
        at: (d['at'] as num?)?.toInt() ?? 0,
      );
}

/// A message from a reader to the developer, and his reply.
class Msg {
  final String id, uid, name, pid, text, reply;
  final int at;
  const Msg({required this.id, required this.uid, required this.name, required this.pid, required this.text, required this.reply, required this.at});
  factory Msg.from(String id, Doc d) => Msg(
        id: id,
        uid: '${d['uid'] ?? ''}',
        name: '${d['name'] ?? ''}',
        pid: '${d['pid'] ?? ''}',
        text: '${d['text'] ?? ''}',
        reply: '${d['reply'] ?? ''}',
        at: (d['at'] as num?)?.toInt() ?? 0,
      );
}

/// Accounts and the shared sayings (Firebase project «salafi-library»).
/// Every call is safe without internet: it fails quietly and the rest of the app keeps working.
class Cloud extends ChangeNotifier {
  Cloud._();
  static final i = Cloud._();

  static const devEmail = 'www774475437@gmail.com';
  static const _key = 'AIzaSyDXUpMtlgaknO_7q0tQ4b7lnFy2NlhuMhM';
  static const _webClient = '382289271048-52nvar2s6n9v6fpdh8te1le7kk9b56v0.apps.googleusercontent.com';
  static const _iosClient = '382289271048-h5i2qqsr4irld1cakshdtec71tco75ff.apps.googleusercontent.com';
  static const _web = FirebaseOptions(
    apiKey: _key,
    appId: '1:382289271048:web:52825b6e5f4b0c836df4bd',
    messagingSenderId: '382289271048',
    projectId: 'salafi-library',
    authDomain: 'salafi-library.firebaseapp.com',
    storageBucket: 'salafi-library.firebasestorage.app',
  );
  static const _android = FirebaseOptions(
    apiKey: _key,
    appId: '1:382289271048:android:10a6f428fbf4cf906df4bd',
    messagingSenderId: '382289271048',
    projectId: 'salafi-library',
    storageBucket: 'salafi-library.firebasestorage.app',
  );
  static const _ios = FirebaseOptions(
    apiKey: _key,
    appId: '1:382289271048:ios:9fc5b42d05b2edd96df4bd',
    messagingSenderId: '382289271048',
    projectId: 'salafi-library',
    storageBucket: 'salafi-library.firebasestorage.app',
    iosBundleId: 'com.abualathari.salafiLibrary',
    iosClientId: _iosClient,
  );

  /// On an iPhone or iPad «الدخول بحساب Apple» is offered beside Google.
  static bool get onApple => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// The most messages a reader may send the developer in one day.
  static const dailyMessages = 3;

  bool ready = false;
  User? user;
  Profile? me;
  Set<String> verified = {};

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  bool get signedIn => ready && user != null;
  bool get isDev => signedIn && user!.email == devEmail && user!.emailVerified;
  String get uid => user?.uid ?? '';
  static int get now => DateTime.now().millisecondsSinceEpoch;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: kIsWeb ? _web : (onApple ? _ios : _android));
      ready = true;
      FirebaseAuth.instance.authStateChanges().listen(_onUser);
      unawaited(_loadVerified());
    } catch (_) {
      ready = false;
    }
    notifyListeners();
  }

  Future<void> _onUser(User? u) async {
    user = u;
    me = null;
    notifyListeners();
    if (u != null) await _ensureProfile();
  }

  Future<void> _loadVerified() async {
    try {
      final d = await _db.collection('config').doc('verified').get();
      verified = {...((d.data()?['uids'] as List?) ?? const []).map((e) => '$e')};
      notifyListeners();
    } catch (_) {}
  }

  // ------------------------------------------------------------ sign in

  /// Returns an Arabic error text, or null when signed in.
  Future<String?> signIn({bool apple = false}) async {
    if (!ready) return 'تعذّر الاتصال بالخادم. تحقّق من الإنترنت ثم أعد فتح التطبيق.';
    try {
      if (apple) {
        await FirebaseAuth.instance.signInWithProvider(AppleAuthProvider()
          ..addScope('email')
          ..addScope('name'));
      } else if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}));
      } else {
        final g = GoogleSignIn(clientId: onApple ? _iosClient : null, serverClientId: _webClient, scopes: const ['email']);
        try {
          await g.signOut();
        } catch (_) {}
        final acc = await g.signIn();
        if (acc == null) return 'أُلغي الدخول.';
        final a = await acc.authentication;
        await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: a.idToken, accessToken: a.accessToken));
      }
      user = FirebaseAuth.instance.currentUser;
      await _ensureProfile();
      notifyListeners();
      return user == null ? 'لم يكتمل الدخول.' : null;
    } catch (e) {
      final s = '$e';
      if (s.contains('canceled') || s.contains('cancelled') || s.contains('popup-closed')) return 'أُلغي الدخول.';
      return 'تعذّر الدخول بحساب ${apple ? 'Apple' : 'جوجل'}. حاول مرة أخرى.';
    }
  }

  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!kIsWeb) await GoogleSignIn().signOut();
    } catch (_) {}
    me = null;
    notifyListeners();
  }

  Future<void>? _job;
  Future<void> _ensureProfile() => _job ??= _loadProfile().whenComplete(() => _job = null);

  Future<void> _loadProfile() async {
    if (user == null) return;
    try {
      final ref = _db.collection('users').doc(uid);
      final snap = await ref.get();
      if (snap.exists) {
        me = Profile.from(uid, snap.data()!);
      } else {
        me = await _createProfile();
      }
    } catch (_) {}
    notifyListeners();
  }

  /// A new reader gets a personal number of seven digits that nobody else has.
  Future<Profile?> _createProfile() async {
    final rnd = Random.secure();
    final name = (user?.displayName ?? '').trim().isEmpty ? 'قارئ' : user!.displayName!.trim();
    for (var tries = 0; tries < 6; tries++) {
      final pid = '${1000000 + rnd.nextInt(9000000)}';
      try {
        final ok = await _db.runTransaction<bool>((tx) async {
          final pref = _db.collection('pids').doc(pid);
          if ((await tx.get(pref)).exists) return false;
          tx.set(pref, {'uid': uid});
          tx.set(_db.collection('users').doc(uid), {'name': name, 'pid': pid, 'bio': '', 'at': now, 'verified': false, 'banned': false});
          return true;
        });
        if (ok) return Profile(uid: uid, name: name, pid: pid, at: now);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Changes the reader's shown name, on his page and on what he published.
  Future<bool> rename(String name, {String? bio}) async {
    if (!signedIn || me == null) return false;
    final n = name.trim();
    if (n.isEmpty || n.length > 40) return false;
    try {
      await _db.collection('users').doc(uid).update({'name': n, if (bio != null) 'bio': bio.trim()});
      me = Profile(uid: uid, name: n, pid: me!.pid, bio: bio?.trim() ?? me!.bio, verified: me!.verified, banned: me!.banned, at: me!.at);
      notifyListeners();
      final mine = await _db.collection('posts').where('uid', isEqualTo: uid).limit(300).get();
      final batch = _db.batch();
      for (final d in mine.docs) {
        batch.update(d.reference, {'name': n});
      }
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// «احذف حسابي»: his page, his number, what he published, then the sign-in itself.
  Future<bool> deleteAccount() async {
    if (!signedIn) return false;
    final id = uid, pid = me?.pid ?? '';
    Future<void> tryIt(Future<void> Function() job) async {
      try {
        await job();
      } catch (_) {}
    }

    await tryIt(() async {
      final q = await _db.collection('posts').where('uid', isEqualTo: id).limit(300).get();
      for (final d in q.docs) {
        await d.reference.delete();
      }
    });
    if (pid.isNotEmpty) await tryIt(() => _db.collection('pids').doc(pid).delete());
    await tryIt(() => _db.collection('users').doc(id).delete());
    await tryIt(() => FirebaseAuth.instance.currentUser!.delete());
    await signOut();
    return true;
  }

  // ------------------------------------------------------------ profiles

  final Map<String, Profile> _people = {};

  Future<Profile?> profile(String id, {bool fresh = false}) async {
    if (!fresh && _people[id] != null) return _people[id];
    try {
      final d = await _db.collection('users').doc(id).get();
      if (!d.exists) return null;
      return _people[id] = Profile.from(id, d.data()!);
    } catch (_) {
      return _people[id];
    }
  }

  /// The reader with this seven-digit number, if there is one.
  Future<String?> uidOfPid(String pid) async {
    try {
      final d = await _db.collection('pids').doc(pid.trim()).get();
      return d.exists ? '${d.data()!['uid']}' : null;
    } catch (_) {
      return null;
    }
  }

  /// Followers, following, sayings and likes received.
  Future<(int, int, int, int)> counts(String id) async {
    try {
      final u = _db.collection('users').doc(id);
      final r = await Future.wait([
        u.collection('followers').count().get(),
        u.collection('following').count().get(),
        _db.collection('posts').where('uid', isEqualTo: id).aggregate(count(), sum('likes')).get(),
      ]);
      final a = r[0] as AggregateQuerySnapshot, b = r[1] as AggregateQuerySnapshot, c = r[2] as AggregateQuerySnapshot;
      return (a.count ?? 0, b.count ?? 0, c.count ?? 0, (c.getSum('likes') ?? 0).toInt());
    } catch (_) {
      return (0, 0, 0, 0);
    }
  }

  final Set<String> following = {};
  bool _followingLoaded = false;

  Future<void> loadFollowing() async {
    if (!signedIn || _followingLoaded) return;
    try {
      final q = await _db.collection('users').doc(uid).collection('following').limit(500).get();
      following
        ..clear()
        ..addAll(q.docs.map((d) => d.id));
      _followingLoaded = true;
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> setFollow(String other, bool on) async {
    if (!signedIn || other == uid) return false;
    try {
      final a = _db.collection('users').doc(uid).collection('following').doc(other);
      final b = _db.collection('users').doc(other).collection('followers').doc(uid);
      final batch = _db.batch();
      if (on) {
        batch.set(a, {'at': now});
        batch.set(b, {'at': now});
        following.add(other);
      } else {
        batch.delete(a);
        batch.delete(b);
        following.remove(other);
      }
      notifyListeners();
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The people who follow [id] (followers) or whom [id] follows.
  Future<List<Profile>> people(String id, {required bool followers}) async {
    try {
      final q = await _db.collection('users').doc(id).collection(followers ? 'followers' : 'following').limit(200).get();
      final out = <Profile>[];
      for (final d in q.docs) {
        final p = await profile(d.id);
        if (p != null) out.add(p);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  // ------------------------------------------------------------ sayings

  /// Puts a quote on «فوائد القرّاء». Returns null when published, else the reason in Arabic.
  Future<String?> publish({required String text, required int book, required int pg, required String src, required String scholar, required String topic}) async {
    if (!signedIn) return 'ادخل بحسابك لتنشر في «فوائد القرّاء».';
    if (me?.banned == true) return 'أُوقف النشر من حسابك.';
    final t = text.trim();
    if (t.length < 8) return 'النص قصير جدًّا.';
    try {
      await _db.collection('posts').add({
        'uid': uid,
        'name': me?.name ?? 'قارئ',
        'text': t.length > 4000 ? t.substring(0, 4000) : t,
        'book': book,
        'pg': pg,
        'src': src,
        'scholar': scholar,
        'topic': topic,
        'at': now,
        'likes': 0,
      });
      return null;
    } catch (_) {
      return 'تعذّر النشر. تحقّق من الإنترنت.';
    }
  }

  /// The newest sayings of everyone, a page at a time.
  Future<(List<Post>, DocumentSnapshot?)> latest({DocumentSnapshot? after, int n = 20}) async {
    try {
      Query<Doc> q = _db.collection('posts').orderBy('at', descending: true).limit(n);
      if (after != null) q = q.startAfterDocument(after);
      final s = await q.get();
      return ([for (final d in s.docs) Post.from(d.id, d.data())], s.docs.isEmpty ? null : s.docs.last);
    } catch (_) {
      return (<Post>[], null);
    }
  }

  /// The sayings of one reader, newest first.
  Future<List<Post>> of(String id) async {
    try {
      final s = await _db.collection('posts').where('uid', isEqualTo: id).limit(300).get();
      return [for (final d in s.docs) Post.from(d.id, d.data())]..sort((a, b) => b.at.compareTo(a.at));
    } catch (_) {
      return [];
    }
  }

  /// The sayings of the people he follows, newest first.
  Future<List<Post>> ofFollowing() async {
    await loadFollowing();
    final ids = following.toList();
    if (ids.isEmpty) return [];
    final out = <Post>[];
    try {
      for (var i = 0; i < ids.length && i < 300; i += 30) {
        final part = ids.sublist(i, min(i + 30, ids.length));
        final s = await _db.collection('posts').where('uid', whereIn: part).limit(200).get();
        out.addAll([for (final d in s.docs) Post.from(d.id, d.data())]);
      }
    } catch (_) {}
    out.sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  final Set<String> _liked = {};
  bool liked(String postId) => _liked.contains(postId);

  Future<void> checkLiked(List<Post> posts) async {
    if (!signedIn) return;
    for (final p in posts) {
      if (_liked.contains(p.id)) continue;
      try {
        final d = await _db.collection('posts').doc(p.id).collection('likes').doc(uid).get();
        if (d.exists) _liked.add(p.id);
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<bool> like(Post p, bool on) async {
    if (!signedIn) return false;
    if (on == _liked.contains(p.id)) return true;
    final ref = _db.collection('posts').doc(p.id);
    try {
      final batch = _db.batch();
      if (on) {
        batch.set(ref.collection('likes').doc(uid), {'at': now});
      } else {
        batch.delete(ref.collection('likes').doc(uid));
      }
      batch.update(ref, {'likes': FieldValue.increment(on ? 1 : -1)});
      on ? _liked.add(p.id) : _liked.remove(p.id);
      p.likes += on ? 1 : -1;
      notifyListeners();
      await batch.commit();
      return true;
    } catch (_) {
      on ? _liked.remove(p.id) : _liked.add(p.id);
      p.likes -= on ? 1 : -1;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePost(Post p) async {
    try {
      await _db.collection('posts').doc(p.id).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------------------ reports

  /// A reader tells the developer that a saying is wrong or offensive.
  Future<bool> report(Post p, String reason) async {
    if (!signedIn) return false;
    try {
      await _db.collection('reports').add({
        'uid': uid,
        'name': me?.name ?? '',
        'post': p.id,
        'author': p.uid,
        'authorName': p.name,
        'text': p.text.length > 600 ? p.text.substring(0, 600) : p.text,
        'reason': reason,
        'at': now,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The reports, newest first (the developer only).
  Future<List<Doc>> reports() async {
    if (!isDev) return [];
    try {
      final s = await _db.collection('reports').orderBy('at', descending: true).limit(200).get();
      return [for (final d in s.docs) {...d.data(), 'id': d.id}];
    } catch (_) {
      return [];
    }
  }

  Future<void> closeReport(String id) async {
    try {
      await _db.collection('reports').doc(id).delete();
    } catch (_) {}
  }

  /// Deletes a saying by its id (the developer, from a report).
  Future<bool> deletePostId(String id) async {
    try {
      await _db.collection('posts').doc(id).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------------------ the developer

  Future<bool> setVerified(String id, bool on) async {
    if (!isDev) return false;
    try {
      await _db.collection('users').doc(id).update({'verified': on});
      await _db.collection('config').doc('verified').set({'uids': on ? FieldValue.arrayUnion([id]) : FieldValue.arrayRemove([id])}, SetOptions(merge: true));
      on ? verified.add(id) : verified.remove(id);
      _people.remove(id);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setBanned(String id, bool on) async {
    if (!isDev) return false;
    try {
      await _db.collection('users').doc(id).update({'banned': on});
      _people.remove(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------------------ messages to the developer

  Future<List<Msg>> myMessages() async {
    if (!signedIn) return [];
    try {
      final s = await _db.collection('msgs').where('uid', isEqualTo: uid).limit(100).get();
      return [for (final d in s.docs) Msg.from(d.id, d.data())]..sort((a, b) => b.at.compareTo(a.at));
    } catch (_) {
      return [];
    }
  }

  Future<List<Msg>> inbox() async {
    if (!isDev) return [];
    try {
      final s = await _db.collection('msgs').orderBy('at', descending: true).limit(200).get();
      return [for (final d in s.docs) Msg.from(d.id, d.data())];
    } catch (_) {
      return [];
    }
  }

  /// How many messages he may still send today.
  Future<int> messagesLeft() async {
    final mine = await myMessages();
    final start = DateTime.now();
    final day = DateTime(start.year, start.month, start.day).millisecondsSinceEpoch;
    return max(0, dailyMessages - mine.where((m) => m.at >= day).length);
  }

  Future<String?> sendMessage(String text) async {
    if (!signedIn) return 'ادخل بحسابك أولًا.';
    final t = text.trim();
    if (t.isEmpty) return 'اكتب رسالتك.';
    if (await messagesLeft() <= 0) return 'بلغتَ ثلاث رسائل اليوم، وتعود غدًا بإذن الله.';
    try {
      await _db.collection('msgs').add({'uid': uid, 'name': me?.name ?? '', 'pid': me?.pid ?? '', 'text': t.length > 2000 ? t.substring(0, 2000) : t, 'reply': '', 'at': now});
      return null;
    } catch (_) {
      return 'تعذّر الإرسال. تحقّق من الإنترنت.';
    }
  }

  Future<bool> reply(Msg m, String text) async {
    if (!isDev) return false;
    try {
      await _db.collection('msgs').doc(m.id).update({'reply': text.trim()});
      return true;
    } catch (_) {
      return false;
    }
  }
}
