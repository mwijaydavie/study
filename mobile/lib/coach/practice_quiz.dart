import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

class PracticeSource {
  const PracticeSource._(
    this.id,
    this.title,
    this.file,
    this.pageCount,
    this.subject,
  );
  final String id, title, file, subject;
  final int pageCount;
}

class PracticeQuestion {
  const PracticeQuestion._({
    required this.id,
    required this.source,
    required this.pages,
    required this.prompt,
    required this.choices,
    required this.answer,
    required this.explanation,
  });

  final String id, prompt, explanation;
  final PracticeSource source;
  final List<int> pages;
  final List<String> choices;
  final int answer;

  String get citation =>
      '${source.file} · PDF ${pages.length == 1 ? 'p.' : 'pp.'} ${pages.join(', ')}';
}

/// Authored practice, not model output. Each answer is tied to its PDF pages.
class PracticeQuizBank {
  const PracticeQuizBank._(this.sources, this.questions);

  final Map<String, PracticeSource> sources;
  final List<PracticeQuestion> questions;

  static Future<PracticeQuizBank> load(AssetBundle bundle) async =>
      PracticeQuizBank.decode(
        await bundle.loadString('assets/data/study-quiz.json'),
      );

  factory PracticeQuizBank.decode(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    if (data['version'] != 1)
      throw const FormatException('Unsupported quiz data');
    final sources = <String, PracticeSource>{};
    for (final item in data['sources'] as List<dynamic>) {
      final id = item['id'] as String;
      final count = item['pageCount'] as int;
      if (sources.containsKey(id) || count < 1) {
        throw const FormatException('Invalid quiz source');
      }
      sources[id] = PracticeSource._(
        id,
        item['title'] as String,
        item['file'] as String,
        count,
        item['subject'] as String,
      );
    }
    final seen = <String>{};
    final questions = <PracticeQuestion>[];
    for (final item in data['questions'] as List<dynamic>) {
      final id = item['id'] as String;
      final source = sources[item['source']];
      final pages = List<int>.from(item['pages'] as List);
      final choices = List<String>.from(item['choices'] as List);
      final answer = item['answer'] as int;
      if (!seen.add(id) ||
          source == null ||
          pages.isEmpty ||
          pages.any((page) => page < 1 || page > source.pageCount) ||
          choices.length < 2 ||
          choices.toSet().length != choices.length ||
          answer < 0 ||
          answer >= choices.length) {
        throw const FormatException('Invalid question or PDF reference');
      }
      questions.add(
        PracticeQuestion._(
          id: id,
          source: source,
          pages: List.unmodifiable(pages),
          prompt: item['prompt'] as String,
          choices: List.unmodifiable(choices),
          answer: answer,
          explanation: item['explanation'] as String,
        ),
      );
    }
    if (questions.isEmpty) throw const FormatException('Empty quiz');
    return PracticeQuizBank._(
      Map.unmodifiable(sources),
      List.unmodifiable(questions),
    );
  }

  Set<String> get subjects => {
    for (final source in sources.values) source.subject,
  };

  List<PracticeQuestion> practice({
    String? subject,
    String? sourceId,
    Random? random,
  }) {
    final picker = random ?? Random();
    final buckets = [
      for (final source in sources.values)
        if ((subject == null || source.subject == subject) &&
            (sourceId == null || source.id == sourceId))
          questions
              .where((question) => question.source.id == source.id)
              .toList()
            ..shuffle(picker),
    ]..shuffle(picker);
    final selected = <PracticeQuestion>[];
    // Take turns across matching sources so a mixed round is not monopolized
    // by the source with the largest question count.
    while (selected.length < 5 && buckets.any((bucket) => bucket.isNotEmpty)) {
      for (final bucket in buckets) {
        if (bucket.isNotEmpty && selected.length < 5) {
          selected.add(bucket.removeLast());
        }
      }
    }
    return List.unmodifiable(selected);
  }
}
