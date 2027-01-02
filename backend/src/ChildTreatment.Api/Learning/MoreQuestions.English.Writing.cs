using System.Text.RegularExpressions;

namespace ChildTreatment.Api.Learning;

/// <summary>Something to write in English. It is put together from pieces, or typed.</summary>
/// <param name="Kind">words: a sentence from its words. letters: a word from its letters.</param>
/// <param name="Pieces">The words or the letters, mixed. Among words there are some that are not needed.</param>
/// <param name="Before">What is already written above it, in a message.</param>
/// <param name="Typed">Typed on a keyboard, unless the learner chose to choose and not to type.</param>
public sealed record WriteTask(string Kind, IReadOnlyList<string> Pieces, string? Before = null, bool Typed = false);

/// <summary>What fits as an answer in writing, and what to say about one that does not fit yet.</summary>
public sealed record Writing(WriteTask Task, IReadOnlyList<string> Fits)
{
    public bool Same(string? answer) => Fits.Any(f => Plain(f) == Plain(answer ?? ""));

    /// <summary>Capital letters, signs at the end of words and spaces do not decide. They are practised on their own.</summary>
    private static string Plain(string text) =>
        Regex.Replace(Regex.Replace(text.Replace('’', '\'').ToLowerInvariant(), @"[.,!?]", " "), @"\s+", " ").Trim();

    /// <summary>How far it fits, and where to look next. It does not say what comes there.</summary>
    public string? Hint(string? answer)
    {
        var given = Plain(answer ?? "");
        if (given.Length == 0 || Same(answer))
            return null;
        return Task.Kind == "letters" ? OfWord(given) : OfSentence(given.Split(' '));
    }

    private string OfWord(string given)
    {
        var word = Plain(Fits[0]);
        var far = given.Zip(word).TakeWhile(p => p.First == p.Second).Count();
        if (far == 0)
            return "המילה מתחילה באות אחרת. כדאי לומר אותה בקול, ולהקשיב לצליל הראשון.";
        if (far == given.Length)
            return $"עד כאן מתאים: \u2066{given}\u2069. חסר עוד בהמשך המילה.";
        if (far == word.Length)
            return "המילה כבר שלמה לפני הסוף. יש כאן אותיות מיותרות.";
        return $"ההתחלה מתאימה: \u2066{given[..far]}\u2069. כדאי לבדוק את האות שבאה אחריה. במילה יש {word.Length} אותיות.";
    }

    private string OfSentence(string[] given)
    {
        // The one among the sentences that fit that is nearest to what was written.
        var (far, words) = Fits.Select(f => (Far: given.Zip(Plain(f).Split(' ')).TakeWhile(p => p.First == p.Second).Count(), Words: f.Split(' '))).MaxBy(x => x.Far);
        if (far == 0)
            return "המשפט מתחיל במילה אחרת. כדאי לחפש מילה עם אות גדולה.";
        var fits = $"\u2066{string.Join(' ', words[..far]).TrimEnd('.', ',', '?')}\u2069";
        if (far == given.Length)
            return $"עד כאן מתאים: {fits}. חסר עוד בהמשך המשפט.";
        if (far == words.Length)
            return "המשפט כבר שלם לפני הסוף. יש כאן מילים מיותרות.";
        return $"ההתחלה מתאימה: {fits}. כדאי לבדוק את המילה שבאה אחריה.";
    }
}

public static partial class MoreQuestions
{
    internal static bool IsWriting(string subtopicId) => subtopicId.Contains("-write-", StringComparison.Ordinal);

    private static Question Write(WriteTask task, string[] fits, string ask, string? math, params Line[] steps) =>
        new(new Line(ask, math), 0, steps, Writing: new Writing(task, fits));

    private static string[] MixedLetters(Random r, string word)
    {
        var letters = word.Select(c => $"{c}").ToArray();
        var mixed = Mixed(r, letters);
        return string.Concat(mixed) == word ? [.. mixed.Skip(1), mixed[0]] : mixed;
    }

