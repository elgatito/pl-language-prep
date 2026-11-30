// Form requirements per B1 text type (paraphrased from the official "Pisanie
// B1" form descriptions). Fed to task generation, grading (criterion 1,
// "forma") and model answers. Keys are the spec's textTypes ids.

const writingForms = {
  'zyczenia':
      'Greetings for an occasion (birthday, name day, holiday, wedding). '
      'Layout: place and date at the top; a vocative address with "!" '
      'centred in the first line (optional in a neutral text); the body '
      'naming the occasion with wishes, set out in clear separate parts; '
      'signature below the text on the right. Official: formal address '
      'forms, full name signature. Private: informal address, first name '
      'is enough.',
  'pozdrowienia':
      'Postcard or note from a stay elsewhere. Layout: place and date '
      '(top right or bottom left); vocative address with "!" in the first '
      'line (optional in a neutral text); short body (where the writer is, '
      'how it is, a wish or hope to meet); signature below on the right. '
      'Official: formal address, full name. Private: informal, first name '
      'is enough; a PS is natural.',
  'zaproszenie':
      'Invitation. Must say who invites whom, for what occasion, and where '
      'and when the event takes place; may add dress, programme details or '
      'a request to confirm. Official: formal address and full-name '
      'signature below on the right. Private: informal address (place, '
      'date, vocative with "!"), first name signature on the right.',
  'zawiadomienie':
      'Notice informing a person or group about an event that has taken '
      'place or will take place. Must give place and date of writing, what '
      'happens or happened, where and when, and who gives the notice. '
      'Style (official or private) follows sender and recipient.',
  'ogloszenie':
      'Short announcement (sale, rent, exchange, lost or found item, job). '
      'Must say who announces, what the purpose is, what the subject is, '
      'and how to make contact (phone, address). Concise, telegraphic '
      'style is correct; no letter formulas.',
  'list_formalny':
      'Private formal letter (thanks, request, complaint to a person met '
      'in an official capacity). Layout: place and date top right; '
      'polite vocative with "!" ("Szanowny Panie...!", "Droga Pani...!"); '
      'body with introduction stating the purpose, development, ending '
      '(requests or wishes); closing formula ("Z poważaniem", '
      '"Serdecznie Pana/Panią pozdrawiam"); full name signature. Pan/Pani '
      'forms throughout.',
  'list_nieformalny':
      'Informal letter to a friend or relative. Layout: place and date top '
      'right; informal vocative with "!" ("Kochana Haniu!", "Moi Drodzy!"); '
      'body with introduction stating the purpose, development, ending '
      '(requests, wishes); closing formula ("Całuję", "Serdecznie '
      'pozdrawiam"); signature (first name); optional PS. Ty forms; '
      'friendly, personal tone.',
  'opis_osoby':
      'Description of a person: introduction (name, age, how the writer '
      'knows them), development (build, face, eyes, hair, way of '
      'dressing), ending (writer\'s comment and feelings). Realistic, '
      'ordered observation.',
  'opis_przedmiotu':
      'Description of an object: introduction (name, purpose, location, '
      'how the writer got it), development (size, shape, colour, '
      'material), ending (evaluation, emotional attitude, usefulness). '
      'Realistic, ordered observation.',
  'opis_miejsca':
      'Description of a place: introduction (name, location, why it is '
      'described), development (main elements in a stated order, e.g. '
      'left to right, front to back), ending (overall impression). '
      'Realistic, objective, ordered.',
  'charakterystyka':
      'Characterisation of a real, literary or film person: basic data '
      '(name, age, occupation), appearance, notable character traits '
      '(good and bad), mental qualities, interests, and the writer\'s '
      'evaluation of the person.',
  'opowiadanie':
      'Story: introduction, development, ending; events in logical order, '
      'mostly past tense, 1st or 3rd person, may contain dialogue; '
      'develops the given topic with the writer\'s own idea; typical '
      'openers ("Pewnego dnia...") and connectors ("nagle", "w końcu").',
  'sprawozdanie':
      'Account of a trip, holiday, concert or competition the writer took '
      'part in: time, place, circumstances and purpose; the course of '
      'events in chronological order (past tense); evaluation of the '
      'event.',
  'recenzja':
      'Personal opinion about a film, book, concert or similar (not a '
      'journalistic review): introduction saying what is reviewed; '
      'development with description, summary or account; ending with a '
      'subjective, justified evaluation.',
  'esej':
      'School essay: introduction, development, ending; the writer\'s own '
      'views (opinion, comment, interpretation, feelings) supported by '
      'arguments; opinion phrases ("Moim zdaniem", "Uważam, że").',
};
