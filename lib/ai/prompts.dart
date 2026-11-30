// Prompt text for test generation. ARCHITECTURE §7 planned these as
// assets/prompts/*.md; they are Dart constants so the pure-Dart CLI
// (tool/generate_test.dart) can use them without Flutter's asset bundle.
// Style notes paraphrase task conventions only; no official text is reproduced.

const systemPrompt = '''
You are an author of official-style tasks for the Polish state certificate exam (certyfikat znajomości języka polskiego jako obcego).
- All exam content (instructions, texts, items, options, answers) is in Polish only.
- Vocabulary and grammar must fit the requested CEFR level; do not use structures above it.
- Every text is ORIGINAL. Never reproduce or closely paraphrase a real exam paper or a real article.
- Texts imitate real genres (press article, notice, advertisement, letter, interview, blog post) in natural, correct Polish.
- Every task has a worked example (PRZYKŁAD) in the same format as the items; the example is never one of the items.
- Instructions follow the official pattern, e.g. "Proszę – zgodnie z przykładem – ...".
- Distractors are plausible but clearly wrong given the text; each item has exactly one defensible answer.
''';

const selfCheckSystemPrompt = '''
You are a meticulous examiner of Polish as a foreign language reviewing a generated exam module before it is published. Report only real problems; if the module is sound, return an empty list.
''';

const selfCheckInstructions = '''
Check every item of every task (the example too) against its text and answer key:
- exactly one defensible answer given the text (no second option or accepted form that is also correct, no answer that is wrong);
- the key is correct: the index or TAK/NIE really matches the right answer;
- lists of accepted answers include every correct variant;
- the Polish is correct and fits the level.
Return {"problems":[{"task":<N of tN, 1-based>,"item":<item number, 1-based; 0 for the example or the whole task>,"problem":"<short description>"}]}.
''';

