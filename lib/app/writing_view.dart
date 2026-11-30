import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../exam/spec.dart';
import '../exam/word_count.dart';
import '../exam/writing_content.dart';
import '../l10n/app_localizations.dart';
import 'layout.dart';

// Exam chrome is Polish whatever the UI language (SPEC F2).
const textTypeNames = {
  'zyczenia': 'Życzenia',
  'pozdrowienia': 'Pozdrowienia',
  'zaproszenie': 'Zaproszenie',
  'zawiadomienie': 'Zawiadomienie',
  'ogloszenie': 'Ogłoszenie',
  'list_formalny': 'List formalny',
  'list_nieformalny': 'List nieformalny',
  'opis_osoby': 'Opis osoby',
  'opis_przedmiotu': 'Opis przedmiotu',
  'opis_miejsca': 'Opis miejsca',
  'charakterystyka': 'Charakterystyka',
  'opowiadanie': 'Opowiadanie',
  'sprawozdanie': 'Sprawozdanie',
  'recenzja': 'Recenzja',
  'esej': 'Esej',
};

/// The paper-and-photos reminder, in the user's language.
class WritingNote extends StatelessWidget {
  const WritingNote({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.edit_note, color: scheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppLocalizations.of(context).writingNote,
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// One writing task: label, text type, instruction, length, and the photo.
class WritingTaskCard extends StatelessWidget {
  const WritingTaskCard({
    super.key,
    required this.id,
    required this.task,
    this.mediaDir,
  });

  final String id; // a | b
  final WritingTaskContent task;
  final Directory? mediaDir;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final asset = task.photoPath?.startsWith('asset:') ?? false; // pack photo
    final photo = task.photoPath == null || mediaDir == null || asset
        ? null
        : File(p.join(mediaDir!.path, task.photoPath!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Zadanie $id · ${textTypeNames[task.textType] ?? task.textType}',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(task.instruction, style: theme.textTheme.bodyLarge),
        if (task.photoSpec != null) ...[
          const SizedBox(height: 8),
          if (asset)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                task.photoPath!.substring(6),
                height: 180,
                fit: BoxFit.cover,
              ),
            )
          else if (photo != null && photo.existsSync())
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(photo, height: 180, fit: BoxFit.cover),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.photo_outlined, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Fotografia: ${task.photoSpec}')),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// The module body: three sets to choose from, then the chosen one.
List<Widget> writingChildren(
  BuildContext context, {
  required List<WritingSet> sets,
  required int? chosen,
  required void Function(int) onChoose,
  Directory? mediaDir,
}) {
  final theme = Theme.of(context);
  Widget set(int i, {required bool pick}) => SectionCard(
    title: 'Zestaw nr ${i + 1}',
    children: [
      WritingTaskCard(id: 'a', task: sets[i].a, mediaDir: mediaDir),
      WritingTaskCard(id: 'b', task: sets[i].b, mediaDir: mediaDir),
      if (pick)
        Text(
          'Zadanie a: ${sets[i].a.targetWords} słów · '
          'Zadanie b: ${sets[i].b.targetWords} słów',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      if (pick)
        FilledButton(
          onPressed: () => onChoose(i),
          child: Text('Wybieram zestaw nr ${i + 1}'),
        ),
    ],
  );
  return [
    const WritingNote(),
    if (chosen == null) ...[
      Text(
        'Wybierz jeden zestaw. Wyboru nie można zmienić.',
        style: theme.textTheme.titleMedium,
      ),
      for (var i = 0; i < sets.length; i++) set(i, pick: true),
    ] else
      set(chosen, pick: false),
  ];
}

/// "152 words · required 160 ± 20", red outside the tolerance.
class WordCountLine extends StatelessWidget {
  const WordCountLine({
    super.key,
    required this.spec,
    required this.text,
    required this.target,
    this.style,
  });

  final ExamSpec spec;
  final String text;
  final int target;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final n = countWords(text);
    final ok = withinTolerance(spec.written.writing!, n, target);
    return Text(
      AppLocalizations.of(context).wordCount(
        n,
        target,
        (allowedDeviation(spec.written.writing!, target) ?? 0).round(),
      ),
      style: style?.copyWith(
        color: ok ? null : Theme.of(context).colorScheme.error,
      ),
    );
  }
}
