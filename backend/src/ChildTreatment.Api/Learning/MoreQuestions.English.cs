namespace ChildTreatment.Api.Learning;

/// <summary>
/// English: the other kinds of question of each grammar sub-topic, and the sub-topics whose questions are all written here.
/// The structures are those of the Ministry's English Curriculum 2020. The sentences are our own, written by hand, and each
/// wrong answer has its own hint or the rule of its kind. An English teacher should read them before release.
/// </summary>
public static partial class MoreQuestions
{
    private const string WhichWord = "בחרו את המילה שמשלימה את המשפט.";

    /// <summary>What an English sub-topic's id begins with.</summary>
    internal static bool IsEnglish(string subtopicId) => subtopicId.StartsWith("en", StringComparison.Ordinal);

    // An item is written on one line: "what is asked >> right | wrong ~ its hint | wrong ~ its hint". Without a hint of
    // its own, a wrong answer is met with the rule.
    private static (string Asked, string Right, (string, string)[] Wrong) Item(Random r, string rule, string[] items)
    {
        var sides = items[r.Next(items.Length)].Split(" >> ");
        var choices = sides[1].Split(" | ");
        return (sides[0], choices[0], [.. choices.Skip(1).Select(c => c.Split(" ~ ")).Select(c => (c[0], c.Length > 1 ? c[1] : rule))]);
    }

    private static string En(string english) => $"\u2066{english}\u2069";

    /// <summary>A sentence with a gap. What is written before "//" is read first, and is not part of the sentence.</summary>
    private static Func<Random, Question> Fill(string rule, params string[] items) => r =>
    {
        var (asked, right, wrong) = Item(r, rule, items);
        var parts = asked.Split(" // ");
        return One(r, parts.Length > 1 ? $"{WhichWord}\n{En(parts[0])}" : WhichWord, parts[^1], right, wrong,
            St(rule), St("המשפט המלא:", parts[^1].Replace("___", right)));
    };

    /// <summary>A Hebrew sentence, and how it is said in English.</summary>
    private static Func<Random, Question> Say(string rule, params string[] items) => r =>
    {
        var (asked, right, wrong) = Item(r, rule, items);
        return One(r, $"איך אומרים באנגלית: {asked}", null, right, wrong, St(rule), St("אומרים כך:", right));
    };

    /// <summary>Something that is said, and what can be answered.</summary>
    private static Func<Random, Question> Reply(string rule, params string[] items) => r =>
    {
        var (asked, right, wrong) = Item(r, rule, items);
        return One(r, "איזו תשובה מתאימה?", asked, right, wrong, St(rule), St("נאמר:", asked), St("ועונים:", right));
    };

    /// <summary>An English sentence, and what it says.</summary>
    private static Func<Random, Question> Means(string rule, params string[] items) => r =>
    {
        var (asked, right, wrong) = Item(r, rule, items);
        return One(r, "מה המשפט אומר?", asked, right, wrong, St(rule), St($"המשפט אומר: {right}", asked));
    };

    /// <summary>An answer, and the question it answers.</summary>
    private static Func<Random, Question> Ask(string rule, params string[] items) => r =>
    {
        var (asked, right, wrong) = Item(r, rule, items);
        return One(r, "זו התשובה. מה הייתה השאלה?", asked, right, wrong, St(rule), St("השאלה:", right), St("התשובה:", asked));
    };

    /// <summary>A sentence of the plain kind, complete, to read and to judge.</summary>
    private static Func<Random, Question> Judge(string generator) => r =>
    {
        var made = EnglishBank.Makers[generator](r);
        var (rule, whole) = (made.Steps[0].Text, made.Steps[^1].Math!);
        var fits = r.Next(2) == 0;
        var place = (int)made.Answer.Numerator;
        var other = made.Choices!.Where((_, i) => i != place).ToArray();
        var lead = made.Ask.Text.Contains('\n') ? "\n" + made.Ask.Text.Split('\n')[1] : "";
        return One(r, $"האם המשפט כתוב נכון?{lead}", fits ? whole : made.Ask.Math!.Replace("___", other[r.Next(other.Length)]),
            fits ? "נכון" : "צריך תיקון", [(fits ? "צריך תיקון" : "נכון", rule)], St(rule), St(fits ? "המשפט נכון:" : "כך כותבים אותו:", whole));
    };

    private static Dictionary<string, Func<Random, Question>[]> English() =>
        new Dictionary<string, Func<Random, Question>[]>([.. EnglishGrammar(), .. EnglishMoreGrammar(), .. EnglishWords(), .. EnglishReading(), .. EnglishListening(), .. EnglishWriting()])
            .Concat(EnglishMade()).GroupBy(k => k.Key).ToDictionary(g => g.Key, g => g.SelectMany(k => k.Value).ToArray());

