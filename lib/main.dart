import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show BrowserContextMenu;

import 'catalog.dart';
import 'fawaid.dart';
import 'masail.dart';
import 'screens/extras.dart' show openLastBook;
import 'screens/fawaid.dart' show FawaidScreen;
import 'screens/home.dart';
import 'screens/review.dart' show ReviewScreen;
import 'screens/readers.dart' show ReadersFawaidScreen;
import 'cloud.dart';
import 'screens/library.dart';
import 'screens/search.dart';
import 'screens/settings.dart';
import 'nav.dart';
import 'notify.dart';
import 'store.dart';
import 'turath.dart';
import 'ui.dart';
import 'update.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    Catalog.load(),
    Store.i.load(),
    Turath.loadHosted().timeout(const Duration(seconds: 4), onTimeout: () {}),
  ]);
  if (kIsWeb && !shotsMode) Catalog.keepOnly(Turath.hosted);
  await Fawaid.load();
  Fawaid.feedWidget();
  Notify.init(); // not awaited: the reminders are set a moment after the app opens
  Cloud.i.init(); // accounts and «فوائد القرّاء»; not awaited, the library never waits for the internet
  RemoteConfig.load(); // not awaited: the app opens with what it last knew
  // on the website our own bar handles selected text, not the browser's menu
  if (kIsWeb) await BrowserContextMenu.disableContextMenu();
  runApp(const SalafiLibraryApp());
  Updates.check();
}

final shellTab = ValueNotifier<int>(0);

class SalafiLibraryApp extends StatelessWidget {
  const SalafiLibraryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Store.i,
      builder: (context, _) => MaterialApp(
        title: 'مكتبة العلماء السلفية',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        themeMode: Store.i.mode,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const Shell(),
      ),
    );
  }
}

/// Opens the search in all the books, from the round button beside the bar or from the home page.
void openSearch(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('البحث في الكتب')), body: const SearchScreen())));

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  bool _small = false; // the bar folded into one circle while the page is read downwards

  @override
  void initState() {
    super.initState();
    shellTab.addListener(_opened);
    // a touched alert leads to its place: the book he was reading, the sayings, or the review
    Notify.attach((where) {
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      shellTab.value = 0;
      if (where == 'review') {
        nav.push(MaterialPageRoute(builder: (_) => const ReviewScreen()));
      } else if (where == 'faida') {
        nav.push(MaterialPageRoute(builder: (_) => const FawaidScreen()));
      } else if (where == 'read') {
        openLastBook(context);
      }
    });
  }

  @override
  void dispose() {
    shellTab.removeListener(_opened);
    super.dispose();
  }

  void _opened() {
    if (_small && mounted) setState(() => _small = false);
  }

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n.direction == ScrollDirection.reverse && !_small && n.metrics.pixels > 40) {
      setState(() => _small = true);
    } else if (n.direction == ScrollDirection.forward && _small) {
      setState(() => _small = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: shellTab,
      builder: (context, tab, _) => PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) shellTab.value = 0;
        },
        child: Scaffold(
          extendBody: true,
          body: NotificationListener<UserScrollNotification>(
            onNotification: _onScroll,
            child: Stack(fit: StackFit.expand, children: [
              for (final (i, page) in const [HomeScreen(), ReadersFawaidScreen(), LibraryScreen(), SettingsScreen()].indexed) _TabLayer(active: i == tab, child: page),
            ]),
          ),
          bottomNavigationBar: SafeArea(
            child: NavBar(
              selected: tab,
              collapsed: _small,
              onExpand: () => setState(() => _small = false),
              onTap: (i) => shellTab.value = i,
              onAdd: () => openSearch(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// One page of the bar. All four stay alive (their place and scroll are kept); the chosen one
/// comes forward with a short fade and rise, the others step back and stop listening.
class _TabLayer extends StatelessWidget {
  final bool active;
  final Widget child;
  const _TabLayer({required this.active, required this.child});
  @override
  Widget build(BuildContext context) {
    // the fade itself must keep running when the page steps back, so only the page inside is paused
    return IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: AnimatedSlide(
          offset: active ? Offset.zero : const Offset(0, 0.015),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: Duration(milliseconds: active ? 220 : 120),
            curve: Curves.easeOut,
            child: TickerMode(enabled: active, child: child),
          ),
        ),
      ),
    );
  }
}
