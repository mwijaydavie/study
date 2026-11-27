import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/theme/personal_yellow_theme.dart';
import 'study_data.dart';
import 'ui/desk_motion.dart';

abstract final class DeskColors {
  static const ink = PersonalAppColors.inkObsidian;
  static const muted = PersonalAppColors.inkMuted;
  static const paper = PersonalAppColors.canvasWhite;
  // Match Android's studydesk_launch_surface for a continuous first frame.
  static const launchSurface = Color(0xfffaf9f6);
  static const launchTile = Color(0xffeeebe5);
  static const launchInk = Color(0xff28252b);
  static const brand = Color(0xff865b10);
  static const softPaper = Color(0xfffffcf3);
  static const line = Color(0xffeee6d6);
  static const gold = Color(0xffffe7a6);
  static const goldEdge = Color(0xffecc66b);
  static const midnight = Color(0xff242438);
  static const white = PersonalAppColors.pureWhite;
}

SystemUiOverlayStyle _systemBars(Brightness brightness) =>
    (brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
        );

SystemUiOverlayStyle deskSystemBars(BuildContext context) =>
    _systemBars(Theme.of(context).brightness);

const violet = (surface: Color(0xffeee7ff), ink: Color(0xff594199));
const green = (surface: Color(0xffe3f2ea), ink: Color(0xff2f664b));
const blue = (surface: Color(0xffe4effe), ink: Color(0xff2f528a));
const peach = (surface: Color(0xffffecda), ink: Color(0xff8d4d23));
const gold = (surface: Color(0xffffefd0), ink: Color(0xff745015));

// Resolve semantic swatches at the widget, rather than recoloring images or
// the solar orb. Light and night palettes are independent of saved content.
final _nightPalette = <Color, Color>{
  DeskColors.ink: PersonalAppColors.nightInk,
  DeskColors.muted: PersonalAppColors.nightMuted,
  DeskColors.paper: PersonalAppColors.nightCanvas,
  DeskColors.white: PersonalAppColors.nightSurface,
  DeskColors.line: PersonalAppColors.nightLine,
  DeskColors.launchSurface: PersonalAppColors.nightCanvas,
  DeskColors.launchTile: const Color(0xff29262d),
  DeskColors.launchInk: PersonalAppColors.nightInk,
  DeskColors.brand: const Color(0xffffd874),
  DeskColors.softPaper: const Color(0xff25221d),
  DeskColors.gold: const Color(0xff40351f),
  DeskColors.goldEdge: const Color(0xffa38446),
  violet.surface: const Color(0xff332941),
  violet.ink: const Color(0xffdfcaff),
  green.surface: const Color(0xff203a31),
  green.ink: const Color(0xffa7e9c4),
  blue.surface: const Color(0xff233449),
  blue.ink: const Color(0xffb7d6ff),
  peach.surface: const Color(0xff422e26),
  peach.ink: const Color(0xffffc49e),
  gold.surface: const Color(0xff42341d),
  gold.ink: const Color(0xffffd484),
};

extension DeskPalette on BuildContext {
  bool get deskDark => Theme.of(this).brightness == Brightness.dark;
  Color deskColor(Color swatch) =>
      deskDark ? _nightPalette[swatch] ?? swatch : swatch;
}

TextStyle deskType(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w600,
  Color color = DeskColors.ink,
  double? height,
  double? spacing,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  fontVariations: [FontVariation.weight(weight.value.toDouble())],
  color: context.deskColor(color),
  height: height,
  letterSpacing: spacing,
);

