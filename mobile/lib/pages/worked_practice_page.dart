import 'package:flutter/material.dart';

import '../cloud/study_ai_client.dart';
import '../cloud/study_cloud_controller.dart';
import '../coach/worked_practice.dart';
import '../design.dart';
import '../study_data.dart';
import 'study_guide_sheet.dart';

Future<void> openWorkedPractice(
  BuildContext context,
  WorkedPractice pack, {
  int? number,
  Map<String, StudyGuide> guides = const {},
  StudyCloudController? cloud,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute<void>(
    builder: (_) => WorkedPracticePage(
      pack: pack,
      number: number,
      guides: guides,
      cloud: cloud,
    ),
  ),
);

class WorkedPracticePage extends StatefulWidget {
  const WorkedPracticePage({
    super.key,
    required this.pack,
    this.number,
    this.guides = const {},
    this.cloud,
  });

  final WorkedPractice pack;
  final int? number;
  final Map<String, StudyGuide> guides;
  final StudyCloudController? cloud;

  @override
  State<WorkedPracticePage> createState() => _WorkedPracticePageState();
}

enum _SolutionMode { hidden, guided, complete }

class _WorkedPracticePageState extends State<WorkedPracticePage> {
  late int _index = widget.pack.questionIndex(widget.number ?? 1) ?? 0;
  var _mode = _SolutionMode.hidden;
  int _step = 0;
  bool _aiBusy = false;
  String? _aiError;
  WorkedAiExplanation? _aiExplanation;

  void _choose(int index) => setState(() {
    _index = index;
    _mode = _SolutionMode.hidden;
    _step = 0;
    _aiExplanation = null;
    _aiError = null;
  });

  Future<void> _askAi(WorkedQuestion item, String language) async {
    final cloud = widget.cloud;
    if (cloud == null || _aiBusy) return;
    setState(() {
      _aiBusy = true;
      _aiError = null;
    });
    try {
      final packId = widget.pack.code == 'FN200'
          ? financePracticeId
          : simplexPracticeId;
      final explanation = await cloud.explainWorkedLesson(
        packId: packId,
        item: item,
        source: widget.pack.source,
        language: language,
      );
      if (mounted) setState(() => _aiExplanation = explanation);
    } catch (e) {
      if (mounted) {
        setState(
          () => _aiError =
              'Could not reach EC2 n8n AI tutor. Your offline worked steps remain available.',
        );
      }
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  String? _formulaClue(WorkedQuestion item) => switch (item.topic) {
    'Simple interest' =>
      'Clue: simple interest. I = P × r × t; rate ni decimal na time inatumia unit ya rate. Tafuta kile swali limeuliza, si lazima final amount.',
    'Compound interest' =>
      'Clue: compounded. Interest inaongezwa kwenye balance. Match rate na periods, kisha tumia ^ kwenye calculator.',
    'Present value' =>
      'Clue: worth today. Tunaanzia future amount na kurudi nyuma; divide kwa growth factor, usi-multiply.',
    'Annuities' =>
      'Clue: deposit au payment inarudiwa. Check kama inalipwa mwanzo au mwisho wa kila period kabla ya kuchagua formula.',
    'Simplex' =>
      'Anza na variables, constraints na slack. Keep Cj fixed; badilisha pivot row nzima hadi RHS.',
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final item = pack.questions[_index];
    final complete = _mode == _SolutionMode.complete;
    final guided = _mode == _SolutionMode.guided;
    final companion =
        widget.guides[pack.code == 'FN200'
            ? const [
                'finance-function',
                'finance-instruments',
                'finance-risk-return',
              ][(item.number - 1) % 3]
            : 'simplex'];
    return Scaffold(
      appBar: AppBar(title: Text('${pack.code} · Practice')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
              children: [
                MetaLabel(
                  Icons.offline_pin_outlined,
                  'WORKED PRACTICE · OFFLINE',
                  color: blue.ink,
                ),
                const SizedBox(height: 6),
                Text(
                  pack.title,
                  style: deskType(context, 24, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  pack.source,
                  style: deskType(context, 11, color: DeskColors.muted),
                ),
                const SizedBox(height: 7),
                Text(pack.intro, style: deskType(context, 13, height: 1.45)),
                const SizedBox(height: 13),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous question',
                      onPressed: _index > 0 ? () => _choose(_index - 1) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: DropdownButton<int>(
                        key: const Key('worked-question-picker'),
                        isExpanded: true,
                        value: _index,
                        onChanged: (value) {
                          if (value != null) _choose(value);
                        },
                        items: [
                          for (var i = 0; i < pack.questions.length; i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(
                                'Q${pack.questions[i].number} · ${pack.questions[i].title}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next question',
                      onPressed: _index < pack.questions.length - 1
                          ? () => _choose(_index + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                DeskCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MetaLabel(
                        Icons.edit_note_outlined,
                        'Q${item.number} · ${item.topic} · ${item.pageLabel}',
                        color: blue.ink,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.title,
                        style: deskType(context, 18, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 7),
                      SelectableText(
                        item.prompt,
                        style: deskType(context, 14, height: 1.55),
                      ),
                      const SizedBox(height: 11),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('start-worked-tutor'),
                            onPressed: () => setState(() {
                              _mode = guided
                                  ? _SolutionMode.hidden
                                  : _SolutionMode.guided;
                              _step = 0;
                            }),
                            icon: const Icon(Icons.school_outlined, size: 18),
                            label: Text(
                              guided
                                  ? 'End guided steps'
                                  : 'Guide me step by step',
                            ),
                          ),
                          FilledButton.tonalIcon(
                            key: const Key('reveal-worked-solution'),
                            onPressed: () => setState(() {
                              _mode = complete
                                  ? _SolutionMode.hidden
                                  : _SolutionMode.complete;
                              _step = 0;
                            }),
                            icon: Icon(
                              complete ? Icons.expand_less : Icons.expand_more,
                            ),
                            label: Text(
                              complete
                                  ? 'Hide worked solution'
                                  : 'Show worked solution',
                            ),
                          ),
                          if (widget.cloud != null) ...[
                            TextButton.icon(
                              onPressed: _aiBusy
                                  ? null
                                  : () => _askAi(item, 'sw'),
                              icon: const Icon(
                                Icons.auto_awesome_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _aiBusy ? 'Explaining…' : 'AI Explain (SW)',
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _aiBusy
                                  ? null
                                  : () => _askAi(item, 'en'),
                              icon: const Icon(
                                Icons.auto_awesome_outlined,
                                size: 17,
                              ),
                              label: const Text('AI (EN)'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (_aiError case final err?) ...[
                  const SizedBox(height: 8),
                  DeskCard(
                    color: danger.surface,
                    border: danger.surface,
                    child: Text(
                      err,
                      style: deskType(context, 12, color: danger.ink),
                    ),
                  ),
                ],
                if (_aiExplanation case final ai?) ...[
                  const SizedBox(height: 8),
                  DeskCard(
                    color: blue.surface,
                    border: blue.surface,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MetaLabel(
                          Icons.auto_awesome_rounded,
                          'AI TUTOR · ${ai.model.toUpperCase()} (EC2 N8N)',
                          color: blue.ink,
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          ai.concept,
                          style: deskType(
                            context,
                            13.5,
                            weight: FontWeight.w700,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < ai.steps.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: SelectableText(
                              '${i + 1}. ${ai.steps[i]}',
                              style: deskType(context, 13, height: 1.45),
                            ),
                          ),
                        ],
                        if (ai.check.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Check: ${ai.check}',
                            style: deskType(
                              context,
                              12.5,
                              weight: FontWeight.w700,
                              color: cobalt.ink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (guided) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _step < item.steps.length
                          ? 'Step ${_step + 1} of ${item.steps.length}'
                          : 'Steps complete · check your result',
                      key: const Key('worked-tutor-progress'),
                      style: deskType(context, 13, weight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (_formulaClue(item) case final clue? when _step == 0) ...[
                    Text(clue, style: deskType(context, 13, height: 1.45)),
                    const SizedBox(height: 6),
                  ],
                  if (_step < item.steps.length)
                    _SolutionStep(item.steps[_step]),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (_step > 0)
                        TextButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back a step'),
                        ),
                      if (_step < item.steps.length)
                        FilledButton.tonal(
                          key: const Key('worked-tutor-next-step'),
                          onPressed: () => setState(() => _step++),
                          child: Text(
                            _step + 1 < item.steps.length
                                ? 'Nimeelewa · Next step'
                                : 'Check my answer',
                          ),
                        ),
                    ],
                  ),
                ],
                if (complete) ...[
                  const SizedBox(height: 8),
                  for (final step in item.steps) ...[
                    _SolutionStep(step),
                    const SizedBox(height: 7),
                  ],
                ],
                if (complete || (guided && _step >= item.steps.length)) ...[
                  DeskCard(
                    key: const Key('worked-answer-check'),
                    color: sky.surface,
                    border: sky.surface,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MetaLabel(
                          Icons.check_rounded,
                          'ANSWER CHECK',
                          color: sky.ink,
                        ),
                        const SizedBox(height: 5),
                        SelectableText(
                          item.answer,
                          style: deskType(context, 14, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  if (companion != null) ...[
                    const SizedBox(height: 8),
                    DeskCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MetaLabel(
                            Icons.auto_stories_outlined,
                            'NOTES PEMBENI',
                            color: blue.ink,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            companion.intro,
                            style: deskType(context, 13, height: 1.45),
                          ),
                          TextButton(
                            onPressed: () => showStudyGuide(context, companion),
                            child: Text(companion.title),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SolutionStep extends StatelessWidget {
  const _SolutionStep(this.step);

  final WorkedStep step;

  @override
  Widget build(BuildContext context) => DeskCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step.title,
          style: deskType(
            context,
            14,
            weight: FontWeight.w800,
            color: blue.ink,
          ),
        ),
        const SizedBox(height: 7),
        if (step.table.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder.all(
                color: context.deskColor(DeskColors.line),
              ),
              children: [
                for (var i = 0; i < step.table.length; i++)
                  TableRow(
                    decoration: BoxDecoration(
                      color: i < 2 || i == step.table.length - 1
                          ? context.deskColor(blue.surface)
                          : null,
                    ),
                    children: [
                      for (final entry in step.table[i])
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 6,
                          ),
                          child: Text(
                            entry,
                            textAlign: TextAlign.center,
                            style: deskType(
                              context,
                              11,
                              weight: i < 2 ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        SelectableText(step.text, style: deskType(context, 13, height: 1.55)),
      ],
    ),
  );
}
