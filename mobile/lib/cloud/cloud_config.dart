/// Non-secret cloud configuration for StudyDesk Android APK & Web.
///
/// Account ownership reference (keep secrets strictly out of client code):
/// - Firebase (`studydesk-uaut`, Spark free): davidbyanmwijage@gmail.com
/// - Cloudinary (`gtxi7d4f`, preset `Studyapp`): noellyne.ai@gmail.com
/// - EC2 n8n AI Hub (`mwijay.duckdns.org`): faidahq.tz@gmail.com
class StudyCloudConfig {
  const StudyCloudConfig._();

  static const String firebaseProjectId = 'studydesk-uaut';
  static const String cloudinaryCloudName = 'gtxi7d4f';
  static const String cloudinaryUploadPreset = 'Studyapp';
  static const String n8nHubUrl =
      'https://mwijay.duckdns.org/webhook/studydesk-hub';

  static const int maxUploadBytes = 20 * 1024 * 1024; // 20 MiB

  static const List<({String id, String label})> courses = [
    (id: 'FN200', label: 'FN200 · Finance'),
    (id: 'ST119', label: 'ST119 · Operations Research'),
    (id: 'IS274', label: 'IS274 · OOAD'),
    (id: 'IS264', label: 'IS264 · Databases'),
    (id: 'networking', label: 'Networking'),
    (id: 'CS243', label: 'CS243 · Computer Admin'),
    (id: 'IS237', label: 'IS237 · Algorithms'),
    (id: 'general', label: 'General'),
  ];
}
