import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'cloud_config.dart';
import 'study_ai_client.dart';

class CloudStudyDocument {
  const CloudStudyDocument({
    required this.id,
    required this.name,
    required this.course,
    required this.format,
    required this.bytes,
    required this.resourceType,
    required this.cloudinaryPublicId,
    required this.cloudinaryUrl,
    required this.createdAt,
    required this.updatedAt,
    this.mime,
    this.thumbnailUrl,
    this.localVaultId,
    this.aiSummary,
    this.aiKeyPoints = const [],
    this.aiQuiz = const [],
    this.aiAnalyzedAt,
  });

  factory CloudStudyDocument.fromMap(String docId, Map<String, dynamic> map) {
    final rawPoints = (map['aiKeyPoints'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);
    final rawQuiz = (map['aiQuiz'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(StudyQuizQuestion.fromJson)
        .toList(growable: false);
    return CloudStudyDocument(
      id: (map['id'] as String?) ?? docId,
      name: (map['name'] as String?) ?? 'Study document',
      course: (map['course'] as String?) ?? 'general',
      format: (map['format'] as String?) ?? 'pdf',
      bytes: (map['bytes'] as num?)?.toInt() ?? 0,
      resourceType: (map['resourceType'] as String?) ?? 'raw',
      cloudinaryPublicId: (map['cloudinaryPublicId'] as String?) ?? '',
      cloudinaryUrl: (map['cloudinaryUrl'] as String?) ?? '',
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (map['updatedAt'] as num?)?.toInt() ?? 0,
      mime: map['mime'] as String?,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      localVaultId: map['localVaultId'] as String?,
      aiSummary: map['aiSummary'] as String?,
      aiKeyPoints: rawPoints,
      aiQuiz: rawQuiz,
      aiAnalyzedAt: (map['aiAnalyzedAt'] as num?)?.toInt(),
    );
  }

  Map<String, Object> toFirestoreMap() => {
    'id': id,
    'name': name,
    'course': course,
    'format': format,
    'bytes': bytes,
    'resourceType': resourceType,
    'cloudinaryPublicId': cloudinaryPublicId,
    'cloudinaryUrl': cloudinaryUrl,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    if (mime != null && mime!.isNotEmpty) 'mime': mime!,
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty)
      'thumbnailUrl': thumbnailUrl!,
    if (localVaultId != null && localVaultId!.isNotEmpty)
      'localVaultId': localVaultId!,
    if (aiSummary != null && aiSummary!.isNotEmpty) 'aiSummary': aiSummary!,
    if (aiKeyPoints.isNotEmpty) 'aiKeyPoints': aiKeyPoints,
    if (aiQuiz.isNotEmpty)
      'aiQuiz': aiQuiz.map((q) => q.toJson()).toList(growable: false),
    if (aiAnalyzedAt != null) 'aiAnalyzedAt': aiAnalyzedAt!,
  };

  final String id, name, course, format, resourceType;
  final String cloudinaryPublicId, cloudinaryUrl;
  final int bytes, createdAt, updatedAt;
  final String? mime, thumbnailUrl, localVaultId, aiSummary;
  final List<String> aiKeyPoints;
  final List<StudyQuizQuestion> aiQuiz;
  final int? aiAnalyzedAt;

  bool get hasAiKit => aiSummary != null && aiSummary!.isNotEmpty;
  bool get canAiScan =>
      const {'pdf', 'png', 'jpg', 'jpeg', 'webp'}.contains(format.toLowerCase());

  String get sizeLabel => bytes >= 1024 * 1024
      ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MiB'
      : bytes >= 1024
      ? '${(bytes / 1024).toStringAsFixed(0)} KiB'
      : '$bytes B';
}

/// Direct unsigned upload client using Cloudinary preset 'Studyapp'.
/// Never embeds Cloudinary API secret in the APK.
class CloudinaryUploadClient {
  CloudinaryUploadClient({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static const _imageExts = {'png', 'jpg', 'jpeg', 'webp', 'gif'};

  Future<CloudStudyDocument> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String uid,
    required String docId,
    String course = 'general',
    String? mime,
    String? localVaultId,
  }) async {
    if (bytes.isEmpty) {
      throw StateError('Cannot upload an empty file.');
    }
    if (bytes.length > StudyCloudConfig.maxUploadBytes) {
      throw StateError('File exceeds the 20 MiB upload limit.');
    }

    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')
        : 'pdf';
    final isImage = _imageExts.contains(ext) || (mime ?? '').startsWith('image/');
    final resourceType = isImage ? 'image' : 'raw';
    final safeCourse =
        course.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '').isEmpty
            ? 'general'
            : course.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final folder = 'studydesk/$uid/$safeCourse';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${StudyCloudConfig.cloudinaryCloudName}/$resourceType/upload',
    );
    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = StudyCloudConfig.cloudinaryUploadPreset
      ..fields['folder'] = folder
      ..fields['context'] = 'course=$safeCourse|app=studydesk'
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

    final streamed = await _client.send(req).timeout(const Duration(seconds: 45));
    final bodyText = await streamed.stream.bytesToString();
    final decoded = jsonDecode(bodyText);
    if (streamed.statusCode < 200 ||
        streamed.statusCode >= 300 ||
        decoded is! Map<String, dynamic> ||
        decoded['secure_url'] == null ||
        decoded['public_id'] == null) {
      final errMsg = decoded is Map<String, dynamic>
          ? (decoded['error']?['message'] as String?)
          : null;
      throw StateError(errMsg ?? 'Cloudinary upload failed.');
    }

    final secureUrl = decoded['secure_url'] as String;
    final publicId = decoded['public_id'] as String;
    final now = DateTime.now().millisecondsSinceEpoch;
    final thumb = isImage
        ? secureUrl.replaceFirst(
            '/upload/',
            '/upload/c_fill,w_480,h_320,q_auto,f_auto/',
          )
        : null;

    return CloudStudyDocument(
      id: docId,
      name: fileName.length > 180 ? fileName.substring(0, 180) : fileName,
      course: safeCourse,
      format: ((decoded['format'] as String?) ?? ext).toLowerCase(),
      bytes: (decoded['bytes'] as num?)?.toInt() ?? bytes.length,
      resourceType: (decoded['resource_type'] as String?) ?? resourceType,
      cloudinaryPublicId: publicId,
      cloudinaryUrl: secureUrl,
      thumbnailUrl: thumb,
      mime: mime,
      localVaultId: localVaultId,
      createdAt: now,
      updatedAt: now,
    );
  }
}
