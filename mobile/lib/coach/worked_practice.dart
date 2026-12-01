import 'dart:convert';

import 'package:flutter/services.dart';

const financePracticeId = 'tvm-questions';
const simplexPracticeId = 'simplex-activities';

class WorkedStep {
  WorkedStep.fromJson(Map<String, dynamic> value)
    : title = value['title'] as String,
      text = value['text'] as String,
      table = List.unmodifiable(
        (value['table'] as List<dynamic>? ?? const []).map(
          (row) => List<String>.unmodifiable(row as List<dynamic>),
        ),
      );

  final String title, text;
  final List<List<String>> table;
}

class WorkedQuestion {
  WorkedQuestion.fromJson(Map<String, dynamic> value)
    : number = value['number'] as int,
      pages = List<int>.unmodifiable(value['pages'] as List<dynamic>),
      topic = value['topic'] as String,
      title = value['title'] as String,
      prompt = value['prompt'] as String,
      answer = value['answer'] as String,
      steps = List.unmodifiable(
        (value['steps'] as List<dynamic>).map(
          (item) => WorkedStep.fromJson(item as Map<String, dynamic>),
        ),
      );

  final int number;
  final List<int> pages;
  final String topic, title, prompt, answer;
  final List<WorkedStep> steps;

  String get pageLabel =>
      '${pages.length == 1 ? 'p.' : 'pp.'} ${pages.join('–')}';
}

class WorkedPractice {
  WorkedPractice.fromJson(Map<String, dynamic> value)
    : code = value['code'] as String,
      title = value['title'] as String,
      source = value['source'] as String,
      intro = value['intro'] as String,
      questions = List.unmodifiable(
        (value['questions'] as List<dynamic>).map(
          (item) => WorkedQuestion.fromJson(item as Map<String, dynamic>),
        ),
      );

  final String code, title, source, intro;
  final List<WorkedQuestion> questions;
  int? questionIndex(int number) {
    final index = questions.indexWhere((item) => item.number == number);
    return index < 0 ? null : index;
  }

  static Future<Map<String, WorkedPractice>> load(AssetBundle bundle) async {
    try {
      final text = await bundle.loadString('assets/data/worked-practice.json');
      final sets = jsonDecode(text) as Map<String, dynamic>;
      final packs = sets.map(
        (id, value) => MapEntry(
          id,
          WorkedPractice.fromJson(value as Map<String, dynamic>),
        ),
      );
      return Map.unmodifiable(
        packs..removeWhere((_, value) => value.questions.isEmpty),
      );
    } catch (_) {
      // A missing optional workbook must not prevent loading the timetable.
      return const {};
    }
  }
}

/// Only recognize explicit worksheet addresses, never arbitrary questions.
({WorkedPractice pack, WorkedQuestion item})? findWorkedQuestion(
  Map<String, WorkedPractice> packs,
  String input,
) {
  final match = RegExp(
    r'^(tvm|simplex)\s+(?:q(?:uestion)?\s*)?(\d{1,2})\s*\??$',
    caseSensitive: false,
  ).firstMatch(input.trim());
  if (match == null) return null;
  final pack =
      packs[match[1]!.toLowerCase() == 'tvm'
          ? financePracticeId
          : simplexPracticeId];
  final index = pack?.questionIndex(int.parse(match[2]!));
  return pack != null && index != null
      ? (pack: pack, item: pack.questions[index])
      : null;
}
