import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/personal_blue_theme.dart';
import '../cloud/study_ai_client.dart';
import '../cloud/study_cloud_controller.dart';
import '../coach/assistant_preferences.dart';
import '../coach/desk_answers.dart';
import '../coach/knowledge_search.dart';
import '../coach/worked_practice.dart';
import '../design.dart';
import '../study_data.dart';
import '../workspace.dart';
import 'study_guide_sheet.dart';
import 'worked_practice_page.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({
    super.key,
    required this.data,
    required this.workspace,
    required this.now,
    required this.openSettings,
    required this.openSchedule,
    required this.openFolder,
    required this.openCoach,
    this.cloud,
    this.initialQuery = '',
  });
  final StudyData data;
  final Workspace workspace;
  final DateTime Function() now;
  final VoidCallback openSettings, openSchedule;
  final ValueChanged<String> openFolder;
  final ValueChanged<String?> openCoach;
  final StudyCloudController? cloud;
  final String initialQuery;

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  late final _input = TextEditingController(text: widget.initialQuery);
  late var _query = widget.initialQuery.trim();
  String? _pinStatus;
  String _aiLang = 'sw';
  bool _aiBusy = false;
  String? _aiError;
  StudyAiReply? _aiReply;

  void _run(String query) {
    FocusScope.of(context).unfocus();
    _input.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    setState(() {
      _query = query.trim();
      _pinStatus = null;
      _aiError = null;
      _aiReply = null;
    });
  }

  Future<void> _askOnlineAi(String language) async {
    final cloud = widget.cloud;
    final question = _query.isNotEmpty ? _query : _input.text.trim();
    if (cloud == null || question.isEmpty || _aiBusy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _query = question;
      _aiLang = language;
      _aiBusy = true;
      _aiError = null;
    });
    try {
      final reply = await cloud.askTutor(
        message: question,
        language: language,
      );
      if (mounted) setState(() => _aiReply = reply);
    } catch (_) {
      if (mounted) {
        setState(
          () => _aiError =
              'Could not reach EC2 n8n AI hub. Offline guides and timetable remain available.',
        );
      }
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Future<void> _pin() async {
    final captured = _query;
    final result = await widget.workspace.assistant.pin(captured);
    if (!mounted || _query != captured) return;
    setState(
      () => _pinStatus = switch (result) {
        PinResult.saved => 'Pinned on Home.',
        PinResult.sessionOnly =>
          'Pinned for this visit only; local storage is unavailable.',
        PinResult.off => 'Turn on note memory in AI Settings first.',
        PinResult.invalid =>
          'Use a note between 1 and ${AssistantPreferences.noteLimit} characters.',
        PinResult.duplicate => 'This note is already pinned.',
        PinResult.full =>
          'Home already has ${AssistantPreferences.maxPins} pins. Unpin one before saving another.',
      },
    );
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Widget _deviceAnswer(DeskIntent intent, DateTime now) {
    final answer = answerOnDevice(
      intent: intent,
      data: widget.data,
      journal: widget.workspace.studyJournal,
      now: now,
      use24Hour: widget.workspace.use24Hour,
      tone: widget.workspace.assistant.tone,
    );
    return DeskCard(
      key: const Key('assistant-answer'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              answer.title,
              style: deskType(context, 20, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            answer.detail,
            style: deskType(context, 13, height: 1.5, color: DeskColors.muted),
          ),
          for (final line in answer.lines) ...[
            const SizedBox(height: 6),
            Text(line, style: deskType(context, 13, height: 1.4)),
          ],
          if (intent == DeskIntent.unknown) ...[
            const SizedBox(height: 8),
            Text(_query, style: deskType(context, 13, height: 1.4)),
          ],
          if (intent == DeskIntent.today ||
              intent == DeskIntent.tomorrow ||
              intent == DeskIntent.nextClass)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: widget.openSchedule,
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('Open timetable'),
              ),
            ),
          if (intent == DeskIntent.finance)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => widget.openFolder('FN200'),
                child: const Text('Open FN200 guides'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _knowledgeCard(StudyMatch match) {
    final guide = match.guide;
    final source = guide.quizSource;
    final practice =
        source != null &&
            widget.data.practiceQuiz?.sources.containsKey(source) == true
        ? () => widget.openCoach(source)
        : null;
    return DeskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MetaLabel(
            Icons.auto_stories_outlined,
            'FROM YOUR OFFLINE NOTES',
            color: cobalt.ink,
          ),
          const SizedBox(height: 7),
          Semantics(
            header: true,
            child: Text(
              match.title,
              style: deskType(context, 18, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 7),
          Text(match.excerpt, style: deskType(context, 13, height: 1.5)),
          const SizedBox(height: 7),
          Text(
            guide.source,
            style: deskType(context, 11, color: DeskColors.muted, height: 1.4),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              FilledButton.tonal(
                onPressed: () =>
                    showStudyGuide(context, guide, practice: practice),
                child: const Text('Read full guide'),
              ),
              if (practice != null)
                TextButton(
                  onPressed: practice,
                  child: const Text('Practice this source'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _practiceTile(WorkedPractice pack, {WorkedQuestion? item}) => ListTile(
    key: Key(
      item == null
          ? 'assistant-practice-${pack.code}'
          : 'assistant-worked-match',
    ),
    contentPadding: EdgeInsets.zero,
    leading: DeskGlyph(courseIcon(pack.code), tones: blue),
    title: Text(
      item == null ? pack.title : 'Q${item.number} · ${item.title}',
      style: deskType(context, 13, weight: FontWeight.w800),
    ),
    subtitle: Text(
      item == null
          ? '${pack.questions.length} questions · worked solutions'
          : '${pack.source} · ${item.pageLabel}',
      style: deskType(context, 11, color: DeskColors.muted),
    ),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => openWorkedPractice(
      context,
      pack,
      number: item?.number,
      guides: widget.data.guides,
      cloud: widget.cloud,
    ),
  );

  Widget _practiceShelf() => DeskCard(
    color: blue.surface,
    border: blue.surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MetaLabel(Icons.edit_note_rounded, 'YOUR WORKSHEETS', color: blue.ink),
        const SizedBox(height: 6),
        Text(
          'Try a question, then reveal steps one at a time',
          style: deskType(context, 16, weight: FontWeight.w800),
        ),
        for (final id in [financePracticeId, simplexPracticeId])
          if (widget.data.workedPractice[id] case final pack?)
            _practiceTile(pack),
        TextButton.icon(
          onPressed: () => widget.openFolder('FN200'),
          icon: const Icon(Icons.folder_open_outlined, size: 17),
          label: const Text('Browse the four FN200 guides'),
        ),
      ],
    ),
  );

  Widget _capture(AssistantPreferences prefs) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (prefs.memory)
        TextButton.icon(
          key: const Key('pin-capture'),
          onPressed: _pin,
          icon: const Icon(Icons.push_pin_outlined, size: 17),
          label: const Text('Pin note'),
        )
      else
        TextButton(
          onPressed: widget.openSettings,
          child: const Text('Enable pins in AI Settings'),
        ),
      if (_pinStatus case final status?)
        Semantics(
          liveRegion: true,
          child: Text(status, style: deskType(context, 12, height: 1.4)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final prefs = widget.workspace.assistant;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personal AI'),
        actions: [
          IconButton(
            tooltip: 'AI Settings',
            onPressed: widget.openSettings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: AmbientBlueBackdrop(
        child: SafeArea(
          top: false,
          child: ListenableBuilder(
            listenable: Listenable.merge([
              prefs,
              widget.workspace.studyJournal,
            ]),
            builder: (context, _) {
              final now = widget.now();
              final intent = deskIntent(_query);
              final worked = findWorkedQuestion(
                widget.data.workedPractice,
                _query,
              );
              final matches =
                  intent == DeskIntent.unknown || intent == DeskIntent.risk
                  ? searchStudyGuides(widget.data, _query)
                  : const <StudyMatch>[];
              return DeskPage(
                clock: CampusClock.at(now),
                children: [
                  DeskHero(
                    title: 'Tujisome, Mwijay.',
                    caption: 'YOUR OFFLINE STUDY COACH',
                    subtitle:
                        'Find a class, look up a concept, or work through a question from your notes.',
                    meta: 'Bundled guides · No internet needed',
                    icon: Icons.auto_awesome_rounded,
                    background: blue.surface,
                    accent: blue.ink,
                  ),
                  const SizedBox(height: 12),
                  BlueGlass(
                    radius: 18,
                    blur: 14,
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          key: const Key('assistant-input'),
                          controller: _input,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              AssistantPreferences.noteLimit,
                            ),
                          ],
                          textInputAction: TextInputAction.search,
                          onSubmitted: _run,
                          decoration: InputDecoration(
                            labelText: 'Topic, class lookup or private note',
                            hintText: 'Try “TVM Q13” or “ratiba ya leo”',
                            filled: true,
                            fillColor: context.deskColor(DeskColors.white),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              key: const Key('assistant-send'),
                              tooltip: 'Look up on device',
                              onPressed: () => _run(_input.text),
                              icon: const Icon(Icons.search_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 5,
                          runSpacing: 3,
                          children: [
                            for (final query in const [
                              'Leo',
                              'Kesho',
                              'Next class',
                              'Study log',
                            ])
                              ActionChip(
                                label: Text(query),
                                onPressed: () => _run(query),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_query.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    if (worked != null)
                      DeskCard(
                        child: _practiceTile(worked.pack, item: worked.item),
                      )
                    else ...[
                      if (matches.isEmpty) _deviceAnswer(intent, now),
                      for (final match in matches) ...[
                        _knowledgeCard(match),
                        const SizedBox(height: 7),
                      ],
                      if (intent == DeskIntent.unknown) _capture(prefs),
                    ],
                    if (widget.cloud != null) ...[
                      const SizedBox(height: 8),
                      DeskCard(
                        color: blue.surface,
                        border: blue.surface,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MetaLabel(
                              Icons.auto_awesome_rounded,
                              'EC2 N8N AI STUDY TUTOR',
                              color: blue.ink,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: _aiBusy
                                      ? null
                                      : () => _askOnlineAi('sw'),
                                  icon: const Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    _aiBusy && _aiLang == 'sw'
                                        ? 'Thinking…'
                                        : 'Ask AI (Swanglish)',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _aiBusy
                                      ? null
                                      : () => _askOnlineAi('en'),
                                  icon: const Icon(
                                    Icons.translate_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    _aiBusy && _aiLang == 'en'
                                        ? 'Thinking…'
                                        : 'Ask AI (English)',
                                  ),
                                ),
                              ],
                            ),
                            if (_aiError case final err?) ...[
                              const SizedBox(height: 8),
                              Text(
                                err,
                                style: deskType(
                                  context,
                                  12,
                                  color: danger.ink,
                                ),
                              ),
                            ],
                            if (_aiReply case final ai?) ...[
                              const SizedBox(height: 10),
                              SelectableText(
                                ai.reply,
                                style: deskType(context, 13, height: 1.5),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${ai.model} · ${ai.provider}',
                                style: deskType(
                                  context,
                                  10.5,
                                  color: DeskColors.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                  if (_query.isEmpty &&
                      widget.data.workedPractice.isNotEmpty) ...[
                    const SizedBox(height: 11),
                    _practiceShelf(),
                  ],
                  const SizedBox(height: 16),
                  const SectionTitle(
                    'Study topics',
                    'Tap a topic to look it up offline.',
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    runSpacing: 3,
                    children: [
                      for (final topic in const [
                        'Software myths',
                        'Time value of money',
                        'Discounting',
                        'Risk and return',
                        'Hub vs switch',
                        'Subnet mask',
                        'Simplex pivot',
                      ])
                        ActionChip(
                          label: Text(topic),
                          onPressed: () => _run(topic),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => widget.openCoach(null),
                        icon: const Icon(Icons.quiz_outlined, size: 18),
                        label: const Text('Open Study Coach'),
                      ),
                      TextButton.icon(
                        onPressed: () => widget.openFolder(''),
                        icon: const Icon(Icons.folder_open_outlined, size: 18),
                        label: const Text('Browse Materials'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class AiSettingsPage extends StatelessWidget {
  const AiSettingsPage({
    super.key,
    required this.preferences,
    required this.now,
  });
  final AssistantPreferences preferences;
  final DateTime Function() now;

  Future<void> _clear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Clear pinned notes?'),
        content: const Text(
          'This removes the notes shown on Home. Study history, files and your checklist are not changed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Clear notes'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await preferences.clearPins();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI Settings')),
    body: AmbientBlueBackdrop(
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: preferences,
          builder: (context, _) => DeskPage(
            clock: CampusClock.at(now()),
            children: [
              const DeskHero(
                title: 'Your assistant',
                caption: 'LOCAL PREFERENCES',
                subtitle:
                    'Control the tone and what you choose to keep. Your notes never leave this phone through StudyDesk.',
                meta: 'No account or API key',
                icon: Icons.tune_rounded,
              ),
              const SizedBox(height: 12),
              const DeskCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionTitle('Mode', 'Offline Study Coach'),
                    SizedBox(height: 7),
                    Text(
                      'Searches bundled study guides and reads your local timetable. No chatbot model, PDF scanning or network requests.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              DeskCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle(
                      'Tone',
                      'Applies to supported offline replies, not the spoken welcome.',
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 7,
                      runSpacing: 4,
                      children: [
                        for (final tone in AssistantTone.values)
                          ChoiceChip(
                            label: Text(
                              tone == AssistantTone.friendly
                                  ? 'Friendly'
                                  : 'Brief',
                            ),
                            selected: preferences.tone == tone,
                            onSelected: (selected) {
                              if (selected) preferences.setTone(tone);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              DeskCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      key: const Key('assistant-memory'),
                      title: const Text('Note memory'),
                      subtitle: const Text(
                        'Allow manual pins, not conversation history. Turning this off stops new pins; existing notes stay until removed.',
                      ),
                      value: preferences.memory,
                      onChanged: preferences.setMemory,
                    ),
                    if (preferences.pins.isNotEmpty || preferences.unreadable)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          child: TextButton(
                            onPressed: () => _clear(context),
                            child: const Text('Clear pinned notes'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (!preferences.canSave) ...[
                const SizedBox(height: 8),
                DeskCard(
                  child: Text(
                    preferences.unreadable
                        ? 'Saved notes could not be read. Changes are temporary until you clear the saved notes.'
                        : 'Device storage is unavailable. Changes apply to this visit only.',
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
