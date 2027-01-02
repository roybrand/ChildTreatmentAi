namespace ChildTreatment.Api.Learning;

public static partial class MoreQuestions
{
    // Listening. What is said is sent apart from what is written, and the device says it in its own English voice.
    // No number is written as digits in what is said, so that every voice says it the same way.

    internal static bool IsListening(string subtopicId) => subtopicId.Contains("-listen-", StringComparison.Ordinal);

    /// <summary>A text, what is listened to and what is written need quiet and room. They are for practice, and not for the middle of a game.</summary>
    internal static bool IsForPracticeOnly(string subtopicId) => IsReading(subtopicId) || IsListening(subtopicId) || IsWriting(subtopicId);

    private static Question Heard(Random r, string said, string ask, string? math, string right, (string, string)[] wrong, string why) =>
        One(r, ask, math, right, wrong, St("זה מה שנאמר:", said), St(why)) with { Heard = said };

    /// <summary>A word that only the ear can tell: "sentence with ___ >> right | like it | like it >> where the sounds differ".</summary>
    private static Func<Random, Question> HearWord(params string[] items) => r =>
    {
        var parts = items[r.Next(items.Length)].Split(" >> ");
        var choices = parts[1].Split(" | ");
        return Heard(r, parts[0].Replace("___", choices[0]), "מקשיבים למשפט. איזו מילה חסרה?", parts[0], choices[0],
            [.. choices.Skip(1).Select(c => (c, $"המילים דומות. ההבדל הוא {parts[2]} המילה. כדאי להשמיע שוב, לאט."))],
            $"המילים דומות, וההבדל ביניהן הוא {parts[2]} המילה: {En(string.Join(", ", choices))}.");
    };

    private static Func<Random, Question> HearMeaning(params string[] items) => r =>
    {
        var (said, right, wrong) = Item(r, "", items);
        return Heard(r, said, "מקשיבים למשפט. מה נאמר?", null, right, wrong, $"בעברית: {right}");
    };

    private static Func<Random, Question> HearReply(params string[] items) => r =>
    {
        var (said, right, wrong) = Item(r, "", items);
        return Heard(r, said, "מקשיבים. איזו תשובה מתאימה?", null, right, wrong, $"התשובה שמתאימה: {En(right)}");
    };

    /// <summary>A number, an hour or a date that is said, to be found among its look-alikes.</summary>
    private static Func<Random, Question> HearNumber(string ask, string why, Builder build) => r =>
    {
        var (said, right, wrong) = build(r);
        return Heard(r, said, ask, null, right, wrong, why);
    };

