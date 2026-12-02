import 'package:flutter/material.dart';

import '../cloud/study_ai_client.dart';
import '../design.dart';

Future<void> showAiStudyKit(
  BuildContext context, {
  required String title,
  required String subtitle,
  required StudyAnalysisKit kit,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        AiStudyKitPage(title: title, subtitle: subtitle, kit: kit),
  ),
);

class AiStudyKitPage extends StatefulWidget {
  const AiStudyKitPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.kit,
  });

  final String title;
  final String subtitle;
  final StudyAnalysisKit kit;

  @override
  State<AiStudyKitPage> createState() => _AiStudyKitPageState();
}

class _AiStudyKitPageState extends State<AiStudyKitPage> {
  final _picked = <int, int>{};

  @override
  Widget build(BuildContext context) {
    final kit = widget.kit;
    final answered = _picked.length;
    var score = 0;
    for (final entry in _picked.entries) {
      if (entry.key < kit.quiz.length &&
          kit.quiz[entry.key].answerIndex == entry.value) {
        score++;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('AI Study Kit')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          children: [
            DeskHero(
              title: widget.title,
              caption: 'EC2 N8N · ${kit.model.toUpperCase()}',
              subtitle: widget.subtitle,
              meta:
                  '${kit.keyPoints.length} key points · ${kit.quiz.length} quiz questions',
              icon: Icons.auto_awesome_rounded,
              background: blue.surface,
              accent: blue.ink,
            ),
            const SizedBox(height: 12),
            DeskCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MetaLabel(
                    Icons.summarize_outlined,
                    'SUMMARY',
                    color: cobalt.ink,
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    kit.summary,
                    style: deskType(context, 13.5, height: 1.55),
                  ),
                ],
              ),
            ),
            if (kit.keyPoints.isNotEmpty) ...[
              const SizedBox(height: 12),
              DeskCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MetaLabel(
                      Icons.checklist_rounded,
                      'KEY EXAM POINTS',
                      color: blue.ink,
                    ),
                    const SizedBox(height: 8),
                    for (final point in kit.keyPoints) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '• ',
                              style: deskType(
                                context,
                                14,
                                weight: FontWeight.w800,
                                color: cobalt.ink,
                              ),
                            ),
                            Expanded(
                              child: SelectableText(
                                point,
                                style: deskType(context, 13, height: 1.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (kit.quiz.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SectionTitle(
                      'Practice quiz',
                      'Tap an answer to check your understanding.',
                    ),
                  ),
                  if (answered > 0)
                    Pill(
                      'SCORE $score/$answered',
                      background: sky.surface,
                      color: sky.ink,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < kit.quiz.length; i++) ...[
                _QuizQuestionCard(
                  index: i,
                  question: kit.quiz[i],
                  picked: _picked[i],
                  onSelect: (choice) => setState(() => _picked[i] = choice),
                ),
                const SizedBox(height: 9),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _QuizQuestionCard extends StatelessWidget {
  const _QuizQuestionCard({
    required this.index,
    required this.question,
    required this.picked,
    required this.onSelect,
  });

  final int index;
  final StudyQuizQuestion question;
  final int? picked;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final revealed = picked != null;
    return DeskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Q${index + 1}. ${question.question}',
            style: deskType(context, 14, weight: FontWeight.w800, height: 1.4),
          ),
          const SizedBox(height: 8),
          for (var j = 0; j < question.options.length; j++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  backgroundColor: revealed && j == question.answerIndex
                      ? context.deskColor(sky.surface)
                      : null,
                  side: BorderSide(
                    color: revealed && j == question.answerIndex
                        ? context.deskColor(cobalt.ink)
                        : context.deskColor(DeskColors.line),
                  ),
                ),
                onPressed: () => onSelect(j),
                child: Text(
                  '${String.fromCharCode(65 + j)}. ${question.options[j]}',
                  style: deskType(
                    context,
                    12.5,
                    weight: revealed && j == question.answerIndex
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (revealed) ...[
            const SizedBox(height: 4),
            Text(
              '${picked == question.answerIndex ? 'Correct.' : 'Answer: ${String.fromCharCode(65 + question.answerIndex)}.'} ${question.explanation}',
              style: deskType(
                context,
                12,
                color: DeskColors.muted,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
