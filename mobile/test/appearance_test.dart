import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studydesk/app/theme/personal_blue_theme.dart';
import 'package:studydesk/design.dart';
import 'package:studydesk/main.dart';
import 'package:studydesk/study_data.dart';
import 'package:studydesk/ui/desk_launch.dart';
import 'package:studydesk/workspace.dart';

import 'support/static_desk_motion.dart';

const _settings = 'studydesk.native.settings.v1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StudyData data;
  setUpAll(() async {
    data = await StudyData.load(rootBundle);
  });

  test(
    'appearance survives restart without changing legacy timetable settings',
    () async {
      SharedPreferences.setMockInitialValues({
        _settings: '{"view":"week","use24Hour":false}',
      });
      final prefs = await SharedPreferences.getInstance();
      final original = Workspace(prefs);
      addTearDown(original.dispose);
      expect(original.themeMode, ThemeMode.light);
      await original.setThemeMode(ThemeMode.dark);
      final next = Workspace(prefs);
      addTearDown(next.dispose);
      expect(next.themeMode, ThemeMode.dark);
      expect(next.use24Hour, false);
      expect(next.defaultView, ScheduleView.week);
      await next.setThemeMode(ThemeMode.system);
      expect(jsonDecode(prefs.getString(_settings)!)['appearance'], 'system');
    },
  );

  testWidgets(
    'launch fills the screen blue in both themes and uses undecorated text',
    (tester) async {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance();
        final y = b.computeLuminance();
        return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
      }

      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: deskTheme(brightness: brightness),
            home: const DeskLaunchStage(),
          ),
        );
        await tester.pumpAndSettle();
        final splash = find.byType(DeskLaunchStage);
        final field = find.byKey(const Key('blue-launch-backdrop'));
        expect(tester.getSize(field), tester.getSize(splash));
        final gradient =
            (tester.widget<DecoratedBox>(field).decoration as BoxDecoration)
                    .gradient
                as LinearGradient;
        expect(gradient.colors.first, DeskColors.launchSurface);
        for (final shade in gradient.colors) {
          expect(shade.b, greaterThan(shade.g));
          expect(shade.g, greaterThan(shade.r));
          expect(contrast(DeskColors.launchLabel, shade), greaterThan(4.5));
        }
        for (final caption in ['StudyDesk', 'Karibu, Mwijay']) {
          final text = tester.widget<RichText>(
            find.descendant(
              of: find.text(caption),
              matching: find.byType(RichText),
            ),
          );
          expect(text.text.style?.fontFamily, 'PlusJakartaSans');
          expect(text.text.style?.decoration, TextDecoration.none);
        }
        final bars = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find
              .descendant(
                of: splash,
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              )
              .first,
        );
        expect(bars.value.statusBarIconBrightness, Brightness.light);
        expect(bars.value.systemNavigationBarIconBrightness, Brightness.light);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Home hero, dock and controls use blue in Light and Dark', (
    tester,
  ) async {
    final workspace = Workspace(null);
    addTearDown(workspace.dispose);
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: deskTheme(brightness: brightness),
          builder: staticDeskMotion,
          home: DeskHome(
            data: data,
            workspace: workspace,
            now: () => DateTime.utc(2026, 11, 19, 5),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final hero = find.byKey(const Key('home-blue-hero'));
      final colors =
          (tester.widget<DecoratedBox>(hero).decoration as BoxDecoration)
              .gradient!;
      final home = find.byKey(const Key('nav-home'));
      final pill = tester.widget<AnimatedContainer>(
        find
            .descendant(of: home, matching: find.byType(AnimatedContainer))
            .first,
      );
      final selection = (pill.decoration as BoxDecoration).gradient!;
      final context = tester.element(hero);
      final theme = Theme.of(context);
      expect(find.byType(AmbientBlueBackdrop), findsOneWidget);
      expect(find.byKey(const Key('blue-orb-paint')), findsOneWidget);
      for (final color in [
        ...colors.colors,
        ...selection.colors,
        theme.scaffoldBackgroundColor,
        theme.colorScheme.primary,
      ]) {
        expect(color.b, greaterThanOrEqualTo(color.g));
        expect(color.g, greaterThanOrEqualTo(color.r));
      }
      final caption = tester.widget<Text>(
        find.descendant(of: home, matching: find.text('Home')),
      );
      expect(caption.style?.color, PersonalAppColors.inkNavy);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Settings changes the running theme and preserves navigation offline',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      Future<void> tap(Key key) async {
        final target = find.byKey(key);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Brightness theme() =>
          Theme.of(tester.element(find.byType(DeskHome))).brightness;
      await tester.pumpWidget(StudyDeskApp(data: data));
      await tester.pumpAndSettle();
      expect(theme(), Brightness.light);
      await tap(const Key('nav-settings'));
      await tap(const Key('appearance-dark'));
      expect(theme(), Brightness.dark);
      expect(find.text('Appearance'), findsOneWidget);
      expect(jsonDecode(prefs.getString(_settings)!)['appearance'], 'dark');
      await tap(const Key('nav-plan'));
      expect(find.byKey(const Key('plan-timetable')), findsOneWidget);
      expect(find.text('OFFLINE READY'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(StudyDeskApp(data: data));
      await tester.pumpAndSettle();
      expect(theme(), Brightness.dark);
      await tap(const Key('nav-settings'));
      await tap(const Key('appearance-system'));
      expect(theme(), Brightness.dark);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(theme(), Brightness.light);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(theme(), Brightness.dark);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