    /// <summary>A word of the class, from its meaning or by ear. The sentence around it is written.</summary>
    private static Func<Random, Question> Spell(int grade, bool heard)
    {
        // Filled at the first question, when the lists of words are ready.
        var words = new Lazy<EnglishWord[]>(() =>
            [.. WordGroups.Where(g => g.Key.StartsWith($"en{grade}-", StringComparison.Ordinal)).SelectMany(g => g.Value).Where(w => Regex.IsMatch(w.En, "^[a-z]{3,11}$")).DistinctBy(w => w.En)]);
        return r =>
        {
            var word = Any(r, words.Value);
            var first = word.Sentence.StartsWith("___", StringComparison.Ordinal) ? char.ToUpperInvariant(word.En[0]) + word.En[1..] : word.En;
            var whole = word.Sentence.Replace("___", first);
            var task = new WriteTask("letters", MixedLetters(r, word.En), Typed: grade >= 6);
            var question = Write(task, [word.En], heard ? "מקשיבים למשפט, וכותבים את המילה שחסרה." : $"כותבים באנגלית את המילה: {word.He}", word.Sentence,
                St($"{En(word.En)} פירושו {word.He}. האותיות לפי הסדר:", string.Join(" ", word.En.ToCharArray())), St("המשפט המלא:", whole));
            return heard ? question with { Heard = whole } : question;
        };
    }

    /// <summary>A sentence, and the same one with its two parts the other way round: what comes after If, When or While can also
    /// come last, and please can open a sentence or end it. Capital letters and signs do not decide, so they stay as they were.</summary>
    private static IEnumerable<string> Turned(string sentence)
    {
        yield return sentence;
        if (Regex.Match(sentence, "^((?:If|When|While|Although|As soon as) [^,]+), ([^,]+)$") is { Success: true } two)
            yield return $"{two.Groups[2].Value} {two.Groups[1].Value}";
        if (Regex.Match(sentence, "^(.+), please[.]$") is { Success: true } last)
            yield return $"Please {last.Groups[1].Value}.";
        if (Regex.Match(sentence, "^Please (.+)[.]$") is { Success: true } first)
            yield return $"{first.Groups[1].Value}, please.";
    }

    /// <summary>A sentence to build: "in Hebrew >> in English // another way that fits >> words that are not needed >> why".</summary>
    private static Question Built(Random r, string item, string about, string? before)
    {
        var parts = item.Split(" >> ");
        var fits = parts[1].Split(" // ");
        fits = [.. fits.SelectMany(Turned).Distinct()];
        var words = fits[0].Split(' ');
        var pieces = Mixed(r, [.. words, .. parts[2].Split(' ', StringSplitOptions.RemoveEmptyEntries)]);
        return Write(new WriteTask("words", pieces, before), fits, about + parts[0], null, St(parts[3]), St("המשפט המלא:", fits[0]));
    }

    private static Func<Random, Question> Build(int grade, params string[] items)
    {
        string[] all = [.. items, .. MoreSentences(grade)];
        return r => Built(r, all[r.Next(all.Length)], "איך כותבים באנגלית: ", null);
    }

    /// <summary>Capital letters, signs and apostrophes: one sentence of three is written as it should be.</summary>
    private static Func<Random, Question> Signs(params string[] items) => r =>
    {
        var choices = items[r.Next(items.Length)].Split(" | ");
        var (right, why) = choices[0].Split(" ~ ") is [var a, var b] ? (a, b) : throw new ArgumentException(choices[0]);
        return One(r, "איזה משפט כתוב כמו שצריך, עם האותיות הגדולות והסימנים?", null, right, [.. choices.Skip(1).Select(c => c.Split(" ~ ")).Select(c => (c[0], c[1]))],
            St(why), St("כך כותבים:", right));
    };

    /// <summary>A message that is written sentence after sentence.</summary>
    internal sealed record EnglishMessage(string About, string Start, string[] Lines);

    private static IEnumerable<Func<Random, Question>> Steps(EnglishMessage message) => message.Lines.Select((line, i) => (Func<Random, Question>)(r =>
        Built(r, line, $"{message.About} עכשיו כותבים: ", string.Join('\n', message.Lines.Take(i).Select(l => l.Split(" >> ")[1].Split(" // ")[0]).Prepend(message.Start)))));

