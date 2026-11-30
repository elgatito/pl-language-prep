import 'package:flutter_test/flutter_test.dart';
import 'package:pl_test_prep/ai/explain.dart';
import 'package:pl_test_prep/exam/content.dart';

import 'generation_test.dart' show Stub;

void main() {
  test('the explanation prompt carries the recording transcript', () async {
    final s = Stub((_, _) => {'explanation': 'ok'});
    final task = TaskContent(
      type: 'mc_dialogue',
      instruction: 'i',
      passage: '',
      box: [],
      example: Item(prompt: 'p', options: ['a', 'b', 'c'], answers: ['0']),
      items: [],
    );
    final item = Item(prompt: 'q', options: ['a', 'b', 'c'], answers: ['1']);
    Future<void> run(String? transcript) => explainItem(
      llm: s.call,
      provider: 'claude',
      apiKey: 'k',
      model: 'm',
      nativeLang: 'en',
      task: task,
      item: item,
      userAnswer: '0',
      transcript: transcript,
    );
    await run('s1: Dzień dobry.\ns2: Cześć.');
    await run(null);
    expect(s.prompts[0], contains('Recording transcript:\ns1: Dzień dobry.'));
    expect(s.prompts[1], isNot(contains('transcript')));
  });
}
