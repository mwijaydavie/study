import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design.dart';
import '../notes/class_notes.dart';
import '../study_data.dart';

Future<void> openClassNote(
  BuildContext context, {
  required ClassNotes notes,
  required Map<String, Course> courses,
  required DateTime Function() now,
  required bool use24Hour,
  String course = '',
  ClassNote? original,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => ClassNoteEditor(
      notes: notes,
      courses: courses,
      now: now,
      use24Hour: use24Hour,
      initialCourse: course,
      original: original,
    ),
  ),
);

class ClassNotesPage extends StatefulWidget {
  const ClassNotesPage({
    super.key,
    required this.notes,
    required this.courses,
    required this.now,
    required this.use24Hour,
  });

  final ClassNotes notes;
  final Map<String, Course> courses;
  final DateTime Function() now;
  final bool use24Hour;

  @override
  State<ClassNotesPage> createState() => _ClassNotesPageState();
}

class _ClassNotesPageState extends State<ClassNotesPage> {
  String _course = '';
  String _query = '';

  void _open([ClassNote? note]) {
    FocusScope.of(context).unfocus();
    openClassNote(
      context,
      notes: widget.notes,
      courses: widget.courses,
      now: widget.now,
      use24Hour: widget.use24Hour,
      course: _course,
      original: note,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Class notes')),
    body: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: widget.notes,
        builder: (context, _) {
          final all = widget.notes.entries;
          final visible = all
              .where(
                (note) =>
                    (_course.isEmpty || note.course == _course) &&
                    note.matches(_query),
              )
              .toList();
          return DeskPage(
            clock: CampusClock.at(widget.now()),
            children: [
              const SectionTitle(
                'Your class notebook',
                'Write and review offline. StudyDesk does not upload your notes.',
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('notebook-new-note'),
                onPressed: _open,
                icon: const Icon(Icons.edit_note_outlined),
                label: const Text('New note'),
              ),
              if (!widget.notes.canSave) ...[
                const SizedBox(height: 9),
                _NoteWarning(
                  widget.notes.unreadable
                      ? 'The saved notebook couldn’t be read. We won’t overwrite it.'
                      : 'Local saving is unavailable. You can still write and copy text.',
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                key: const Key('search-class-notes'),
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Search notes',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 9),
              _CourseField(
                key: const Key('filter-class-notes'),
                course: _course,
                courses: widget.courses,
                emptyLabel: 'All courses',
                onChanged: (value) => setState(() => _course = value),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                DeskCard(
                  child: Text(
                    all.isEmpty
                        ? 'No notes yet. Start a note for your next class.'
                        : 'No notes match this search and course.',
                  ),
                ),
              for (final note in visible) ...[
                DeskCard(
                  key: ValueKey('class-note-${note.id}'),
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    onTap: () => _open(note),
                    title: Text(
                      note.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${note.course.isEmpty ? 'General' : note.course} · ${campusStamp(note.createdAt, use24Hour: widget.use24Hour)}',
                          style: deskType(context, 11, color: DeskColors.muted),
                        ),
                        if (note.body.trim().isNotEmpty)
                          Text(
                            note.body.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: 7),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class ClassNoteEditor extends StatefulWidget {
  const ClassNoteEditor({
    super.key,
    required this.notes,
    required this.courses,
    required this.now,
    required this.use24Hour,
    this.initialCourse = '',
    this.original,
  });

  final ClassNotes notes;
  final Map<String, Course> courses;
  final DateTime Function() now;
  final bool use24Hour;
  final String initialCourse;
  final ClassNote? original;

  @override
  State<ClassNoteEditor> createState() => _ClassNoteEditorState();
}

class _ClassNoteEditorState extends State<ClassNoteEditor> {
  late final _title = TextEditingController(text: widget.original?.title);
  late final _body = TextEditingController(text: widget.original?.body);
  late String _course = widget.original?.course ?? widget.initialCourse;
  late final _date = widget.original?.createdAt ?? widget.now();
  bool _busy = false;
  bool _confirming = false;
  String? _warning;

  bool get _hasText =>
      _title.text.trim().isNotEmpty || _body.text.trim().isNotEmpty;
  bool get _dirty {
    final note = widget.original;
    return note == null
        ? _hasText
        : _title.text != note.title ||
              _body.text != note.body ||
              _course != note.course;
  }

  void _edited() => setState(() => _warning = null);

  Future<void> _save() async {
    if (_busy || !_hasText) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _warning = null;
    });
    final result = await widget.notes.save(
      original: widget.original,
      startedAt: _date,
      course: _course,
      title: _title.text,
      body: _body.text,
      now: widget.now(),
    );
    if (!mounted) return;
    if (result == ClassNoteResult.saved) {
      _finish('Note saved on this device.');
      return;
    }
    setState(() {
      _busy = false;
      _warning = switch (result) {
        ClassNoteResult.full =>
          'This note or notebook is full. Shorten the note or copy it before clearing space.',
        ClassNoteResult.empty => 'Write a title or some notes first.',
        _ =>
          'Couldn’t save on this device. Your text is still here. Copy it or try Save again.',
      };
    });
  }

  Future<void> _copy() async {
    final text = [
      if (_title.text.trim().isNotEmpty) _title.text.trim(),
      if (_body.text.trim().isNotEmpty) _body.text,
    ].join('\n\n');
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) _notice('Note text copied.');
    } catch (_) {
      if (mounted)
        _notice('Couldn’t copy the text. Select it in the editor to copy.');
    }
  }

  Future<bool> _confirm(String title, String message, String action) async {
    if (_confirming || _busy) return false;
    _confirming = true;
    try {
      return await showDialog<bool>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: Text(title),
              scrollable: true,
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(action),
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      _confirming = false;
    }
  }

  Future<void> _leave() async {
    if (_busy) return;
    if (_dirty &&
        !await _confirm(
          'Discard unsaved changes?',
          widget.original == null
              ? 'This new note has not been saved.'
              : 'Your last saved version stays in your notebook.',
          'Discard',
        ))
      return;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final note = widget.original;
    if (note == null ||
        !await _confirm(
          'Delete this note?',
          'This removes the saved note from this device.',
          'Delete note',
        ))
      return;
    if (!mounted) return;
    setState(() => _busy = true);
    final result = await widget.notes.remove(note.id);
    if (!mounted) return;
    if (result == ClassNoteResult.saved) {
      _finish('Note deleted.');
    } else {
      setState(() {
        _busy = false;
        _warning = 'Couldn’t delete the saved note. Try again.';
      });
    }
  }

  void _notice(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _finish(String message) {
    _notice(message);
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_dirty && !_busy,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.original == null ? 'New class note' : 'Edit class note',
        ),
        leading: BackButton(onPressed: _busy ? null : _leave),
        actions: [
          IconButton(
            key: const Key('copy-class-note'),
            tooltip: 'Copy note text',
            onPressed: _busy || !_hasText ? null : _copy,
            icon: const Icon(Icons.copy_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              key: const Key('save-class-note'),
              onPressed: _busy || !_dirty || !_hasText ? null : _save,
              child: Text(_busy ? 'Working…' : 'Save'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: DeskPage(
          clock: CampusClock.at(_date),
          children: [
            MetaLabel(
              Icons.event_note_outlined,
              campusStamp(_date, use24Hour: widget.use24Hour),
            ),
            const SizedBox(height: 8),
            const Text('Tap Save to keep this note. No internet needed.'),
            if ((_warning ??
                    (!widget.notes.canSave
                        ? 'Saving is unavailable. You can still copy your text.'
                        : null))
                case final warning?) ...[
              const SizedBox(height: 8),
              _NoteWarning(warning),
            ],
            const SizedBox(height: 12),
            _CourseField(
              key: const Key('class-note-course'),
              course: _course,
              courses: widget.courses,
              emptyLabel: 'General · no course',
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _course = value),
            ),
            const SizedBox(height: 11),
            TextField(
              key: const Key('class-note-title'),
              enabled: !_busy,
              controller: _title,
              onChanged: (_) => _edited(),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: ClassNotes.titleLimit,
              decoration: const InputDecoration(
                labelText: 'Title (optional)',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 11),
            TextField(
              key: const Key('class-note-body'),
              enabled: !_busy,
              controller: _body,
              onChanged: (_) => _edited(),
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              minLines: 7,
              maxLines: 16,
              maxLength: ClassNotes.bodyLimit,
              decoration: const InputDecoration(
                labelText: 'Class notes',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText:
                    'Write the explanation, an example, or a question to ask later…',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            if (widget.original != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('delete-class-note'),
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete note'),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _CourseField extends StatelessWidget {
  const _CourseField({
    super.key,
    required this.course,
    required this.courses,
    required this.emptyLabel,
    required this.onChanged,
  });

  final String course, emptyLabel;
  final Map<String, Course> courses;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: const InputDecoration(
      labelText: 'Course',
      border: OutlineInputBorder(),
      contentPadding: EdgeInsets.fromLTRB(12, 5, 10, 4),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        value: course,
        onChanged: onChanged == null
            ? null
            : (value) {
                if (value != null) onChanged!(value);
              },
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(emptyLabel, overflow: TextOverflow.ellipsis),
          ),
          if (course.isNotEmpty && !courses.containsKey(course))
            DropdownMenuItem(
              value: course,
              child: Text(course, overflow: TextOverflow.ellipsis),
            ),
          for (final item in courses.values)
            DropdownMenuItem(
              value: item.code,
              child: Text(
                '${item.code} · ${item.title}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    ),
  );
}

class _NoteWarning extends StatelessWidget {
  const _NoteWarning(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: DeskCard(
      color: danger.surface,
      border: danger.surface,
      child: Text(message, style: deskType(context, 12, color: danger.ink)),
    ),
  );
}
