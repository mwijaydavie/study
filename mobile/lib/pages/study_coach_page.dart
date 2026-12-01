import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../coach/study_journal.dart';
import '../design.dart';
import '../study_data.dart';
import '../ui/desk_motion.dart';
import 'practice_quiz_page.dart';

class StudyCoachPage extends StatefulWidget {
  const StudyCoachPage({
    super.key,
    required this.data,
    required this.journal,
    required this.now,
    this.initialSource,
  });

  final StudyData data;
  final StudyJournal journal;
  final DateTime Function() now;
  final String? initialSource;

  @override
  State<StudyCoachPage> createState() => _StudyCoachPageState();
}

class _StudyCoachPageState extends State<StudyCoachPage>
    with WidgetsBindingObserver {
  late String _course = widget.data.courses.containsKey('FN200')
      ? 'FN200'
      : widget.data.courses.keys.first;
  final _minutes = TextEditingController();
  late String _editingDay;
  late final _initialPack =
      widget.data.practiceQuiz?.sources[widget.initialSource];
  late String? _source = _initialPack?.id;
  late String? _subject =
      _initialPack?.subject ??
      (widget.data.practiceQuiz?.subjects.contains('FN200') == true
          ? 'FN200'
          : null);
  String? _error;

  String _dayAt(DateTime at) => campusDayKey(campusDayOf(at));

  @override
  void initState() {
    super.initState();
    _loadEditor(widget.now());
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _minutes.dispose();
    super.dispose();
  }

  void _loadEditor(DateTime at) {
    _editingDay = _dayAt(at);
    _minutes.text =
        widget.journal.at(at).minutesByCourse[_course]?.toString() ?? '';
    _error = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = widget.now();
    if (state == AppLifecycleState.resumed && _editingDay != _dayAt(now)) {
      setState(() => _loadEditor(now));
    }
  }

  Future<void> _save() async {
    final now = widget.now();
    if (_editingDay != _dayAt(now)) {
      setState(() {
        _loadEditor(now);
        _error = 'Ni siku mpya ya EAT. Weka dakika za leo.';
      });
      return;
    }
    final value = int.tryParse(_minutes.text);
    if (value == null || value > StudyJournal.maxMinutes) {
      setState(
        () => _error = 'Weka dakika 0–1440. Tumia 0 kuondoa somo la leo.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final code = _course;
    final saved = await widget.journal.setMinutes(now, code, value);
    if (!mounted) return;
    if (!saved) {
      setState(() => _error = 'Jumla ya siku haiwezi kuzidi dakika 1440.');
      return;
    }
    DeskHaptics.confirm();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            widget.journal.canSave
                ? 'Kumbukumbu ya $code imesasishwa.'
                : 'Imesasishwa kwa muda huu; hifadhi ya simu haipatikani.',
          ),
        ),
      );
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Clear study history?'),
        content: const Text(
          'This clears local study minutes and quiz totals, not your weekly checklist or files.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Clear history'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await widget.journal.clear();
    if (mounted) setState(() => _loadEditor(widget.now()));
  }

  void _practice() {
    final questions = widget.data.practiceQuiz?.practice(
      sourceId: _source,
      subject: _subject,
    );
    if (questions == null || questions.isEmpty) return;
    FocusScope.of(context).unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PracticeQuizPage(
          questions: questions,
          journal: widget.journal,
          now: widget.now,
        ),
      ),
    );
  }

  Widget _today(StudyDay day) => DeskCard(
    color: cobalt.surface,
    border: cobalt.surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MetaLabel(Icons.today_outlined, 'LEO · EAT', color: cobalt.ink),
        const SizedBox(height: 6),
        Text(
          'Dakika ${day.totalMinutes}',
          key: const Key('coach-today-minutes'),
          style: deskType(
            context,
            25,
            weight: FontWeight.w800,
            color: cobalt.ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          day.minutesByCourse.isEmpty
              ? 'Bado hujarekodi somo leo.'
              : day.minutesByCourse.entries
                    .map((entry) => '${entry.key}: ${entry.value}m')
                    .join('  ·  '),
          style: deskType(context, 12.5, color: cobalt.ink),
        ),
        const Divider(height: 18),
        Text(
          'Quiz leo: ${day.correct} / ${day.answered} sahihi',
          style: deskType(context, 12, color: cobalt.ink),
        ),
      ],
    ),
  );

  Widget _editor() => DeskCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(
          'Rekodi somo',
          'Weka jumla ya dakika ulizosoma somo hilo leo. 0 huondoa rekodi yake ya leo.',
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          key: const Key('coach-course'),
          value: _course,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Somo',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final entry in widget.data.courses.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  '${entry.key} · ${entry.value.title}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (code) {
            if (code == null || code == _course) return;
            DeskHaptics.selection();
            setState(() {
              _course = code;
              _loadEditor(widget.now());
            });
          },
        ),
        const SizedBox(height: 9),
        TextField(
          key: const Key('coach-minutes'),
          controller: _minutes,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: InputDecoration(
            labelText: 'Dakika za leo',
            hintText: 'Mfano: 25',
            errorText: _error,
            errorMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 9),
        FilledButton.icon(
          key: const Key('save-coach-study'),
          onPressed: _save,
          icon: const Icon(Icons.check_rounded, size: 20),
          label: const Text('Hifadhi dakika'),
        ),
      ],
    ),
  );

  Widget _quiz() {
    final bank = widget.data.practiceQuiz;
    final eligible = bank?.sources.values.where(
      (source) => _subject == null || _subject == source.subject,
    );
    return DeskCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(
            'Tujipime · Offline quiz',
            'Pick a subject and a source. Every answer has an explanation and page reference.',
          ),
          const SizedBox(height: 9),
          if (bank == null)
            const Text(
              'Couldn’t open the quiz pack. Your log and guides are still available.',
            )
          else ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final subject in [null, ...bank.subjects])
                  ChoiceChip(
                    label: Text(subject ?? 'Mix subjects'),
                    selected: _subject == subject,
                    onSelected: (selected) {
                      if (!selected || _subject == subject) return;
                      DeskHaptics.selection();
                      setState(() {
                        _subject = subject;
                        _source = null;
                      });
                    },
                  ),
              ],
            ),
            if (_subject != null) ...[
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final source in [null, ...eligible!])
                    ChoiceChip(
                      label: Text(source?.title ?? 'All $_subject sources'),
                      selected: _source == source?.id,
                      onSelected: (selected) {
                        if (!selected || _source == source?.id) return;
                        DeskHaptics.selection();
                        setState(() => _source = source?.id);
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              key: const Key('start-study-quiz'),
              onPressed: _practice,
              icon: const Icon(Icons.quiz_outlined, size: 19),
              label: const Text('Anza quiz · maswali 5'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Study Coach')),
    body: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: widget.journal,
        builder: (context, _) {
          final now = widget.now();
          final clock = CampusClock.at(now);
          final recent = widget.journal.recent();
          return DeskPage(
            clock: clock,
            children: [
              DeskHero(
                title: 'Umesoma nini leo?',
                caption: 'MWIJAY · STUDY COACH',
                subtitle:
                    'Rekodi ulichosoma, kisha jaribu swali kutoka kwenye notes zako.',
                meta: '${clock.dateLabel} · EAT · Offline',
                icon: Icons.auto_stories_outlined,
                background: DeskColors.highlight,
              ),
              const SizedBox(height: 12),
              if (_initialPack != null) ...[
                _quiz(),
                const SizedBox(height: 10),
              ],
              _today(widget.journal.at(now)),
              const SizedBox(height: 10),
              _editor(),
              const SizedBox(height: 10),
              if (_initialPack == null) _quiz(),
              if (recent.isNotEmpty) ...[
                const SizedBox(height: 13),
                const SectionTitle(
                  'Kumbukumbu',
                  'Siku za karibu zenye rekodi · EAT',
                ),
                const SizedBox(height: 7),
                for (final entry in recent) ...[
                  DeskCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          campusDayLabel(parseCampusDay(entry.key)!),
                          style: deskType(context, 13, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${entry.value.totalMinutes}m · ${entry.value.minutesByCourse.keys.join(', ')}${entry.value.minutesByCourse.isEmpty ? 'Quiz only' : ''} · ${entry.value.correct}/${entry.value.answered} quiz',
                          style: deskType(context, 12, color: DeskColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                ],
              ],
              const SizedBox(height: 10),
              DeskCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MetaLabel(
                      Icons.lock_outline_rounded,
                      'Kwenye simu hii tu',
                      color: sky.ink,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Study Coach saves the minutes you enter and quiz totals. It does not monitor your phone or upload your notes.',
                      style: deskType(
                        context,
                        12,
                        color: DeskColors.muted,
                        height: 1.45,
                      ),
                    ),
                    if (!widget.journal.canSave) ...[
                      const SizedBox(height: 7),
                      Text(
                        widget.journal.unreadable
                            ? 'Stored history is unreadable. New entries are temporary until you clear it.'
                            : 'Local storage is unavailable; this visit is temporary.',
                        style: deskType(context, 12, color: danger.ink),
                      ),
                    ],
                    if (widget.journal.hasHistory)
                      TextButton(
                        onPressed: _clear,
                        child: const Text('Clear study history'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