    private static readonly string[] Small =
        ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen",
         "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"];

    private static readonly string[] Tens = ["", "ten", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"];

    /// <summary>A number below a thousand, in words.</summary>
    internal static string InWords(int n) =>
        n < 20 ? Small[n]
        : n < 100 ? Tens[n / 10] + (n % 10 == 0 ? "" : "-" + Small[n % 10])
        : Small[n / 100] + " hundred" + (n % 100 == 0 ? "" : " and " + InWords(n % 100));

    private const string WhichNumber = "מקשיבים. איזה מספר נאמר?";

    private static Dictionary<string, Func<Random, Question>[]> EnglishListening() => new Dictionary<string, Func<Random, Question>[]>
    {
        ["en4-listen-sentences"] =
        [
            HearWord(
                "I can see a ___. >> cat | hat | bat >> בתחילת", "Look at the ___. >> ball | wall >> בתחילת", "The ___ is on the table. >> cup | cap >> באמצע",
                "This is my ___. >> pen | pan | pin >> באמצע", "I have a ___. >> dog | doll >> בסוף", "It is a big ___. >> fish | dish >> בתחילת",
                "I can see a ___ here. >> bug | bag >> באמצע", "The children ___ home. >> ran | run >> באמצע", "He has a new ___. >> bat | bag | bad >> בסוף"),
            HearNumber(WhichNumber, "אומרים את המספרים בקול לפי הסדר, ועוצרים במספר ששומעים.", r =>
            {
                var n = r.Next(3, 13);
                return ($"{Any(r, "I have", "I can see", "There are")} {InWords(n)} {Any(r, "books", "birds", "children", "flowers")}.", $"{n}",
                    [.. new[] { n - 1, n + 1, n + 2 }.OrderBy(_ => r.Next()).Take(2).Select(w => ($"{w}", $"{w} הוא {En(InWords(w))}. כדאי להשמיע שוב."))]);
            }),
            HearMeaning(
                "Open your book, please. >> לפתוח את הספר, בבקשה. | לסגור את הספר, בבקשה. ~ לסגור הוא close. | לפתוח את הדלת, בבקשה. ~ דלת היא door.",
                "My sister is at school. >> אחותי בבית הספר. | אחי בבית הספר. ~ אח הוא brother. | אחותי בבית. ~ בבית הוא at home.",
                "I have a small red bag. >> יש לי תיק אדום קטן. | יש לי תיק כחול קטן. ~ כחול הוא blue. | יש לי תיק אדום גדול. ~ גדול הוא big.",
                "The dog is under the table. >> הכלב מתחת לשולחן. | הכלב על השולחן. ~ על הוא on. | החתול מתחת לשולחן. ~ חתול הוא cat.",
                "I don't like milk. >> לא טעים לי חלב. | טעים לי חלב. ~ כדאי להקשיב אם נאמר don't. | לא טעימה לי ביצה. ~ ביצה היא egg.",
                "Close the window, please. >> לסגור את החלון, בבקשה. | לפתוח את החלון, בבקשה. ~ לפתוח הוא open. | לסגור את הדלת, בבקשה. ~ דלת היא door."),
            HearReply(
                "What's your name? >> I'm Dana. | I'm nine. ~ זה גיל, והשאלה היא על שם. | I'm fine. ~ כך עונים למי ששואל מה שלומנו.",
                "How old are you? >> I'm ten. | I'm Tom. ~ זה שם, והשאלה היא על גיל. | It's green. ~ זה צבע.",
                "What color is your bag? >> It's blue. | It's big. ~ זה גודל, והשאלה היא על צבע. | It's mine. ~ השאלה היא על צבע.",
                "Where is the cat? >> On the chair. | It's black. ~ זה צבע, והשאלה היא על מקום. | It's a cat. ~ השאלה היא איפה.",
                "Can you swim? >> Yes, I can. | Yes, it is. ~ השאלה מתחילה ב-Can, וכך גם התשובה. | In the pool. ~ זה מקום, והשאלה היא אם אפשר.",
                "How are you today? >> I'm fine, thanks. | I'm nine, thanks. ~ nine הוא תשע, והשאלה היא לא על גיל. | It's Sunday. ~ השאלה היא מה שלומנו."),
        ],
        ["en5-listen-sentences"] =
        [
            HearWord(
                "Look at the ___! >> sheep | ship >> באמצע", "He ___ home. >> walks | works >> באמצע", "I want to ___. >> sleep | slip >> באמצע",
                "She is in the ___. >> kitchen | chicken >> בתחילת", "It's my ___. >> coat | goat | boat >> בתחילת", "The ___ is white. >> house | horse >> באמצע",
                "We need some ___. >> rice | ice >> בתחילת", "I don't like this ___. >> chair | stair >> בתחילת", "They ___ every day. >> eat | read >> בתחילת",
                "This is a very ___ room. >> cold | old >> בתחילת"),
            HearNumber(WhichNumber, "מקשיבים לסוף המספר: teen ארוך ומודגש, ו-ty קצר וחלש.", r =>
            {
                var d = r.Next(3, 10);
                var teen = r.Next(2) == 0;
                var (right, twin) = teen ? (10 + d, 10 * d) : (10 * d, 10 + d);
                var next = d == 9 ? 8 : d + 1;
                var third = teen ? 10 + next : 10 * next;
                return ($"{Any(r, "There are", "We need", "She has")} {InWords(right)} {Any(r, "chairs", "apples", "pictures", "eggs")}.", $"{right}",
                    [($"{twin}", "המספרים נשמעים דומים. ההבדל הוא בסוף: teen ארוך, ו-ty קצר."), ($"{third}", $"{third} הוא {En(InWords(third))}. כדאי להקשיב לתחילת המספר.")]);
            }),
            HearMeaning(
                "My father doesn't eat breakfast. >> אבא לא אוכל ארוחת בוקר. | אבא אוכל ארוחת בוקר. ~ כדאי להקשיב אם נאמר doesn't. | אבא לא אוכל ארוחת ערב. ~ ארוחת ערב היא dinner.",
                "There are three pictures on the wall. >> יש שלוש תמונות על הקיר. | יש שלוש תמונות על הרצפה. ~ רצפה היא floor. | יש תמונה אחת על הקיר. ~ כדאי להקשיב למספר.",
                "It is cold in winter. >> קר בחורף. | חם בקיץ. ~ חם הוא hot, וקיץ הוא summer. | יורד גשם בחורף. ~ גשם הוא rain.",
                "We go to the sea in summer. >> בקיץ הולכים לים. | בחורף הולכים לים. ~ חורף הוא winter. | בקיץ הולכים לגינה. ~ גינה היא garden.",
                "She writes with a blue pen. >> היא כותבת בעט כחול. | היא כותבת בעט שחור. ~ שחור הוא black. | היא קוראת בספר כחול. ~ קוראת הוא reads, וספר הוא book.",
                "The soup is very hot. >> המרק חם מאוד. | המרק קר מאוד. ~ קר הוא cold. | הסלט טעים מאוד. ~ סלט הוא salad."),
            HearReply(
                "Where do you live? >> Near the school. | At eight o'clock. ~ זה זמן, והשאלה היא על מקום. | With a pen. ~ השאלה היא על מקום.",
                "When do you get up? >> At seven o'clock. | In my bedroom. ~ זה מקום, והשאלה היא על זמן. | Because I'm tired. ~ זו סיבה, והשאלה היא על זמן.",
                "Do you like rice? >> Yes, I do. | Yes, I am. ~ השאלה מתחילה ב-Do, וכך גם התשובה. | At dinner. ~ השאלה היא אם, ולא מתי.",
                "Who is that girl? >> She's my cousin. | She's in the garden. ~ השאלה היא מי, ולא איפה. | It's a picture. ~ השאלה היא על ילדה.",
                "How many brothers do you have? >> Two. | He's tall. ~ השאלה היא כמה. | On Sunday. ~ השאלה היא כמה, ולא מתי.",
                "Why are you late? >> I missed the bus. | At half past eight. ~ השאלה היא למה, ולא מתי. | By bus. ~ השאלה היא למה, ולא איך."),
        ],
        ["en6-listen-sentences"] =
        [
            HearWord(
                "They ___ in the garden. >> played | play >> בסוף", "She ___ a letter. >> wrote | writes >> באמצע", "We ___ our friends. >> called | call >> בסוף",
                "He ___ the window. >> opened | opens >> בסוף", "I ___ the answer. >> knew | know >> בסוף", "The children ___ cold. >> were | are >> בתחילת",
                "I ___ my keys. >> lost | lose >> באמצע", "They ___ swim. >> can't | can >> בסוף", "She ___ the door. >> closed | closes >> בסוף",
                "We ___ a new song. >> sang | sing | sank >> באמצע"),
            HearNumber("מקשיבים. איזו שעה נאמרה?", "past הוא אחרי השעה, ו-to הוא לפני השעה הבאה: quarter to five הוא רבע לחמש.", r =>
            {
                var h = r.Next(2, 12);
                var (past, half, before) = ($"{h}:15", $"{h}:30", $"{h}:45");
                var lead = Any(r, "The film starts at", "The bus leaves at", "Let's meet at", "The lesson ends at");
                return r.Next(3) switch
                {
                    0 => ($"{lead} quarter past {InWords(h)}.", past, [($"{h - 1}:45", "past הוא אחרי השעה, ולא לפניה."), (half, "חצי הוא half, ורבע הוא quarter.")]),
                    1 => ($"{lead} half past {InWords(h)}.", half, [($"{h - 1}:30", "past הוא אחרי השעה שנאמרה."), (past, "רבע הוא quarter, וחצי הוא half.")]),
                    _ => ($"{lead} quarter to {InWords(h + 1)}.", before, [($"{h + 1}:15", "to הוא לפני השעה, ולא אחריה."), ($"{h + 1}:45", "to הוא לפני השעה שנאמרה, ולכן השעה עוד לא הגיעה.")]),
                };
            }),
            HearMeaning(
                "We were at the beach yesterday. >> אתמול היינו בחוף הים. | מחר נהיה בחוף הים. ~ מחר הוא tomorrow. | אתמול היינו בפארק. ~ פארק הוא park.",
                "He is sleeping, so please be quiet. >> הוא ישן, ולכן צריך שקט. | הוא לומד, ולכן צריך שקט. ~ לומד הוא studying. | הוא ישן כי יש שקט. ~ so מביא את התוצאה, ולא את הסיבה.",
                "I never drink coffee in the evening. >> אני אף פעם לא שותה קפה בערב. | אני תמיד שותה קפה בערב. ~ תמיד הוא always. | אני אף פעם לא שותה תה בערב. ~ תה הוא tea.",
                "My brother's bike is broken. >> האופניים של אחי מקולקלים. | האופניים של אחי חדשים. ~ חדשים הוא new. | אחי מתקן את האופניים. ~ broken הוא מקולקל.",
                "The bank is next to the hospital. >> הבנק ליד בית החולים. | הבנק מאחורי בית החולים. ~ מאחורי הוא behind. | הספרייה ליד בית החולים. ~ ספרייה היא library.",
                "It started to rain, but we didn't go home. >> התחיל לרדת גשם, ולא הלכנו הביתה. | התחיל לרדת גשם, והלכנו הביתה. ~ כדאי להקשיב אם נאמר didn't. | הפסיק לרדת גשם, ולא הלכנו הביתה. ~ הפסיק הוא stopped."),
            HearReply(
                "What are you doing? >> I'm making a cake. | I make cakes on Fridays. ~ השאלה היא מה קורה ממש עכשיו. | I made a cake. ~ השאלה היא על עכשיו, ולא על מה שהיה.",
                "What did you do last night? >> I watched a film. | I'm watching a film. ~ last night הוא אתמול בלילה, ולכן צריך עבר. | At eight o'clock. ~ השאלה היא מה, ולא מתי.",
                "Whose coat is this? >> It's Anna's. | It's warm. ~ השאלה היא של מי. | It's in the bag. ~ השאלה היא של מי, ולא איפה.",
                "How often do you swim? >> Twice a week. | Very fast. ~ השאלה היא כל כמה זמן. | In the pool. ~ השאלה היא כל כמה זמן, ולא איפה.",
                "Were you at school yesterday? >> No, I was ill. | No, I'm not. ~ השאלה היא על אתמול, ולכן צריך עבר. | Yes, tomorrow. ~ yesterday הוא אתמול.",
                "Is there any bread? >> Yes, there's some on the table. | Yes, it's very nice. ~ השאלה היא אם יש לחם. | No, I don't. ~ השאלה מתחילה ב-Is there, וכך גם התשובה."),
        ],
        ["en7-listen-sentences"] =
        [
            HearWord(
                "___ going to the beach. >> They're | We're >> בתחילת", "___ call you later. >> I'll | We'll | He'll >> בתחילת", "She ___ like it. >> didn't | doesn't >> באמצע",
                "You ___ open this. >> shouldn't | should >> בסוף", "He ___ come with us. >> won't | can't >> בתחילת", "This shirt is ___. >> cheaper | cheap >> בסוף",
                "It's the ___ building in town. >> tallest | smallest >> בתחילת", "Please walk ___. >> quickly | quietly >> באמצע", "Can you ___ it? >> fix | mix >> בתחילת",
                "You ___ wait here. >> mustn't | must >> בסוף"),
            HearNumber("מקשיבים. מה המחיר שנאמר?", "קודם באות העשרות ואחר כך היחידות, כמו בכתיבה: forty-seven הוא 47.", r =>
            {
                var (a, b) = TwoOf(r, 2, 3, 4, 5, 6, 7, 8, 9);
                var (right, turned, near) = (10 * a + b, 10 * b + a, 10 * a + (b == 9 ? 8 : b + 1));
                return ($"{Any(r, "That's", "It costs", "The ticket is")} {InWords(right)} shekels{Any(r, ", please", "")}.", $"{right}",
                    [($"{turned}", $"{turned} הוא {En(InWords(turned))}. העשרות נאמרות ראשונות."), ($"{near}", $"{near} הוא {En(InWords(near))}. כדאי להקשיב לסוף המספר.")]);
            }),
            HearMeaning(
                "You don't have to come if you're tired. >> לא חייבים לבוא כשעייפים. | אסור לבוא כשעייפים. ~ אסור הוא mustn't. | חייבים לבוא גם כשעייפים. ~ כדאי להקשיב אם נאמר don't.",
                "This bag is more expensive than that one. >> התיק הזה יקר יותר מההוא. | התיק הזה זול יותר מההוא. ~ זול יותר הוא cheaper. | שני התיקים עולים אותו דבר. ~ more ו-than משווים בין שני דברים שונים.",
                "We're going to visit my aunt next week. >> בשבוע הבא נבקר את דודה שלי. | בשבוע שעבר ביקרנו את דודה שלי. ~ שבוע שעבר הוא last week. | בשבוע הבא דודה שלי תבקר אותנו. ~ כדאי להקשיב מי מבקר את מי.",
                "He finished his homework before dinner. >> הוא סיים את שיעורי הבית לפני ארוחת הערב. | הוא סיים את שיעורי הבית אחרי ארוחת הערב. ~ אחרי הוא after. | הוא אכל ארוחת ערב לפני שיעורי הבית. ~ before בא לפני מה שקרה אחר כך.",
                "There isn't much time left. >> לא נשאר הרבה זמן. | נשאר הרבה זמן. ~ כדאי להקשיב אם נאמר isn't. | לא נשאר הרבה כסף. ~ כסף הוא money.",
                "I think it will be sunny tomorrow. >> נראה לי שמחר תהיה שמש. | נראה לי שמחר יירד גשם. ~ גשם הוא rain. | אתמול הייתה שמש. ~ will מדבר על מה שיהיה."),
            HearReply(
                "Could you help me with this box? >> Sure, where do you want it? | Yes, I could yesterday. ~ זו בקשה לעזרה עכשיו. | It's a big box. ~ ביקשו עזרה, ולא תיאור.",
                "Would you like some juice? >> Yes, please. | Yes, I like. ~ מציעים כאן מיץ, ולא שואלים מה אוהבים. | It's in the kitchen. ~ הציעו מיץ, ולא שאלו איפה הוא.",
                "How was your trip? >> It was great. | By train. ~ השאלה היא איך היה, ולא איך נסעו. | Next week. ~ was מדבר על מה שכבר היה.",
                "How much is this ticket? >> Thirty shekels. | Two tickets. ~ השאלה היא על מחיר, ולא על כמות. | At the station. ~ השאלה היא על מחיר.",
                "I've got a headache. >> You should rest. | You should run. ~ לכאב ראש ריצה לא עוזרת. | Congratulations! ~ כך אומרים כשקורה משהו טוב.",
                "What are you going to do tomorrow? >> I'm going to visit a friend. | I visited a friend. ~ tomorrow הוא מחר, ולא עבר. | Yes, I am. ~ השאלה היא מה."),
        ],
        ["en8-listen-sentences"] =
        [
            HearWord(
                "___ been here for an hour. >> They've | We've >> בתחילת", "He has ___ the car. >> washed | watched >> באמצע", "The letter was ___ yesterday. >> written | ridden >> באמצע",
                "We were ___ when you called. >> eating | meeting >> בתחילת", "They ___ for two hours. >> waited | walked >> בסוף", "It's ___ than I thought. >> quieter | quicker >> באמצע",
                "She felt very ___. >> proud | loud >> בתחילת", "He's afraid of ___. >> flying | crying | trying >> בתחילת", "I have ___ the cup. >> taken | shaken >> בתחילת",
                "We ___ finished yet. >> haven't | hadn't >> באמצע"),
            HearNumber("מקשיבים. איזה תאריך נאמר?", "בתאריך אומרים את היום כמספר סידורי: twelfth הוא 12, ו-twentieth הוא 20.", r =>
            {
                var (day, said, other, otherSaid) = Any(r, (12, "twelfth", 20, "twentieth"), (20, "twentieth", 12, "twelfth"), (13, "thirteenth", 30, "thirtieth"), (30, "thirtieth", 13, "thirteenth"),
                    (3, "third", 30, "thirtieth"), (5, "fifth", 15, "fifteenth"), (15, "fifteenth", 5, "fifth"), (21, "twenty-first", 20, "twentieth"), (2, "second", 22, "twenty-second"), (9, "ninth", 19, "nineteenth"));
                var (month, twin) = Any(r, ("June", "July"), ("July", "June"), ("March", "May"), ("May", "March"), ("September", "December"), ("December", "September"), ("October", "November"));
                return ($"{Any(r, "The concert is on", "Her birthday is on", "The trip starts on", "We met on")} the {said} of {month}.", $"{month} {day}",
                    [($"{month} {other}", $"{other} הוא {En(otherSaid)}. כדאי להשמיע שוב, לאט."), ($"{twin} {day}", $"כדאי להקשיב לשם החודש. {En(twin)} נשמע אחרת.")]);
            }),
            HearMeaning(
                "I've never eaten Japanese food. >> אף פעם לא אכלתי אוכל יפני. | אכלתי אוכל יפני רק פעם אחת. ~ never הוא אף פעם. | אני לא רוצה לאכול אוכל יפני. ~ have eaten מדבר על מה שכבר קרה או לא קרה.",
                "The window was broken by a ball. >> כדור שבר את החלון. | הכדור נשבר ליד החלון. ~ by אומר מה גרם לזה. | מישהו תיקן את החלון. ~ broken הוא שבור.",
                "While I was cooking, the lights went out. >> באמצע הבישול כבה האור. | אחרי הבישול כיבו את האור. ~ while הוא בזמן ש, ולא אחרי. | האור נדלק באמצע הבישול. ~ went out הוא כבה.",
                "She has lived here since she was born. >> היא גרה כאן מאז שנולדה. | היא נולדה כאן ועברה למקום אחר. ~ has lived since אומר שזה נמשך עד היום. | היא עברה לכאן השנה. ~ born הוא נולדה.",
                "He enjoys playing the guitar, but he hates singing. >> הוא אוהב לנגן בגיטרה, ולא אוהב לשיר. | הוא אוהב לשיר ולנגן בגיטרה. ~ hates הוא שונא. | הוא שונא לנגן בגיטרה. ~ enjoys הוא נהנה. כדאי להקשיב מה בא אחריו.",
                "The girl who sits next to me is from Brazil. >> הילדה שיושבת לידי היא מברזיל. | אני מברזיל, והילדה יושבת לידי. ~ כדאי להקשיב על מי נאמר from Brazil. | הילדה שיושבת לידי נוסעת לברזיל. ~ is from הוא באה מ, ולא נוסעת אל."),
            HearReply(
                "Have you ever been to London? >> Yes, two years ago. | Yes, I am. ~ השאלה מתחילה ב-Have. | It's in England. ~ השאלה היא אם היינו שם.",
                "How long have you played the piano? >> For three years. | Three years ago. ~ ago אומר מתי, והשאלה היא כמה זמן. | Every day. ~ השאלה היא כמה זמן, ולא כל כמה זמן.",
                "I'm sorry, I've broken your cup. >> Don't worry about it. | You're welcome. ~ כך עונים לתודה. | Yes, please. ~ כך עונים להצעה.",
                "Do you mind if I open the window? >> Not at all, go ahead. | It's a window. ~ ביקשו רשות. | I opened it yesterday. ~ מבקשים לפתוח עכשיו.",
                "What were you doing when I called? >> I was having a shower. | I have a shower at seven. ~ השאלה היא מה קרה באותו רגע בעבר. | You called at six. ~ השאלה היא מה, ולא מתי.",
                "Why don't we go to the cinema? >> Good idea! What's on? | Because it's far. ~ Why don't we הוא הצעה, ולא שאלה על סיבה. | We went there. ~ זו הצעה למשהו שעוד לא קרה."),
        ],
        ["en9-listen-sentences"] =
        [
            HearWord(
                "She spoke about ___. >> pollution | population >> באמצע", "It was a difficult ___. >> decision | discussion | division >> באמצע", "I need your ___. >> advice | address >> בסוף",
                "He seems ___. >> satisfied | surprised >> באמצע", "They want to ___ the building. >> improve | remove >> בתחילת", "The price has ___. >> risen | fallen >> בתחילת",
                "We had an ___. >> agreement | argument >> בתחילת", "We'd ___ go now. >> better | rather >> בתחילת", "It was an ___ talk. >> interesting | exciting >> באמצע",
                "You can ___ on me. >> depend | defend >> באמצע"),
            HearNumber(WhichNumber, "מקשיבים לשני חלקים: כמה hundred, ואם נאמר thousand. אחרי thousand יש שלוש ספרות.", r =>
            {
                var (hundreds, tens) = (r.Next(2, 10), r.Next(2, 10));
                var n = 100 * hundreds + 10 * tens;
                return ($"{Any(r, "About", "Almost", "More than")} {InWords(n)} thousand people {Any(r, "live in this city", "visited the museum", "use this website")}.", $"{n},000",
                    [($"{n}", "נאמר גם thousand, ולכן יש עוד שלוש ספרות."), ($"{10 * tens},000", "נאמר גם hundred, ולכן המספר גדול יותר.")]);
            }),
            HearMeaning(
                "If I had more time, I would learn to draw. >> אין לי מספיק זמן כדי ללמוד לצייר. | יש לי זמן, ולכן התחלתי ללמוד לצייר. ~ If I had מדבר על מה שאין. | למדתי לצייר כשהיה לי זמן. ~ would מדבר על משהו דמיוני, ולא על העבר.",
                "He used to be afraid of dogs. >> פעם הוא פחד מכלבים. | הוא רגיל לכלבים. ~ used to הוא פעם, והיום כבר לא. | הוא תמיד יפחד מכלבים. ~ used to אומר שזה השתנה.",
                "Unless you hurry, we'll miss the train. >> בלי למהר נפספס את הרכבת. | אם נמהר, נפספס את הרכבת. ~ unless הוא אלא אם, וזה הופך את המשפט. | פספסנו את הרכבת כי לא מיהרנו. ~ we'll הוא עתיד. זה עוד לא קרה.",
                "Although it was raining, they kept playing. >> ירד גשם, ובכל זאת הם המשיכו לשחק. | ירד גשם, ולכן הם הפסיקו לשחק. ~ although הוא אף על פי. | הם שיחקו עד שירד גשם. ~ kept playing הוא המשיכו לשחק.",
                "The results have already been sent. >> התוצאות כבר נשלחו. | התוצאות יישלחו בקרוב. ~ already הוא כבר. | מישהו עוד מחכה לשלוח את התוצאות. ~ have been sent אומר שזה נעשה.",
                "I'd rather walk than take the bus. >> עדיף לי ללכת ברגל ולא באוטובוס. | עדיף לי לנסוע באוטובוס ולא ללכת. ~ מה שבא מיד אחרי rather הוא מה שמעדיפים. | אלך ברגל אל האוטובוס. ~ than משווה בין שתי אפשרויות."),
            HearReply(
                "What would you do if you won a million dollars? >> I'd travel around the world. | I won it last year. ~ if you won מדבר על משהו דמיוני. | Yes, I would. ~ השאלה היא מה.",
                "Would you mind turning the music down? >> Oh, sorry. Is that better? | Yes, I like music. ~ ביקשו להנמיך את המוזיקה. | I turned left. ~ turn down הוא כאן להנמיך.",
                "What time does the museum open tomorrow? >> At ten, I think. | It opened in May. ~ השאלה היא על שעה, מחר. | It's near the park. ~ השאלה היא מתי, ולא איפה.",
                "I didn't get the job. >> I'm sorry to hear that. | Congratulations! ~ כדאי להקשיב אם נאמר didn't. | You're welcome. ~ כך עונים לתודה.",
                "Do you agree that phones should be left at the door? >> To be honest, I'm not sure. | Mine is black. ~ שאלו לדעה, ולא על הטלפון. | It's by the door. ~ שאלו לדעה, ולא על מקום.",
                "Did you use to live here? >> Yes, until I was six. | Yes, I use it a lot. ~ use to מדבר כאן על פעם. | No, I won't. ~ השאלה היא על העבר."),
        ],
    }.Concat(Talks.ToDictionary(t => t.Key, t => t.Value.SelectMany(text => text.Questions.Select(q => (Func<Random, Question>)(r => AboutTalk(r, text.Text, q)))).ToArray()))
        .ToDictionary(k => k.Key, k => k.Value);

    private static Question AboutTalk(Random r, string talk, string line)
    {
        var parts = line.Split(" >> ");
        var choices = parts[1].Split(" | ");
        return One(r, "מקשיבים, ועונים על השאלה.", parts[0], choices[0], [.. choices.Skip(1).Select(c => c.Split(" ~ ")).Select(c => (c[0], c[1]))],
            St("כאן זה נאמר:", parts[2]), St(parts[3])) with { Heard = talk };
    }

    /// <summary>
    /// Talks and announcements, in the same form as <see cref="Texts"/>. In a conversation each line begins with who says
    /// it, "Tom: ". The name is for the written words: the two are told apart by their voices, and no question depends on it.
    /// Each conversation is between a woman and a man. The app knows the women by their names (heardParts in speaker.dart).
    /// </summary>
    internal static readonly IReadOnlyDictionary<string, EnglishText[]> Talks = new Dictionary<string, EnglishText[]>
    {
        ["en4-listen-talks"] =
        [
            new("Anna: Hi, Tom! Is this your dog?\nTom: Yes. His name is Rex.\nAnna: He is very big! How old is he?\nTom: He is three. He likes balls.\nAnna: I have a ball in my bag. Here, Rex!",
            [
                "What is the dog's name? >> Rex | Tom ~ כך קוראים לילד. | Max ~ השם הזה לא נאמר. >> His name is Rex. >> name הוא שם.",
                "How old is the dog? >> three | two ~ כדאי להקשיב למה שבא אחרי How old. | ten ~ כדאי להקשיב למה שבא אחרי How old. >> He is three. >> How old שואל על גיל, ו-three הוא שלוש.",
                "Is the dog small? >> No, he is big. | Yes, he is small. ~ כדאי להקשיב למה שבא אחרי very. | He is black. ~ צבע לא נאמר. >> He is very big! >> big הוא גדול.",
                "What does the dog like? >> balls | milk ~ חלב לא נאמר. | bags ~ בתיק יש משהו בשבילו. >> He likes balls. >> likes הוא אוהב.",
                "Where is the ball? >> in a bag | under a tree ~ עץ לא נאמר. | at home ~ בית לא נאמר. >> I have a ball in my bag. >> in my bag הוא בתיק שלי.",
            ]),
            new("Good morning, class! Today is Monday. Please open your English books. We have a new girl in our class. Her name is Lily, and she is from Canada. Lily, please sit next to Ben, near the window.",
            [
                "What day is it? >> Monday | Sunday ~ כדאי להקשיב למה שבא אחרי Today is. | Friday ~ כדאי להקשיב למה שבא אחרי Today is. >> Today is Monday. >> Monday הוא יום שני.",
                "Who is speaking? >> a teacher | a girl ~ הילדה היא זו שמדברים עליה. | a doctor ~ מדברים אל כיתה. >> Good morning, class! >> מי שאומר את זה לכיתה ומבקש לפתוח ספרים הוא המורה.",
                "Where is Lily from? >> Canada | England ~ English הוא כאן השפה שלומדים. | Israel ~ המקום הזה לא נאמר. >> she is from Canada >> from הוא מ.",
                "Which books do they need? >> English books | story books ~ כדאי להקשיב למה שבא אחרי open your. | no books ~ ביקשו לפתוח ספרים. >> Please open your English books. >> open הוא לפתוח.",
                "Where does Lily sit? >> near the window | near the door ~ דלת לא נאמרה. | next to the teacher ~ כדאי להקשיב למה שבא אחרי next to. >> please sit next to Ben, near the window >> near הוא ליד.",
            ]),
        ],
        ["en5-listen-talks"] =
        [
            new("Waiter: Hello! What would you like?\nRuth: Can I have the tomato soup, please?\nWaiter: Sorry, there is no soup today. We have pizza and salad.\nRuth: OK, a salad, please. And some orange juice.\nWaiter: No problem. Do you want bread with that?\nRuth: No, thank you.",
            [
                "Where are they? >> in a restaurant | at home ~ אחד שואל והשנייה מזמינה. | at school ~ אחד שואל והשנייה מזמינה. >> Hello! What would you like? >> כך שואלים במסעדה את מי שבא לאכול.",
                "What does she ask for first? >> soup | salad ~ את הסלט היא מבקשת אחר כך. | pizza ~ מציעים לה פיצה, והיא בוחרת דבר אחר. >> Can I have the tomato soup, please? >> Can I have הוא אפשר לקבל.",
                "Why doesn't she get it? >> There isn't any today. | It is cold. ~ זה לא נאמר. | She doesn't like it. ~ היא דווקא ביקשה אותו. >> there is no soup today >> there is no הוא אין.",
                "What does she drink? >> orange juice | water ~ מים לא נאמרו. | tomato juice ~ העגבניות היו במרק. >> And some orange juice. >> juice הוא מיץ.",
                "Does she want bread? >> No. | Yes. ~ כדאי להקשיב לתשובה האחרונה. | She asks for two. ~ מספר לא נאמר. >> No, thank you. >> No, thank you הוא לא, תודה.",
            ]),
            new("Here is the weather for today. In the morning it is cloudy and cold. Take a coat! In the afternoon there is rain, and a strong wind near the sea. Tomorrow is a better day. It is sunny and warm, so you can go to the park.",
            [
                "What is the weather like this morning? >> cloudy and cold | sunny and warm ~ כך יהיה מחר. | hot ~ המילה הזאת לא נאמרה. >> In the morning it is cloudy and cold. >> cloudy הוא מעונן.",
                "What should you take? >> a coat | a ball ~ כדור לא נאמר. | a hat ~ כובע לא נאמר. >> Take a coat! >> coat הוא מעיל.",
                "When does it rain? >> in the afternoon | in the morning ~ בבוקר מעונן וקר. | tomorrow ~ מחר שמש. >> In the afternoon there is rain >> afternoon הוא אחר הצוהריים.",
                "Where is the wind strong? >> near the sea | in the park ~ לפארק אפשר ללכת מחר. | in the town ~ עיר לא נאמרה. >> a strong wind near the sea >> sea הוא ים.",
                "When is it good to go to the park? >> tomorrow | today ~ היום קר ויורד גשם. | at night ~ לילה לא נאמר. >> Tomorrow is a better day. >> better הוא טוב יותר.",
            ]),
        ],
        ["en6-listen-talks"] =
        [
            new("Emma: Excuse me, how do I get to the library?\nMan: Go straight, and turn left at the bank.\nEmma: Is it far?\nMan: No, it's five minutes on foot. It's opposite the post office.\nEmma: Thank you! Is it open now?\nMan: I think so. It closes at six.",
            [
                "Where does she want to go? >> to the library | to the bank ~ ליד הבנק רק פונים. | to the post office ~ הדואר נמצא ממול. >> how do I get to the library? >> How do I get to הוא איך מגיעים אל.",
                "Where should she turn? >> left, at the bank | right, at the bank ~ right הוא ימינה. | left, at the library ~ לספרייה מגיעים בסוף. >> turn left at the bank >> left הוא שמאלה.",
                "How can she get there? >> by walking | by bus ~ אוטובוס לא נאמר. | by train ~ רכבת לא נאמרה. >> it's five minutes on foot >> on foot הוא ברגל.",
                "What is opposite the library? >> the post office | the bank ~ בבנק פונים שמאלה. | a school ~ בית ספר לא נאמר. >> It's opposite the post office. >> opposite הוא ממול.",
                "When does the library close? >> at six | at five ~ five הוא מספר הדקות בדרך. | at nine ~ השעה הזאת לא נאמרה. >> It closes at six. >> closes הוא נסגרת.",
            ]),
            new("Hi Jack, it's Sam. I'm at the swimming pool, and you aren't here! We said four o'clock, and it's already twenty past four. Did you forget? My phone is almost dead, so don't call me. I'm going to wait next to the big tree. Oh, and please bring an extra towel. I left mine on the bus.",
            [
                "Why is Sam calling? >> Jack isn't there. | The pool is closed. ~ זה לא נאמר. | He is ill. ~ זה לא נאמר. >> I'm at the swimming pool, and you aren't here! >> aren't here הוא לא כאן.",
                "What time did they want to meet? >> at four | at twenty past four ~ זו השעה עכשיו. | at two ~ השעה הזאת לא נאמרה. >> We said four o'clock >> We said הוא אמרנו, כלומר קבענו.",
                "Why shouldn't Jack call? >> Sam's phone is almost dead. | Sam is swimming. ~ הוא עדיין מחכה. | Sam is angry. ~ זו לא הסיבה שנאמרה. >> My phone is almost dead, so don't call me. >> so בא אחרי הסיבה: הסוללה כמעט נגמרה.",
                "Where will Sam wait? >> next to a tree | on the bus ~ באוטובוס הוא שכח משהו. | in the water ~ זה לא נאמר. >> I'm going to wait next to the big tree. >> next to הוא ליד.",
                "What did Sam lose? >> his towel | his phone ~ הטלפון אצלו, והסוללה כמעט נגמרה. | his bag ~ תיק לא נאמר. >> please bring an extra towel. I left mine on the bus. >> mine הוא שלי: המגבת שלו.",
            ]),
        ],
        ["en7-listen-talks"] =
        [
            new("Lily: I have to choose a club by Thursday, and I can't decide.\nBen: What are the choices?\nLily: Cooking or robots. Cooking is on Mondays, but my guitar lesson is then too.\nBen: So that's easy. Take robots.\nLily: But I don't know anything about robots!\nBen: Neither did I last year. They help you, and it's more fun than it sounds.\nLily: All right. I'll try one lesson, and then I'll decide.",
            [
                "What is Lily's problem? >> She can't choose a club. | She doesn't like her guitar. ~ הגיטרה היא רק סיבה אחת. | She missed a lesson. ~ זה לא נאמר. >> I have to choose a club by Thursday, and I can't decide. >> decide הוא להחליט.",
                "Why is cooking difficult for her? >> It's at the same time as guitar. | She can't cook. ~ זה לא נאמר. | It costs too much. ~ מחיר לא נאמר. >> Cooking is on Mondays, but my guitar lesson is then too. >> then הוא באותו זמן.",
                "What does Ben say about himself? >> He knew nothing about robots before. | He has never tried robots. ~ הוא היה שם בשנה שעברה. | He prefers cooking. ~ הוא ממליץ על רובוטים. >> Neither did I last year. >> Neither did I הוא גם אני לא.",
                "What does Ben think of the robots club? >> It's fun. | It's too hard. ~ הוא אומר שעוזרים שם. | It's boring. ~ כדאי להקשיב למה שבא אחרי more. >> it's more fun than it sounds >> more fun than it sounds הוא כיף יותר ממה שנשמע.",
                "What will Lily do? >> try one lesson | give up guitar ~ זה לא נאמר. | choose cooking ~ היא מסכימה עם ההצעה של Ben. >> I'll try one lesson, and then I'll decide. >> try הוא לנסות.",
            ]),
            new("Attention, please. The ten fifteen train to Haifa is going to leave from platform four, and not from platform two. It is also about ten minutes late. We are sorry about the change. Passengers with bikes should use the last car. Please don't leave your bags on the platform. Thank you, and have a pleasant journey.",
            [
                "Where would you hear this? >> at a train station | on a plane ~ כדאי להקשיב איזה כלי תחבורה נאמר. | at a bike shop ~ האופניים הם של הנוסעים. >> The ten fifteen train to Haifa >> train הוא רכבת.",
                "What has changed? >> the platform | the city ~ הרכבת עדיין נוסעת לחיפה. | the price ~ מחיר לא נאמר. >> is going to leave from platform four, and not from platform two >> not from אומר מאיפה היא כבר לא יוצאת.",
                "When will the train probably leave? >> at ten twenty-five | at ten fifteen ~ היא מאחרת. | at ten o'clock ~ היא מאחרת, ולא מקדימה. >> It is also about ten minutes late. >> עשר דקות אחרי עשר ורבע הן עשר עשרים וחמש.",
                "Who should use the last car? >> people with bikes | people with bags ~ על תיקים נאמר דבר אחר. | people who are late ~ הרכבת היא זו שמאחרת. >> Passengers with bikes should use the last car. >> car הוא כאן קרון.",
                "What shouldn't people do? >> leave their bags | bring bikes ~ לאופניים יש קרון. | wait on the platform ~ שם מחכים לרכבת. >> Please don't leave your bags on the platform. >> don't leave הוא לא להשאיר.",
            ]),
        ],
        ["en8-listen-talks"] =
        [
            new("Reporter: How long have you been a beekeeper, Ruth?\nRuth: For almost twenty years. I started with one box in my garden.\nReporter: Aren't you afraid of them?\nRuth: I used to be. Then I noticed something. When I was nervous and moved quickly, they were nervous too. When I slowed down, so did they.\nReporter: What's the hardest part of the work?\nRuth: The last few summers. It has been so dry that there aren't enough flowers.",
            [
                "What is Ruth's work? >> She keeps bees. | She sells flowers. ~ הפרחים הם האוכל של הדבורים. | She is a reporter. ~ מי ששואל הוא הכתב. >> How long have you been a beekeeper, Ruth? >> bee היא דבורה, ו-keeper הוא מי ששומר ומגדל.",
                "How did she begin? >> with one box | with twenty boxes ~ twenty הוא מספר השנים. | on a big farm ~ היא התחילה בגינה שלה. >> I started with one box in my garden. >> started הוא התחלתי.",
                "What did she learn about the bees? >> They are calm when she is calm. | They like noise. ~ רעש לא נאמר. | They sleep in summer. ~ זה לא נאמר. >> When I slowed down, so did they. >> so did they הוא וגם הן.",
                "Is she afraid of bees today? >> No, but she was in the past. | Yes, she always was. ~ I used to be אומר שזה היה פעם. | No, she never was. ~ I used to be אומר שפעם כן. >> I used to be. >> used to הוא פעם, והיום כבר לא.",
                "Why are the summers hard? >> There are few flowers. | There is too much rain. ~ dry הוא יבש. | There are too many visitors. ~ זה לא נאמר. >> It has been so dry that there aren't enough flowers. >> enough הוא מספיק.",
            ]),
            new("Welcome to the City Museum. Before we start, a few things to remember. You can take photos, but please turn off the flash, because it damages old paintings. The second floor is being repaired, so today we'll only see the first and the third. The tour takes about fifty minutes. If you get lost, don't worry. Just meet us at the blue door, where there are seats and cold water.",
            [
                "What mustn't people do? >> use a flash | take photos ~ לצלם מותר, בלי דבר אחד. | ask questions ~ זה לא נאמר. >> please turn off the flash, because it damages old paintings >> turn off הוא לכבות.",
                "Why is the flash a problem? >> It is bad for the paintings. | It is too loud. ~ פלאש הוא אור, ולא קול. | It frightens people. ~ זה לא נאמר. >> it damages old paintings >> damages הוא מזיק ל.",
                "How many floors will they see? >> two | three ~ קומה אחת סגורה. | one ~ כדאי להקשיב מה בא אחרי only see. >> today we'll only see the first and the third >> הראשונה והשלישית הן שתי קומות.",
                "Why can't they visit the second floor? >> Workers are fixing it. | It's empty. ~ זה לא נאמר. | It's too dark. ~ זה לא נאמר. >> The second floor is being repaired >> is being repaired הוא נמצאת בתיקון.",
                "What should you do if you get lost? >> go to the blue door | call the museum ~ טלפון לא נאמר. | wait on the second floor ~ הקומה הזאת סגורה. >> Just meet us at the blue door >> meet us הוא לפגוש אותנו.",
            ]),
        ],
        ["en9-listen-talks"] =
        [
            new("Maya: Did you hear? They want to cut down the old trees to make room for parking.\nAdam: I did. And honestly, people do need somewhere to park.\nMaya: Sure, but those trees are older than the school. If they're gone, it will take fifty years to get them back.\nAdam: Fair point. Couldn't they build the parking under the ground?\nMaya: It would cost more. But we could ask. There's a meeting on Tuesday, and anyone can speak.\nAdam: Then let's go. I'd rather say something than complain later.",
            [
                "What do they want to build? >> a place for cars | a new school ~ בית הספר כבר קיים. | a park ~ העצים כבר עומדים שם, ורוצים לכרות אותם. >> They want to cut down the old trees to make room for parking. >> make room for הוא לפנות מקום ל.",
                "What does Adam think at first? >> Parking is important too. | The trees are ugly. ~ זה לא נאמר. | The meeting is a waste of time. ~ הוא דווקא רוצה ללכת. >> people do need somewhere to park >> do need מדגיש: באמת צריכים.",
                "What is Maya's main reason? >> Trees take a long time to grow. | Parking is ugly. ~ זה לא נאמר. | The trees give fruit. ~ זה לא נאמר. >> it will take fifty years to get them back >> take fifty years הוא לקחת חמישים שנה.",
                "What is the problem with Adam's idea? >> It is more expensive. | It is too slow. ~ זה לא נאמר. | It is dangerous. ~ זה לא נאמר. >> It would cost more. >> cost הוא לעלות כסף.",
                "What do they decide to do? >> speak at the meeting | complain later ~ את זה הוא דווקא לא רוצה. | plant new trees ~ זה לא נאמר. >> I'd rather say something than complain later. >> would rather הוא להעדיף: מה שבא מיד אחריו הוא מה שבוחרים.",
            ]),
            new("When I was fourteen, I wrote a list of everything I was bad at. Singing was at the top. Years later a friend dragged me to a choir, and I stood at the back and moved my lips without a sound. After a month I forgot to pretend. I'm still not a great singer. But if I had waited until I was good, I would have missed the best evenings of my week. So here is my question for you tonight. What is on your list, and who wrote it?",
            [
                "What was the list about? >> things the speaker did badly | favorite songs ~ השירה הייתה ברשימה מסיבה אחרת. | friends ~ חבר מופיע רק אחר כך. >> I wrote a list of everything I was bad at >> bad at הוא לא מצליח ב.",
                "What happened in the choir at first? >> The speaker only pretended to sing. | The speaker sang very loudly. ~ without a sound הוא בלי קול. | The speaker left. ~ עבר חודש, והקול המשיך לבוא. >> moved my lips without a sound >> lips הן שפתיים: הן זזו, ולא נשמע דבר.",
                "What changed after a month? >> The speaker really sang. | The choir closed. ~ זה לא נאמר. | The friend stopped coming. ~ זה לא נאמר. >> After a month I forgot to pretend. >> pretend הוא להעמיד פנים. מי ששכח להעמיד פנים, שר באמת.",
                "Is the speaker a great singer now? >> No, and that's fine. | Yes, the best in the choir. ~ כדאי להקשיב מה בא אחרי still. | The speaker doesn't sing any more. ~ אלה עדיין הערבים הטובים של השבוע. >> I'm still not a great singer. >> still not הוא עדיין לא.",
                "What is the message? >> You don't have to be good to begin. | Only do what you're good at. ~ זה ההפך ממה שקרה בסיפור. | Lists help you remember. ~ הרשימה היא רק ההתחלה של הסיפור. >> if I had waited until I was good, I would have missed the best evenings of my week >> מי שמחכה עד שיצליח, מפסיד בינתיים.",
            ]),
        ],
    };
}
