/// Words of school mathematics, explained in everyday words with a picture and an example. Written by people;
/// a mathematics teacher should read it before release. Every line fits a boy and a girl.
///
/// A word in a question or an explanation that is found here can be tapped to see its meaning. This helps a
/// learner for whom the language, not the mathematics, is the hard part.
class GlossaryEntry {
  const GlossaryEntry(this.term, this.emoji, this.meaning, this.example, {this.forms = const []});

  /// The word as it is usually written, and the forms it also appears in (plural, with the article).
  final String term;
  final List<String> forms;
  final String emoji;
  final String meaning;
  final String example;
}

const glossary = [
  GlossaryEntry('שבר', '🍕', 'חלק מתוך שלם. המספר למטה אומר לכמה חלקים שווים חתכו, והמספר למעלה כמה חלקים לקחו.',
      '3/4 זה שלושה חלקים מתוך ארבעה.', forms: ['שברים', 'השבר', 'השברים']),
  GlossaryEntry('מכנה', '⬇️', 'המספר שבחלק התחתון של שבר. הוא אומר לכמה חלקים שווים חתכו את השלם.',
      'ב-3/4 המכנה הוא 4.', forms: ['מכנים', 'המכנה', 'המכנים']),
  GlossaryEntry('מונה', '⬆️', 'המספר שבחלק העליון של שבר. הוא אומר כמה חלקים לקחו.', 'ב-3/4 המונה הוא 3.',
      forms: ['מונים', 'המונה', 'המונים']),
  GlossaryEntry('מכנה משותף', '🤝', 'מכנה ששני שברים חולקים, כך שהחלקים שלהם באותו גודל ואפשר לחבר אותם.',
      'ל-1/2 ול-1/4 המכנה המשותף הוא 4: 1/2 = 2/4.'),
  GlossaryEntry('מצמצמים', '🔽', 'מחלקים את המונה ואת המכנה באותו מספר. השבר נשאר אותו חלק, רק עם מספרים קטנים יותר.',
      '6/8 = 3/4: חילקנו את שניהם ב-2.', forms: ['צמצום', 'לצמצם']),
  GlossaryEntry('מרחיבים', '🔼', 'כופלים את המונה ואת המכנה באותו מספר. השבר נשאר אותו חלק, רק חתוך לחלקים קטנים יותר.',
      '3/4 = 6/8: הכפלנו את שניהם ב-2.', forms: ['הרחבה', 'להרחיב', 'מרחיבה']),
  GlossaryEntry('משוואה', '⚖️', 'שני צדדים שווים, עם מספר שעוד לא יודעים. כמו מאזניים מאוזנים.',
      '2·x + 1 = 7: מחפשים את x.', forms: ['משוואות', 'המשוואה', 'במשוואה']),
  GlossaryEntry('אגף', '↔️', 'צד אחד של משוואה: מה שמשמאל לסימן = או מה שמימינו.', 'ב-2·x = 6 אגף אחד הוא 2·x והשני הוא 6.',
      forms: ['אגפים', 'האגפים', 'האגף']),
  GlossaryEntry('נעלם', '❓', 'מספר שעוד לא יודעים, ומסמנים אותו באות, בדרך כלל x.', 'ב-x + 3 = 5 הנעלם הוא x, והוא 2.'),
  GlossaryEntry('מקדם', '✖️', 'המספר שכופל את x. הוא כתוב צמוד ל-x, לפניו.', 'ב-5x המקדם הוא 5.',
      forms: ['המקדם', 'מקדמים', 'המקדמים']),
  GlossaryEntry('ביטוי', '🧩', 'שילוב של מספרים, אותיות וסימני חשבון, בלי סימן =.', '3·x + 2 הוא ביטוי.',
      forms: ['הביטוי', 'בביטוי', 'ביטויים']),
  GlossaryEntry('איבר', '🔹', 'חלק אחד של ביטוי, בין סימני + ו-−.', 'ב-3x + 2 יש שני איברים: 3x ו-2.',
      forms: ['איברים', 'האיברים', 'האיבר']),
  GlossaryEntry('סוגריים', '( )', 'מה שבתוך הסוגריים עושים קודם, או כופלים כיחידה אחת.', '2·(x + 3) = 2x + 6.',
      forms: ['הסוגריים', 'שבסוגריים']),
  GlossaryEntry('חוק הפילוג', '🍬', 'כופלים כל אחד מהאיברים שבתוך הסוגריים במספר שמחוץ להם.', '3·(x + 4) = 3x + 12.'),
  GlossaryEntry('מכפלה', '✖️', 'התוצאה של כפל.', 'המכפלה של 3 ו-4 היא 12.', forms: ['המכפלה', 'מכפלות']),
  GlossaryEntry('סכום', '➕', 'התוצאה של חיבור.', 'הסכום של 3 ו-4 הוא 7.', forms: ['הסכום']),
  GlossaryEntry('ממוצע', '📊', 'כמה יש לכל אחד, אילו כולם היו מקבלים אותה כמות. מחברים הכול ומחלקים במספר הפריטים.',
      'הממוצע של 2, 4 ו-6 הוא 4.', forms: ['הממוצע']),
  GlossaryEntry('אחוז', '💯', 'חלק מתוך 100. חמישים אחוז זה חצי.', '25% מ-80 זה 20.', forms: ['אחוזים', 'האחוז']),
  GlossaryEntry('הנחה', '🏷️', 'כמה מורידים מהמחיר.', 'הנחה של 10% על 50 שקלים היא 5 שקלים.', forms: ['ההנחה']),
  GlossaryEntry('יחס', '⚖️', 'כמה יש מדבר אחד לעומת דבר אחר.', 'ביחס 2:3, על כל 2 מהראשון יש 3 מהשני.',
      forms: ['ביחס', 'היחס']),
  GlossaryEntry('חזקה', '🔁', 'כפל של אותו מספר בעצמו כמה פעמים. המספר הקטן למעלה אומר כמה פעמים.', '2³ = 2·2·2 = 8.',
      forms: ['החזקה']),
  GlossaryEntry('ריבוע', '⬛', 'צורה עם ארבע צלעות שוות. גם מספר כפול עצמו נקרא "בריבוע".', '5² = 5·5 = 25.',
      forms: ['בריבוע', 'הריבוע']),
  GlossaryEntry('שורש', '🌱', 'המספר שכפול עצמו נותן את המספר שבתוך השורש.', '√9 = 3, כי 3·3 = 9.', forms: ['השורש']),
  GlossaryEntry('מספר שלילי', '🌡️', 'מספר קטן מאפס. כותבים לפניו מינוס.', 'כשקר מאוד, הטמפרטורה יכולה להיות −5.'),
  GlossaryEntry('ציר המספרים', '📏', 'קו שהמספרים מסודרים עליו לפי הגודל. ימינה גדל, שמאלה קטן.', 'על הציר, −2 נמצא משמאל ל-1.'),
  GlossaryEntry('שטח', '🟩', 'כמה מקום תופסת צורה. סופרים בריבועים קטנים.', 'למלבן 3 על 4 יש שטח של 12 ריבועים.',
      forms: ['השטח', 'שטחו']),
  GlossaryEntry('היקף', '🔲', 'האורך של כל הקו מסביב לצורה.', 'למלבן 3 על 4 יש היקף של 3 + 4 + 3 + 4 = 14.',
      forms: ['ההיקף']),
  GlossaryEntry('נפח', '🧊', 'כמה מקום יש בתוך גוף, כמו קופסה. סופרים בקוביות קטנות.', 'לקופסה 2 על 3 על 4 יש נפח של 24 קוביות.',
      forms: ['הנפח', 'נפחה']),
  GlossaryEntry('מלבן', '▭', 'צורה עם ארבע צלעות וארבע זוויות ישרות. הצלעות שמול זו לזו שוות.', 'דף מחברת הוא מלבן.',
      forms: ['המלבן', 'מלבנים', 'המלבנים']),
  GlossaryEntry('משולש', '🔺', 'צורה עם שלוש צלעות.', 'פרוסת פיצה היא בערך משולש.', forms: ['המשולש', 'משולשים']),
  GlossaryEntry('צלע', '📐', 'קו ישר אחד מהקווים שבונים צורה.', 'לריבוע יש ארבע צלעות.', forms: ['צלעות', 'הצלע', 'הצלעות']),
  GlossaryEntry('גובה', '📏', 'המרחק הישר מקודקוד אל הצלע שמולו, בזווית ישרה.', 'גובה של משולש יורד מהקודקוד ישר למטה.',
      forms: ['הגובה']),
  GlossaryEntry('זווית', '📐', 'הפתח בין שני קווים שנפגשים. מודדים במעלות.', 'זווית ישרה היא 90 מעלות.',
      forms: ['זוויות', 'הזווית', 'הזוויות']),
  GlossaryEntry('הסתברות', '🎲', 'כמה סיכוי שמשהו יקרה: מספר התוצאות שרוצים, חלקי מספר כל התוצאות.',
      'לקבל 6 בקובייה: 1/6.', forms: ['ההסתברות']),
  GlossaryEntry('תיבה', '📦', 'גוף כמו קופסה: שש פאות מלבניות.', 'קופסת נעליים היא תיבה.', forms: ['התיבה']),
];