    /// <summary>More kinds for the sub-topics whose plain question is in <see cref="EnglishBank"/>.</summary>
    private static Dictionary<string, Func<Random, Question>[]> EnglishGrammar() => new()
    {
        ["en5-be-forms"] =
        [
            Judge("en-to-be"),
            Say("am אחרי I. is אחרי he, she, it או שם של אחד. are אחרי you, we, they או רבים. לשלילה מוסיפים not.",
                "אני רעב. >> I am hungry. | I is hungry. | I hungry. ~ בעברית אין מילה כאן, אבל באנגלית חייבים am.",
                "הם לא בבית. >> They are not at home. | They not at home. ~ לפני not חסרה המילה are. | They is not at home.",
                "היא המורה שלי. >> She is my teacher. | She are my teacher. | She my teacher. ~ בעברית אין מילה כאן, אבל באנגלית חייבים is.",
                "אנחנו חברים. >> We are friends. | We is friends. | We friends. ~ בעברית אין מילה כאן, אבל באנגלית חייבים are.",
                "הכלב לא גדול. >> The dog is not big. | The dog not big. ~ לפני not חסרה המילה is. | The dog are not big.",
                "הספרים חדשים. >> The books are new. | The books is new. ~ יש כמה ספרים, ולכן לא is. | The books new. ~ חסרה המילה are."),
            Reply("בתשובה קצרה חוזרים על am, is או are, והגוף מתאים לשאלה: Are you נענה ב-I am, ו-Is Dana נענה ב-she is.",
                "Is Dana at home? >> Yes, she is. | Yes, she are. | Yes, he is. ~ he הוא זכר. Dana היא she.",
                "Are you tired? >> Yes, I am. | Yes, I are. ~ אחרי I בא am. | Yes, you are. ~ השאלה היא עליי, ולכן עונים ב-I.",
                "Are they ready? >> No, they aren't. | No, they isn't. ~ isn't הוא ליחיד. אחרי they בא aren't. | No, we aren't. ~ השאלה היא על they.",
                "Is the door open? >> Yes, it is. | Yes, it are. | Yes, they are. ~ יש דלת אחת, ולכן it.",
                "Is your brother here? >> No, he isn't. | No, she isn't. ~ brother הוא אח, ולכן he. | No, he aren't. ~ אחרי he בא isn't.",
                "Are the cats black? >> Yes, they are. | Yes, it is. ~ יש כמה חתולים, ולכן they. | Yes, they is."),
        ],
        ["en5-there-is"] =
        [
            Judge("en-there-is"),
            Say("There is לדבר אחד. There are לכמה דברים. בשאלה ההתחלה מתהפכת: Is there, Are there.",
                "יש חתול בגינה. >> There is a cat in the garden. | There are a cat in the garden. | It is a cat in the garden. ~ It is אומר מה זה. כדי לומר שיש משהו משתמשים ב-There is.",
                "יש שני כיסאות בחדר. >> There are two chairs in the room. | There is two chairs in the room. | They are two chairs in the room. ~ כדי לומר שיש משהו מתחילים ב-There.",
                "אין חלב. >> There isn't any milk. | There aren't any milk. ~ milk הוא לא רבים, ולכן isn't. | It isn't milk. ~ זה אומר: זה לא חלב.",
                "יש תפוח בתיק? >> Is there an apple in the bag? | Are there an apple in the bag? | There an apple in the bag? ~ חסרה המילה is.",
                "יש הרבה ילדים בפארק. >> There are many children in the park. | There is many children in the park. ~ children הם רבים, ולכן are. | Are many children in the park. ~ חסרה המילה There בהתחלה."),
            Reply("על Is there עונים there is או there isn't. על Are there עונים there are או there aren't.",
                "Is there a bank here? >> Yes, there is. | Yes, there are. | Yes, it has. ~ התשובה חוזרת על המילים there is.",
                "Are there any eggs? >> No, there aren't. | No, there isn't. | No, they don't. ~ התשובה חוזרת על המילים there are.",
                "Is there any water? >> Yes, there is. | Yes, they are. ~ התשובה חוזרת על there. | Yes, there are. ~ water הוא לא רבים.",
                "How many boys are there? >> There are four. | There is four. ~ ארבעה הם רבים. | It is four. ~ השאלה היא כמה יש, ולכן מתחילים ב-There.",
                "Are there two doors? >> Yes, there are. | Yes, there is. | Yes, is there. ~ בתשובה there בא קודם."),
        ],
        ["en5-articles"] =
        [
            Judge("en-articles"),
            Fill("a או an כשמדברים על דבר בפעם הראשונה, או על אחד מני רבים. the כשכבר יודעים על איזה דבר מדברים.",
                "I have a dog. ___ dog is brown. >> The | A ~ כבר סיפרו לנו על הכלב הזה, ולכן לא A. | An ~ כבר סיפרו לנו על הכלב הזה, ולכן לא An.",
                "I see a bird. ___ bird is small. >> The | A ~ זו אותה ציפור מהמשפט הראשון. | An ~ זו אותה ציפור מהמשפט הראשון.",
                "Look at ___ moon! >> the | a ~ יש רק ירח אחד, וכולם יודעים איזה. | an ~ יש רק ירח אחד, וכולם יודעים איזה.",
                "My mother is ___ doctor. >> a | the ~ היא אחת מהרבה רופאות. | an ~ doctor לא מתחיל בצליל של תנועה.",
                "We ate a cake. ___ cake was good. >> The | A ~ זו אותה עוגה מהמשפט הראשון. | An ~ זו אותה עוגה מהמשפט הראשון.",
                "Please close ___ door. >> the | an ~ door לא מתחיל בצליל של תנועה, וברור איזו דלת. | a ~ ברור על איזו דלת מדברים."),
            Fill("מה שקובע הוא הצליל של המילה שבאה מיד אחרי, גם אם זה תואר: an old car, a new umbrella.",
                "This is ___ old book. >> an | a ~ המילה הבאה היא old, והיא מתחילה בתנועה.",
                "I want ___ red apple. >> a | an ~ המילה הבאה היא red, ולא apple.",
                "She has ___ easy test. >> an | a ~ המילה הבאה היא easy, והיא מתחילה בתנועה.",
                "He needs ___ new umbrella. >> a | an ~ המילה הבאה היא new, ולא umbrella.",
                "We have ___ big orange. >> a | an ~ המילה הבאה היא big, ולא orange.",
                "It is ___ interesting film. >> an | a ~ המילה הבאה מתחילה בתנועה.",
                "We waited ___ hour. >> an | a ~ ה-h של hour לא נשמעת, ולכן המילה מתחילה בצליל של תנועה."),
        ],
        ["en5-present-simple-s"] =
        [
            Judge("en-present-simple"),
            Fill("אחרי he, she, it מוסיפים s. אחרי האותיות s, sh, ch, x, o מוסיפים es. אם לפני y יש עיצור, ה-y הופכת ל-ies.",
                "Tom ___ to school by bus. >> goes | gos ~ אחרי o מוסיפים es. | go ~ Tom הוא he, ולכן צריך s.",
                "My sister ___ TV in the evening. >> watches | watchs ~ אחרי ch מוסיפים es. | watch ~ sister היא she, ולכן צריך s.",
                "He ___ English at school. >> studies | studys ~ לפני ה-y יש עיצור, ולכן היא הופכת ל-ies. | study ~ אחרי he צריך s.",
                "The baby ___ at night. >> cries | crys ~ לפני ה-y יש עיצור, ולכן היא הופכת ל-ies. | cry ~ התינוק הוא אחד, ולכן צריך s.",
                "She ___ basketball on Mondays. >> plays | plaies ~ לפני ה-y יש תנועה, ולכן רק מוסיפים s. | play ~ אחרי she צריך s.",
                "Dana ___ her homework at four. >> does | dos ~ אחרי o מוסיפים es. | do ~ Dana היא she, ולכן צריך s.",
                "My father ___ the dishes. >> washes | washs ~ אחרי sh מוסיפים es. | wash ~ father הוא he, ולכן צריך s.",
                "Our dog ___ two balls. >> has | haves ~ have הוא יוצא דופן. הצורה היא has. | have ~ הכלב הוא it, ולכן has."),
            Say("Present Simple הוא לדברים שקורים בקביעות או שנכונים תמיד. אחרי he, she, it הפועל מקבל s.",
                "אחי קורא כל ערב. >> My brother reads every evening. | My brother read every evening. | My brother reading every evening. ~ ing בא רק עם am, is או are.",
                "אני אוהב מוזיקה. >> I like music. | I likes music. ~ אחרי I אין s. | I am like music. ~ אין צורך ב-am לפני פועל רגיל.",
                "הם גרים בחיפה. >> They live in Haifa. | They lives in Haifa. ~ אחרי they אין s. | They are live in Haifa. ~ אין צורך ב-are לפני פועל רגיל.",
                "נועה שותה תה בבוקר. >> Noa drinks tea in the morning. | Noa drink tea in the morning. | Noa is drink tea in the morning. ~ אין צורך ב-is לפני פועל רגיל.",
                "אנחנו לומדים יחד. >> We study together. | We studies together. ~ אחרי we אין s. | We are study together. ~ אין צורך ב-are לפני פועל רגיל."),
        ],
        ["en5-can"] =
        [
            Judge("en-can"),
            Say("can = מישהו יכול או יודע לעשות משהו. can't = לא יכול. אחריהם הפועל בלי שינוי, ובלי to.",
                "הוא יודע לשחות. >> He can swim. | He can swims. | He can to swim. ~ אחרי can אין to.",
                "אני לא יכולה לבוא. >> I can't come. | I don't can come. ~ השלילה של can היא can't. | I can't to come. ~ אחרי can't אין to.",
                "הציפור הזאת לא יודעת לעוף. >> This bird can't fly. | This bird can't flies. | This bird doesn't can fly. ~ השלילה של can היא can't.",
                "הם יודעים לנגן בגיטרה. >> They can play the guitar. | They can playing the guitar. | They can to play the guitar. ~ אחרי can אין to.",
                "אחותי יודעת לדבר אנגלית. >> My sister can speak English. | My sister cans speak English. ~ can לא משתנה ולא מקבל s. | My sister can speaks English."),
            Reply("בשאלה can בא בהתחלה. בתשובה קצרה חוזרים על can או על can't, ולא על הפועל.",
                "Can you swim? >> Yes, I can. | Yes, I swim can. ~ התשובה הקצרה היא רק הגוף ו-can. | Yes, I do. ~ השאלה התחילה ב-can, ולכן עונים ב-can.",
                "Can Tom cook? >> No, he can't. | No, he doesn't. ~ השאלה התחילה ב-can, ולכן עונים ב-can't. | No, he cans. ~ can לא מקבל s, ואחרי No באה שלילה.",
                "Can fish fly? >> No, they can't. | Yes, they can. ~ דגים שוחים, ולא עפים. | No, they don't. ~ השאלה התחילה ב-can.",
                "Can your sister drive? >> Yes, she can. | Yes, she is. ~ השאלה התחילה ב-can. | Yes, he can. ~ sister היא אחות, ולכן she.",
                "What can you play? >> I can play the piano. | Yes, I can. ~ השאלה היא מה, ולא האם. | I can the piano. ~ חסר הפועל play."),
        ],
        ["en6-progressive-now"] =
        [
            Judge("en-present-progressive"),
            Fill("כשמוסיפים ing: פועל שנגמר ב-e מאבד אותה (make, making). פועל קצר שנגמר בתנועה ואז בעיצור מכפיל את העיצור (run, running).",
                "Dana is ___ a cake now. >> making | makeing ~ ה-e שבסוף make נופלת. | makking ~ אין כאן הכפלה. רק ה-e נופלת.",
                "The boys are ___ in the park. >> running | runing ~ run הוא פועל קצר, וה-n מוכפלת. | runnyng ~ הסיומת היא ing.",
                "I am ___ a letter. >> writing | writeing ~ ה-e שבסוף write נופלת. | writting ~ אין כאן הכפלה. רק ה-e נופלת.",
                "She is ___ in the sea. >> swimming | swiming ~ swim הוא פועל קצר, וה-m מוכפלת. | swimmeing ~ מוסיפים רק ing.",
                "We are ___ for the bus. >> waiting | waitting ~ ב-wait יש שתי תנועות לפני ה-t, ולכן אין הכפלה. | waiteing ~ אין e בסוף wait.",
                "He is ___ on the chair. >> sitting | siting ~ sit הוא פועל קצר, וה-t מוכפלת. | sitteing ~ מוסיפים רק ing.",
                "They are ___ to music. >> dancing | danceing ~ ה-e שבסוף dance נופלת. | dancking ~ רק מורידים את ה-e ומוסיפים ing."),
            Say("מה שקורה ממש עכשיו: am, is או are, ואחריו פועל עם ing. שני החלקים נחוצים.",
                "הם אוכלים עכשיו. >> They are eating now. | They eating now. ~ חסרה המילה are. | They are eat now. ~ לפועל חסר ing.",
                "אני כותבת מכתב עכשיו. >> I am writing a letter now. | I writing a letter now. ~ חסרה המילה am. | I am write a letter now. ~ לפועל חסר ing.",
                "הוא לא ישן עכשיו. >> He isn't sleeping now. | He doesn't sleeping now. ~ עם ing השלילה היא isn't. | He not sleeping now. ~ חסרה המילה is.",
                "אתם מקשיבים? >> Are you listening? | Do you listening? ~ עם ing השאלה מתחילה ב-Are. | You are listen? ~ בשאלה Are בא קודם, ולפועל צריך ing.",
                "יורד גשם עכשיו. >> It is raining now. | It raining now. ~ חסרה המילה is. | It is rain now. ~ לפועל חסר ing."),
        ],
        ["en6-was-were"] =
        [
            Judge("en-was-were"),
            Say("was ו-were הם העבר של am, is, are. לשלילה: wasn't, weren't. בשאלה הם באים בהתחלה.",
                "הייתי עייף אתמול. >> I was tired yesterday. | I were tired yesterday. ~ אחרי I בא was. | I am tired yesterday. ~ am הוא להווה.",
                "הם לא היו בבית הספר. >> They weren't at school. | They wasn't at school. ~ אחרי they בא weren't. | They didn't at school. ~ אין כאן פועל אחר, ולכן השלילה היא weren't.",
                "איפה היית אתמול? >> Where were you yesterday? | Where was you yesterday? ~ עם you בא were. | Where you were yesterday? ~ בשאלה were בא לפני you.",
                "הסרט היה ארוך. >> The film was long. | The film were long. ~ סרט אחד, ולכן was. | The film is long. ~ is הוא להווה.",
                "היינו רעבים. >> We were hungry. | We was hungry. ~ אחרי we בא were. | We are hungry. ~ are הוא להווה."),
            Reply("בתשובה קצרה חוזרים על was או were, והגוף מתאים לשאלה.",
                "Were you at home? >> Yes, I was. | Yes, I were. ~ אחרי I בא was. | Yes, you were. ~ השאלה היא עליי, ולכן עונים ב-I.",
                "Was Dana happy? >> No, she wasn't. | No, she weren't. ~ אחרי she בא wasn't. | No, she isn't. ~ השאלה היא על העבר.",
                "Were the boys late? >> Yes, they were. | Yes, they was. ~ אחרי they בא were. | Yes, he was. ~ יש כמה בנים, ולכן they.",
                "How was the party? >> It was great. | It is great. ~ השאלה היא על העבר. | Yes, it was. ~ השאלה היא איך, ולא האם.",
                "Where were you? >> I was at school. | I were at school. ~ אחרי I בא was. | Yes, I was. ~ השאלה היא איפה, ולא האם."),
        ],
        ["en6-past-forms"] =
        [
            Judge("en-past-simple"),
            Fill("לפועל רגיל מוסיפים ed. אם הוא נגמר ב-e מוסיפים רק d. עיצור ואחריו y הופך ל-ied. יש פעלים עם צורה מיוחדת.",
                "We ___ home yesterday. >> walked | walkd ~ walk לא נגמר ב-e, ולכן מוסיפים ed. | walk ~ זה ההווה.",
                "Noa ___ for the test last week. >> studied | studyed ~ עיצור ואחריו y הופך ל-ied. | studyd ~ עיצור ואחריו y הופך ל-ied.",
                "They ___ all night. >> danced | danceed ~ dance כבר נגמר ב-e, ולכן רק d. | dance ~ זה ההווה.",
                "I ___ my keys this morning. >> found | finded ~ find הוא פועל מיוחד. | find ~ זה ההווה.",
                "He ___ to London last year. >> went | goed ~ go הוא פועל מיוחד. | goes ~ זה ההווה.",
                "The bus ___ at the corner. >> stopped | stoped ~ stop הוא פועל קצר, וה-p מוכפלת. | stopt ~ הסיומת היא ed.",
                "She ___ us a story last night. >> told | telled ~ tell הוא פועל מיוחד. | tells ~ זה ההווה.",
                "We ___ a big dog in the street. >> saw | seed ~ see הוא פועל מיוחד. | seen ~ זו הצורה השלישית, והיא באה אחרי have."),
            Say("מילים כמו yesterday, last week ו-ago מראות עבר. הפועל בעבר זהה לכל הגופים, בלי s.",
                "היא קנתה תיק אתמול. >> She bought a bag yesterday. | She buyed a bag yesterday. ~ buy הוא פועל מיוחד. | She buys a bag yesterday. ~ buys הוא בהווה.",
                "שיחקנו כדורגל לפני יומיים. >> We played football two days ago. | We play football two days ago. ~ play הוא בהווה. | We were play football two days ago. ~ אין צורך ב-were.",
                "הוא אכל את העוגה. >> He ate the cake. | He eated the cake. ~ eat הוא פועל מיוחד. | He ates the cake. ~ בעבר אין s.",
                "הם הגיעו הביתה מאוחר. >> They came home late. | They comed home late. ~ come הוא פועל מיוחד. | They come home late. ~ come הוא בהווה.",
                "ראיתי סרט בשבוע שעבר. >> I saw a film last week. | I see a film last week. ~ see הוא בהווה. | I was see a film last week. ~ אין צורך ב-was."),
        ],
        ["en6-possessive-words"] =
        [
            Judge("en-possessive"),
            Fill("his לשייכות של בן. her לשייכות של בת. their לשייכות של כמה. its לשייכות של חיה או דבר. בודקים של מי זה, ולא מה זה.",
                "Dana is looking for ___ father. >> her | his ~ בודקים של מי האב: של Dana, והיא she. | their ~ Dana היא אחת.",
                "Tom loves ___ sister. >> his | her ~ בודקים של מי האחות: של Tom, והוא he. | its ~ Tom הוא בן אדם.",
                "The boys lost ___ ball. >> their | his ~ הכדור של כמה בנים. | her ~ הכדור של כמה בנים.",
                "The cat is washing ___ face. >> its | their ~ יש חתול אחד. | it ~ חסרה שייכות: its.",
                "My parents sold ___ car. >> their | they ~ לפני שם עצם באה מילת שייכות. | its ~ המכונית שייכת לשני הורים.",
                "I can't find ___ glasses. >> my | me ~ לפני שם עצם באה מילת שייכות. | I ~ לפני שם עצם באה מילת שייכות.",
                "We painted ___ house. >> our | us ~ לפני שם עצם באה מילת שייכות. | we ~ לפני שם עצם באה מילת שייכות."),
            Say("מילת השייכות באה לפני הדבר: my book. היא לא משתנה גם אם יש כמה דברים.",
                "הכלב שלהם גדול. >> Their dog is big. | They dog is big. ~ they הוא הם. שלהם הוא their. | His dog is big. ~ his הוא שלו.",
                "זה החדר שלה. >> This is her room. | This is she room. ~ she הוא היא. שלה הוא her. | This is his room. ~ his הוא שלו.",
                "החברים שלנו כאן. >> Our friends are here. | Ours friends are here. ~ לפני שם עצם בא our. | We friends are here. ~ we הוא אנחנו.",
                "מה השם שלו? >> What is his name? | What is he name? ~ he הוא הוא. שלו הוא his. | What is her name? ~ her הוא שלה.",
                "הספרים שלי חדשים. >> My books are new. | Mys books are new. ~ my לא משתנה ברבים. | Me books are new. ~ לפני שם עצם בא my."),
        ],
        ["en7-simple-or-progressive"] =
        [
            Judge("en-simple-or-progressive"),
            Reply("What do you do שואל על משהו קבוע, ועונים ב-Present Simple. What are you doing שואל על עכשיו, ועונים עם ing.",
                "What are you doing? >> I'm reading. | I read every day. ~ השאלה היא על עכשיו. | I'm a student. ~ השאלה היא מה קורה עכשיו.",
                "What does she do on Fridays? >> She cooks dinner. | She is cooking dinner. ~ השאלה היא על מה שקורה בכל שבוע. | She cook dinner. ~ אחרי she צריך s.",
                "Where is Tom? >> He's playing outside. | He plays every day. ~ השאלה היא איפה הוא עכשיו. | He playing outside. ~ חסרה המילה is.",
                "Is it raining now? >> Yes, it is. | Yes, it does. ~ השאלה התחילה ב-Is. | Yes, it rains a lot. ~ השאלה היא על עכשיו.",
                "How often do you swim? >> I swim twice a week. | I'm swimming now. ~ השאלה היא כמה פעמים. | I swimming a lot. ~ ing לא בא לבדו."),
            Say("קודם שואלים: זה קורה עכשיו, או בדרך כלל? עכשיו: am, is, are ופועל עם ing. בדרך כלל: הפועל לבדו.",
                "בדרך כלל אני הולך ברגל, אבל היום אני נוסע באוטובוס. >> I usually walk, but today I'm taking the bus. | I'm usually walking, but today I take the bus. ~ זה הפוך: usually הוא קבוע, ו-today הוא זמני. | I usually walk, but today I taking the bus. ~ חסרה המילה am.",
                "הם צופים בטלוויזיה עכשיו. >> They are watching TV now. | They watch TV now. ~ זה קורה עכשיו, ולכן צריך ing. | They watching TV now. ~ חסרה המילה are.",
                "השמש זורחת במזרח. >> The sun rises in the east. | The sun is rising in the east. ~ זה נכון תמיד, ולא רק עכשיו. | The sun rise in the east. ~ השמש היא it, ולכן צריך s.",
                "היא לא עובדת היום. >> She isn't working today. | She doesn't working today. ~ עם ing השלילה היא isn't. | She not working today. ~ חסרה המילה is."),
        ],
        ["en7-past-negative"] =
        [
            Judge("en-past-negative"),
            Fill("אחרי did ו-didn't הפועל חוזר לצורת הבסיס, כי did כבר אומר שזה עבר.",
                "I didn't ___ him at school. >> see | saw ~ didn't כבר מראה עבר. | seeing ~ אחרי didn't בא הבסיס.",
                "Did you ___ the book? >> like | liked ~ Did כבר מראה עבר. | likes ~ אחרי Did בא הבסיס.",
                "She didn't ___ breakfast today. >> eat | ate ~ didn't כבר מראה עבר. | eats ~ אחרי didn't בא הבסיס.",
                "Did they ___ home early? >> go | went ~ Did כבר מראה עבר. | going ~ אחרי Did בא הבסיס.",
                "We didn't ___ any bread. >> buy | bought ~ didn't כבר מראה עבר. | buys ~ אחרי didn't בא הבסיס.",
                "Where did he ___ the key? >> find | found ~ did כבר מראה עבר. | finds ~ אחרי did בא הבסיס."),
            Ask("שאלה בעבר: מילת שאלה, אחריה did, אחריו מי, ואז הפועל בצורת הבסיס.",
                "I went to the zoo. >> Where did you go? | Where you went? ~ חסרה המילה did. | Where did you went? ~ אחרי did בא הבסיס: go.",
                "She came at five. >> When did she come? | When did she came? ~ אחרי did בא הבסיס: come. | Where did she come? ~ התשובה היא שעה, ולא מקום.",
                "They ate pizza. >> What did they eat? | What they ate? ~ חסרה המילה did. | Who did they eat? ~ Who שואל על אנשים.",
                "Yes, I saw it. >> Did you see it? | Did you saw it? ~ אחרי Did בא הבסיס: see. | Do you see it? ~ Do שואל על ההווה.",
                "Because it was late. >> Why did he go home? | Why he went home? ~ חסרה המילה did. | When did he go home? ~ Because עונה על Why."),
        ],
        ["en7-going-to"] =
        [
            Judge("en-going-to"),
            Say("תוכנית: am, is או are, אחריו going to, ואחריו הפועל. לשלילה not בא אחרי am, is או are.",
                "אני הולכת לקנות אופניים. >> I'm going to buy a bike. | I going to buy a bike. ~ חסרה המילה am. | I'm going buy a bike. ~ חסרה המילה to.",
                "הם לא הולכים לשחק מחר. >> They aren't going to play tomorrow. | They don't going to play tomorrow. ~ השלילה כאן היא aren't. | They aren't going play tomorrow. ~ חסרה המילה to.",
                "היא הולכת ללמוד הערב. >> She's going to study tonight. | She's going to studies tonight. ~ אחרי to הפועל בלי s. | She going to study tonight. ~ חסרה המילה is.",
                "מה אתם הולכים לעשות? >> What are you going to do? | What you are going to do? ~ בשאלה are בא לפני you. | What do you going to do? ~ השאלה היא עם are."),
            Reply("על Are you going to עונים I am. על What are you going to do מספרים מה התוכנית.",
                "Are you going to come? >> Yes, I am. | Yes, I do. ~ השאלה התחילה ב-Are. | Yes, I going. ~ חסרה המילה am.",
                "What are you going to do? >> I'm going to rest. | I rested. ~ השאלה היא על העתיד. | Yes, I am. ~ השאלה היא מה, ולא האם.",
                "Is he going to cook? >> No, he isn't. | No, he doesn't. ~ השאלה התחילה ב-Is. | No, he not. ~ חסרה המילה is.",
                "When are they going to leave? >> Next Sunday. | Last Sunday. ~ going to הוא לעתיד. | To Eilat. ~ השאלה היא מתי."),
        ],
        ["en7-will"] =
        [
            Judge("en-will"),
            Say("will לניחוש, להבטחה או להחלטה של הרגע. השלילה היא won't. אחריהם הפועל בצורת הבסיס.",
                "אני אעזור לך. >> I will help you. | I will helping you. ~ אחרי will בא הבסיס. | I help you. ~ זה הווה. לעתיד צריך will.",
                "אני חושב שירד גשם מחר. >> I think it will rain tomorrow. | I think it will rains tomorrow. ~ אחרי will אין s. | I think it rained tomorrow. ~ rained הוא עבר.",
                "הם לא יאחרו. >> They won't be late. | They willn't be late. ~ הקיצור של will not הוא won't. | They won't late. ~ חסר הפועל be.",
                "היא תתקשר אחר כך. >> She'll call later. | She'll calls later. ~ אחרי will אין s. | She calls later. ~ לעתיד צריך will.",
                "מי יבוא למסיבה? >> Who will come to the party? | Who comes will to the party? ~ will בא לפני הפועל. | Who will to come to the party? ~ אחרי will אין to."),
            Reply("החלטה של הרגע, כשמישהו אומר משהו ומציעים לעזור: I'll ואחריו פועל.",
                "It's hot in here. >> I'll open the window. | I'll opened the window. ~ אחרי I'll בא הבסיס, ולא עבר. | I'll opening the window. ~ אחרי I'll בא הבסיס.",
                "We don't have bread. >> I'll buy some. | I'll bought some. ~ אחרי I'll בא הבסיס, ולא עבר. | I'll to buy some. ~ אחרי I'll אין to.",
                "This bag is heavy. >> I'll help you. | I'll helped you. ~ אחרי I'll בא הבסיס. | I won't help you. ~ won't אומר: לא אעזור.",
                "Will you be at home? >> No, I won't. | No, I don't. ~ השאלה התחילה ב-Will. | No, I will. ~ אחרי No באה שלילה.",
                "The phone is ringing. >> I'll answer it. | I'll answers it. ~ אחרי I'll אין s. | I answered it tomorrow. ~ answered הוא עבר."),
        ],
        ["en7-comparative"] =
        [
            Judge("en-comparative"),
            Fill("תואר קצר: er. אם הוא נגמר ב-y: ier. תואר קצר עם תנועה אחת לפני העיצור מכפיל אותו: bigger. תואר ארוך: more. לא שמים את שניהם יחד.",
                "My bag is ___ than your bag. >> heavier | heavyer ~ ה-y הופכת ל-i. | more heavier ~ er ו-more לא באים יחד.",
                "Today is ___ than yesterday. >> hotter | hoter ~ hot הוא תואר קצר, וה-t מוכפלת. | more hotter ~ er ו-more לא באים יחד.",
                "This film is ___ than that one. >> more exciting | excitinger ~ exciting הוא תואר ארוך. | most exciting ~ most הוא לאחד מול כל השאר.",
                "My cold is ___ today than yesterday. >> worse | badder ~ bad הוא יוצא דופן. | worst ~ worst הוא הכי גרוע. כאן משווים שני ימים.",
                "Math is ___ for me than history. >> easier | easyer ~ ה-y הופכת ל-i. | more easier ~ er ו-more לא באים יחד.",
                "A car is ___ than a bike. >> faster | more fast ~ fast הוא תואר קצר, ולכן er. | fastest ~ fastest הוא לאחד מול כל השאר."),
            Means("than בא לפני מי שמשווים אליו. מי שכתוב ראשון הוא מי שיש לו יותר.",
                "Dana is taller than Noa. >> דנה גבוהה מנועה. | נועה גבוהה מדנה. ~ דנה כתובה ראשונה, ולכן היא הגבוהה יותר. | דנה ונועה באותו גובה. ~ taller אומר שאחת מהן גבוהה יותר.",
                "The bus is slower than the train. >> הרכבת מהירה יותר. | האוטובוס מהיר יותר. ~ slower הוא איטי יותר. | שניהם באותה מהירות. ~ slower אומר שיש הבדל.",
                "Tom isn't older than Adam. >> תום לא גדול מאדם. | תום גדול מאדם. ~ isn't הוא שלילה. | אדם צעיר מתום. ~ המשפט אומר שתום לא גדול ממנו.",
                "This test is as easy as the last one. >> שני המבחנים קלים באותה מידה. | המבחן הזה קל יותר. ~ as easy as אומר באותה מידה. | המבחן הקודם קל יותר. ~ as easy as אומר באותה מידה.",
                "The red shirt is cheaper than the blue one. >> החולצה הכחולה יקרה יותר. | החולצה האדומה יקרה יותר. ~ cheaper הוא זול יותר. | המחיר שלהן שווה. ~ cheaper אומר שיש הבדל."),
        ],
        ["en7-superlative"] =
        [
            Judge("en-superlative"),
            Fill("שניים: er או more, ואחריהם than. אחד מול כל השאר: the, ואחריו est או most.",
                "Dana is ___ than Noa. >> older | the oldest ~ משווים רק שתיים, ויש than. | old ~ בהשוואה מוסיפים er.",
                "This is ___ room in the house. >> the biggest | bigger ~ משווים לכל חדרי הבית. | the bigger ~ est הוא לאחד מול כולם.",
                "It was ___ day of my life. >> the happiest | happier ~ משווים לכל הימים. | the happyest ~ ה-y הופכת ל-i.",
                "He is ___ player in the team. >> the best | the goodest ~ good הוא יוצא דופן. | better ~ better משווה שניים.",
                "Gold is ___ than silver. >> more expensive | the most expensive ~ משווים רק שניים, ויש than. | expensiver ~ expensive הוא תואר ארוך.",
                "That was ___ film of all. >> the worst | the baddest ~ bad הוא יוצא דופן. | worse ~ worse משווה שניים."),
            Reply("השאלה Who is the ...est מבקשת אחד מתוך כולם. מסתכלים במספרים ובוחרים.",
                "Tom is 10, Adam is 12, Sami is 9. Who is the oldest? >> Adam | Tom ~ יש מישהו בן יותר מ-10. | Sami ~ בן 9 הוא הצעיר מכולם.",
                "A pen is 5, a book is 40, a bag is 90. What is the cheapest? >> The pen | The bag ~ cheapest הוא הכי זול. | The book ~ יש משהו שעולה פחות.",
                "Noa runs 3 km, Dana runs 5 km, Maya runs 4 km. Who runs the longest distance? >> Dana | Noa ~ זו הדרך הקצרה ביותר. | Maya ~ יש מי שרצה יותר מ-4.",
                "Haifa is 30 degrees, Eilat is 41, Safed is 24. Where is it the coldest? >> Safed | Eilat ~ coldest הוא הכי קר. | Haifa ~ יש מקום קר יותר.",
                "The bus takes 50 minutes, the train 30, the car 40. What is the fastest? >> The train | The bus ~ הכי מהיר הוא מי שצריך הכי פחות זמן. | The car ~ יש משהו שצריך פחות זמן."),
        ],
        ["en7-adverbs"] =
        [
            Judge("en-adverbs"),
            Fill("תואר השם מתאר דבר או אדם: a quick boy. תואר הפועל מתאר איך עושים: He runs quickly.",
                "She is a ___ driver. >> careful | carefully ~ כאן מתארים את הנהגת, ולא איך נוהגים.",
                "She drives ___. >> carefully | careful ~ כאן מתארים איך נוהגים.",
                "It was an ___ question. >> easy | easily ~ כאן מתארים את השאלה.",
                "He answered the question ___. >> easily | easy ~ כאן מתארים איך ענו.",
                "The children are ___ today. >> quiet | quietly ~ אחרי are מתארים את הילדים עצמם.",
                "Please close the door ___. >> quietly | quiet ~ כאן מתארים איך סוגרים.",
                "Maya is a ___ singer. >> good | well ~ כאן מתארים את הזמרת.",
                "Maya sings very ___. >> well | good ~ כאן מתארים איך שרים."),
            Fill("לרוב מוסיפים ly. אחרי עיצור ו-y: ily. fast ו-hard לא משתנים, ו-good הופך ל-well.",
                "He runs very ___. >> fast | fastly ~ fast לא משתנה. | fastily ~ fast לא משתנה.",
                "They worked ___ all day. >> hard | hardly ~ hardly הוא בקושי, וזו משמעות אחרת. | hardily ~ hard לא משתנה.",
                "The girl smiled ___. >> happily | happyly ~ ה-y הופכת ל-i. | happy ~ כאן מתארים איך חייכה.",
                "He shouted ___. >> angrily | angryly ~ ה-y הופכת ל-i. | angry ~ כאן מתארים איך צעק.",
                "You speak English ___. >> well | goodly ~ good הופך ל-well. | good ~ כאן מתארים איך מדברים."),
        ],
        ["en7-much-many"] =
        [
            Judge("en-much-many"),
            Reply("How many שואל על מספר של דברים. How much שואל על כמות של משהו שלא סופרים, או על מחיר.",
                "How much is this shirt? >> It's 60 shekels. | There are 60 shirts. ~ How much is שואל על מחיר. | It's very nice. ~ השאלה היא כמה זה עולה.",
                "How many brothers do you have? >> I have two. | It's two. ~ השאלה היא כמה יש לי. | Yes, I do. ~ השאלה היא כמה, ולא האם.",
                "How much water do you drink? >> Two bottles a day. | At ten o'clock. ~ השאלה היא כמה, ולא מתי. | Two waters are. ~ water לא סופרים.",
                "How many days are there in a week? >> Seven | Sunday ~ השאלה היא כמה ימים. | Twelve ~ 12 הוא מספר החודשים בשנה."),
            Fill("a few לכמה דברים שסופרים. a little לקצת ממשהו שלא סופרים. a lot of מתאים לשניהם.",
                "I have ___ friends here. >> a few | a little ~ friends אפשר לספור. | much ~ friends אפשר לספור.",
                "There is ___ milk in the glass. >> a little | a few ~ milk לא סופרים. | many ~ milk לא סופרים.",
                "We need ___ eggs for the cake. >> a few | a little ~ eggs אפשר לספור. | much ~ eggs אפשר לספור.",
                "She has ___ time before the bus. >> a little | a few ~ time לא סופרים. | many ~ time לא סופרים.",
                "He spends ___ money on games. >> a lot of | many ~ money לא סופרים. | a few ~ money לא סופרים.",
                "They asked ___ questions. >> a lot of | much ~ questions אפשר לספור. | a little ~ questions אפשר לספור."),
        ],
        ["en7-should"] =
        [
            Say("should = כדאי. shouldn't = לא כדאי. אחריהם הפועל בצורת הבסיס, ובלי to.",
                "כדאי לו לנוח. >> He should rest. | He should rests. ~ אחרי should אין s. | He should to rest. ~ אחרי should אין to.",
                "לא כדאי לך לאחר. >> You shouldn't be late. | You don't should be late. ~ השלילה היא shouldn't. | You shouldn't late. ~ חסר הפועל be.",
                "מה כדאי לי לעשות? >> What should I do? | What I should do? ~ בשאלה should בא לפני I. | What do I should do? ~ אין צורך ב-do נוסף.",
                "כדאי לנו לשאול את המורה. >> We should ask the teacher. | We should asking the teacher. ~ אחרי should בא הבסיס. | We shoulds ask the teacher. ~ should לא מקבל s."),
            Reply("מי שמספר על קושי מקבל עצה: You should, ואחריו מה שיכול לעזור.",
                "I have a headache. >> You should drink some water. | You should shout. ~ זה לא יעזור לכאב ראש. | You shouldn't rest. ~ מנוחה דווקא עוזרת.",
                "I can't find my phone. >> You should look in your bag. | You should to look for it. ~ אחרי should אין to. | You shouldn't look for it. ~ זו לא עצה שעוזרת למצוא.",
                "I don't understand the homework. >> You should ask for help. | You should close the book. ~ זה לא יעזור להבין. | You should asked. ~ אחרי should בא הבסיס.",
                "I'm always tired at school. >> You should go to bed earlier. | You should go to bed later. ~ later הוא מאוחר יותר. | You should goes to bed. ~ אחרי should אין es.",
                "It's raining and I have to go. >> You should take an umbrella. | You shouldn't take a coat. ~ בגשם מעיל דווקא עוזר. | You should taking an umbrella. ~ אחרי should בא הבסיס."),
        ],
        ["en7-reported"] =
        [
            Judge("en-reported"),
            Means("מי שכתוב לפני says או said הוא מי שדיבר. הכינוי אחרי that מראה על מי דיברו.",
                "Dana says that she is hungry. >> דנה רעבה, והיא אומרת את זה. | מישהי אחרת אומרת שדנה רעבה. ~ לפני says כתוב Dana, ולכן היא מדברת. | דנה שואלת מי רעב. ~ says הוא אומרת, ולא שואלת.",
                "Tom said that he made a cake. >> תום סיפר שהוא הכין עוגה. | תום ביקש עוגה. ~ made a cake הוא הכין עוגה. | אמרו לתום להכין עוגה. ~ לפני said כתוב Tom, ולכן הוא מדבר.",
                "My father told me to do my homework. >> אבא אמר לי להכין שיעורים. | אמרתי לאבא להכין שיעורים. ~ me הוא מי שאמרו לו. | אבא הכין לי את השיעורים. ~ told me to do הוא אמר לי לעשות.",
                "The teacher told us that the test is on Monday. >> המורה סיפרה לנו מתי המבחן. | סיפרנו למורה מתי המבחן. ~ us הוא לנו. | המורה שאלה אותנו מתי המבחן. ~ told הוא סיפרה."),
            Fill("say או said בלי לומר למי: He says that. tell או told תמיד עם מי ששומע: He told me that.",
                "She ___ me that she was ill. >> told | said ~ אחרי המילה החסרה כתוב me, מי ששומע. | tell ~ אחרי she, וזה כבר קרה.",
                "He ___ that the shop is closed. >> said | told ~ אחרי told צריך לומר למי. | say ~ אחרי he צריך says או said.",
                "My mother ___ us to wait. >> told | said ~ אחרי המילה החסרה כתוב us, מי ששומע. | say ~ אחרי המילה החסרה כתוב us.",
                "They ___ that they are coming. >> said | told ~ אחרי told צריך לומר למי. | tells ~ אחרי they אין s, וחסר למי.",
                "Can you ___ me your name? >> tell | say ~ אחרי המילה החסרה כתוב me. | said ~ אחרי Can בא הבסיס."),
        ],
        ["en8-past-progressive"] =
        [
            Judge("en-past-progressive"),
            Say("מה שהיה באמצע: was או were, ואחריו פועל עם ing. לשלילה: wasn't, weren't.",
                "בשמונה הייתי בדרך הביתה וירד גשם. >> At eight I was going home and it was raining. | At eight I going home and it raining. ~ חסרה המילה was. | At eight I am going home and it is raining. ~ am ו-is הם להווה.",
                "הם לא ישנו בחצות. >> They weren't sleeping at midnight. | They didn't sleeping at midnight. ~ עם ing השלילה היא weren't. | They wasn't sleeping at midnight. ~ אחרי they בא weren't.",
                "מה עשית בשעה חמש? >> What were you doing at five? | What was you doing at five? ~ עם you בא were. | What you were doing at five? ~ בשאלה were בא לפני you.",
                "היא בישלה כל הבוקר. >> She was cooking all morning. | She were cooking all morning. ~ אחרי she בא was. | She was cook all morning. ~ לפועל חסר ing."),
            Reply("על What were you doing עונים במה היו באמצע: I was, ואחריו פועל עם ing.",
                "What were you doing at six? >> I was eating dinner. | I am eating dinner. ~ השאלה היא על העבר. | I was eat dinner. ~ לפועל חסר ing.",
                "Were they playing? >> No, they weren't. | No, they didn't. ~ השאלה התחילה ב-Were. | No, they wasn't. ~ אחרי they בא weren't.",
                "Was Dana reading? >> Yes, she was. | Yes, she did. ~ השאלה התחילה ב-Was. | Yes, she were. ~ אחרי she בא was.",
                "Why didn't you answer the phone? >> I was sleeping. | I sleeping. ~ חסרה המילה was. | I were sleeping. ~ אחרי I בא was."),
        ],
        ["en8-present-perfect"] =
        [
            Judge("en-present-perfect"),
            Fill("have אחרי I, you, we, they ורבים. has אחרי he, she, it או שם של אחד.",
                "Noa ___ been to Paris twice. >> has | have ~ Noa היא she. | is ~ לפני been בא has.",
                "We ___ never seen snow. >> have | has ~ אחרי we בא have. | are ~ לפני seen בא have.",
                "My parents ___ sold the car. >> have | has ~ parents הם רבים. | did ~ אחרי did בא הבסיס, ולא sold.",
                "The train ___ left. >> has | have ~ רכבת אחת. | did ~ אחרי did בא הבסיס, ולא left.",
                "___ you ever ridden a horse? >> Have | Has ~ עם you בא Have. | Did ~ אחרי Did בא הבסיס, ולא ridden."),
            Fill("עם זמן שנגמר, כמו yesterday או last year: Past Simple. כשלא אומרים מתי, או עם ever, never, just, yet: Present Perfect.",
                "I ___ him yesterday. >> saw | have seen ~ yesterday הוא זמן שנגמר. | seen ~ seen בא רק אחרי have.",
                "She ___ just finished her work. >> has | was ~ just finished בא עם has. | did ~ אחרי did בא הבסיס.",
                "They ___ to London last year. >> went | have gone ~ last year הוא זמן שנגמר. | gone ~ gone בא רק אחרי have.",
                "We ___ that film yet. >> haven't seen | didn't saw ~ yet בא עם haven't, ואחרי didn't בא הבסיס. | haven't saw ~ אחרי haven't באה הצורה השלישית: seen.",
                "He ___ his leg two weeks ago. >> broke | has broken ~ ago הוא זמן שנגמר. | broken ~ broken בא רק אחרי has."),
            Reply("על Have you ever עונים Yes, I have או No, I haven't. ever שואל אם זה קרה אי פעם.",
                "Have you ever seen a whale? >> No, I haven't. | No, I didn't. ~ השאלה התחילה ב-Have. | No, I don't have. ~ התשובה הקצרה היא haven't.",
                "Has Tom finished? >> Yes, he has. | Yes, he have. ~ אחרי he בא has. | Yes, he is. ~ השאלה התחילה ב-Has.",
                "Have they called yet? >> No, not yet. | Yes, yesterday yet. ~ yet בא בשלילה ובשאלה. | No, they hasn't. ~ אחרי they בא haven't.",
                "Where is Dana? >> She has just left. | She has just leave. ~ אחרי has באה הצורה השלישית: left. | She just leaving has. ~ has בא לפני just."),
        ],
        ["en8-passive"] =
        [
            Judge("en-passive"),
            Means("בסביל לא חשוב מי עשה, אלא מה נעשה. אם רוצים לומר מי, מוסיפים by.",
                "The house was built in 1950. >> הבית נבנה ב-1950. | הבית בנה משהו ב-1950. ~ הבית לא עושה. עושים אותו. | בונים את הבית עכשיו. ~ was הוא עבר.",
                "The cake was eaten by the dog. >> הכלב אכל את העוגה. | העוגה הייתה לכלב מתנה. ~ eaten הוא נאכלה. | מישהו אכל עם הכלב. ~ by the dog אומר מי עשה את זה.",
                "English is spoken here. >> כאן מדברים אנגלית. | כאן לומדים לדבר. ~ spoken הוא מדוברת. | האנגלית דיברה כאן. ~ השפה לא עושה. מדברים אותה.",
                "The letter was written by Noa. >> נועה כתבה את המכתב. | כתבו מכתב לנועה. ~ by אומר מי כתב. ל-נועה הוא to Noa. | נועה קיבלה מכתב. ~ written הוא נכתב.",
                "The windows are cleaned every week. >> מנקים את החלונות כל שבוע. | ניקו את החלונות פעם אחת. ~ are ו-every week אומרים שזה חוזר. | החלונות מנקים את הבית. ~ את החלונות מנקים."),
            Fill("מי עושה? אם הנושא עושה את הפעולה, הפועל רגיל. אם עושים אותה בו: is, are, was או were ואחריו הצורה השלישית.",
                "Tom ___ the window yesterday. >> broke | was broken ~ תום עשה את הפעולה. | is broken ~ תום עשה את הפעולה, וזה היה אתמול.",
                "The window ___ yesterday. >> was broken | broke it ~ החלון לא שבר כלום. | is broken ~ yesterday הוא עבר.",
                "These cars ___ in Japan. >> are made | make ~ המכוניות לא עושות. עושים אותן. | is made ~ cars הם רבים.",
                "My mother ___ this bread. >> made | was made ~ אמא עשתה את הפעולה. | is made ~ אמא עשתה את הפעולה.",
                "The keys ___ in the garden. >> were found | found ~ המפתחות לא מצאו. מצאו אותם. | was found ~ keys הם רבים."),
        ],
        ["en8-gerund"] =
        [
            Judge("en-gerund"),
            Fill("פועל עם ing יכול להיות הנושא של המשפט, כמו שם עצם: Swimming is fun. הפועל אחריו ביחיד.",
                "___ is good for your body. >> Running | Run ~ נושא של משפט צריך להיות שם עצם. | Runs ~ נושא של משפט צריך להיות שם עצם.",
                "___ books helps you learn words. >> Reading | Read ~ כדי לפתוח משפט כנושא צריך ing. | Reads ~ כדי לפתוח משפט כנושא צריך ing.",
                "Learning languages ___ interesting. >> is | are ~ הנושא הוא Learning, והוא יחיד. | am ~ am בא רק אחרי I.",
                "___ late at night makes me tired. >> Eating | Eat ~ כדי לפתוח משפט כנושא צריך ing. | Ate ~ כדי לפתוח משפט כנושא צריך ing.",
                "Playing computer games ___ a lot of time. >> takes | take ~ הנושא הוא Playing, והוא יחיד. | taking ~ למשפט חסר פועל."),
            Fill("אחרי enjoy, finish, stop, keep, mind ואחרי מילת יחס כמו at, in, about בא ing. אחרי want, need, hope, decide בא to.",
                "I want ___ a doctor. >> to be | being ~ אחרי want בא to. | be ~ אחרי want צריך גם to.",
                "She is good at ___. >> drawing | draw ~ אחרי at בא ing. | to draw ~ אחרי at בא ing.",
                "They decided ___ home. >> to go | going ~ אחרי decide בא to. | go ~ אחרי decide צריך גם to.",
                "He enjoys ___ with his friends. >> cooking | to cook ~ אחרי enjoy בא ing. | cook ~ אחרי enjoy בא ing.",
                "We hope ___ you soon. >> to see | seeing ~ אחרי hope בא to. | saw ~ אחרי hope בא to והבסיס.",
                "Thank you for ___ me. >> helping | help ~ אחרי for בא ing. | to help ~ אחרי for בא ing."),
        ],
        ["en8-noun-modifiers"] =
        [
            Judge("en-noun-modifiers"),
            Means("מתחילים מהסוף: המילה האחרונה היא הדבר עצמו, והמילה שלפניה אומרת איזה.",
                "a chocolate milk >> משקה חלב בטעם שוקולד | שוקולד עם חלב בתוכו ~ המילה האחרונה היא milk, ולכן זה חלב. | חלב ליד שוקולד ~ chocolate אומר איזה חלב.",
                "a milk chocolate >> שוקולד שיש בו חלב | חלב בטעם שוקולד ~ המילה האחרונה היא chocolate. | בקבוק חלב ~ אין כאן בקבוק.",
                "a bus driver >> מי שנוהג באוטובוס | אוטובוס של נהגים ~ המילה האחרונה היא driver, ולכן זה אדם. | אוטובוס בלי נהג ~ המילה האחרונה היא driver.",
                "a race car >> מכונית למרוצים | מרוץ של מכוניות ~ המילה האחרונה היא car, ולכן זו מכונית. | מכונית גזע ~ race כאן הוא מרוץ.",
                "a car race >> מרוץ מכוניות | מכונית למרוצים ~ המילה האחרונה היא race, ולכן זה מרוץ. | מכונית מהירה ~ המילה האחרונה היא race.",
                "a kitchen window >> החלון של המטבח | מטבח עם חלון ~ המילה האחרונה היא window. | חלון בתוך ארון ~ kitchen הוא מטבח."),
            Say("קודם מה שמתאר, ביחיד, ואחריו הדבר עצמו. הסדר הפוך מהעברית.",
                "תחנת אוטובוס >> a bus stop | a stop bus ~ הדבר עצמו, stop, בא בסוף. | a buses stop ~ המילה המתארת נשארת ביחיד.",
                "מורה למתמטיקה >> a math teacher | a teacher math ~ הדבר עצמו, teacher, בא בסוף. | a math teaching ~ teacher הוא מורה.",
                "נעלי ספורט >> sports shoes | shoes sports ~ הדבר עצמו, shoes, בא בסוף. | shoes of sport ~ באנגלית שמים את שתי המילים זו אחר זו, בלי of.",
                "שולחן מטבח >> a kitchen table | a table kitchen ~ הדבר עצמו, table, בא בסוף. | a kitchens table ~ המילה המתארת נשארת ביחיד.",
                "מיץ תפוזים >> orange juice | juice orange ~ הדבר עצמו, juice, בא בסוף. | oranges juice ~ המילה המתארת נשארת ביחיד."),
        ],
        ["en9-first-conditional"] =
        [
            Judge("en-first-conditional"),
            Fill("אחרי if אין will, גם כשמדברים על העתיד. שם בא Present Simple, ולכן אחרי he, she, it הפועל עם s.",
                "If it ___ tomorrow, we will stay home. >> rains | will rain ~ אחרי if אין will. | rained ~ rained הוא לתנאי דמיוני.",
                "If you ___ hard, you will pass. >> study | will study ~ אחרי if אין will. | studied ~ studied הוא לתנאי דמיוני.",
                "If Noa ___ late, we will wait for her. >> is | will be ~ אחרי if אין will. | be ~ עם Noa בא is.",
                "I will call you if he ___. >> comes | will come ~ אחרי if אין will. | come ~ אחרי he צריך s.",
                "She will be angry if we ___ her birthday. >> forget | will forget ~ אחרי if אין will. | forgot ~ forgot הוא לתנאי דמיוני."),
            Means("הצד של if הוא התנאי. הצד של will הוא מה שיקרה רק אם התנאי יתקיים.",
                "If we win, we will have a party. >> המסיבה תהיה רק אם ננצח. | ניצחנו, וזו המסיבה. ~ If הוא אם. זה עוד לא קרה. | ננצח אם תהיה מסיבה. ~ התנאי הוא win, אחרי If.",
                "I won't go if you don't come. >> אלך רק אם יבואו איתי. | אלך גם לבד. ~ won't go הוא לא אלך. | לא אלך אם יבואו איתי. ~ don't come הוא אם לא יבואו.",
                "If the bus doesn't come, we'll walk. >> נלך ברגל אם לא יגיע אוטובוס. | נלך ברגל ואז יבוא אוטובוס. ~ התנאי הוא שהאוטובוס לא בא. | האוטובוס לא מגיע כי הלכנו. ~ If הוא אם, ולא כי.",
                "You'll feel better if you rest. >> מנוחה תעזור. | מנוחה לא תעזור. ~ feel better הוא להרגיש טוב יותר. | ננוח אחרי שנרגיש טוב. ~ התנאי הוא rest."),
        ],
        ["en9-second-conditional"] =
        [
            Judge("en-second-conditional"),
            Fill("דמיוני: אחרי if בא Past Simple, גם כשמדברים על עכשיו. בחלק השני would. אחרי if משתמשים ב-were לכל הגופים.",
                "If I ___ rich, I would travel. >> were | am ~ am הוא להווה אמיתי. | would be ~ אחרי if אין would.",
                "If she ___ more money, she would buy a car. >> had | has ~ זה דמיוני, ולכן עבר. | would have ~ אחרי if אין would.",
                "If we ___ near the school, we would walk. >> lived | live ~ זה דמיוני, ולכן עבר. | would live ~ אחרי if אין would.",
                "I would help him if I ___ the answer. >> knew | know ~ זה דמיוני, ולכן עבר. | would know ~ אחרי if אין would.",
                "What would you do if you ___ a snake? >> saw | see ~ זה דמיוני, ולכן עבר. | would see ~ אחרי if אין would."),
            Means("If ואחריו עבר, עם would, אומר שהדבר לא נכון עכשיו. זה רק דמיון.",
                "If I had a dog, I would walk every day. >> אין לי כלב. | יש לי כלב. ~ If I had הוא אילו היה לי. | היה לי כלב פעם. ~ כאן had הוא דמיון, ולא עבר.",
                "If Tom were here, he would help us. >> תום לא כאן. | תום כאן ועוזר. ~ If Tom were הוא אילו היה. | תום היה כאן ועזר. ~ would אומר שזה דמיון.",
                "I would buy it if it were cheaper. >> זה יקר לי, ולכן לא אקנה. | זה זול, ולכן אקנה. ~ if it were cheaper הוא אילו היה זול יותר. | קניתי את זה בזול. ~ would buy הוא הייתי קונה.",
                "If we didn't have a test, we would go out. >> יש לנו מבחן. | אין לנו מבחן. ~ didn't הוא חלק מהדמיון. במציאות יש. | יצאנו אחרי המבחן. ~ would אומר שזה לא קורה."),
            Fill("אמיתי ויכול לקרות: if עם הווה, ואז will. דמיוני: if עם עבר, ואז would.",
                "If it rains, I ___ a taxi. >> will take | would take ~ rains הוא הווה, ולכן will. | took ~ צריך will והבסיס.",
                "If I had wings, I ___ to school. >> would fly | will fly ~ had הוא דמיון, ולכן would. | flew ~ צריך would והבסיס.",
                "If you call me, I ___. >> will come | would come ~ call הוא הווה, ולכן will. | came ~ צריך will והבסיס.",
                "If he knew her name, he ___ us. >> would tell | will tell ~ knew הוא דמיון, ולכן would. | told ~ צריך would והבסיס.",
                "If we lived on the moon, we ___ the Earth. >> would see | will see ~ lived הוא דמיון, ולכן would. | saw ~ צריך would והבסיס."),
        ],
        ["en9-used-to"] =
        [
            Judge("en-used-to"),
            Means("used to אומר שני דברים יחד: פעם זה היה כך, והיום כבר לא.",
                "Yael used to live in Eilat. >> יעל גרה פעם באילת, והיום לא. | יעל גרה עכשיו באילת. ~ used to הוא על העבר, שכבר נגמר. | יעל רוצה לגור באילת. ~ רוצה הוא wants to.",
                "There used to be a cinema here. >> פעם היה כאן קולנוע. | יש כאן קולנוע. ~ used to אומר שהיום כבר אין. | יבנו כאן קולנוע. ~ used to הוא על העבר.",
                "I didn't use to like olives. >> פעם לא אהבתי זיתים, ועכשיו כן. | אף פעם לא אהבתי זיתים. ~ didn't use to אומר שהיום זה השתנה. | פעם אהבתי זיתים. ~ didn't הוא שלילה.",
                "My father used to play the drums. >> אבא תופף פעם, והיום לא. | אבא מתופף כל יום. ~ used to הוא על העבר. | אבא השתמש בתופים למשהו. ~ used to ופועל הוא הרגל, ולא שימוש."),
            Fill("אחרי didn't או Did כותבים use to בלי d, כי did כבר אומר שזה עבר.",
                "She didn't ___ drink coffee. >> use to | used to ~ didn't כבר מראה עבר. | using to ~ אחרי didn't בא הבסיס.",
                "Did you ___ have long hair? >> use to | used to ~ Did כבר מראה עבר. | uses to ~ אחרי Did בא הבסיס.",
                "We ___ walk to school together. >> used to | use to ~ אין כאן did, ולכן צריך d. | are used ~ used to ואחריו הבסיס.",
                "This street ___ be quiet. >> used to | use to ~ אין כאן did, ולכן צריך d. | is use to ~ used to ואחריו הבסיס.",
                "They didn't ___ have a car. >> use to | used to ~ didn't כבר מראה עבר. | used ~ didn't כבר מראה עבר, וחסר to."),
        ],
        ["en9-passive-perfect"] =
        [
            Judge("en-passive-perfect"),
            Means("has been ואחריו הצורה השלישית: מישהו כבר עשה את זה, והתוצאה נמצאת עכשיו.",
                "The bridge has been repaired. >> כבר תיקנו את הגשר. | הגשר תיקן משהו. ~ את הגשר תיקנו. הוא לא תיקן. | יתקנו את הגשר. ~ has been אומר שזה כבר נעשה.",
                "The tickets have been sold. >> הכרטיסים כבר נמכרו. | מוכרים עכשיו כרטיסים. ~ have been sold אומר שזה נגמר. | אפשר לקנות כרטיסים. ~ אם נמכרו, כבר אין.",
                "The thief hasn't been caught yet. >> עוד לא תפסו את הגנב. | הגנב נתפס. ~ hasn't הוא שלילה. | הגנב עוד לא תפס כלום. ~ את הגנב תופסים.",
                "Our homework has been checked. >> כבר בדקו את השיעורים שלנו. | אנחנו בודקים שיעורים. ~ השיעורים נבדקו בידי מישהו אחר. | צריך לבדוק את השיעורים. ~ has been checked אומר שזה כבר נעשה."),
            Fill("has been לדבר אחד. have been לכמה דברים. עם yesterday או שנה שעברה: was או were.",
                "The doors ___ painted this week. >> have been | has been ~ doors הם רבים. | have ~ בלי been זה לא סביל.",
                "The film ___ shown many times. >> has been | have been ~ סרט אחד. | has ~ בלי been זה לא סביל.",
                "The letter ___ sent yesterday. >> was | has been ~ yesterday הוא זמן שנגמר. | were ~ מכתב אחד.",
                "All the rooms ___ cleaned already. >> have been | has been ~ rooms הם רבים. | have ~ בלי been זה לא סביל.",
                "This song ___ played twice today. >> has been | have been ~ שיר אחד. | has ~ בלי been זה לא סביל."),
        ],
    };
}
