import '../study_data.dart';

class StudyMatch {
  const StudyMatch(this.guide, this.section);

  final StudyGuide guide;
  final GuideSection? section;
  String get title => section?.title ?? guide.title;
  String get excerpt => section?.body ?? guide.intro;
}

const _filler = {
  'a',
  'an',
  'the',
  'i',
  'of',
  'and',
  'ya',
  'za',
  'na',
  'ni',
  'nini',
  'kwa',
  'vipi',
  'what',
  'is',
  'are',
  'how',
  'why',
  'does',
  'do',
  'me',
  'about',
  'it',
  'explain',
  'tell',
  'help',
  'my',
  'tofauti',
  'kati',
  'versus',
  'vs',
  'can',
  'you',
  'please',
  'quiz',
  'practice',
  'p',
  'pp',
};

Set<String> _terms(String text) => {
  for (final term in RegExp(r'[a-z0-9]+').allMatches(text.toLowerCase()))
    if (!_filler.contains(term[0]!))
      switch (term[0]!) {
        'myths' => 'myth',
        'subnets' => 'subnet',
        _ => term[0]!,
      },
};

/// Search curated headings and aliases, never PDF contents or private notes.
/// Only display sourced excerpts; this does not synthesize new claims.
List<StudyMatch> searchStudyGuides(StudyData data, String query) {
  final wanted = _terms(query);
  if (wanted.isEmpty) return const [];

  int rank(Iterable<String> fields) {
    var best = 0;
    for (final field in fields) {
      final terms = _terms(field);
      final hits = terms.intersection(wanted).length;
      if (hits == 0 || (hits == 1 && terms.length > 1)) continue;
      final exact = hits == terms.length && hits == wanted.length;
      final score = hits * 5 + (exact ? 9 : 0) + (hits == terms.length ? 2 : 0);
      if (score > best) best = score;
    }
    return best;
  }

  final found = <(int, StudyMatch)>[];
  for (final guide in data.guides.values) {
    var score = rank([guide.title, ...guide.search]);
    GuideSection? bestSection;
    for (final section in guide.sections) {
      final next = rank([section.title.split(' · ').first, ...section.search]);
      if (next > score) {
        score = next;
        bestSection = section;
      }
    }
    if (score > 0) found.add((score, StudyMatch(guide, bestSection)));
  }
  if (found.isEmpty) return const [];
  found.sort((a, b) {
    final byScore = b.$1.compareTo(a.$1);
    return byScore != 0
        ? byScore
        : a.$2.guide.title.compareTo(b.$2.guide.title);
  });
  return List.unmodifiable(
    found
        .where((hit) => hit.$1 >= found.first.$1 - 3)
        .take(2)
        .map((hit) => hit.$2),
  );
}
