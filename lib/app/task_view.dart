import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../ai/generation.dart';
import '../ai/llm.dart';
import '../exam/answer_text.dart';
import '../exam/content.dart';
import '../exam/listening_content.dart';
import '../l10n/app_localizations.dart';
import 'layout.dart';

// Exam chrome is Polish whatever the UI language (SPEC F2).
const _moduleNames = {
  'listening': 'Rozumienie ze słuchu',
  'reading': 'Rozumienie tekstów pisanych',
  'grammar': 'Poprawność gramatyczna',
  'writing': 'Pisanie',
  'speaking': 'Mówienie',
  'written': 'Część pisemna',
  'oral': 'Część ustna',
};

String moduleName(String id) => _moduleNames[id] ?? id;

String fmtScore(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toString();

String fmtClock(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Localized reason for a failed generation or explanation call.
String errorText(AppLocalizations l10n, Object e) => e is GenerationException
    ? l10n.errQuality
    : e is LlmException
    ? switch (e.reason) {
        LlmReason.invalidKey => l10n.errInvalidKey,
        LlmReason.forbidden => l10n.errForbidden,
        LlmReason.rateLimited => l10n.errRateLimited,
        LlmReason.unavailable => l10n.errUnavailable,
        LlmReason.network => l10n.errNetwork,
        LlmReason.invalidRequest => l10n.errInvalidRequest,
        LlmReason.refused => l10n.errRefused,
        LlmReason.truncated => l10n.errTruncated,
        LlmReason.unexpected => l10n.errUnexpected,
      }
    : l10n.errUnexpected;

const _byOption = {
  'mc',
  'choose_form',
  'lexical_choice',
  'mc_situation',
  'mc_dialogue',
};
const _byBox = {
  'matching',
  'insert_fragments',
  'match_columns',
  'match_images',
};

/// One task of the paper: instruction, passage, box, example and the items.
class TaskView extends StatelessWidget {
  const TaskView({
    super.key,
    required this.moduleId,
    required this.index,
    required this.task,
    required this.answers,
    required this.onAnswer,
    this.listening,
    this.mediaDir,
    this.activeItem,
  });

  final String moduleId;
  final int index;
  final TaskContent task;
  final Map<String, String> answers;
  // [typed]: free text, so the owner should debounce saving.
  final void Function(String ref, String value, {required bool typed}) onAnswer;
  // Listening only: the task's illustrations, the folder their files are in,
  // and the item whose recording is playing now (-1 = the example).
  final ListeningTask? listening;
  final Directory? mediaDir;
  final int? activeItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final images = listening?.type == 'match_images' ? listening! : null;
    return SectionCard(
      title: 'Zadanie ${index + 1}',
      children: [
        Text(
          task.instruction,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (task.passage.isNotEmpty) _Panel(child: _Passage(task.passage)),
        if (task.box.isNotEmpty) _Panel(child: _Box(task)),
        if (images != null) _Images(images, mediaDir!),
        _Example(task, active: activeItem == -1),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < task.items.length; i++) ...[
              if (i > 0) const SizedBox(height: 20),
              _ItemInput(
                key: ValueKey(itemRef(moduleId, index, i)),
                task: task,
                item: task.items[i],
                number: i + 1,
                boxLength: images?.imageSpecs.length ?? task.box.length,
                active: listening == null ? null : activeItem == i,
                value: answers[itemRef(moduleId, index, i)],
                onChanged: (v) => onAnswer(
                  itemRef(moduleId, index, i),
                  v,
                  typed:
                      !_byOption.contains(task.type) &&
                      !_byBox.contains(task.type) &&
                      !const {
                        'true_false',
                        'fill_from_box',
                      }.contains(task.type),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest
          .withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}

class _Passage extends StatelessWidget {
  const _Passage(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spans = <InlineSpan>[];
    var at = 0;
    // Gaps [1], [2] ... stand out so the user sees where fragments belong.
    for (final m in RegExp(r'\[\d+\]').allMatches(text)) {
      spans.add(TextSpan(text: text.substring(at, m.start)));
      spans.add(
        TextSpan(
          text: ' ${m[0]} ',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: scheme.onPrimaryContainer,
            backgroundColor: scheme.primaryContainer,
          ),
        ),
      );
      at = m.end;
    }
    spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(children: spans),
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(this.task);
  final TaskContent task;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    if (task.type == 'fill_from_box') {
      return Text(task.box.join('   ·   '), style: style);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < task.box.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    letter(i),
                    style: style?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(child: Text(task.box[i], style: style)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Illustrations A, B, ...: the image file when the pipeline made one, else a
/// neutral card with the scene description.
class _Images extends StatelessWidget {
  const _Images(this.task, this.mediaDir);
  final ListeningTask task;
  final Directory mediaDir;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < task.imageSpecs.length; i++)
          Container(
            width: 136,
            height: 128,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (task.imagePaths[i] != null)
                  task.imagePaths[i]!.startsWith('asset:')
                      ? Image.asset(
                          task.imagePaths[i]!.substring(6),
                          fit: BoxFit.cover,
                        )
                      : Image.file(
                          File(p.join(mediaDir.path, task.imagePaths[i]!)),
                          fit: BoxFit.cover,
                        )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 34, 10, 8),
                    child: Text(
                      task.imageSpecs[i],
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                Positioned(
                  left: 8,
                  top: 6,
                  child: Text(
                    letter(i),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: task.imagePaths[i] != null ? Colors.white : null,
                      shadows: task.imagePaths[i] != null
                          ? const [Shadow(blurRadius: 4)]
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Marks the item whose recording is playing. Border only: a background
/// colour would hide the ink of the radio tiles inside.
BoxDecoration _playing(BuildContext context, bool on) => BoxDecoration(
  border: Border.all(
    color: on ? Theme.of(context).colorScheme.primary : Colors.transparent,
    width: 2,
  ),
  borderRadius: BorderRadius.circular(12),
);

class _Example extends StatelessWidget {
  const _Example(this.task, {this.active = false});
  final TaskContent task;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: active
          ? _playing(context, true)
          : BoxDecoration(
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRZYKŁAD',
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(task.example.prompt),
          if (task.example.options.isNotEmpty && _byOption.contains(task.type))
            for (var i = 0; i < task.example.options.length; i++)
              Text('${letter(i)}. ${task.example.options[i]}'),
          const SizedBox(height: 4),
          Text(
            correctText(task, task.example),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemInput extends StatelessWidget {
  const _ItemInput({
    super.key,
    required this.task,
    required this.item,
    required this.number,
    required this.boxLength,
    required this.active,
    required this.value,
    required this.onChanged,
  });

  final TaskContent task;
  final Item item;
  final int number;
  final int boxLength; // choices of a dropdown by letter
  final bool? active; // null: not a listening item
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = task.type == 'insert_fragments';
    final Widget input;
    if (_byOption.contains(task.type)) {
      input = RadioGroup<String>(
        groupValue: value,
        onChanged: (v) => onChanged(v!),
        child: Column(
          children: [
            for (var i = 0; i < item.options.length; i++)
              RadioListTile<String>(
                value: '$i',
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${letter(i)}. ${item.options[i]}'),
              ),
          ],
        ),
      );
    } else if (task.type == 'true_false') {
      input = SegmentedButton<String>(
        emptySelectionAllowed: true,
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 'TAK', label: Text('TAK')),
          ButtonSegment(value: 'NIE', label: Text('NIE')),
        ],
        selected: {?value},
        onSelectionChanged: (s) {
          if (s.isNotEmpty) onChanged(s.first);
        },
      );
    } else if (_byBox.contains(task.type) || task.type == 'fill_from_box') {
      final words = task.type == 'fill_from_box';
      input = SizedBox(
        width: 160,
        child: DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(hintText: '—'),
          items: [
            for (var i = 0; i < boxLength; i++)
              DropdownMenuItem(
                value: words ? task.box[i] : '$i',
                child: Text(words ? task.box[i] : letter(i)),
              ),
          ],
          onChanged: (v) => onChanged(v!),
        ),
      );
    } else {
      input = _TextAnswer(initial: value ?? '', onChanged: onChanged);
    }
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          gap ? item.prompt : '$number. ${item.prompt}',
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: gap ? FontWeight.w700 : null,
          ),
        ),
        const SizedBox(height: 8),
        input,
      ],
    );
    return active == null
        ? column
        : Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: _playing(context, active!),
            child: column,
          );
  }
}

class _TextAnswer extends StatefulWidget {
  const _TextAnswer({required this.initial, required this.onChanged});
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_TextAnswer> createState() => _TextAnswerState();
}

class _TextAnswerState extends State<_TextAnswer> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    // The exam counts spelling: no autocorrect help.
    autocorrect: false,
    enableSuggestions: false,
    onChanged: widget.onChanged,
  );
}
