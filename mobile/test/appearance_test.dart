import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studydesk/app/theme/personal_yellow_theme.dart';
import 'package:studydesk/design.dart';
import 'package:studydesk/main.dart';
import 'package:studydesk/study_data.dart';
import 'package:studydesk/ui/desk_launch.dart';
import 'package:studydesk/workspace.dart';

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
    'neutral splash surfaces follow light and dark mode with readable text',
    (tester) async {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance();
        final y = b.computeLuminance();
        return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
      }

      for (final (brightness, surface) in const [
        (Brightness.light, DeskColors.launchSurface),
        (Brightness.dark, PersonalAppColors.nightCanvas),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: deskTheme(brightness: brightness),
            home: const DeskLaunchStage(),
          ),
        );
        await tester.pumpAndSettle();
        final splash = find.byType(DeskLaunchStage);
        final context = tester.element(splash);
        final background = tester.widget<ColoredBox>(
          find.descendant(of: splash, matching: find.byType(ColoredBox)).first,
        );
        expect(background.color, surface);
        expect(
          contrast(context.deskColor(DeskColors.launchInk), surface),
          greaterThan(4.5),
        );
        final bars = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find
              .descendant(
                of: splash,
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              )
              .first,
        );
        expect(
          bars.value.statusBarIconBrightness,
          brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        );
      }
    },
  );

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