/// Style notes per spec task type, paraphrased from the official B1 paper.
const taskNotes = {
  'mc_fragments':
      'Several short independent text fragments (notice, message, ad, short '
      'letter; 30-60 words each). Per item: prompt = the fragment, a blank '
      'line, then a question about its content or purpose; options = three '
      'texts without letters; answers = [zero-based index of the correct '
      'one]. Instruction like "Proszę przeczytać teksty i zaznaczyć właściwą '
      'odpowiedź". The example is another fragment in the same format. Wrong '
      'options are plausible but contradicted by the fragment. passage = "" '
      'and box = [].',
  'true_false':
      'One coherent text of about 250-350 words in passage (press or '
      'interview style; a last line "Na podstawie: ..." with a generic '
      'source description only, no real URL). Items are statements in the '
      'order of the text; options = []; answers = ["TAK"] or ["NIE"], mixed '
      'roughly evenly. Statements paraphrase the text, never copy its '
      'sentences; a false statement changes a fact, it is not merely '
      'unmentioned. Instruction: "Proszę zaznaczyć: TAK - gdy zdanie jest '
      'zgodne z tekstem; NIE - gdy nie jest zgodne z tekstem." box = [].',
  'insert_fragments':
      'A text of about 250-350 words in passage with gaps marked [1], [2], '
      '... in order (and [0] for the example), each where a whole sentence '
      'was removed. box = the removed sentences (example included) plus the '
      'extra distractor sentences (if any), in shuffled order so the answers are '
      'not 1,2,3; a distractor fits the topic but no gap. Item i: prompt '
      '"[i]", options = [], answers = [zero-based index into box]; the '
      'example (prompt "[0]") points to its own box entry, which no item '
      'uses. Each box entry is used at most once. Gaps must be solvable by '
      'logic and cohesion (pronouns, connectors, chronology).',
  'match_titles':
      'About 7 short text fragments (40-70 words each) on related themes. '
      'box = the titles or headings (the example\'s title included), '
      'shuffled; item: prompt = the fragment, options = [], answers = '
      '[zero-based index into box of its title]. Each title fits exactly one '
      'fragment; the example (a further fragment) points to its own box '
      'entry, which no item uses. Instruction: "Proszę dopasować tytuły do '
      'fragmentów tekstu." passage = "".',
  'lexical_choice':
      'One text of about 150-200 words in passage with gaps marked [1], [2], '
      '... (and [0] for the example). Each gap is a word where three words '
      'of similar meaning or form compete; only one fits the collocation or '
      'context. Item i: prompt "[i]", options = the three words, answers = '
      '[zero-based index of the best]. The example (prompt "[0]") has the '
      'same shape. Instruction: "Proszę - zgodnie z przykładem - wybrać '
      'najlepszą spośród możliwości." box = [].',
  'choose_form':
      'A short connected text in passage with the gaps marked [1], [2], ... '
      '(and [0] for the example), or separate sentences if passage is "" . '
      'Item: prompt = the sentence containing the gap written "___" (or '
      '"[i]" when the passage holds the gaps); options = three forms '
      'differing only in the tested point; answers = [zero-based index of '
      'the correct one]. The example has the same shape. Instruction: '
      '"Proszę - zgodnie z przykładem - wybrać poprawną formę." box = [].',
  'fill_from_box':
      'A connected text in passage with gaps [1], [2], ... (and [0] for the '
      'example). box = the conjunctions, including the example word (e.g. ale, ponieważ, żeby, chociaż, '
      'kiedy, jeśli, dlatego) plus the extra distractor, which no gap takes. '
      'Item: prompt "[i]" or the sentence with the gap "___"; options = []; '
      'answers = [the conjunction; add another only if equally correct]. '
      'Instruction: "Proszę uzupełnić tekst spójnikami z ramki. Jeden wyraz '
      'jest dodatkowy."',
  'write_form':
      'A connected text in passage with gaps (or separate sentences). Item: '
      'prompt = the sentence with the gap written "___" followed by the base '
      'verb in brackets, e.g. "(pracować)" or "(ty - myśleć)"; options = []; '
      'answers = every accepted correct form. The example has the same '
      'shape. Instruction: "Proszę - zgodnie z przykładem - napisać '
      'właściwą formę czasownika w nawiasie." box = [].',
  'ask_question':
      'Item: prompt = a statement in which the part to ask about is written '
      'between "<u>" and "</u>"; options = []; answers = every accepted '
      'question, with question mark (e.g. both "Od kiedy ...?" and "Od jak '
      'dawna ...?" if both fit). The example shows the statement and its '
      'question. Instruction: "Proszę - zgodnie z przykładem - zapytać o '
      'podkreśloną część zdania." passage = "", box = [].',
  'transform':
      'Item: prompt = a sentence, a line break, the word that must be used, '
      'a line break, then the beginning of the new sentence ending in "..."; '
      'options = []; answers = every accepted continuation (only what fills '
      'the gap, same meaning, using the given word, about 2-5 words). The '
      'example shows the complete pair. Instruction: "Proszę - zgodnie z '
      'przykładem - przekształcić zdanie tak, aby zachować to samo '
      'znaczenie. Proszę użyć podanego wyrazu." passage = "", box = [].',
};

/// Grammar area notes for choose_form and write_form.
const areaNotes = {
  'declension':
      'Declension of nouns, adjectives and pronouns in context: various '
      'cases, singular and plural, personal pronouns after prepositions.',
  'comparison':
      'Comparison of adjectives and adverbs: comparative, superlative, '
      '"niż", "od", "jak najbardziej".',
  'present_future':
      'Present and future tense, including irregular verbs and the compound '
      'future (będę + infinitive or past form).',
  'aspect_mood':
      'Verb aspect (perfective vs imperfective), past tense, conditional '
      'and imperative.',
  'prepositions':
      'Prepositions of place, time and direction with their cases, and '
      'verbs or adjectives with fixed prepositions.',
};
