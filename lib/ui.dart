import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'kit.dart';
export 'kit.dart';

/// Colours of «مكتبة العلماء السلفية»: warm paper, deep blue and gold.
class C {
  static bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color bg(BuildContext c) => dark(c) ? const Color(0xFF0C1421) : const Color(0xFFF6F3EC);
  static Color card(BuildContext c) => dark(c) ? const Color(0xFF15203A) : const Color(0xFFFFFDF8);
  static Color line(BuildContext c) => dark(c) ? const Color(0xFF2A3A57) : const Color(0xFFE4DCCB);
  static Color ink(BuildContext c) => dark(c) ? const Color(0xFFEAE4D8) : const Color(0xFF1C1F1D);
  static Color muted(BuildContext c) => dark(c) ? const Color(0xFF9AA39E) : const Color(0xFF75736C);
  static Color accent(BuildContext c) => dark(c) ? const Color(0xFF8FBDE8) : const Color(0xFF23466E);
  static Color gold(BuildContext c) => dark(c) ? const Color(0xFFD9B970) : const Color(0xFFA9832F);
  static Color soft(BuildContext c) => dark(c) ? const Color(0xFF1E2C47) : const Color(0xFFE9E3D4);
}

const green = Color(0xFF23466E);
const gold = Color(0xFFA9832F);
const bookFont = 'Amiri';
const uiFont = 'Tajawal';


ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final accent = dark ? const Color(0xFF8FBDE8) : green;
  final bg = dark ? const Color(0xFF0C1421) : const Color(0xFFF6F3EC);
  final card = dark ? const Color(0xFF15203A) : const Color(0xFFFFFDF8);
  final ink = dark ? const Color(0xFFEAE4D8) : const Color(0xFF1C1F1D);
  final muted = dark ? const Color(0xFF9AA39E) : const Color(0xFF75736C);
  return ThemeData(
    brightness: b,
    useMaterial3: true,
    fontFamily: uiFont,
    scaffoldBackgroundColor: bg,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    }),
    colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: b, surface: card, primary: accent),
    textSelectionTheme: TextSelectionThemeData(cursorColor: accent, selectionHandleColor: accent),
    // one round glass arrow takes every page back
    actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (c) => const CrystalBack()),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: uiFont, fontSize: 19, fontWeight: FontWeight.w700, color: ink),
    ),
    textTheme: (dark ? Typography.material2021().white : Typography.material2021().black)
        .apply(fontFamily: uiFont, bodyColor: ink, displayColor: ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? Colors.white.withValues(alpha: 0.07) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: dark ? Colors.white10 : const Color(0x14000000))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: accent, width: 1.4)),
      hintStyle: TextStyle(color: muted.withValues(alpha: 0.8), fontWeight: FontWeight.w500),
      labelStyle: TextStyle(color: muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: dark ? const Color(0xFF0C1421) : Colors.white,
            elevation: 0,
            minimumSize: const Size(64, 48),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: uiFont, fontWeight: FontWeight.w700, fontSize: 15))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            foregroundColor: accent,
            minimumSize: const Size(64, 48),
            shape: const StadiumBorder(),
            side: BorderSide(color: accent.withValues(alpha: 0.35)),
            textStyle: const TextStyle(fontFamily: uiFont, fontWeight: FontWeight.w700, fontSize: 15))),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            foregroundColor: accent,
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: uiFont, fontWeight: FontWeight.w600, fontSize: 15))),
    // the iPhone's own switch: a white knob on green
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      thumbIcon: const WidgetStatePropertyAll(Icon(Icons.circle, color: Colors.transparent)),
      trackColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? const Color(0xFF34C759) : (dark ? Colors.white24 : const Color(0xFFE3E3E8))),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        surfaceTintColor: Colors.transparent,
        backgroundColor: card,
        titleTextStyle: TextStyle(fontFamily: uiFont, fontSize: 18, fontWeight: FontWeight.w700, color: ink)),
    bottomSheetTheme: BottomSheetThemeData(
        surfaceTintColor: Colors.transparent,
        backgroundColor: bg,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30)))),
    popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: Colors.black38,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: TextStyle(fontFamily: uiFont, fontSize: 15.5, fontWeight: FontWeight.w500, color: ink)),
    cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: dark ? const Color(0xFF2A3A57) : const Color(0xB3E4DCCB)))),
    dividerTheme: DividerThemeData(color: dark ? Colors.white10 : const Color(0x14000000), thickness: 1),
    listTileTheme: ListTileThemeData(iconColor: accent),
    chipTheme: ChipThemeData(shape: const StadiumBorder(), side: BorderSide(color: dark ? Colors.white12 : const Color(0x1F000000))),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: green,
      contentTextStyle: TextStyle(fontFamily: uiFont, color: Colors.white, fontSize: 15),
    ),
  );
}

