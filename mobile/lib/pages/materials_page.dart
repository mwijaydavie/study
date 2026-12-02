import 'package:flutter/material.dart';

import '../cloud/study_cloud_controller.dart';
import '../coach/worked_practice.dart';
import '../design.dart';
import '../documents/personal_documents.dart';
import '../study_data.dart';
import '../study_files.dart';
import '../ui/desk_motion.dart';
import 'personal_documents_page.dart';
import 'study_guide_sheet.dart';
import 'study_sources_page.dart';
import 'worked_practice_page.dart';

class MaterialsPage extends StatefulWidget {
  const MaterialsPage({
    super.key,
    required this.data,
    required this.clock,
    this.initialFolder = '',
    this.documents,
    this.openCoach,
    this.cloud,
  });
  final StudyData data;
  final CampusClock clock;
  final String initialFolder;
  final DocumentLibrary? documents;
  final ValueChanged<String?>? openCoach;
  final StudyCloudController? cloud;

  @override
  State<MaterialsPage> createState() => _MaterialsPageState();
}

class _MaterialsPageState extends State<MaterialsPage> {
  late String _filter = widget.initialFolder;
  final _search = TextEditingController();

  @override
  void didUpdateWidget(MaterialsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFolder != widget.initialFolder)
      _filter = widget.initialFolder;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_Folder> _folders() {
    final data = widget.data;
    final group = <String, List<_Resource>>{
      'IS274': [
        for (final key in ['ooad-myths', 'ooad'])
          if (data.guides[key] case final guide?) _Resource.guide(guide),
        const _Resource.file(slidesFile),
      ],
      'IS264': [
        if (data.guides['sql'] case final guide?) _Resource.guide(guide),
      ],
      'FN200': [
        if (data.workedPractice[financePracticeId] case final pack?)
          _Resource.workbook(pack),
        for (final key in financeGuideKeys)
          if (data.guides[key] case final guide?) _Resource.guide(guide),
      ],
      'ST119': [
        if (data.workedPractice[simplexPracticeId] case final pack?)
          _Resource.workbook(pack),
        if (data.guides['simplex'] case final guide?) _Resource.guide(guide),
      ],
    };
    return [
      for (final code in group.keys)
        if (data.courses[code] case final course?)
          _Folder(
            code,
            course.title,
            course.focus,
            courseTone(course.tone),
            group[code]!,
          ),
      _Folder(
        'networking',
        'Networking',
        'Supplementary notes. Confirm the course code with your lecturer.',
        blue,
        [
          for (final key in ['lan-basics', 'ip', 'subnet'])
            if (data.guides[key] case final guide?) _Resource.guide(guide),
        ],
      ),
      if (data.guides['simplex'] case final guide?)
        _Folder(
          'simplex',
          'Simplex practice',
          'Supplementary optimization notes in your lecturer’s tableau format.',
          cobalt,
          [_Resource.guide(guide)],
        ),
      const _Folder(
        'tools',
        'Semester downloads',
        'A printable timetable and an editable planner.',
        mist,
        [_Resource.file(timetableFile), _Resource.file(plannerFile)],
      ),
      for (final course in data.courses.values)
        if (!group.containsKey(course.code))
          _Folder(
            course.code,
            course.title,
            course.focus,
            courseTone(course.tone),
            const [],
          ),
    ];
  }

  void _reset() => setState(() {
    _filter = '';
    _search.clear();
  });

