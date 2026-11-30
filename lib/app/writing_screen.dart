import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../ai/explain.dart' show languageNames;
import '../ai/llm.dart';
import '../ai/transcription.dart';
import '../ai/writing_grading.dart';
import '../exam/page_image.dart';
import '../exam/spec.dart';
import '../exam/writing_feedback.dart';
import '../l10n/app_localizations.dart';
import '../storage/database.dart';
import '../storage/providers.dart';
import 'exam_providers.dart';
import 'layout.dart';
import 'page_source.dart';
import 'task_view.dart';
import 'writing_feedback_view.dart';
import 'writing_view.dart';

bool _isPdf(List<int> b) =>
    b.length > 4 &&
    b[0] == 0x25 &&
    b[1] == 0x50 &&
    b[2] == 0x44 &&
    b[3] == 0x46;

/// Everything after the writing module ends: add pages, check the
/// transcription, grade (with retry), then the feedback. The state lives in
/// the attempt's result (`writing.status`), so every step survives a restart.
class WritingScreen extends ConsumerStatefulWidget {
  const WritingScreen({super.key, required this.attemptId});

  final String attemptId;

  @override
  ConsumerState<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends ConsumerState<WritingScreen> {
  final _text = {'a': TextEditingController(), 'b': TextEditingController()};
  bool _seeded = false;
  String? _busy; // 'transcribe' | 'grade' while a request runs
  String? _error; // of the last failed grading
  Timer? _debounce;

  String get _id => widget.attemptId;

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// The profile and its API key, or a toast saying what is missing.
  Future<({ProfileData p, String key})?> _credentials() async {
    final l10n = AppLocalizations.of(context);
    final prof = (await ref.read(activeProfileProvider.future))!;
    final key = await ref.read(apiKeyProvider((prof.id, prof.provider)).future);
    if (key == null || key.isEmpty || prof.model.isEmpty) {
      if (mounted) {
        _toast(
          key == null || key.isEmpty ? l10n.genNeedsKey : l10n.genNeedsModel,
        );
      }
      return null;
    }
    return (p: prof, key: key);
  }

  Directory get _media => profileMedia(
    ref.read(profileStoreProvider),
    ref.read(activeIdProvider).value!,
  );

  Future<void> _add(Future<List<PickedPage>> Function(PageSource) pick) async {
    final l10n = AppLocalizations.of(context);
    final picked = await pick(ref.read(pageSourceProvider));
    if (picked.isEmpty) return;
    final dir = Directory(p.join(_media.path, _id, 'writing'));
    await dir.create(recursive: true);
    final fresh = <String>[];
    for (final f in picked) {
      final pdf = _isPdf(f.bytes);
      if (pdf && f.bytes.length > maxPdfBytes) {
        if (mounted) _toast(l10n.pdfTooLarge);
        continue;
      }
      try {
        final bytes = pdf ? f.bytes : await compute(preparePageImage, f.bytes);
        // Next free number, so a removed page's file name is never reused.
        var n = 1;
        while (File(p.join(dir.path, 'page_$n.jpg')).existsSync() ||
            File(p.join(dir.path, 'page_$n.pdf')).existsSync()) {
          n++;
        }
        final name = 'page_$n.${pdf ? 'pdf' : 'jpg'}';
        await File(p.join(dir.path, name)).writeAsBytes(bytes);
        fresh.add('$_id/writing/$name');
      } on FormatException {
        if (mounted) _toast(l10n.notAnImage);
      }
    }
    await patchResult(
      ref,
      _id,
      (r) => ((r['writing'] as Json)['pages'] as List).addAll(fresh),
    );
  }

  Future<void> _remove(String page) async {
    final f = File(p.join(_media.path, page));
    if (f.existsSync()) await f.delete();
    await patchResult(
      ref,
      _id,
      (r) => ((r['writing'] as Json)['pages'] as List).remove(page),
    );
  }

  Future<void> _move(int i, int by) => patchResult(ref, _id, (r) {
    final pages = (r['writing'] as Json)['pages'] as List;
    pages.insert(i + by, pages.removeAt(i));
  });

  Future<void> _transcribe(List pages) async {
    final l10n = AppLocalizations.of(context);
    final c = await _credentials();
    if (c == null) return;
    setState(() => _busy = 'transcribe');
    try {
      final attachments = [
        for (final page in pages)
          Attachment(
            await File(p.join(_media.path, page as String)).readAsBytes(),
            page.endsWith('.pdf') ? 'application/pdf' : 'image/jpeg',
          ),
      ];
      if (attachments.fold(0, (s, a) => s + a.bytes.length) > maxRequestBytes) {
        if (mounted) _toast(l10n.pagesTooLarge);
        return;
      }
      final t = await transcribePages(
        pages: attachments,
        provider: c.p.provider,
        apiKey: c.key,
        model: c.p.model,
        llm: ref.read(visionProvider),
      );
      await patchResult(ref, _id, (r) {
        (r['writing'] as Json)
          ..['status'] = 'confirm'
          ..['transcription'] = {'a': t.a, 'b': t.b, 'notes': t.notes}
          ..['confirmed'] = {'a': t.a, 'b': t.b};
      });
    } catch (e) {
      if (mounted) _toast(l10n.transcribeFailed(errorText(l10n, e)));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _typed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _saveTexts);
  }

  Future<void> _saveTexts() => patchResult(
    ref,
    _id,
    (r) => (r['writing'] as Json)['confirmed'] = {
      for (final e in _text.entries) e.key: e.value.text,
    },
  );

  Future<void> _confirm() async {
    _debounce?.cancel();
    setState(() => _busy = 'grade'); // no flash of "Grade again" in between
    await patchResult(ref, _id, (r) {
      final w = r['writing'] as Json;
      w['confirmed'] = {for (final e in _text.entries) e.key: e.value.text};
      w['edits'] = editLog(w['transcription'] as Json, w['confirmed'] as Json);
      w['status'] = 'pending';
    });
    await _grade();
  }

  /// Safe to repeat: the confirmed texts stay in the attempt until a grade
  /// replaces the pending state.
  Future<void> _grade() async {
    final b = ref.read(attemptBundleProvider(_id)).value!;
    final w = b.result!['writing'] as Json;
    setState(() {
      _busy = 'grade';
      _error = null;
    });
    final c = await _credentials();
    if (c == null) {
      if (mounted) setState(() => _busy = null);
      return;
    }
    try {
      final texts = w['confirmed'] as Json;
      final grade = await gradeWriting(
        spec: b.spec,
        set: b.content.writing[w['set'] as int],
        textA: texts['a'] as String,
        textB: texts['b'] as String,
        nativeLanguage: languageNames[c.p.nativeLang] ?? c.p.nativeLang,
        provider: c.p.provider,
        apiKey: c.key,
        model: c.p.model,
        llm: ref.read(llmProvider),
      );
      final max = b.spec.written.modules
          .firstWhere((m) => m.id == 'writing')
          .maxPoints!;
      await patchResult(ref, _id, (r) {
        (r['writing'] as Json)
          ..['status'] = 'graded'
          ..['grade'] = grade.toJson();
        (r['modules'] as List)
          ..removeWhere((m) => m['id'] == 'writing')
          ..add({
            'id': 'writing',
            'score': grade.total(b.spec.written.writing!),
            'max': max,
          });
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = errorText(AppLocalizations.of(context), e));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _busyRow(String text) => Row(
    children: [
      const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(text)),
    ],
  );

  List<Widget> _capture(AppLocalizations l10n, Json w) {
    final theme = Theme.of(context);
    final pages = w['pages'] as List;
    final busy = _busy != null;
    return [
      Text(l10n.writingCaptureHint),
      SectionCard(
        title: l10n.writingPagesTitle,
        children: [
          if (pages.isEmpty)
            Text(
              l10n.noPagesYet,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final (i, page) in pages.indexed)
            Row(
              key: ValueKey(page),
              children: [
                _Thumb(file: File(p.join(_media.path, page as String))),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.pageLabel(i + 1))),
                IconButton(
                  tooltip: l10n.moveUp,
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: i == 0 || busy ? null : () => _move(i, -1),
                ),
                IconButton(
                  tooltip: l10n.moveDown,
                  icon: const Icon(Icons.arrow_downward),
                  onPressed: i == pages.length - 1 || busy
                      ? null
                      : () => _move(i, 1),
                ),
                IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: busy ? null : () => _remove(page),
                ),
              ],
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (ref.read(pageSourceProvider).hasCamera)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _add((s) => s.camera()),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.addPhoto),
                ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _add((s) => s.files()),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(l10n.addFromFiles),
              ),
            ],
          ),
        ],
      ),
      if (_busy == 'transcribe')
        _busyRow(l10n.transcribing)
      else
        FilledButton(
          onPressed: pages.isEmpty ? null : () => _transcribe(pages),
          child: Text(l10n.transcribe),
        ),
    ];
  }

  List<Widget> _confirmStep(AppLocalizations l10n, Json w, ExamSpec spec) {
    final theme = Theme.of(context);
    final set = ref
        .read(attemptBundleProvider(_id))
        .value!
        .content
        .writing[w['set'] as int];
    final notes = List<String>.from((w['transcription'] as Json)['notes']);
    if (!_seeded) {
      _seeded = true;
      final t = (w['confirmed'] ?? w['transcription']) as Json;
      for (final e in _text.entries) {
        e.value.text = t[e.key] as String;
      }
    }
    return [
      Text(l10n.confirmHint),
      if (notes.isNotEmpty)
        SectionCard(
          title: l10n.readerNotes,
          children: [for (final n in notes) Text(n)],
        ),
      for (final (id, task) in [('a', set.a), ('b', set.b)])
        SectionCard(
          title: 'Zadanie $id',
          children: [
            TextField(
              controller: _text[id],
              minLines: id == 'a' ? 4 : 10,
              maxLines: null,
              onChanged: (_) {
                setState(() {});
                _typed();
              },
            ),
            ListenableBuilder(
              listenable: _text[id]!,
              builder: (context, _) => WordCountLine(
                spec: spec,
                text: _text[id]!.text,
                target: task.targetWords,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      FilledButton(onPressed: _confirm, child: Text(l10n.confirmAndGrade)),
    ];
  }

  List<Widget> _pending(AppLocalizations l10n, Json w) {
    final theme = Theme.of(context);
    final texts = w['confirmed'] as Json;
    return [
      if (_busy == 'grade')
        SectionCard(
          children: [_busyRow(l10n.grading), const LinearProgressIndicator()],
        )
      else
        SectionCard(
          children: [
            if (_error != null)
              Text(
                l10n.gradeFailed(_error!),
                style: TextStyle(color: theme.colorScheme.error),
              )
            else
              Text(l10n.writingStatusPending),
            FilledButton(onPressed: _grade, child: Text(l10n.gradeAgain)),
          ],
        ),
      for (final id in const ['a', 'b'])
        SectionCard(
          title: 'Zadanie $id',
          children: [Text(texts[id] as String)],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(activeProfileProvider); // kept alive for the requests below
    final b = ref.watch(attemptBundleProvider(_id)).value;
    final w = b?.result?['writing'] as Json?;
    if (b == null || w == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final status = w['status'] as String;
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (status) {
          'graded' => l10n.writingFeedback,
          'confirm' => l10n.transcriptionTitle,
          _ => moduleName('writing'),
        }),
      ),
      body: PageBody(
        children: switch (status) {
          'capture' => _capture(l10n, w),
          'confirm' => _confirmStep(l10n, w, b.spec),
          'pending' => _pending(l10n, w),
          _ => [WritingFeedback(bundle: b, attemptId: _id)],
        },
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.file});
  final File file;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: 56,
      height: 72,
      child: file.path.endsWith('.pdf')
          ? const Center(child: Icon(Icons.picture_as_pdf_outlined, size: 32))
          : Image.file(file, fit: BoxFit.cover, cacheWidth: 112),
    ),
  );
}