/// The entry a word belongs to, with the Hebrew letters that may be joined to its front (ו, ה, ב, ל, מ, ש, כ),
/// or null.
GlossaryEntry? entryFor(String word) {
  final bare = word.replaceAll(RegExp(r'[.,:;!?"״׳()]'), '');
  for (final candidate in [bare, if (bare.length > 2) bare.substring(1), if (bare.length > 3) bare.substring(2)]) {
    if (candidate != bare && !RegExp('^[והבלמשכ]').hasMatch(bare)) {
      continue;
    }
    for (final entry in glossary) {
      if (entry.term == candidate || entry.forms.contains(candidate)) {
        return entry;
      }
    }
  }
  return null;
}

/// Where glossary words are in a line: start, end, and the entry. Two-word terms are found first.
List<(int, int, GlossaryEntry)> glossaryIn(String text) {
  final found = <(int, int, GlossaryEntry)>[];
  final words = RegExp(r'[^\s]+').allMatches(text).toList();
  for (var i = 0; i < words.length; i++) {
    if (i + 1 < words.length) {
      final pair = '${words[i].group(0)} ${words[i + 1].group(0)}';
      final entry = entryFor(pair);
      if (entry != null && entry.term.contains(' ')) {
        final second = words[i + 1].group(0)!.replaceFirst(RegExp(r'[.,:;!?"״׳()]+$'), '');
        found.add((words[i].start, words[i + 1].start + second.length, entry));
        i++;
        continue;
      }
    }
    final entry = entryFor(words[i].group(0)!);
    if (entry != null && !entry.term.contains(' ')) {
      // The punctuation after a word is not part of what can be tapped.
      final match = words[i].group(0)!;
      final trimmed = match.replaceFirst(RegExp(r'[.,:;!?"״׳()]+$'), '');
      found.add((words[i].start, words[i].start + trimmed.length, entry));
    }
  }
  return found;
}