ThemeData deskTheme({Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  Color pick(Color swatch) => dark ? _nightPalette[swatch] ?? swatch : swatch;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: DeskColors.goldEdge,
        brightness: brightness,
      ).copyWith(
        surface: pick(DeskColors.white),
        primary: dark ? const Color(0xffffd484) : DeskColors.midnight,
        onPrimary: dark ? const Color(0xff2e220d) : Colors.white,
        onSurface: pick(DeskColors.ink),
        onSurfaceVariant: pick(DeskColors.muted),
        outline: pick(DeskColors.muted),
        outlineVariant: pick(DeskColors.line),
        secondaryContainer: pick(gold.surface),
        onSecondaryContainer: pick(gold.ink),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: pick(DeskColors.paper),
    dividerColor: pick(DeskColors.line),
    appBarTheme: AppBarTheme(
      backgroundColor: pick(DeskColors.paper),
      foregroundColor: scheme.onSurface,
      systemOverlayStyle: _systemBars(brightness),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xffeee6d6) : DeskColors.midnight,
      contentTextStyle: TextStyle(color: dark ? DeskColors.ink : Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class DeskPage extends StatelessWidget {
  const DeskPage({super.key, required this.clock, required this.children});
  final CampusClock clock;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      MediaQuery.sizeOf(context).width < 345 ? 12 : 16,
      16,
      MediaQuery.sizeOf(context).width < 345 ? 12 : 16,
      8 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...children,
            const SizedBox(height: 22),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 5,
                spacing: 14,
                children: [
                  Text(
                    'StudyDesk · Mwijay’s workspace',
                    style: deskType(context, 10, color: DeskColors.muted),
                  ),
                  Text(
                    '${clock.dateLabel} · EAT (UTC+3)',
                    style: deskType(context, 10, color: DeskColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class DeskHero extends StatelessWidget {
  const DeskHero({
    super.key,
    required this.title,
    required this.caption,
    required this.subtitle,
    required this.meta,
    required this.icon,
    this.art = false,
    this.background = DeskColors.gold,
    this.accent = DeskColors.brand,
  });
  final String title;
  final String caption;
  final String subtitle;
  final String meta;
  final IconData icon;
  final bool art;
  final Color background;
  final Color accent;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final roomy = box.maxWidth > 600;
      final compact = box.maxWidth < 320;
      final showArt =
          box.maxWidth >= 275 &&
          MediaQuery.textScalerOf(context).scale(13) < 20;
      final artWidth = roomy
          ? 220.0
          : (box.maxWidth * .33).clamp(88.0, 162.0).toDouble();
      final titleSize = roomy
          ? 49.0
          : (box.maxWidth * .093).clamp(26.5, 38.0).toDouble();
      return DecoratedBox(
        decoration: BoxDecoration(
          color: context.deskColor(background),
          gradient: art && !context.deskDark
              ? const LinearGradient(
                  colors: [Color(0xffffedb8), Color(0xffffdf93)],
                )
              : null,
          border: Border.all(
            color: context.deskColor(accent).withValues(alpha: .19),
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              if (showArt)
                Positioned(
                  right: roomy ? 42 : 3,
                  top: 0,
                  bottom: 0,
                  width: artWidth,
                  child: ExcludeSemantics(
                    child: Center(
                      child: art
                          ? Image.asset(
                              'assets/art/planner.webp',
                              fit: BoxFit.contain,
                            )
                          : Container(
                              width: artWidth * .74,
                              height: artWidth * .74,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context
                                    .deskColor(accent)
                                    .withValues(alpha: .08),
                                border: Border.all(
                                  color: context
                                      .deskColor(accent)
                                      .withValues(alpha: .19),
                                ),
                              ),
                              child: Icon(
                                icon,
                                size: artWidth * .48,
                                color: context
                                    .deskColor(accent)
                                    .withValues(alpha: .78),
                              ),
                            ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  roomy
                      ? 32
                      : compact
                      ? 14
                      : 18,
                  roomy
                      ? 25
                      : compact
                      ? 13
                      : 17,
                  showArt ? artWidth + (roomy ? 45 : 3) : 16,
                  roomy
                      ? 26
                      : compact
                      ? 13
                      : 17,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Pill(
                      caption,
                      icon: icon,
                      background: context.deskDark
                          ? DeskColors.white
                          : Colors.white.withValues(alpha: .58),
                      color: DeskColors.ink,
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          text: title,
                          style: deskType(
                            context,
                            titleSize,
                            weight: FontWeight.w800,
                            height: 1.11,
                            spacing: -1.7,
                          ),
                          children: [
                            TextSpan(
                              text: '.',
                              style: TextStyle(
                                color: context.deskColor(accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: deskType(
                        context,
                        12,
                        color: DeskColors.ink,
                        height: 1.40,
                      ),
                    ),
                    const SizedBox(height: 12),
                    MetaLabel(
                      Icons.calendar_today_outlined,
                      meta,
                      size: 11,
                      color: accent,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class DeskCard extends StatelessWidget {
  const DeskCard({
    super.key,
    required this.child,
    this.onTap,
    this.color = DeskColors.white,
    this.border = DeskColors.line,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color border;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: context.deskColor(color),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: context.deskColor(border)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, this.subtitle, {super.key});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: deskType(context, 22, weight: FontWeight.w800, spacing: -.7),
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: deskType(context, 11.5, color: DeskColors.muted, height: 1.35),
      ),
    ],
  );
}

class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.icon,
    this.background = DeskColors.gold,
    this.color = DeskColors.ink,
  });
  final String text;
  final IconData? icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.deskColor(background),
      borderRadius: BorderRadius.circular(25),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: context.deskColor(color)),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              style: deskType(
                context,
                9.5,
                color: color,
                weight: FontWeight.w800,
                spacing: .25,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class MetaLabel extends StatelessWidget {
  const MetaLabel(
    this.icon,
    this.text, {
    super.key,
    this.color = DeskColors.muted,
    this.size = 11,
  });
  final IconData icon;
  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: context.deskColor(color)),
      const SizedBox(width: 5),
      Flexible(
        child: Text(text, style: deskType(context, size, color: color)),
      ),
    ],
  );
}

class DeskGlyph extends StatelessWidget {
  const DeskGlyph(this.icon, {super.key, this.tones = violet, this.size = 36});
  final IconData icon;
  final ({Color ink, Color surface}) tones;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: context.deskColor(tones.surface),
      borderRadius: BorderRadius.circular(11),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: size * .53, color: context.deskColor(tones.ink)),
  );
}

({Color ink, Color surface}) courseTone(String? tone) => switch (tone) {
  'blue' => blue,
  'green' => green,
  'violet' => violet,
  _ => peach,
};

IconData courseIcon(String? code) => switch (code) {
  'CS243' => Icons.laptop_mac_outlined,
  'IS274' => Icons.code_rounded,
  'IS264' => Icons.storage_rounded,
  'ST119' => Icons.calculate_outlined,
  'IS237' || 'networking' => Icons.hub_outlined,
  'FN200' => Icons.account_balance_outlined,
  'tools' => Icons.folder_outlined,
  'simplex' => Icons.calculate_outlined,
  _ => Icons.church_outlined,
};

Future<void> deskSheet(
  BuildContext context, {
  required String label,
  required String title,
  required List<Widget> children,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  sheetAnimationStyle: DeskMotion.sheetOf(context),
  backgroundColor: context.deskColor(DeskColors.white),
  builder: (sheet) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheet).height * .80,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    style: deskType(
                      context,
                      10,
                      color: violet.ink,
                      spacing: 1.1,
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(sheet).pop(),
                ),
              ],
            ),
            Text(
              title,
              style: deskType(
                context,
                24,
                weight: FontWeight.w800,
                spacing: -.7,
              ),
            ),
            const SizedBox(height: 13),
            ...children,
          ],
        ),
      ),
    ),
  ),
);
