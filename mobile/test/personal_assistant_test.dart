import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studydesk/coach/assistant_preferences.dart';
import 'package:studydesk/coach/desk_answers.dart';
import 'package:studydesk/coach/knowledge_search.dart';
import 'package:studydesk/coach/worked_practice.dart';
import 'package:studydesk/design.dart';
import 'package:studydesk/main.dart';
import 'package:studydesk/pages/practice_quiz_page.dart';
import 'package:studydesk/pages/worked_practice_page.dart';
import 'package:studydesk/study_data.dart';
import 'package:studydesk/workspace.dart';

import 'support/static_desk_motion.dart';

Future<void> _tap(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .15);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StudyData data;
  final now = DateTime.utc(2026, 11, 18, 23, 30); // Thursday in Dar es Salaam.
  setUpAll(() async {
    data = await StudyData.load(rootBundle);
  });

  test(
    'offline answers follow EAT and the bundled sources, not arbitrary questions',
    () async {
      final workspace = Workspace(null);
      addTearDown(workspace.dispose);
      DeskAnswer ask(
        String value, {
        AssistantTone tone = AssistantTone.friendly,
        DateTime? time,
      }) => answerOnDevice(
        intent: deskIntent(value),
        data: data,
        journal: workspace.studyJournal,
        now: time ?? now,
        use24Hour: true,
        tone: tone,
      );
      expect(ask('Leo?').title, 'Thu, 19 Nov 2026 · EAT');
      expect(ask('Leo').lines, contains('08:00–09:30 · IS237 · Computer Lab'));
      expect(ask('Kesho').title, 'Fri, 20 Nov 2026 · EAT');
      expect(
        ask('Leo', time: DateTime.utc(2026, 11, 21)).detail.toLowerCase(),
        contains('no classes'),
      );
      expect(ask('Next class').detail, contains('Cheki, Mwijay'));
      expect(
        ask('Next class', tone: AssistantTone.brief).detail,
        isNot(contains('Mwijay')),
      );
      await workspace.studyJournal.setMinutes(now, 'FN200', 25);
      expect(ask('Umesoma nini leo?').lines, ['FN200 · 25 minutes']);
      expect(
        ask('Risk and return').lines.single,
        contains('Risk and Return Analysis.pdf'),
      );
      expect(ask('FN200').detail, contains('24 authored questions'));
      expect(ask('Is there an exam tomorrow?').title, 'Quick capture');
    },
  );

  test(
    'study search returns sourced excerpts and keeps unrelated input unmatched',
    () {
      StudyMatch findTopic(String words) =>
          searchStudyGuides(data, words).first;
      final myth = findTopic('Software myths ni nini?');
      expect(myth.guide.source, contains('Introduction-OOAD.pdf'));
      expect(myth.excerpt, contains('management, customer and developer'));
      expect(
        findTopic('customer myth documentation').excerpt,
        contains('maintainers'),
      );
      expect(findTopic('How do I find PV?').excerpt, contains('1,000,000'));
      expect(findTopic('12 percent monthly').excerpt, contains('24.'));
      expect(findTopic('standard deviation and CV').excerpt, contains('9.54'));
      expect(
        findTopic('tofauti ya hub na switch').excerpt,
        contains('C’s MAC address'),
      );
      expect(findTopic('ip and mask').excerpt, contains('192.168.1.127'));
      expect(
        findTopic('Cb changes after pivot').excerpt,
        contains('objective coefficient'),
      );
      expect(searchStudyGuides(data, 'Is there an exam tomorrow?'), isEmpty);
      expect(searchStudyGuides(data, ''), isEmpty);
    },
  );

  testWidgets(
    'dark offline lesson links to the right source quiz and timetable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final workspace = Workspace(null);
      addTearDown(workspace.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: deskTheme(brightness: Brightness.dark),
          builder: staticDeskMotion,
          home: DeskHome(data: data, workspace: workspace, now: () => now),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('nav-ai')));
      await tester.enterText(
        find.byKey(const Key('assistant-input')),
        'software myths ni nini?',
      );
      await _tap(tester, find.byKey(const Key('assistant-send')));
      expect(find.textContaining('Introduction-OOAD.pdf'), findsOneWidget);
      await _tap(tester, find.text('Read full guide'));
      expect(find.text('Customer myths · p. 11'), findsOneWidget);
      await _tap(tester, find.byTooltip('Close'));
      await _tap(tester, find.text('Practice this source'));
      await _tap(tester, find.byKey(const Key('start-study-quiz')));
      final round = tester.widget<PracticeQuizPage>(
        find.byType(PracticeQuizPage),
      );
      expect(round.questions, hasLength(5));
      expect(round.questions.every((q) => q.source.id == 'ooad-myths'), true);
      for (var i = 0; i < 2; i++) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await _tap(tester, find.widgetWithText(ActionChip, 'Leo'));
      expect(find.text('08:00–09:30 · IS237 · Computer Lab'), findsOneWidget);
      await _tap(tester, find.text('Open timetable'));
      expect(find.text('Thursday'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'the worksheet picker recognizes only supported packs and question numbers',
    () {
      final packs = data.workedPractice;
      expect(packs[financePracticeId]?.questions, hasLength(35));
      expect(packs[simplexPracticeId]?.questions, hasLength(6));
      final item = findWorkedQuestion(packs, 'TVM Q13')?.item;
      expect(item?.prompt, contains('12,000,000'));
      expect(item?.answer, contains('16,168,212.60'));
      final bakery = findWorkedQuestion(packs, 'simplex question 1')?.item;
      expect(bakery?.steps.where((s) => s.table.isNotEmpty), hasLength(3));
      expect(findWorkedQuestion(packs, 'TVM Q36'), isNull);
      expect(
        findWorkedQuestion(packs, 'What should I revise for TVM Q13?'),
        isNull,
      );
    },
  );

  testWidgets(
    'guided practice waits at every step and only shows the checked answer on request',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final pack = data.workedPractice[financePracticeId]!;
      final question = pack.questions.first;
      await tester.pumpWidget(
        MaterialApp(
          theme: deskTheme(),
          home: WorkedPracticePage(pack: pack, guides: data.guides),
        ),
      );
      await tester.pumpAndSettle();
      const answer = Key('worked-answer-check');
      expect(find.byKey(answer), findsNothing);
      final scrollable = find.byType(Scrollable).first;
      Future<void> reveal(Finder element, {double delta = 130}) async {
        await tester.scrollUntilVisible(element, delta, scrollable: scrollable);
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder element, {double delta = 130}) async {
        await reveal(element, delta: delta);
        await _tap(tester, element);
      }

      await tap(find.byKey(const Key('start-worked-tutor')));
      for (var i = 0; i < question.steps.length; i++) {
        final stepTitle = find.text(question.steps[i].title);
        await reveal(stepTitle);
        expect(stepTitle, findsOneWidget);
        expect(find.byKey(answer), findsNothing);
        await tap(find.byKey(const Key('worked-tutor-next-step')));
      }
      await reveal(find.byKey(answer));
      expect(find.byKey(answer), findsOneWidget);
      await reveal(find.text('NOTES PEMBENI'));
      expect(find.text('NOTES PEMBENI'), findsOneWidget);
      await tap(find.byTooltip('Next question'), delta: -130);
      expect(find.byKey(answer), findsNothing);
      expect(find.byKey(const Key('worked-tutor-progress')), findsNothing);
      expect(find.text(pack.questions[1].title), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AI worksheet opens the full question first at 320px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 740);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final workspace = Workspace(null);
    addTearDown(workspace.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: deskTheme(),
        builder: staticDeskMotion,
        home: DeskHome(data: data, workspace: workspace, now: () => now),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('nav-ai')));
    await tester.enterText(find.byKey(const Key('assistant-input')), 'TVM Q13');
    await _tap(tester, find.byKey(const Key('assistant-send')));
    await _tap(tester, find.byKey(const Key('assistant-worked-match')));
    expect(
      find.textContaining('TZS 12,000,000', findRichText: true),
      findsWidgets,
    );
    expect(find.text('Match the rate and the periods'), findsNothing);
    await _tap(tester, find.byKey(const Key('reveal-worked-solution')));
    expect(find.text('Match the rate and the periods'), findsOneWidget);
    await _tap(tester, find.byTooltip('Next question'));
    expect(find.text('Match the rate and the periods'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'tone and explicit pins persist; turning memory off blocks new notes',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final model = AssistantPreferences(prefs);
      addTearDown(model.dispose);
      expect(await model.pin('no consent'), PinResult.off);
      await model.setTone(AssistantTone.brief);
      await model.setMemory(true);
      expect(await model.pin('  Review expected return  '), PinResult.saved);
      expect(await model.pin('Review expected return'), PinResult.duplicate);
      expect(await model.pin('  '), PinResult.invalid);
      for (var i = 1; i < AssistantPreferences.maxPins; i++) {
        expect(await model.pin('Note $i'), PinResult.saved);
      }
      expect(await model.pin('Too many'), PinResult.full);
      await model.setMemory(false);
      final restored = AssistantPreferences(prefs);
      addTearDown(restored.dispose);
      expect(restored.tone, AssistantTone.brief);
      expect(restored.memory, false);
      expect(restored.pins.last, 'Review expected return');
      expect(await restored.pin('no new notes'), PinResult.off);
      await restored.unpin('Note 1');
      expect(restored.pins, isNot(contains('Note 1')));
      await restored.clearPins();
      final reopened = AssistantPreferences(prefs);
      addTearDown(reopened.dispose);
      expect(reopened.pins, isEmpty);
    },
  );

  testWidgets(
    'Home capture, AI Settings hold, local pin and FN200 guide connect to real screens',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final workspace = Workspace(null);
      addTearDown(workspace.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: deskTheme(),
          builder: staticDeskMotion,
          home: DeskHome(data: data, workspace: workspace, now: () => now),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mwijay.'), findsOneWidget);
      await tester.longPress(find.byKey(const Key('nav-ai')));
      await tester.pumpAndSettle();
      expect(find.text('AI Settings'), findsOneWidget);
      expect(find.text('Offline Study Coach'), findsOneWidget);
      await _tap(tester, find.text('Brief'));
      await _tap(tester, find.byKey(const Key('assistant-memory')));
      expect(workspace.assistant.memory, true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      const note = 'Recheck the weighted average exercise';
      await tester.enterText(find.byKey(const Key('home-capture')), note);
      await _tap(tester, find.byKey(const Key('home-send')));
      expect(find.text('Personal AI'), findsOneWidget);
      expect(workspace.assistant.pins, isEmpty);
      await _tap(tester, find.byKey(const Key('pin-capture')));
      expect(workspace.assistant.pins, [note]);
      await _tap(tester, find.widgetWithText(ActionChip, 'Leo'));
      expect(find.text('Thu, 19 Nov 2026 · EAT'), findsOneWidget);
      expect(find.text('08:00–09:30 · IS237 · Computer Lab'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(note), findsOneWidget);
      await _tap(tester, find.byTooltip('Unpin note'));
      expect(workspace.assistant.pins, isEmpty);

      await _tap(tester, find.byKey(const Key('home-fn200')));
      await _tap(tester, find.text('Risk and return analysis'));
      expect(find.textContaining('Risk and Return Analysis.pdf'), findsWidgets);
      expect(find.textContaining('= 12%'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
