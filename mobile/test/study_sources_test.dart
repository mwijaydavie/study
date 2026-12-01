import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studydesk/design.dart';
import 'package:studydesk/documents/personal_documents.dart';
import 'package:studydesk/documents/study_sources.dart';
import 'package:studydesk/main.dart';
import 'package:studydesk/study_data.dart';
import 'package:studydesk/workspace.dart';

import 'support/static_desk_motion.dart';

const _worksheet = PersonalDocument(
  id: 'fixture-tvm',
  name: 'TVM_QUESTIONS[1] (1).pdf',
  mime: 'application/pdf',
  bytes: 130490,
);

class _Files implements DocumentLibrary {
  final _files = <PersonalDocument>[];
  PersonalDocument? next;
  String? opened;

  @override
  Future<List<PersonalDocument>> list() async => List.of(_files);
  @override
  Future<PersonalDocument?> pick() async {
    if (next case final file?) _files.add(file);
    return next;
  }

  @override
  Future<bool> open(String id) async {
    opened = id;
    return true;
  }

  @override
  Future<void> remove(String id) async =>
      _files.removeWhere((file) => file.id == id);
  @override
  Future<bool> share(String id) async => false;
}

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
    'the source index resolves its guides, workbooks and named PDF copies',
    () {
      expect(
        studySources.where((source) => source.group == 'FN200'),
        hasLength(5),
      );
      expect(
        studySources.map((source) => source.id).toSet(),
        hasLength(studySources.length),
      );
      for (final source in studySources) {
        for (final guide in source.guides) {
          expect(data.guides[guide]?.source, startsWith(source.filename));
        }
        if (source.pack != null)
          expect(data.workedPractice[source.pack]?.source, source.filename);
      }
      expect(
        studySources.where((source) => source.matches(_worksheet)).single.id,
        'tvm-worksheet',
      );
      const different = PersonalDocument(
        id: 'draft',
        name: 'TVM Questions notes.pdf',
        mime: 'application/pdf',
        bytes: 600,
      );
      expect(studySources.any((source) => source.matches(different)), isFalse);
    },
  );

  testWidgets(
    'Sources opens bundled practice and links only a matching local original',
    (tester) async {
      final files = _Files();
      final workspace = Workspace(null);
      addTearDown(workspace.dispose);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 760);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          theme: deskTheme(),
          builder: staticDeskMotion,
          home: DeskHome(
            data: data,
            workspace: workspace,
            documents: files,
            now: () => DateTime.utc(2026, 11, 19, 8),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('nav-materials')));
      await _tap(tester, find.byKey(const Key('study-sources-entry')));
      final search = find.byKey(const Key('search-study-sources'));
      await tester.enterText(search, 'TVM');
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('source-original-tvm-worksheet'));
      expect(find.text('Add original PDF'), findsOneWidget);
      await _tap(tester, button); // Android picker cancel.
      expect(find.text('Open original PDF'), findsNothing);
      files.next = _worksheet;
      await _tap(tester, button);
      expect(find.text('Open original PDF'), findsOneWidget);
      expect(
        find.textContaining('Original saved on this phone'),
        findsOneWidget,
      );
      await _tap(tester, button);
      expect(files.opened, _worksheet.id);
      await _tap(tester, find.byKey(const Key('source-worked-tvm-worksheet')));
      expect(find.text('TVM calculation practice'), findsOneWidget);
      expect(find.text('Show worked solution'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
