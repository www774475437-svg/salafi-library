import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show BrowserContextMenu;

import 'catalog.dart';
import 'fawaid.dart';
import 'masail.dart';
import 'screens/home.dart';
import 'screens/readers.dart' show ReadersFawaidScreen;
import 'cloud.dart';
import 'screens/library.dart';
import 'screens/search.dart';
import 'screens/settings.dart';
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
  await Fawaid.load();
  Fawaid.feedWidget();
  Store.i.scheduleReviewReminder();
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

class Shell extends StatelessWidget {
  const Shell({super.key});

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
    (Icons.search_rounded, Icons.manage_search_rounded, 'البحث'),
    (Icons.bookmarks_outlined, Icons.bookmarks_rounded, 'مكتبتي'),
    (Icons.settings_outlined, Icons.settings_rounded, 'الإعدادات'),
  ];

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
          body: Stack(fit: StackFit.expand, children: [
            for (final (i, page) in const [HomeScreen(), SearchScreen(), LibraryScreen(), SettingsScreen()].indexed) _TabLayer(active: i == tab, child: page),
          ]),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: SizedBox(
              height: 74,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(top: 8, child: Glass(radius: 33, child: _Bar(tab: tab, tabs: _tabs))),
                // the readers' sayings in the middle, raised a little out of the bar
                Align(
                  alignment: Alignment.topCenter,
                  child: Transform.translate(
                    offset: const Offset(0, -10),
                    child: Pulse(
                      low: 0.9,
                      child: GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReadersFawaidScreen())),
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A6FA8), Color(0xFF1E3F66)]),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 3),
                            boxShadow: [BoxShadow(color: const Color(0xFF23466E).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
                          ),
                          child: const Icon(Icons.forum_rounded, color: Colors.white, size: 26),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}


/// The four places of the bar, with a lens that slides to the chosen one.
class _Bar extends StatelessWidget {
  final int tab;
  final List<(IconData, IconData, String)> tabs;
  const _Bar({required this.tab, required this.tabs});

  @override
  Widget build(BuildContext context) {
    // five equal slots: the middle one is left for the raised button
    const slots = [0, 1, 3, 4];
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth / 5;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final at = slots[tab] * w;
      return Stack(children: [
        AnimatedPositioned(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          top: 6,
          bottom: 6,
          left: rtl ? null : at + 6,
          right: rtl ? at + 6 : null,
          width: w - 12,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: C.accent(context).withValues(alpha: C.dark(context) ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
        Row(children: [
          for (var s = 0; s < 5; s++)
            Expanded(
              child: s == 2
                  ? const SizedBox()
                  : () {
                      final i = slots.indexOf(s);
                      final on = tab == i;
                      final ink = on ? C.accent(context) : C.muted(context);
                      return InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => shellTab.value = i,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          AnimatedScale(
                            scale: on ? 1.12 : 1,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutBack,
                            child: Icon(on ? tabs[i].$2 : tabs[i].$1, color: ink, size: 24),
                          ),
                          const SizedBox(height: 3),
                          Text(tabs[i].$3, style: TextStyle(fontSize: 11.5, fontWeight: on ? FontWeight.w800 : FontWeight.w500, color: ink)),
                        ]),
                      );
                    }(),
            ),
        ]),
      ]);
    });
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