    private static Dictionary<string, Func<Random, Question>[]> EnglishWriting() =>
        new[]
        {
            (4, Build(4,
                "יש לי כלב קטן. >> I have a small dog. >> has >> התואר small בא לפני הדבר, ואחרי I בא have.",
                "זה החבר שלי. >> This is my friend. >> are me >> This הוא לאחד, ולכן is.",
                "הכדור מתחת לכיסא. >> The ball is under the chair. >> are on >> under הוא מתחת, והוא בא לפני המקום.",
                "אפשר לשחק בפארק. >> We can play in the park. >> plays >> אחרי can הפועל בצורת הבסיס.",
                "התיק שלי כחול. >> My bag is blue. >> are I >> My הוא שלי, והוא בא לפני הדבר.",
                "האחות שלי בת תשע. >> My sister is nine. >> has are >> באנגלית גיל אומרים עם is.",
                "יש שלושה ספרים על השולחן. >> There are three books on the table. // On the table there are three books. >> is >> יש כמה ספרים, ולכן There are.",
                "לפתוח את החלון, בבקשה. >> Open the window, please. >> opens >> הוראה מתחילה בפועל עצמו.",
                "הם לא בבית הספר. >> They are not at school. >> is >> אחרי They בא are."),
              Signs(
                "My name is Dana. ~ משפט ושם מתחילים באות גדולה, ובסוף באה נקודה. | my name is Dana. ~ תחילת משפט היא באות גדולה. | My name is dana. ~ שם של אדם מתחיל באות גדולה.",
                "Where is my book? ~ שאלה נגמרת בסימן שאלה. | Where is my book. ~ זו שאלה. כדאי לבדוק את הסימן שבסוף. | where is my book? ~ תחילת משפט היא באות גדולה.",
                "Tom and I can swim. ~ המילה I נכתבת תמיד באות גדולה. | Tom and i can swim. ~ כדאי לבדוק איך כותבים את המילה אני. | tom and I can swim. ~ שם, וגם תחילת משפט, באות גדולה.",
                "We play on Sunday. ~ ימים בשבוע נכתבים באות גדולה. | We play on sunday. ~ באנגלית ימים נכתבים באות גדולה. | We Play on Sunday. ~ פועל באמצע משפט נכתב באות קטנה.",
                "I can't see the cat. ~ הגרש בא במקום האות שנעלמה: cannot, can't. | I cant see the cat. ~ חסר סימן במקום האות שנעלמה. | I can't see the Cat. ~ חיה היא לא שם של אדם, ולכן באות קטנה.")),
            (5, Build(5,
                "היא לא אוהבת מרק. >> She doesn't like soup. >> don't likes >> עם She בא doesn't, והפועל אחריו בלי s.",
                "אבא מבשל ביום שישי. >> My father cooks on Friday. // On Friday my father cooks. >> cook at >> מדברים על אחד, ולכן cooks. לפני יום בא on.",
                "איפה הם גרים? >> Where do they live? >> does lives >> קודם מילת השאלה, אחריה do, ואחריה מי.",
                "יש גינה ליד הבית. >> There is a garden next to the house. >> are >> גינה אחת, ולכן There is.",
                "אפשר לקבל תפוח? >> Can I have an apple? >> a has >> לפני צליל של a, e, i, o, u בא an.",
                "בחורף קר כאן. >> It is cold here in winter. // It is cold in winter here. // In winter it is cold here. >> on >> משפט על מזג האוויר מתחיל ב-It.",
                "החתול שלי ישן על המיטה. >> My cat sleeps on the bed. >> sleep >> מדברים על חתול אחד, ולכן sleeps.",
                "הם רוצים מיץ תפוזים. >> They want orange juice. >> wants >> אחרי They הפועל בלי s.",
                "הכרנו אותו בבית הספר. >> We met him at school. >> he meet >> אחרי הפועל בא him, ולא he."),
              Signs(
                "Does she live in Haifa? ~ מקום מתחיל באות גדולה, ושאלה נגמרת בסימן שאלה. | Does she live in haifa? ~ שם של מקום מתחיל באות גדולה. | Does she live in Haifa. ~ זו שאלה. כדאי לבדוק את הסימן שבסוף.",
                "It's a hot day. ~ It's הוא It is, והגרש בא במקום האות שנעלמה. | Its a hot day. ~ חסר גרש במקום האות שנעלמה. | Its' a hot day. ~ הגרש בא במקום האות שנעלמה, לפני s.",
                "I need bread, milk and eggs. ~ בין דברים ברשימה בא פסיק. | I need bread milk and eggs. ~ חסר סימן בין שני הדברים הראשונים. | I need, bread milk and eggs. ~ הפסיק בא בין הדברים, ולא לפניהם.",
                "My birthday is in May. ~ חודשים נכתבים באות גדולה. | My birthday is in may. ~ באנגלית חודשים נכתבים באות גדולה. | my birthday is in May. ~ תחילת משפט היא באות גדולה.",
                "He doesn't speak English. ~ שפות נכתבות באות גדולה, והגרש בא במקום האות שנעלמה. | He doesn't speak english. ~ שפות נכתבות באות גדולה. | He doesnt speak English. ~ חסר סימן במקום האות שנעלמה.")),
            (6, Build(6,
                "עכשיו הם משחקים בחוץ. >> They are playing outside now. // Now they are playing outside. // They are now playing outside. >> play is >> זה קורה עכשיו, ולכן are ו-ing.",
                "אתמול ראינו סרט מצחיק. >> We saw a funny film yesterday. // Yesterday we saw a funny film. >> see >> yesterday הוא אתמול, ולכן saw.",
                "היא תמיד שותה תה בבוקר. >> She always drinks tea in the morning. // In the morning she always drinks tea. >> drink on >> always בא לפני הפועל.",
                "האופניים של תום חדשים. >> Tom's bike is new. >> are of >> קודם של מי, עם 's, ואחר כך הדבר.",
                "לא קניתי לחם. >> I didn't buy any bread. >> some bought >> אחרי didn't הפועל בצורת הבסיס, ובשלילה בא any.",
                "מה עשית בשבת? >> What did you do on Saturday? >> does in >> שאלה על העבר נבנית עם did.",
                "הם היו עייפים, ולכן הלכו הביתה. >> They were tired, so they went home. >> because was >> so בא לפני התוצאה.",
                "הבנק ממול לספרייה. >> The bank is opposite the library. >> to >> אחרי opposite לא צריך עוד מילה לפני המקום.",
                "הסבתא שלה גרה בעיר קטנה. >> Her grandmother lives in a small town. >> His live >> Her הוא שלה, ו-His הוא שלו."),
              Signs(
                "This is my sister's room. ~ החדר של אחות אחת: 's אחרי sister. | This is my sisters room. ~ חסר סימן שאומר של מי החדר. | This is my sister room's. ~ הסימן בא אחרי מי שזה שלו, ולא אחרי הדבר.",
                "On Monday, we went to Eilat. ~ ימים ומקומות באות גדולה. | On monday, we went to Eilat. ~ ימים נכתבים באות גדולה. | On Monday, we went to eilat. ~ שם של מקום מתחיל באות גדולה.",
                "I was tired, but I didn't sleep. ~ פסיק לפני but, וגרש במקום האות שנעלמה. | I was tired, but i didn't sleep. ~ המילה I נכתבת תמיד באות גדולה. | I was tired but, I didn't sleep. ~ הפסיק בא לפני but, ולא אחריו.",
                "They're at the beach. ~ They're הוא They are. | Their at the beach. ~ Their הוא שלהם, וכאן צריך הם נמצאים. | Theyre at the beach. ~ חסר סימן במקום האות שנעלמה.",
                "What time is it? ~ שאלה מתחילה באות גדולה ונגמרת בסימן שאלה. | What time is it! ~ כדאי לבדוק את הסימן שבסוף. | what time is it? ~ תחילת משפט היא באות גדולה.")),
            (7, Build(7,
                "מחר נבקר את סבא. >> We are going to visit Grandpa tomorrow. // Tomorrow we are going to visit Grandpa. >> visiting is >> תוכנית לעתיד: are going to, ואחריו הבסיס.",
                "הטלפון הזה יקר יותר מהשני. >> This phone is more expensive than the other one. >> most then >> בהשוואה בין שניים: more, ואחריו than.",
                "כדאי לך לשתות יותר מים. >> You should drink more water. >> to much >> אחרי should הפועל בצורת הבסיס, בלי to.",
                "לא חייבים לחכות לי. >> You don't have to wait for me. >> mustn't waiting >> don't have to הוא לא חייבים.",
                "אפשר לעזור לי עם התיק הזה? >> Could you help me with this bag? >> to helps >> אחרי Could you הפועל בצורת הבסיס.",
                "הוא מדבר בשקט. >> He speaks quietly. >> quiet speak >> איך מדברים? לתואר נוסף ly.",
                "היא סיימה לפני שהגענו. >> She finished before we arrived. // Before we arrived she finished. >> after arrive >> before הוא לפני.",
                "אין הרבה זמן. >> There isn't much time. >> many aren't >> זמן אי אפשר לספור, ולכן much.",
                "זה הבניין הכי גבוה בעיר. >> It's the tallest building in the city. >> taller most >> הכי גבוה: the tallest."),
              Signs(
                "Could you help me, please? ~ פסיק לפני please, וסימן שאלה בסוף. | Could you help me, please. ~ זו בקשה בצורת שאלה. כדאי לבדוק את הסימן שבסוף. | could you help me, please? ~ תחילת משפט היא באות גדולה.",
                "We'll meet on Friday. ~ We'll הוא We will. | Well meet on Friday. ~ Well הוא ובכן. חסר סימן במקום האותיות שנעלמו. | We'll meet on friday. ~ ימים נכתבים באות גדולה.",
                "First, open the box. ~ אחרי First בתחילת משפט בא פסיק. | First open, the box. ~ הפסיק בא מיד אחרי First. | First, open the Box. ~ שם של דבר רגיל נכתב באות קטנה.",
                "You shouldn't run here. ~ הגרש בא במקום האות o של not. | You should'nt run here. ~ הגרש בא במקום האות שנעלמה, בין n ל-t. | You shouldnt run here. ~ חסר סימן במקום האות שנעלמה.",
                "The children's books are new. ~ children הם כבר רבים, ולכן מוסיפים 's. | The childrens books are new. ~ חסר סימן שאומר של מי הספרים. | The children's Books are new. ~ שם של דבר רגיל נכתב באות קטנה.")),
            (8, Build(8,
                "אף פעם לא טסתי במטוס. >> I have never flown on a plane. >> has flew >> אחרי have באה הצורה השלישית: flown.",
                "היא גרה כאן כבר שלוש שנים. >> She has lived here for three years. >> since have >> for בא לפני אורך של זמן.",
                "ישנתי כשהטלפון צלצל. >> I was sleeping when the phone rang. // When the phone rang I was sleeping. >> were ring >> מה שהיה באמצע: was ו-ing. מה שקטע אותו: rang.",
                "המכתב נכתב אתמול. >> The letter was written yesterday. // Yesterday the letter was written. >> wrote were >> לא כתוב מי כתב, ולכן was והצורה השלישית.",
                "הם נהנים לבשל יחד. >> They enjoy cooking together. >> cook to >> אחרי enjoy בא פועל עם ing.",
                "זו הילדה שזכתה במרוץ. >> This is the girl who won the race. >> which win >> על אדם אומרים who.",
                "הם עוד לא ענו. >> They haven't answered yet. >> already hasn't >> בשלילה בא yet, בסוף המשפט.",
                "ניפגש ליד תחנת הרכבת. >> We're meeting near the train station. >> meet of >> train מתאר את station, ולכן בא לפניו.",
                "בזמן שבישלנו, ירד גשם. >> While we were cooking, it rained. >> was cook >> While הוא בזמן ש, ואחריו were ו-ing."),
              Signs(
                "\"Come in,\" she said. ~ הפסיק בא לפני המירכאות הסוגרות. | \"Come in\" she said. ~ חסר סימן בין מה שנאמר לבין מי שאמר. | \"come in,\" she said. ~ מה שנאמר מתחיל באות גדולה.",
                "When it rains, we stay home. ~ משפט שמתחיל ב-When מקבל פסיק באמצע. | When it rains we, stay home. ~ הפסיק בא אחרי החלק הראשון כולו. | When it Rains, we stay home. ~ פועל באמצע משפט נכתב באות קטנה.",
                "It's wagging its tail. ~ It's הוא It is, ו-its בלי גרש הוא שלו. | Its wagging it's tail. ~ It's הוא It is. כדאי לבדוק איפה זה מתאים. | It's wagging it's tail. ~ שלו כותבים בלי גרש.",
                "Have you ever been to Rome? ~ שם של מקום באות גדולה, וסימן שאלה בסוף. | Have you ever been to rome? ~ שם של מקום מתחיל באות גדולה. | Have you ever been to Rome. ~ זו שאלה. כדאי לבדוק את הסימן שבסוף.",
                "My brother, who is ten, plays chess. ~ תוספת באמצע משפט מקבלת פסיק משני הצדדים. | My brother, who is ten plays chess. ~ חסר פסיק בסוף התוספת. | My brother who, is ten, plays chess. ~ הפסיק הראשון בא לפני who.")),
            (9, Build(9,
                "אם יירד גשם, נישאר בבית. >> If it rains, we will stay home. >> will rain >> אחרי If בא הווה, וה-will בא בחלק השני.",
                "אם היה לנו זמן, היינו לומדים לנגן. >> If we had time, we would learn to play. >> have will >> מצב דמיוני: had בחלק הראשון, would בשני.",
                "פעם הוא פחד מכלבים. >> He used to be afraid of dogs. >> use was >> used to הוא פעם, ואחריו הבסיס.",
                "למרות הגשם המשכנו ללכת. >> Although it was raining, we kept walking. >> because walk >> Although הוא אף על פי. אחרי kept בא פועל עם ing.",
                "הבניין כבר תוקן. >> The building has already been repaired. // The building has been repaired already. >> have repair >> has been והצורה השלישית: זה נעשה, ולא כתוב על ידי מי.",
                "לא נגיע בזמן אלא אם נמהר. >> We won't arrive on time unless we hurry. // Unless we hurry we won't arrive on time. >> if will >> unless הוא אלא אם, ואחריו הווה.",
                "עדיף לי להישאר כאן. >> I'd rather stay here. >> to staying >> אחרי would rather בא הבסיס, בלי to.",
                "הרכבת יוצאת מחר בתשע. >> The train leaves at nine tomorrow. // The train leaves tomorrow at nine. // Tomorrow the train leaves at nine. >> leave on >> לוח זמנים נאמר בהווה.",
                "אתקשר כשאגיע הביתה. >> I'll call you when I get home. // When I get home I'll call you. >> will if >> אחרי when אין will."),
              Signs(
                "However, I don't agree. ~ אחרי However בתחילת משפט בא פסיק. | However I, don't agree. ~ הפסיק בא מיד אחרי However. | However, I dont agree. ~ חסר סימן במקום האות שנעלמה.",
                "If you need help, call me. ~ משפט שמתחיל ב-If מקבל פסיק באמצע. | If you need, help call me. ~ הפסיק בא אחרי התנאי כולו. | if you need help, call me. ~ תחילת משפט היא באות גדולה.",
                "You're right about your plan. ~ You're הוא You are, ו-your הוא שלך. | Your right about you're plan. ~ You're הוא You are. כדאי לבדוק איפה זה מתאים. | You're right about you're plan. ~ לפני דבר ששייך למישהו בא your.",
                "The teachers' room is upstairs. ~ חדר של כמה מורים: הגרש בא אחרי ה-s של הרבים. | The teachers room is upstairs. ~ חסר סימן שאומר של מי החדר. | The teachers room' is upstairs. ~ הסימן בא אחרי מי שזה שלו, ולא אחרי הדבר.",
                "We need three things: time, money and luck. ~ נקודתיים לפני רשימה, ופסיק בין הדברים. | We need three things, time money and luck. ~ לפני רשימה כזאת באות נקודתיים. | We need: three things time, money and luck. ~ הנקודתיים באות ממש לפני הרשימה.")),
        }
        .ToDictionary(g => $"en{g.Item1}-write-sentences", g => new[] { g.Item2, Spell(g.Item1, heard: false), g.Item3, Spell(g.Item1, heard: true) })
        .Concat(Messages.ToDictionary(m => m.Key, m => m.Value.SelectMany(Steps).ToArray()))
        .ToDictionary(k => k.Key, k => k.Value);

