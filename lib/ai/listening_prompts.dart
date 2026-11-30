// Prompt text for listening generation. Conventions are paraphrased from the
// official B1 paper; no official text is reproduced.

const listeningStyle = '''
Listening scripts are written for the EAR, not the eye:
- natural spoken Polish at the requested level: short sentences, contractions of speech ("no", "wiesz", "słuchaj"), repetition and self-correction where natural; no bullet-like or written-style phrasing;
- no stage directions, no sound effects, no digits or abbreviations (write numbers, times and prices in words, as they are spoken);
- each segment is one speaker's turn, with the speaker's id (s1, s2, s3) and gender (f or m) fixed for the whole recording; pauseAfterMs = 0 unless a longer pause is natural;
- the answer to every item can be found ONLY by listening: nothing the item or options say gives it away;
- wrong options and false statements are mentioned or alluded to in the recording but do not fit (a different place, person, number or time), so a listener who catches only keywords picks wrong.
''';

/// Style notes per spec listening task type.
const listeningNotes = {
  'mc_situation':
      'Every item has its own recording of ONE utterance by one speaker '
      '(5-25 words): a sentence from a shop, office, school, phone call, '
      'station, doctor, a piece of advice, a refusal, a thank-you. The '
      'question asks where it is typical, who says it, or what it means '
      '(intention: propozycja, rada, odmowa, podziękowanie, pochwała...). '
      'Options are three short endings ("u fryzjera", "w szpitalu"). Vary '
      'the question kinds and speakers\' genders. The example is one more '
      'utterance in the same format. Instruction: "Proszę zaznaczyć '
      'właściwe odpowiedzi."',
  'mc_dialogue':
      'Every item has its own dialogue of 4-8 short turns between two '
      'speakers (everyday: plans, a purchase, a complaint, directions, '
      'an appointment). One question about the content (what will they do, '
      'why, where, what does one of them want); three options. Details '
      'that make a wrong option attractive are said in the dialogue. The '
      'example is another dialogue. Instruction: "Proszę wysłuchać dialogów '
      'i zaznaczyć właściwe odpowiedzi."',
  'true_false':
      'One recording of about 150-220 words: a radio report or an '
      'announcement or a short talk by one speaker (an optional second '
      'speaker as a presenter). Statements follow the order of the '
      'recording and paraphrase it; a false one changes a fact that was '
      'said. TAK and NIE roughly evenly. The example is a further '
      'statement about the same recording. Instruction: "Proszę wysłuchać '
      'informacji ... Proszę zaznaczyć: TAK - gdy zdanie jest zgodne z '
      'tekstem; NIE - gdy nie jest zgodne z tekstem."',
  'match_columns':
      'One recording of about 150-220 words: a guide or a presenter '
      'describing places or things in a fixed order (a tourist route, a '
      'school, a market). Column I entries (items; short noun phrases) are '
      'named in the recording in item order; column II (box) are properties '
      'said about them, worded differently from the recording, including '
      'the example\'s own entry, which no item uses. Instruction: "Proszę '
      'wysłuchać tekstu ... oraz połączyć informacje z kolumny I z '
      'informacjami z kolumny II."',
  'match_images':
      'Several short recordings (30-60 words each, one or two speakers) '
      'about one shared situation (for example preparing for remote work, '
      'a trip, a party). imageSpecs = the illustrations A-K (items + 1 example, each picture used by exactly one recording, none twice) as one-sentence '
      'Polish scene descriptions, concrete and visually distinct (objects, '
      'people, place; no text in the picture). Each recording clearly '
      'describes one illustration without naming its picture-like details '
      'verbatim; several recordings may touch the same topic so that '
      'keyword spotting fails. Instruction: "Proszę wysłuchać tekstów ... '
      'i dopasować numer tekstu do ilustracji."',
};

const listeningSelfCheckInstructions = '''
Check every item of every task (the example too) against its script and key:
- the key is correct: the index or TAK/NIE matches what is actually said;
- exactly one option or statement is defensible after listening once or twice;
- the answer cannot be guessed from the options or the question alone;
- the script sounds like speech (no written-style sentences, no digits), speakers keep their gender, and the Polish is correct and fits the level.
Return {"problems":[{"task":<N of tN, 1-based>,"item":<item number, 1-based; 0 for the example or the whole task>,"problem":"<short description>"}]}.
''';
