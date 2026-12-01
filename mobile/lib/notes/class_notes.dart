import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClassNote {
  const ClassNote({
    required this.id,
    required this.course,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String course, title, body;
  final DateTime createdAt, updatedAt;

  String get displayTitle => title.isEmpty ? 'Untitled note' : title;

  bool matches(String query) =>
      '$course $title $body'.toLowerCase().contains(query.trim().toLowerCase());

  factory ClassNote.fromJson(Map<String, dynamic> json) => ClassNote(
    id: json['id'] as int,
    course: json['course'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
    updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
  );

  Map<String, Object> get _json => {
    'id': id,
    'course': course,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
}

enum ClassNoteResult { saved, empty, full, unavailable }

/// Separate from AI pins, the study journal, and the bundled timetable. The
/// editor keeps the text until a local write has actually reported success.
class ClassNotes extends ChangeNotifier {
  ClassNotes(this._preferences) {
    try {
      final raw = _preferences?.getString(storageKey);
      if (raw == null) return;
      if (raw.length > _snapshotLimit) throw const FormatException();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final items = decoded['notes'] as List<dynamic>;
      if (decoded['version'] != 1 || items.length > maxNotes) {
        throw const FormatException();
      }
      final restored = <int, ClassNote>{};
      for (final item in items) {
        final note = ClassNote.fromJson(item as Map<String, dynamic>);
        if (!_valid(note) || restored.containsKey(note.id) || note.id < 1) {
          throw const FormatException();
        }
        restored[note.id] = note;
        if (_nextId <= note.id) _nextId = note.id + 1;
      }
      _notes = restored;
    } catch (_) {
      // Don't silently replace a notebook that couldn't be read.
      _unreadable = true;
    }
  }

  static const storageKey = 'studydesk.native.class_notes.v1';
  static const titleLimit = 120;
  static const bodyLimit = 16000;
  static const maxNotes = 250;
  static const _snapshotLimit = 750000;
  static final _courseCode = RegExp(r'^[A-Z0-9]{2,12}$');

  final SharedPreferences? _preferences;
  var _notes = <int, ClassNote>{};
  var _nextId = 1;
  bool _unreadable = false;
  bool _disposed = false;
  Future<void> _writes = Future.value();

  bool get canSave => _preferences != null && !_unreadable;
  bool get unreadable => _unreadable;
  List<ClassNote> get entries => _notes.values.toList()
    ..sort((a, b) {
      final byTime = b.updatedAt.compareTo(a.updatedAt);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });

  static bool _valid(ClassNote note) =>
      (note.course.isEmpty || _courseCode.hasMatch(note.course)) &&
      (note.title.trim().isNotEmpty || note.body.trim().isNotEmpty) &&
      note.title.length <= titleLimit &&
      note.body.length <= bodyLimit;

  Future<ClassNoteResult> save({
    ClassNote? original,
    DateTime? startedAt,
    required String course,
    required String title,
    required String body,
    required DateTime now,
  }) => _queue(() async {
    final note = ClassNote(
      id: original?.id ?? _nextId,
      course: course,
      title: title.trim(),
      body: body,
      createdAt: original?.createdAt ?? (startedAt ?? now).toUtc(),
      updatedAt: now.toUtc(),
    );
    if (note.title.isEmpty && note.body.trim().isEmpty) {
      return ClassNoteResult.empty;
    }
    if (!_valid(note)) return ClassNoteResult.full;
    if (original != null && !_notes.containsKey(original.id)) {
      return ClassNoteResult.unavailable;
    }
    final next = {..._notes, note.id: note};
    final result = await _write(next);
    if (result == ClassNoteResult.saved && original == null) _nextId++;
    return result;
  });

  Future<ClassNoteResult> remove(int id) => _queue(() async {
    if (!_notes.containsKey(id)) return ClassNoteResult.unavailable;
    return _write(Map<int, ClassNote>.of(_notes)..remove(id));
  });

  Future<ClassNoteResult> _queue(Future<ClassNoteResult> Function() work) {
    final result = _writes.then((_) => work());
    _writes = result.then((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<ClassNoteResult> _write(Map<int, ClassNote> next) async {
    if (!canSave || _disposed) return ClassNoteResult.unavailable;
    if (next.length > maxNotes) return ClassNoteResult.full;
    final snapshot = jsonEncode({
      'version': 1,
      'notes': next.values.map((note) => note._json).toList(),
    });
    if (snapshot.length > _snapshotLimit) return ClassNoteResult.full;
    try {
      if (!await _preferences!.setString(storageKey, snapshot)) {
        return ClassNoteResult.unavailable;
      }
    } catch (_) {
      return ClassNoteResult.unavailable;
    }
    _notes = next;
    if (!_disposed) notifyListeners();
    return ClassNoteResult.saved;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
