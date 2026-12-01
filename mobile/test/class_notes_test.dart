import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studydesk/design.dart';
import 'package:studydesk/main.dart';
import 'package:studydesk/notes/class_notes.dart';
import 'package:studydesk/pages/class_notes_page.dart';
import 'package:studydesk/study_data.dart';
import 'package:studydesk/workspace.dart';

import 'support/static_desk_motion.dart';

final _inClass = DateTime.utc(2026, 11, 19, 8, 5); // 11:05 EAT, FN200.

Future<void> _tap(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .15);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StudyData data;
  setUpAll(() async => data = await StudyData.load(rootBundle));

  test(
    'serialized writes retain both notes and preserve unrelated settings',
    () async {
      const settings = 'studydesk.native.settings.v1';
      SharedPreferences.setMockInitialValues({
        settings: '{"appearance":"dark"}',
      });
      final preferences = await SharedPreferences.getInstance();
      final notes = ClassNotes(preferences);
      addTearDown(notes.dispose);
      final results = await Future.wait([
        notes.save(
          course: 'FN200',
          title: ' Annuities ',
          body: 'First payment at end of year.\nCheck rate.',
          now: _inClass,
        ),
        notes.save(
          course: 'ST119',
          title: '',
          body: 'Use Cj − Zj.',
          now: _inClass,
        ),
      ]);
      expect(results, everyElement(ClassNoteResult.saved));
      final reopened = ClassNotes(preferences);
      addTearDown(reopened.dispose);
      expect(reopened.entries.map((note) => note.course), ['ST119', 'FN200']);
      final finance = reopened.entries.last;
      expect(finance.title, 'Annuities');
      expect(finance.matches('END of year'), isTrue);
      expect(finance.body.split('\n'), hasLength(2));
      expect(
        await reopened.save(
          original: finance,
          course: finance.course,
          title: 'Ordinary annuity',
          body: 'Revised',
          now: _inClass.add(const Duration(days: 1)),
        ),
        ClassNoteResult.saved,
      );
      expect(reopened.entries.first.id, finance.id);
      expect(reopened.entries.first.createdAt, _inClass);
      expect(await reopened.remove(finance.id), ClassNoteResult.saved);
      expect(reopened.entries.single.course, 'ST119');
      expect(preferences.getString(settings), '{"appearance":"dark"}');
    },
  );

  test('an unreadable notebook is not silently replaced', () async {
    SharedPreferences.setMockInitialValues({ClassNotes.storageKey: '{broken'});
    final preferences = await SharedPreferences.getInstance();
    final notes = ClassNotes(preferences);
    addTearDown(notes.dispose);
    expect(notes.unreadable, isTrue);
    expect(
      await notes.save(
        course: '',
        title: 'Keep',
        body: 'Do not discard',
        now: _inClass,
      ),
      ClassNoteResult.unavailable,
    );
    expect(preferences.getString(ClassNotes.storageKey), '{broken');
  });

  testWidgets(
    'Home opens a class-aware notes editor; Save survives reopening at 320px',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final original = Workspace(prefs);
      addTearDown(original.dispose);
      Widget home(Workspace workspace) => MaterialApp(
        theme: deskTheme(),
        builder: staticDeskMotion,
        home: DeskHome(data: data, workspace: workspace, now: () => _inClass),
      );
      await tester.pumpWidget(home(original));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('new-class-note')));
      final course = tester.widget<DropdownButton<String>>(
        find.descendant(
          of: find.byKey(const Key('class-note-course')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      expect(course.value, 'FN200');
      final title = find.byKey(const Key('class-note-title'));
      final body = find.byKey(const Key('class-note-body'));
      await tester.enterText(title, 'TVM lecture');
      await tester.enterText(body, 'Compounding\nWork question 13.');
      await tester.pumpAndSettle();
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(
        tester.widget<TextField>(body).controller!.text,
        'Compounding\nWork question 13.',
      );
      await _tap(tester, find.byKey(const Key('save-class-note')));
      expect(original.classNotes.entries.single.title, 'TVM lecture');
      await tester.pumpWidget(const SizedBox.shrink());
      final restarted = Workspace(prefs);
      addTearDown(restarted.dispose);
      await tester.pumpWidget(home(restarted));
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('open-class-notes')));
      final search = find.byKey(const Key('search-class-notes'));
      await tester.enterText(search, 'not here');
      await tester.pumpAndSettle();
      expect(
        find.text('No notes match this search and course.'),
        findsOneWidget,
      );
      await tester.enterText(search, 'compounding');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('TVM lecture'));
      expect(
        tester.widget<TextField>(body).controller!.text,
        'Compounding\nWork question 13.',
      );
      await _tap(tester, find.byKey(const Key('delete-class-note')));
      expect(find.text('Delete this note?'), findsOneWidget);
      await _tap(tester, find.widgetWithText(FilledButton, 'Delete note'));
      expect(restarted.classNotes.entries, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('failed Save keeps the text available for copying', (
    tester,
  ) async {
    final notes = ClassNotes(null);
    addTearDown(notes.dispose);
    String? copied;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData')
        copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: deskTheme(),
        home: ClassNoteEditor(
          notes: notes,
          courses: data.courses,
          now: () => _inClass,
          use24Hour: false,
        ),
      ),
    );
    final body = find.byKey(const Key('class-note-body'));
    await tester.enterText(body, 'Private classroom example');
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('save-class-note')));
    expect(find.textContaining('Couldn’t save on this device'), findsOneWidget);
    expect(
      tester.widget<TextField>(body).controller!.text,
      'Private classroom example',
    );
    await _tap(tester, find.byKey(const Key('copy-class-note')));
    expect(copied, 'Private classroom example');
    expect(notes.entries, isEmpty);
  });
}
