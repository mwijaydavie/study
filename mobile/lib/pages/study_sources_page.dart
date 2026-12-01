import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design.dart';
import '../documents/personal_documents.dart';
import '../documents/study_sources.dart';
import '../study_data.dart';
import '../study_files.dart';
import 'study_guide_sheet.dart';
import 'worked_practice_page.dart';

class StudySourcesPage extends StatefulWidget {
  const StudySourcesPage({
    super.key,
    required this.data,
    required this.clock,
    this.documents,
    this.openCoach,
  });

  final StudyData data;
  final CampusClock clock;
  final DocumentLibrary? documents;
  final ValueChanged<String?>? openCoach;

  @override
  State<StudySourcesPage> createState() => _StudySourcesPageState();
}

class _StudySourcesPageState extends State<StudySourcesPage> {
  var _files = <PersonalDocument>[];
  String _query = '';
  bool _busy = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    if (widget.documents != null) _refresh();
  }

  Future<void> _run(Future<void> Function(DocumentLibrary) action) async {
    final library = widget.documents;
    if (library == null || _busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await action(library);
    } on PlatformException catch (error) {
      if (mounted)
        setState(
          () => _problem = switch (error.code) {
            'document_type' ||
            'document_invalid' => 'Choose a valid downloaded PDF.',
            'document_too_large' => 'That file exceeds the 20 MiB limit.',
            'document_capacity' =>
              'My files is full. Remove an unused copy before adding another.',
            'document_missing' =>
              'That local copy is missing. Refresh the source list.',
            _ =>
              'Couldn’t use the local file. Check it’s downloaded and try again.',
          },
        );
    } catch (_) {
      if (mounted)
        setState(
          () => _problem =
              'Couldn’t read My files. The bundled readings are still available.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() => _run((library) async {
    final files = await library.list();
    if (mounted) setState(() => _files = files);
  });

  void _notice(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _import(StudySource source) => _run((library) async {
    final chosen = await library.pick();
    if (!mounted || chosen == null) return;
    setState(
      () => _files = [chosen, ..._files.where((file) => file.id != chosen.id)],
    );
    if (source.matches(chosen)) {
      _notice('Original added from your device. Nothing uploaded.');
    } else {
      _notice(
        'Saved in My files. To link this source, choose ${source.filename}.',
      );
    }
  });

  Future<void> _open(PersonalDocument document) => _run((library) async {
    final opened = await library.open(document.id);
    if (mounted && !opened)
      _notice('Install a PDF reader to open this local file.');
  });

  Widget _sourceCard(StudySource source) {
    final matches = _files.where(source.matches);
    final original = matches.isEmpty ? null : matches.first;
    final pack = widget.data.workedPractice[source.pack];
    return DeskCard(
      key: ValueKey('study-source-${source.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DeskGlyph(Icons.picture_as_pdf_outlined, tones: blue),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.title,
                      style: deskType(context, 14, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      source.filename,
                      style: deskType(context, 11, color: DeskColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (original != null) ...[
            const SizedBox(height: 6),
            MetaLabel(
              Icons.offline_pin_outlined,
              'Original saved on this phone · ${original.sizeLabel}',
              color: sky.ink,
            ),
          ],
          const SizedBox(height: 4),
          Wrap(
            spacing: 5,
            runSpacing: 3,
            children: [
              for (final id in source.guides)
                if (widget.data.guides[id] case final guide?)
                  TextButton.icon(
                    onPressed: () => showStudyGuide(
                      context,
                      guide,
                      practice:
                          widget.openCoach != null &&
                              widget.data.practiceQuiz?.sources.containsKey(
                                    guide.quizSource,
                                  ) ==
                                  true
                          ? () => widget.openCoach!(guide.quizSource)
                          : null,
                    ),
                    icon: const Icon(Icons.menu_book_outlined, size: 16),
                    label: Text(
                      source.guides.length == 1
                          ? 'Read study guide'
                          : guide.title,
                    ),
                  ),
              if (pack != null)
                TextButton.icon(
                  key: ValueKey('source-worked-${source.id}'),
                  onPressed: () => openWorkedPractice(context, pack),
                  icon: const Icon(Icons.calculate_outlined, size: 16),
                  label: Text('${pack.questions.length} worked questions'),
                ),
              if (source.id == 'timetable')
                TextButton.icon(
                  onPressed: () => timetableFile.share(context),
                  icon: const Icon(Icons.ios_share_outlined, size: 16),
                  label: const Text('Share StudyDesk timetable'),
                ),
              if (widget.documents != null)
                TextButton.icon(
                  key: ValueKey('source-original-${source.id}'),
                  onPressed: _busy
                      ? null
                      : original == null
                      ? () => _import(source)
                      : () => _open(original),
                  icon: Icon(
                    original == null ? Icons.add : Icons.open_in_new,
                    size: 16,
                  ),
                  label: Text(
                    original == null ? 'Add original PDF' : 'Open original PDF',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final groups = <String, List<StudySource>>{};
    for (final source in studySources) {
      final course = widget.data.courses[source.group]?.title ?? '';
      if ('${source.group} $course ${source.title} ${source.filename}'
          .toLowerCase()
          .contains(query)) {
        (groups[source.group] ??= []).add(source);
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Source library'),
        actions: [
          if (widget.documents != null)
            IconButton(
              tooltip: 'Refresh local sources',
              onPressed: _busy ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: DeskPage(
          clock: widget.clock,
          children: [
            SectionTitle(
              'Read by source',
              widget.documents == null
                  ? 'Bundled revision guides and worked questions are available offline. Original file import is available on Android.'
                  : 'Read the offline guides or add a downloaded original PDF. Matching files from My files appear here, too.',
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('search-study-sources'),
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                labelText: 'Find a source',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            if (_busy) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(
                semanticsLabel: 'Checking local files',
              ),
            ],
            if (_problem case final problem?) ...[
              const SizedBox(height: 8),
              DeskCard(
                color: danger.surface,
                border: danger.surface,
                child: Text(problem),
              ),
            ],
            if (groups.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('No sources match your search.'),
              ),
            for (final group in groups.entries) ...[
              const SizedBox(height: 14),
              Text(
                [
                  group.key,
                  widget.data.courses[group.key]?.title,
                ].nonNulls.join(' · '),
                style: deskType(context, 15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 7),
              for (final source in group.value) ...[
                _sourceCard(source),
                const SizedBox(height: 7),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
