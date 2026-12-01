import 'package:flutter/material.dart';

import '../design.dart';
import '../study_data.dart';

Future<void> showStudyGuide(
  BuildContext context,
  StudyGuide guide, {
  VoidCallback? practice,
}) => deskSheet(
  context,
  label: 'Offline study guide',
  title: guide.title,
  children: [
    Text(guide.source, style: deskType(context, 11, color: DeskColors.muted)),
    const SizedBox(height: 9),
    Text(guide.intro, style: deskType(context, 13, height: 1.55)),
    if (practice != null) ...[
      const SizedBox(height: 9),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.tonalIcon(
          onPressed: practice,
          icon: const Icon(Icons.quiz_outlined, size: 18),
          label: const Text('Practice this source'),
        ),
      ),
    ],
    const SizedBox(height: 11),
    for (final section in guide.sections) ...[
      Text(
        section.title,
        style: deskType(
          context,
          13,
          color: cobalt.ink,
          weight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        section.body,
        style: deskType(context, 12, color: DeskColors.muted, height: 1.55),
      ),
      const SizedBox(height: 10),
    ],
    DeskCard(
      color: cobalt.surface,
      border: cobalt.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Try it yourself',
            style: deskType(
              context,
              12,
              color: cobalt.ink,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            guide.exercise,
            style: deskType(context, 12, color: cobalt.ink, height: 1.55),
          ),
        ],
      ),
    ),
  ],
);
