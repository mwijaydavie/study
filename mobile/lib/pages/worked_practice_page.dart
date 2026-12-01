import 'package:flutter/material.dart';

import '../coach/worked_practice.dart';
import '../design.dart';

Future<void> openWorkedPractice(
  BuildContext context,
  WorkedPractice pack, {
  int? number,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute<void>(
    builder: (_) => WorkedPracticePage(pack: pack, number: number),
  ),
);

class WorkedPracticePage extends StatefulWidget {
  const WorkedPracticePage({super.key, required this.pack, this.number});

  final WorkedPractice pack;
  final int? number;

  @override
  State<WorkedPracticePage> createState() => _WorkedPracticePageState();
}

class _WorkedPracticePageState extends State<WorkedPracticePage> {
  late int _index = widget.pack.questionIndex(widget.number ?? 1) ?? 0;
  bool _revealed = false;

  void _choose(int index) => setState(() {
    _index = index;
    _revealed = false;
  });

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final item = pack.questions[_index];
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
                      FilledButton.tonalIcon(
                        key: const Key('reveal-worked-solution'),
                        onPressed: () => setState(() => _revealed = !_revealed),
                        icon: Icon(
                          _revealed ? Icons.expand_less : Icons.expand_more,
                        ),
                        label: Text(
                          _revealed
                              ? 'Hide worked solution'
                              : 'Show worked solution',
                        ),
                      ),
                    ],
                  ),
                ),
                if (_revealed) ...[
                  const SizedBox(height: 8),
                  for (final step in item.steps) ...[
                    _SolutionStep(step),
                    const SizedBox(height: 7),
                  ],
                  DeskCard(
                    color: green.surface,
                    border: green.surface,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MetaLabel(
                          Icons.check_rounded,
                          'ANSWER CHECK',
                          color: green.ink,
                        ),
                        const SizedBox(height: 5),
                        SelectableText(
                          item.answer,
                          style: deskType(context, 14, height: 1.5),
                        ),
                      ],
                    ),
                  ),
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
