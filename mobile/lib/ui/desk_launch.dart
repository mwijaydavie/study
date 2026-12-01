import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design.dart';
import 'desk_motion.dart';

/// Continue Android's branded launch surface while the bundled data opens.
/// Mount the workspace as soon as it's ready; the fade never gates input.
class DeskLaunchStage extends StatelessWidget {
  const DeskLaunchStage({super.key, this.ready, this.failed = false});

  final Widget? ready;
  final bool failed;

  static Widget _transition(Widget child, Animation<double> animation) =>
      _LaunchFade(animation: animation, child: child);

  static Widget _layout(Widget? current, List<Widget> outgoing) => Stack(
    fit: StackFit.expand,
    children: [
      for (final child in outgoing)
        IgnorePointer(
          key: child.key,
          child: ExcludeSemantics(child: child),
        ),
      if (current != null) current,
    ],
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: ready != null
        ? deskSystemBars(context)
        : SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.light,
          ),
    child: ColoredBox(
      color: ready == null
          ? DeskColors.launchSurface
          : context.deskColor(DeskColors.paper),
      child: AnimatedSwitcher(
        duration: DeskMotion.durationOf(context, DeskMotion.launch),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: _transition,
        layoutBuilder: _layout,
        child: ready ?? _DeskSplash(failed: failed),
      ),
    ),
  );
}

class _LaunchFade extends StatelessWidget {
  const _LaunchFade({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: MediaQuery.disableAnimationsOf(context)
        ? kAlwaysCompleteAnimation
        : animation,
    child: child,
  );
}

class _DeskSplash extends StatelessWidget {
  const _DeskSplash({required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    // Without a Material/default style, the launch route inherits Flutter's
    // fallback TextStyle (double yellow underline and a monospace font).
    textStyle: const TextStyle(
      inherit: false,
      fontFamily: 'PlusJakartaSans',
      color: DeskColors.launchInk,
      decoration: TextDecoration.none,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          key: Key('blue-launch-backdrop'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                DeskColors.launchSurface,
                Color(0xff1c4284),
                Color(0xff10274e),
              ],
              stops: [0, .46, 1],
            ),
          ),
        ),
        const _LaunchHorizon(),
        _lockup(context),
      ],
    ),
  );

  Widget _lockup(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: DeskColors.launchTile,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    size: 36,
                    color: DeskColors.launchBook,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              DeskReveal(
                duration: DeskMotion.quick,
                distance: 4,
                child: Column(
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'StudyDesk',
                        style: deskType(
                          context,
                          35,
                          weight: FontWeight.w800,
                          color: DeskColors.launchInk,
                          spacing: -1.5,
                          height: 1.12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      key: const Key('opening-workspace'),
                      liveRegion: true,
                      child: Text(
                        failed
                            ? 'Couldn’t load the bundled StudyDesk files. Rebuild with the matching offline assets.'
                            : 'Karibu, Mwijay',
                        textAlign: TextAlign.center,
                        style: deskType(
                          context,
                          13,
                          color: DeskColors.launchLabel,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _LaunchHorizon extends StatelessWidget {
  const _LaunchHorizon();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Align(
      alignment: Alignment.topCenter,
      child: FractionallySizedBox(
        heightFactor: .64,
        widthFactor: 1,
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.white, Colors.transparent],
            stops: [0, .28, 1],
          ).createShader(bounds),
          child: Opacity(
            opacity: .46,
            child: Image.asset(
              'assets/art/launch-horizon.webp',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ),
  );
}
