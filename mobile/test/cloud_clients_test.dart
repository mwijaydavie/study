import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:studydesk/cloud/cloud_config.dart';
import 'package:studydesk/cloud/cloudinary_client.dart';
import 'package:studydesk/cloud/study_ai_client.dart';

void main() {
  test('StudyAiClient sends Swanglish tutor query and parses reply', () async {
    final mock = MockClient((req) async {
      expect(req.url.toString(), StudyCloudConfig.n8nHubUrl);
      expect(req.headers['Authorization'], 'Bearer test-jwt');
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['mode'], 'tutor');
      expect(body['language'], 'sw');
      expect(body['course'], 'FN200');
      return http.Response(
        jsonEncode({
          'success': true,
          'mode': 'tutor',
          'reply': 'PV = FV / (1 + r)^n',
          'model': 'openai/gpt-oss-120b',
          'provider': 'n8n-ec2',
        }),
        200,
      );
    });

    final client = StudyAiClient(client: mock);
    final res = await client.askTutor(
      message: 'PV formula ni ipi?',
      course: 'FN200',
      language: 'sw',
      idToken: 'test-jwt',
    );
    expect(res.reply, contains('PV = FV'));
    expect(res.model, 'openai/gpt-oss-120b');
  });

  test('StudyAiClient parses PDF/notes analysis summary and quiz', () async {
    final mock = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['mode'], 'analyze');
      return http.Response(
        jsonEncode({
          'success': true,
          'mode': 'analyze',
          'summary': 'Muhtasari wa IS274 Software Myths.',
          'keyPoints': ['Brooks Law', 'Requirements clarity'],
          'quiz': [
            {
              'question': 'Brooks Law inahusu nini?',
              'options': ['Adding staff to late project', 'SQL', 'IP', 'TVM'],
              'answerIndex': 0,
              'explanation': 'Adding programmers to a late project makes it later.',
            },
          ],
          'model': 'gemini-2.5-flash',
        }),
        200,
      );
    });

    final client = StudyAiClient(client: mock);
    final kit = await client.analyzeMaterial(
      fileName: 'IS274.pdf',
      course: 'IS274',
      cloudinaryUrl: 'https://res.cloudinary.com/gtxi7d4f/raw/upload/v1/doc.pdf',
      format: 'pdf',
    );
    expect(kit.summary, contains('IS274'));
    expect(kit.keyPoints, hasLength(2));
    expect(kit.quiz.single.answerIndex, 0);
  });

  test('CloudinaryUploadClient uploads with unsigned Studyapp preset and scoped folder', () async {
    final mock = MockClient((req) async {
      expect(
        req.url.toString(),
        'https://api.cloudinary.com/v1_1/${StudyCloudConfig.cloudinaryCloudName}/raw/upload',
      );
      expect(req.body, contains('Studyapp'));
      expect(req.body, contains('studydesk/owner-1/FN200'));
      return http.Response(
        jsonEncode({
          'public_id': 'studydesk/owner-1/FN200/notes.pdf',
          'secure_url':
              'https://res.cloudinary.com/gtxi7d4f/raw/upload/v1/studydesk/owner-1/FN200/notes.pdf',
          'resource_type': 'raw',
          'format': 'pdf',
          'bytes': 12,
        }),
        200,
      );
    });

    final uploader = CloudinaryUploadClient(client: mock);
    final doc = await uploader.uploadBytes(
      bytes: Uint8List.fromList(utf8.encode('%PDF-1.7 test')),
      fileName: 'notes.pdf',
      uid: 'owner-1',
      docId: '0123456789abcdef0123456789abcdef',
      course: 'FN200',
      mime: 'application/pdf',
    );
    expect(doc.cloudinaryPublicId, 'studydesk/owner-1/FN200/notes.pdf');
    expect(doc.cloudinaryUrl, startsWith('https://res.cloudinary.com/gtxi7d4f/'));
    expect(doc.canAiScan, true);
  });
}