/// Numbers and their counted nouns. Digits are written 1 2 3 everywhere in the app.
class Ar {
  static String num(Object n) => n.toString();

  static String books(int n) {
    if (n == 1) return 'كتاب واحد';
    if (n == 2) return 'كتابان';
    if (n >= 3 && n <= 10) return '${num(n)} كتب';
    return '${num(n)} كتابًا';
  }

  static String pages(int n) {
    if (n == 1) return 'صفحة واحدة';
    if (n == 2) return 'صفحتان';
    if (n >= 3 && n <= 10) return '${num(n)} صفحات';
    return '${num(n)} صفحة';
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;
  const SectionTitle(this.title, {super.key, this.onMore});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
      child: Row(children: [
        Expanded(child: Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: C.ink(context)))),
        if (onMore != null)
          InkWell(
            onTap: onMore,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('المزيد', style: TextStyle(fontSize: 16, color: C.accent(context))),
                Icon(Icons.chevron_left_rounded, color: C.accent(context), size: 22),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// A soft rounded card with a thin border.
class SoftCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color? color;
  const SoftCard({super.key, required this.child, this.onTap, this.onLongPress, this.padding = const EdgeInsets.all(16), this.margin = EdgeInsets.zero, this.color});
  @override
  Widget build(BuildContext context) {
    final dark = C.dark(context);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: dark ? null : const [BoxShadow(color: Color(0x0F1B2A44), blurRadius: 16, offset: Offset(0, 5))],
      ),
      child: Material(
        color: color ?? C.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: C.line(context).withValues(alpha: dark ? 1 : 0.7))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, onLongPress: onLongPress, child: Padding(padding: padding, child: child)),
      ),
    );
    return Padding(padding: margin, child: onTap == null ? card : Pulse(low: 0.97, child: card));
  }
}

class RoundIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const RoundIcon(this.icon, {super.key, this.size = 48, this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: C.soft(context), shape: BoxShape.circle),
      child: Icon(icon, color: color ?? C.accent(context), size: size * 0.5),
    );
  }
}

/// The scholar's round mark: the first letter of his short name in gold.
class ScholarMark extends StatelessWidget {
  final String name;
  final double size;
  const ScholarMark(this.name, {super.key, this.size = 52});
  @override
  Widget build(BuildContext context) {
    var n = name.replaceFirst(RegExp(r'^(ابن|الشيخ|الإمام)\s+'), '');
    n = n.replaceFirst(RegExp(r'^ال'), '');
    final letter = n.isEmpty ? '؟' : n.substring(0, 1);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [Color(0xFF23466E), Color(0xFF2F5F94)], begin: Alignment.topRight, end: Alignment.bottomLeft),
        border: Border.all(color: C.gold(context), width: 1.4),
      ),
      child: Text(letter, style: TextStyle(fontFamily: bookFont, fontSize: size * 0.46, color: const Color(0xFFF1DFA8), fontWeight: FontWeight.w700, height: 1.25)),
    );
  }
}

class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyNote(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 56),
      child: Column(children: [
        RoundIcon(icon, size: 68),
        const SizedBox(height: 16),
        Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: C.muted(context), height: 1.6)),
      ]),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final Color? color;
  const Tag(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: (color ?? C.muted(context)).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 12.5, color: color ?? C.muted(context), fontWeight: FontWeight.w500)),
      );
}

