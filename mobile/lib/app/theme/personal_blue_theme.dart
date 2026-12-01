import 'dart:ui' as ui;

import 'package:flutter/material.dart';

abstract final class PersonalAppColors {
  static const lightCanvas = Color(0xfff2f7ff);
  static const pureWhite = Color(0xffffffff);
  static const iceGlow = Color(0xffd7ebff);
  static const skyBlue = Color(0xff8fbaff);
  static const cobaltEdge = Color(0xff3c72cb);
  static const activePillWash = Color(0xffb0ceff);
  static const inkNavy = Color(0xff142847);
  static const inkMuted = Color(0xff4d6381);
  static const nightCanvas = Color(0xff0c1930);
  static const nightSurface = Color(0xff142641);
  static const nightInk = Color(0xffeff6ff);
  static const nightMuted = Color(0xffbbcde6);
  static const nightLine = Color(0xff334c6e);
  static const blueShadow = Color(0xff2856a2);
}

/// The blue light behind the glass is static and repaints only on resize.
class AmbientBlueBackdrop extends StatelessWidget {
  const AmbientBlueBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: Builder(
          builder: (context) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return ColoredBox(
              color: dark
                  ? PersonalAppColors.nightCanvas
                  : PersonalAppColors.lightCanvas,
              child: CustomPaint(painter: _BlueMesh(dark)),
            );
          },
        ),
      ),
      child,
    ],
  );
}

class _BlueMesh extends CustomPainter {
  const _BlueMesh(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    void bloom(Offset center, double radius, Color color, double opacity) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    bloom(
      Offset(size.width * .84, size.height * .14),
      size.width * .65,
      PersonalAppColors.iceGlow,
      dark ? .08 : .78,
    );
    bloom(
      Offset(size.width * .52, size.height * .89),
      size.width * .85,
      PersonalAppColors.skyBlue,
      dark ? .09 : .34,
    );
  }

  @override
  bool shouldRepaint(covariant _BlueMesh oldDelegate) =>
      dark != oldDelegate.dark;
}

/// A bounded blur with a solid high-contrast fallback for glass surfaces.
class BlueGlass extends StatelessWidget {
  const BlueGlass({
    super.key,
    required this.radius,
    required this.child,
    this.blur = 22,
    this.padding = EdgeInsets.zero,
  });
  final double radius, blur;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final solid = MediaQuery.highContrastOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glassTop = dark
        ? const Color(0xff1c3455)
        : PersonalAppColors.pureWhite;
    final glassBottom = dark
        ? PersonalAppColors.nightSurface
        : const Color(0xffedf5ff);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            glassTop.withValues(
              alpha: solid
                  ? 1
                  : dark
                  ? .94
                  : .86,
            ),
            glassBottom.withValues(
              alpha: solid
                  ? 1
                  : dark
                  ? .90
                  : .74,
            ),
          ],
        ),
        border: Border.all(
          color: dark
              ? PersonalAppColors.nightLine
              : PersonalAppColors.pureWhite.withValues(alpha: .92),
          width: 1.2,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: PersonalAppColors.blueShadow.withValues(
              alpha: dark ? .08 : .16,
            ),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          const BoxShadow(
            color: Color(0x0a142847),
            blurRadius: 7,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: solid
            ? surface
            : BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: surface,
              ),
      ),
    );
  }
}
