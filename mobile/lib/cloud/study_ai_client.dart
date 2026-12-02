import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../coach/worked_practice.dart';
import 'cloud_config.dart';

class StudyAiReply {
  const StudyAiReply({
    required this.reply,
    required this.model,
    required this.provider,
  });

  final String reply;
  final String model;
  final String provider;
}

class WorkedAiExplanation {
  const WorkedAiExplanation({
    required this.concept,
    required this.steps,
    required this.check,
    required this.model,
    required this.verifiedAnswer,
  });

  final String concept;
  final List<String> steps;
  final String check;
  final String model;
  final String verifiedAnswer;
}

class StudyQuizQuestion {
  const StudyQuizQuestion({
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  factory StudyQuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = (json['options'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(growable: false);
    final rawIdx = (json['answerIndex'] as num?)?.toInt() ?? 0;
    final safeIdx = rawOptions.isEmpty
        ? 0
        : rawIdx.clamp(0, rawOptions.length - 1);
    return StudyQuizQuestion(
      question: (json['question'] as String? ?? '').trim(),
      options: rawOptions,
      answerIndex: safeIdx,
      explanation: (json['explanation'] as String? ?? '').trim(),
    );
  }

  Map<String, Object> toJson() => {
    'question': question,
    'options': options,
    'answerIndex': answerIndex,
    'explanation': explanation,
  };

  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
}

class StudyAnalysisKit {
  const StudyAnalysisKit({
    required this.summary,
    required this.keyPoints,
    required this.quiz,
    required this.model,
  });

  final String summary;
  final List<String> keyPoints;
  final List<StudyQuizQuestion> quiz;
  final String model;
}

/// Client for Mwijay's EC2 n8n StudyDesk AI & Cloudinary Ops Hub.
class StudyAiClient {
  StudyAiClient({http.Client? client, String? endpoint})
    : _client = client ?? http.Client(),
      _endpoint = Uri.parse(endpoint ?? StudyCloudConfig.n8nHubUrl);

  final http.Client _client;
  final Uri _endpoint;

  Future<Map<String, dynamic>> _post(
    Map<String, Object?> payload, {
    String? idToken,
    Duration timeout = const Duration(seconds: 35),
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (idToken != null && idToken.isNotEmpty)
        'Authorization': 'Bearer $idToken',
    };
    final response = await _client
        .post(_endpoint, headers: headers, body: jsonEncode(payload))
        .timeout(timeout);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected response from StudyDesk AI hub.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        (decoded['reply'] as String?) ??
            (decoded['message'] as String?) ??
            'StudyDesk AI hub returned an error.',
      );
    }
    return decoded;
  }

  Future<StudyAiReply> askTutor({
    required String message,
    String course = '',
    String context = '',
    List<Map<String, String>> history = const [],
    String language = 'sw',
    String? idToken,
  }) async {
    final json = await _post({
      'mode': 'tutor',
      'language': language,
      'course': course,
      'message': message,
      'context': context,
      'history': history,
    }, idToken: idToken);
    if (json['success'] != true) {
      throw StateError(
        (json['reply'] as String?) ?? 'AI tutor could not answer right now.',
      );
    }
    return StudyAiReply(
      reply: (json['reply'] as String? ?? '').trim(),
      model: (json['model'] as String? ?? 'n8n-ec2').trim(),
      provider: (json['provider'] as String? ?? 'n8n-ec2').trim(),
    );
  }

  Future<WorkedAiExplanation> explainWorkedLesson({
    required String packId,
    required WorkedQuestion item,
    required String source,
    String language = 'sw',
    String? idToken,
  }) async {
    final json = await _post({
      'mode': 'tutor',
      'language': language,
      'lesson': {
        'packId': packId,
        'number': item.number,
        'title': item.title,
        'topic': item.topic,
        'source': source,
        'pages': item.pages,
        'question': item.prompt,
        'workedSteps': [
          for (final step in item.steps)
            {'title': step.title, 'text': step.text},
        ],
        'verifiedAnswer': item.answer,
      },
    }, idToken: idToken);
    if (json['success'] != true) {
      throw StateError(
        (json['reply'] as String?) ??
            'AI tutor is busy. Your offline worked steps are still available.',
      );
    }
    return WorkedAiExplanation(
      concept: (json['concept'] as String? ?? '').trim(),
      steps: (json['steps'] as List<dynamic>? ?? const [])
          .map((s) => s.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList(growable: false),
      check: (json['check'] as String? ?? '').trim(),
      model: (json['model'] as String? ?? 'n8n-ec2').trim(),
      verifiedAnswer: (json['verifiedAnswer'] as String? ?? item.answer).trim(),
    );
  }

  Future<StudyAnalysisKit> analyzeMaterial({
    String? cloudinaryUrl,
    String? format,
    required String fileName,
    String course = 'UAUT BIT Year 2',
    String language = 'sw',
    String? extractedText,
    String? idToken,
  }) async {
    final json = await _post(
      {
        'mode': 'analyze',
        if (cloudinaryUrl != null) 'cloudinaryUrl': cloudinaryUrl,
        if (format != null) 'format': format,
        'fileName': fileName,
        'course': course,
        'language': language,
        if (extractedText != null) 'extractedText': extractedText,
      },
      idToken: idToken,
      timeout: const Duration(seconds: 48),
    );
    if (json['success'] != true) {
      throw StateError(
        (json['reply'] as String?) ?? 'Could not analyze this document.',
      );
    }
    final points = (json['keyPoints'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    final quiz = (json['quiz'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StudyQuizQuestion.fromJson)
        .where((q) => q.question.isNotEmpty && q.options.length >= 2)
        .toList(growable: false);
    return StudyAnalysisKit(
      summary: (json['summary'] as String? ?? '').trim(),
      keyPoints: points,
      quiz: quiz,
      model: (json['model'] as String? ?? 'gemini-2.5-flash').trim(),
    );
  }

  Future<bool> deleteCloudinaryAsset({
    required String idToken,
    required String publicId,
    String resourceType = 'raw',
  }) async {
    final json = await _post(
      {
        'mode': 'cloudinary_delete',
        'publicId': publicId,
        'resourceType': resourceType,
      },
      idToken: idToken,
      timeout: const Duration(seconds: 20),
    );
    return json['remoteDeleted'] == true;
  }
}