/// Approximate Hijri date (arithmetic calendar).
class Hijri {
  static const months = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];
  static const weekdays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

  static String today() {
    final d = DateTime.now();
    final a = (14 - d.month) ~/ 12;
    final y = d.year + 4800 - a;
    final m = d.month + 12 * a - 3;
    final jd = d.day + (153 * m + 2) ~/ 5 + 365 * y + y ~/ 4 - y ~/ 100 + y ~/ 400 - 32045;
    var l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
    final hm = (24 * l) ~/ 709;
    final hd = l - (709 * hm) ~/ 24;
    final hy = 30 * n + j - 30;
    return '${weekdays[d.weekday - 1]} · ${Ar.num(hd)} ${months[(hm - 1).clamp(0, 11)]} ${Ar.num(hy)} هـ';
  }
}


/// The tones of the app's sections: each group of tools keeps its own colour.
class Tone {
  static const blue = Color(0xFF2F5F94);
  static const gold = Color(0xFFB07A2A);
  static const green = Color(0xFF2F6F5E);
  static const plum = Color(0xFF7E3B6B);
  static const teal = Color(0xFF2C7A86);
  static const brick = Color(0xFFA4553A);
}

/// A coloured round mark with a white icon and a soft light on it.
class ToneIcon extends StatelessWidget {
  final IconData icon;
  final Color tone;
  final double size;
  const ToneIcon(this.icon, this.tone, {super.key, this.size = 46});
  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [hsl.withLightness((hsl.lightness + 0.10).clamp(0.0, 1.0)).toColor(), tone],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: size > 50 ? 2.5 : 1.5),
        boxShadow: [BoxShadow(color: tone.withValues(alpha: 0.30), blurRadius: size * 0.3, offset: Offset(0, size * 0.08))],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.48),
    );
  }
}

/// A big living card: its colour drifts slowly from one corner to the other.
class Door extends StatefulWidget {
  final IconData icon;
  final String title, line, note;
  final Color tone;
  final VoidCallback onTap;
  final Widget? art;
  const Door({super.key, required this.icon, required this.title, required this.line, this.note = '', required this.tone, required this.onTap, this.art});
  @override
  State<Door> createState() => _DoorState();
}

class _DoorState extends State<Door> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = C.dark(context);
    final face = C.card(context);
    final tone = widget.tone;
    final hsl = HSLColor.fromColor(tone);
    return Pulse(
      low: 0.97,
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          height: 196,
          child: Stack(children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final a = _c.value * 2 * math.pi;
                    final near = hsl.withHue((hsl.hue + 20 * math.sin(a)) % 360).toColor();
                    final far = hsl.withHue((hsl.hue - 16 * math.sin(a + 1.3)) % 360).toColor();
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          begin: Alignment(0.95 * math.cos(a), -1),
                          end: Alignment(-0.95 * math.cos(a), 1),
                          stops: [0, 0.34 + 0.06 * math.sin(a), 0.72, 1],
                          colors: [
                            Color.alphaBlend(near.withValues(alpha: dark ? 0.30 : 0.16), face),
                            face,
                            face,
                            Color.alphaBlend(far.withValues(alpha: dark ? 0.20 : 0.11), face),
                          ],
                        ),
                        border: Border.all(color: dark ? Colors.white10 : tone.withValues(alpha: 0.16)),
                        boxShadow: dark ? null : const [BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 6))],
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
              child: Column(children: [
                widget.art ?? ToneIcon(widget.icon, tone, size: 64),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(widget.title, maxLines: 1, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.4, color: C.ink(context))),
                ),
                Text(widget.line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.6, color: dark ? Color.lerp(tone, Colors.white, 0.5) : tone)),
                const Spacer(),
                Text(widget.note,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, height: 1.5, color: C.muted(context))),
              ]),
            ),
            ),
          ]),
        ),
      ),
    );
  }
}