  @override
  Widget build(BuildContext context) {
    final folders = _folders();
    final query = _search.text.trim().toLowerCase();
    final visible = folders
        .where(
          (folder) =>
              (_filter.isEmpty || _filter == folder.id) &&
              folder.matches(query),
        )
        .toList();
    return DeskPage(
      clock: widget.clock,
      children: [
        DeskHero(
          title: 'My materials',
          caption: 'STUDY LIBRARY',
          subtitle: 'Course folders, short guides, and editable files.',
          meta: widget.data.termLabel,
          icon: Icons.folder_open_outlined,
          background: sky.surface,
          accent: sky.ink,
        ),
        const SizedBox(height: 12),
        DeskCard(
          color: blue.surface,
          border: blue.surface,
          padding: EdgeInsets.zero,
          child: ListTile(
            key: const Key('study-sources-entry'),
            leading: const DeskGlyph(Icons.menu_book_outlined, tones: blue),
            title: Text(
              'Source library',
              style: deskType(context, 14, weight: FontWeight.w800),
            ),
            subtitle: const Text(
              'Find the handout, guide or worksheet by course',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => StudySourcesPage(
                  data: widget.data,
                  clock: widget.clock,
                  documents: widget.documents,
                  openCoach: widget.openCoach,
                ),
              ),
            ),
          ),
        ),
        if (widget.documents case final library?) ...[
          const SizedBox(height: 12),
          DeskCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              key: const Key('personal-files-entry'),
              leading: const DeskGlyph(Icons.folder_outlined, tones: blue),
              title: Text(
                'My files',
                style: deskType(context, 14, weight: FontWeight.w800),
              ),
              subtitle: Text(
                'Add your own PDF, Word and PowerPoint files',
                style: deskType(context, 11.5, color: DeskColors.muted),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => PersonalDocumentsPage(
                    library: library,
                    clock: widget.clock,
                    cloud: widget.cloud,
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const SectionTitle(
          'Course folders',
          'Browse bundled guides and files, even offline.',
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          style: deskType(context, 13),
          decoration: InputDecoration(
            labelText: 'Search materials',
            hintText: 'Find a topic or file…',
            floatingLabelBehavior: FloatingLabelBehavior.never,
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            filled: true,
            fillColor: context.deskColor(DeskColors.white),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: context.deskColor(DeskColors.line)),
              borderRadius: BorderRadius.circular(11),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in [
                const MapEntry('', 'All folders'),
                ...folders.map(
                  (folder) => MapEntry(folder.id, folder.filterLabel),
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: entry.key == _filter,
                    onSelected: (selected) {
                      if (!selected || entry.key == _filter) return;
                      DeskHaptics.selection();
                      setState(() => _filter = entry.key);
                    },
                    labelStyle: deskType(
                      context,
                      11,
                      color: entry.key == _filter ? sky.ink : DeskColors.ink,
                    ),
                    selectedColor: context.deskColor(sky.surface),
                    backgroundColor: context.deskColor(DeskColors.white),
                    side: BorderSide(color: context.deskColor(DeskColors.line)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        if (visible.isEmpty)
          DeskCard(
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  color: context.deskColor(DeskColors.muted),
                ),
                const SizedBox(height: 5),
                Text(
                  'No matching folders',
                  style: deskType(context, 14, weight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Clear search and filters'),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth >= 700
                  ? (box.maxWidth - 10) / 2
                  : box.maxWidth;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final folder in visible)
                    SizedBox(
                      width: width,
                      child: _FolderCard(
                        folder: folder,
                        guides: widget.data.guides,
                        openCoach: widget.openCoach,
                        cloud: widget.cloud,
                        quizSources:
                            widget.data.practiceQuiz?.sources.keys.toSet() ??
                            const {},
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Folder {
  const _Folder(this.id, this.title, this.description, this.tone, this.items);
  final String id, title, description;
  final ({Color ink, Color surface}) tone;
  final List<_Resource> items;

  String get filterLabel => switch (id) {
    'networking' => 'Networking',
    'tools' => 'Downloads',
    'simplex' => 'Simplex',
    _ => id,
  };
  String get label => switch (id) {
    'networking' => 'COURSE UNCONFIRMED',
    'tools' => 'PRINT & EDIT',
    'simplex' => 'STUDY EXTRA',
    _ => id,
  };

  bool matches(String query) => [
    id,
    title,
    description,
    ...items.expand(
      (item) => [
        item.title,
        item.description,
        ...?item.guide?.search,
        for (final section
            in item.guide?.sections ?? const <GuideSection>[]) ...[
          section.title,
          ...section.search,
        ],
      ],
    ),
  ].join(' ').toLowerCase().contains(query);
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({
    required this.folder,
    required this.guides,
    required this.openCoach,
    required this.quizSources,
    this.cloud,
  });
  final _Folder folder;
  final Map<String, StudyGuide> guides;
  final ValueChanged<String?>? openCoach;
  final Set<String> quizSources;
  final StudyCloudController? cloud;

  VoidCallback? _practiceFor(StudyGuide? guide) {
    final source = guide?.quizSource;
    final open = openCoach;
    return source != null && open != null && quizSources.contains(source)
        ? () => open(source)
        : null;
  }

  @override
  Widget build(BuildContext context) => DeskCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            DeskGlyph(courseIcon(folder.id), tones: folder.tone),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.label,
                    style: deskType(
                      context,
                      9,
                      color: folder.tone.ink,
                      weight: FontWeight.w800,
                      spacing: .5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    folder.title,
                    style: deskType(
                      context,
                      14,
                      weight: FontWeight.w800,
                      height: 1.27,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          folder.description,
          style: deskType(context, 11.5, color: DeskColors.muted, height: 1.45),
        ),
        const SizedBox(height: 8),
        if (folder.items.isEmpty)
          const MetaLabel(
            Icons.folder_outlined,
            'No source material uploaded yet',
          )
        else
          for (final item in folder.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: DeskCard(
                color: DeskColors.softPaper,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                onTap: () => item.open(
                  context,
                  guides: guides,
                  practice: _practiceFor(item.guide),
                  cloud: cloud,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: cobalt.ink,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: deskType(
                              context,
                              12,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.description,
                            style: deskType(
                              context,
                              10,
                              color: DeskColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      item.file != null
                          ? Icons.ios_share_outlined
                          : Icons.north_east,
                      color: context.deskColor(cobalt.ink),
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
        if (folder.id == 'FN200' && openCoach != null && quizSources.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                openCoach!(null);
              },
              icon: const Icon(Icons.quiz_outlined, size: 17),
              label: const Text('Practice FN200'),
            ),
          ),
      ],
    ),
  );
}

class _Resource {
  const _Resource.guide(this.guide) : file = null, pack = null;
  const _Resource.file(this.file) : guide = null, pack = null;
  const _Resource.workbook(this.pack) : file = null, guide = null;
  final StudyGuide? guide;
  final StudyFile? file;

  final WorkedPractice? pack;

  String get title => pack?.title ?? guide?.title ?? file!.title;
  String get description => switch ((pack, guide)) {
    (final workbook?, _) =>
      '${workbook.questions.length} questions · worked solutions · ${workbook.source}',
    (_, final notes?) => 'Study guide · ${notes.source}',
    _ => file!.description,
  };

  void open(
    BuildContext context, {
    required Map<String, StudyGuide> guides,
    VoidCallback? practice,
    StudyCloudController? cloud,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    final document = file;
    if (document != null) {
      document.share(context);
      return;
    }
    if (pack case final workbook?) {
      openWorkedPractice(context, workbook, guides: guides, cloud: cloud);
      return;
    }
    showStudyGuide(context, guide!, practice: practice);
  }
}