    internal static readonly IReadOnlyDictionary<string, EnglishMessage[]> Messages =
        FirstMessages().Concat(MoreMessages()).GroupBy(m => m.Key).ToDictionary(g => g.Key, g => g.SelectMany(m => m.Value).ToArray());

    private static Dictionary<string, EnglishMessage[]> FirstMessages() => new()
    {
        ["en4-write-messages"] =
        [
            new("הזמנה ליום הולדת.", "Hi Ben,",
            [
                "מחר יום ההולדת שלי. >> My birthday is tomorrow. // Tomorrow is my birthday. >> are me >> My הוא שלי, והוא בא לפני הדבר.",
                "המסיבה בבית שלי. >> The party is at my house. >> are >> at my house הוא בבית שלי.",
                "היא מתחילה בחמש. >> It starts at five o'clock. >> start on >> לפני שעה בא at.",
                "יש לנו עוגה גדולה. >> We have a big cake. >> has >> התואר big בא לפני הדבר.",
                "אפשר לבוא? >> Can you come? >> is comes >> שאלה עם Can: קודם Can, ואחריו מי.",
            ]),
            new("מספרים על חתול.", "My cat",
            [
                "יש לי חתול. >> I have a cat. >> has an >> אחרי I בא have.",
                "השם שלו מילו. >> His name is Milo. >> Her are >> His הוא שלו, ו-Her הוא שלה.",
                "הוא שחור ולבן. >> He is black and white. // He is white and black. >> are >> אחרי He בא is.",
                "הוא ישן על המיטה שלי. >> He sleeps on my bed. >> sleep under >> מדברים על אחד, ולכן sleeps.",
                "הוא לא אוהב מים. >> He doesn't like water. >> don't likes >> עם He בא doesn't, והפועל אחריו בלי s.",
            ]),
        ],
        ["en5-write-messages"] =
        [
            new("מכתב תודה לסבתא.", "Dear Grandma,",
            [
                "תודה על המתנה. >> Thank you for the present. >> to >> אומרים תודה על: Thank you for.",
                "התיק החדש יפה מאוד. >> The new bag is very beautiful. >> are >> very בא לפני התואר.",
                "יש בו שני כיסים. >> There are two pockets in it. >> is on >> יש כמה כיסים, ולכן There are.",
                "הספרים שלי בתוך התיק. >> My books are in the bag. >> is >> יש כמה ספרים, ולכן are.",
                "מתי אפשר לדבר? >> When can we talk? >> does talks >> קודם מילת השאלה, אחריה can, ואחריה מי.",
            ]),
            new("מספרים על יום רגיל.", "My family's morning",
            [
                "אנחנו קמים בשבע. >> We get up at seven. // At seven we get up. >> gets on >> לפני שעה בא at.",
                "אימא מכינה ארוחת בוקר. >> My mother makes breakfast. >> make >> מדברים על אחת, ולכן makes.",
                "אחי הולך ברגל לבית הספר. >> My brother walks to school. >> walk >> מדברים על אחד, ולכן walks.",
                "הוא לא נוסע באוטובוס. >> He doesn't take the bus. >> don't takes >> אחרי doesn't הפועל בלי s.",
                "בערב אנחנו אוכלים יחד. >> In the evening we eat together. // We eat together in the evening. >> on eats >> in the evening הוא בערב.",
            ]),
        ],
        ["en6-write-messages"] =
        [
            new("הודעה לחברה אחרי יום של מחלה.", "Hi Noa,",
            [
                "לא הייתי אתמול בבית הספר. >> I wasn't at school yesterday. // Yesterday I wasn't at school. >> weren't >> אחרי I בא wasn't.",
                "היה לי חום. >> I had a fever. >> have >> זה היה אתמול, ולכן had.",
                "מה למדתם במתמטיקה? >> What did you learn in maths? >> learned was >> אחרי did הפועל בצורת הבסיס.",
                "היו שיעורי בית? >> Was there any homework? >> Were >> homework אי אפשר לספור, ולכן Was.",
                "אחזור ביום ראשון. >> I'm coming back on Sunday. // On Sunday I'm coming back. >> at come >> לפני יום בא on.",
            ]),
            new("מספרים על טיול.", "Our trip",
            [
                "ביום שבת נסענו להרים. >> On Saturday we went to the mountains. // We went to the mountains on Saturday. >> go at >> went הוא העבר של go.",
                "ירד גשם, אבל זה לא הפריע לנו. >> It rained, but we didn't mind. >> because doesn't >> but בא לפני הפתעה או ניגוד.",
                "ראינו ציפור גדולה ליד הנהר. >> We saw a big bird near the river. // Near the river we saw a big bird. >> see >> saw הוא העבר של see.",
                "אחותי צילמה הרבה תמונות. >> My sister took a lot of photos. >> take photo >> took הוא העבר של take.",
                "חזרנו הביתה עייפים ושמחים. >> We came home tired and happy. // We came home happy and tired. >> come to >> לפני home לא צריך to.",
            ]),
        ],
        ["en7-write-messages"] =
        [
            new("פנייה למורה בבקשה להצטרף לחוג.", "Dear Ms. Green,",
            [
                "אפשר להצטרף לחוג הצילום? >> Could I join the photography club? >> to joining >> אחרי Could I הפועל בצורת הבסיס.",
                "יש לי מצלמה ישנה. >> I have an old camera. >> a has >> לפני צליל של o בא an.",
                "אין לי הרבה ניסיון. >> I don't have much experience. >> many >> ניסיון אי אפשר לספור, ולכן much.",
                "אבל הייתי רוצה ללמוד. >> But I would like to learn. >> learning >> אחרי would like בא to והבסיס.",
                "מה צריך להביא? >> What should I bring? >> to do >> אחרי should I הפועל בצורת הבסיס.",
            ]),
            new("ממליצים לחברה על ספר.", "Hi Ella,",
            [
                "אתמול סיימתי ספר מעולה. >> I finished a great book yesterday. // Yesterday I finished a great book. >> finish >> yesterday הוא אתמול, ולכן finished.",
                "הוא על ילד שגר על אי. >> It's about a boy who lives on an island. >> which live >> על אדם אומרים who.",
                "הוא מעניין יותר מהסרט. >> It's more interesting than the movie. >> most then >> בהשוואה בין שניים: more, ואחריו than.",
                "הסוף הפתיע אותי. >> The ending surprised me. >> I surprise >> אחרי הפועל בא me, ולא I.",
                "כדאי לך לקרוא אותו. >> You should read it. >> to reading >> אחרי should הפועל בצורת הבסיס.",
            ]),
        ],
        ["en8-write-messages"] =
        [
            new("הודעת התנצלות לחבר.", "Hi Adam,",
            [
                "סליחה שלא עניתי לך. >> I'm sorry I didn't answer you. >> answered >> אחרי didn't הפועל בצורת הבסיס.",
                "הייתי באימון כשהתקשרת. >> I was at practice when you called. // When you called I was at practice. >> were >> אחרי I בא was.",
                "עוד לא סיימתי את הפרויקט שלנו. >> I haven't finished our project yet. >> hasn't finish >> אחרי haven't באה הצורה השלישית.",
                "עבדתי עליו מאז יום ראשון. >> I have worked on it since Sunday. // Since Sunday I have worked on it. >> for >> since בא לפני הרגע שבו זה התחיל.",
                "אפשר לסיים אותו יחד מחר? >> Can we finish it together tomorrow? >> finishing >> אחרי Can we הפועל בצורת הבסיס.",
            ]),
            new("ביקורת על בית קפה.", "The Blue Cafe",
            [
                "בית הקפה הזה פתוח מאז הקיץ. >> This cafe has been open since the summer. >> for have >> since בא לפני הרגע שבו זה התחיל.",
                "הלחם נאפה שם כל בוקר. >> The bread is baked there every morning. // Every morning the bread is baked there. >> bakes >> לא כתוב מי אופה, ולכן is והצורה השלישית.",
                "העוגה שהזמנו הייתה טעימה. >> The cake that we ordered was delicious. // The cake we ordered was delicious. >> who were >> על דבר אומרים that או which.",
                "חיכינו עשרים דקות. >> We waited for twenty minutes. // We waited twenty minutes. >> since >> for בא לפני אורך של זמן.",
                "בכל זאת, כדאי לבקר שם. >> It's still worth visiting. >> visit to >> אחרי worth בא פועל עם ing.",
            ]),
        ],
        ["en9-write-messages"] =
        [
            new("טקסט של דעה על שיעורי בית.", "Should homework be shorter?",
            [
                "לדעתי שיעורי הבית צריכים להיות קצרים יותר. >> In my opinion, homework should be shorter. // Homework should be shorter in my opinion. >> more is >> אחרי should בא be.",
                "אם היה לנו יותר זמן, היינו ישנים טוב יותר. >> If we had more time, we would sleep better. >> have slept >> מצב דמיוני: had בחלק הראשון, would בשני.",
                "מצד שני, תרגול עוזר לזכור. >> On the other hand, practice helps us remember. >> help >> practice הוא דבר אחד, ולכן helps.",
                "לכן כדאי שמורים ייתנו פחות שאלות. >> Therefore, teachers should give fewer questions. >> less giving >> שאלות אפשר לספור, ולכן fewer.",
                "שאלה טובה אחת שווה יותר מעשר. >> One good question is worth more than ten. >> most then >> בהשוואה בין שניים: more than.",
            ]),
            new("פנייה להתנדבות.", "Dear Sir or Madam,",
            [
                "קראתי שאתם מחפשים מתנדבים. >> I read that you are looking for volunteers. >> look at >> לחפש הוא look for, וכאן זה קורה עכשיו.",
                "עזרתי בספרייה מאז השנה שעברה. >> I have helped at the library since last year. // Since last year I have helped at the library. >> for has >> since בא לפני הרגע שבו זה התחיל.",
                "פעם התביישתי לדבר עם אנשים. >> I used to be shy with people. >> use am >> used to הוא פעם, ואחריו הבסיס.",
                "היום זה החלק האהוב עליי. >> Now it is my favorite part. // It is my favorite part now. // It is now my favorite part. >> most are >> favorite הוא כבר האהוב ביותר, ולכן בלי most.",
                "אשמח לשמוע מכם. >> I look forward to hearing from you. >> hear of >> אחרי look forward to בא פועל עם ing.",
            ]),
        ],
    };
}
