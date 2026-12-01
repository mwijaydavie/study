import '../coach/worked_practice.dart';
import 'personal_documents.dart';

/// The index stores filenames and links to curated readings, not PDFs or URLs.
/// Originals appear here only when the owner imports a matching local copy.
class StudySource {
  const StudySource(
    this.id,
    this.group,
    this.title,
    this.filename, {
    this.guides = const [],
    this.pack,
    this.aliases = const [],
  });

  final String id, group, title, filename;
  final List<String> guides, aliases;
  final String? pack;

  static String _key(String filename) => filename
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'\s*\(\d+\)(?=\.pdf$)'), '')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  bool matches(PersonalDocument document) =>
      document.formatLabel == 'PDF' &&
      [filename, ...aliases].any((name) => _key(name) == _key(document.name));
}

const studySources = [
  StudySource(
    'instruments',
    'FN200',
    'Financial instruments',
    'AN OVERVIEW OF FINANCE INSTRUMENTS.pdf',
    guides: ['finance-instruments'],
  ),
  StudySource(
    'function',
    'FN200',
    'The finance function',
    'THE FINANCE FUNCTION.pdf',
    guides: ['finance-function'],
  ),
  StudySource(
    'risk',
    'FN200',
    'Risk and return analysis',
    'Risk and Return Analysis.pdf',
    guides: ['finance-risk-return'],
  ),
  StudySource(
    'tvm',
    'FN200',
    'Time value of money',
    'TIME VALUE OF MONEY.pdf',
    guides: ['finance-tvm'],
  ),
  StudySource(
    'tvm-worksheet',
    'FN200',
    'TVM questions',
    'TVM_QUESTIONS[1].pdf',
    pack: financePracticeId,
    aliases: ['tvm-questions.pdf'],
  ),
  StudySource(
    'simplex-worksheet',
    'ST119',
    'Simplex student activities',
    'STUDENT ACTIVITIES-BBIT2.pdf',
    pack: simplexPracticeId,
  ),
  StudySource(
    'intro-ooad',
    'IS274',
    'Introduction to OOAD',
    'Introduction-OOAD.pdf',
    guides: ['ooad-myths', 'ooad'],
  ),
  StudySource(
    'group-work',
    'IS264',
    'Database group work',
    'COMPLETE GROUPS WORK.pdf',
    guides: ['sql'],
  ),
  StudySource(
    'ip',
    'Networking',
    'Unit I · IP fundamentals',
    'UNIT I.pdf',
    guides: ['ip'],
    aliases: ['unit-01-ip-fundamentals.pdf'],
  ),
  StudySource(
    'subnet',
    'Networking',
    'Unit II · Subnetting',
    'UNIT II.pdf',
    guides: ['subnet'],
    aliases: ['unit-02-subnetting.pdf'],
  ),
  StudySource(
    'timetable',
    'Timetable',
    'UAUT revised timetable',
    'CoEIT_BIT_Weekly_Class_Timetable_2026_2027 UPDATED REVISED DRAFT.pdf',
    aliases: ['coeit-bit-revised-draft.pdf'],
  ),
];
