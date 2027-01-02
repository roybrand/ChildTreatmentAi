namespace ChildTreatment.Api.Learning;

public static partial class MoreQuestions
{
    // Kinds whose sentences are put together by code from small lists. Every combination is correct English, so a
    // sub-topic has many different questions and not a handful that come back.

    private delegate (string Asked, string Right, (string, string)[] Wrong) Builder(Random r);

    private static Func<Random, Question> Filled(string rule, Builder build) => r =>
    {
        var (asked, right, wrong) = build(r);
        var parts = asked.Split(" // ");
        return One(r, parts.Length > 1 ? $"{WhichWord}\n{En(parts[0])}" : WhichWord, parts[^1], right, wrong,
            St(rule), St("המשפט המלא:", parts[^1].Replace("___", right)));
    };

    private static Func<Random, Question> Said(string rule, Builder build) => r =>
    {
        var (asked, right, wrong) = build(r);
        return One(r, $"איך אומרים באנגלית: {asked}", null, right, wrong, St(rule), St("אומרים כך:", right));
    };

    private static Func<Random, Question> Meant(string rule, Builder build) => r =>
    {
        var (asked, right, wrong) = build(r);
        return One(r, "מה המשפט אומר?", asked, right, wrong, St(rule), St($"המשפט אומר: {right}", asked));
    };

    private static Func<Random, Question> Which(string rule, Builder build) => r =>
    {
        var (_, right, wrong) = build(r);
        return One(r, "איזה משפט כתוב נכון?", null, right, wrong, St(rule), St("המשפט הנכון:", right));
    };

    private static T Any<T>(Random r, params T[] items) => items[r.Next(items.Length)];

    private static (T First, T Second) TwoOf<T>(Random r, params T[] items)
    {
        var at = r.Next(items.Length);
        return (items[at], items[(at + r.Next(1, items.Length)) % items.Length]);
    }

    /// <summary>What can be done, as in "open the window", and the same in Hebrew as an infinitive, which fits everyone.</summary>
    private static readonly (string En, string He)[] Deeds =
    [
        ("play football", "לשחק כדורגל"), ("eat an apple", "לאכול תפוח"), ("make a cake", "להכין עוגה"), ("write a letter", "לכתוב מכתב"),
        ("buy a new bag", "לקנות תיק חדש"), ("see the film", "לראות את הסרט"), ("take the bus", "לנסוע באוטובוס"), ("clean the room", "לנקות את החדר"),
        ("paint the door", "לצבוע את הדלת"), ("open the window", "לפתוח את החלון"), ("wash the car", "לשטוף את המכונית"),
        ("cook dinner", "לבשל ארוחת ערב"), ("read a book", "לקרוא ספר"),
    ];

    /// <summary>Things whose Hebrew name is masculine, so that one form of the adjective fits them all.</summary>
    private static readonly (string En, string Many, string He, string HeMany)[] Things =
    [
        ("bag", "bags", "תיק", "תיקים"), ("book", "books", "ספר", "ספרים"), ("dog", "dogs", "כלב", "כלבים"), ("house", "houses", "בית", "בתים"),
        ("ball", "balls", "כדור", "כדורים"), ("pen", "pens", "עט", "עטים"), ("chair", "chairs", "כיסא", "כיסאות"),
    ];

    private static readonly (string En, string He, string HeMany)[] Looks =
    [
        ("big", "גדול", "גדולים"), ("small", "קטן", "קטנים"), ("new", "חדש", "חדשים"), ("red", "אדום", "אדומים"), ("blue", "כחול", "כחולים"), ("white", "לבן", "לבנים"),
    ];

    private static string Low(string subject) => subject is "I" or "Dana" ? subject : char.ToLowerInvariant(subject[0]) + subject[1..];

    private static string Am(string subject, bool third) => subject == "I" ? "am" : third ? "is" : "are";

    private static Dictionary<string, Func<Random, Question>[]> EnglishMade() => new()
    {
        // ---- Grade 4 ----
        ["en4-polite"] =
        [
            Reply("קוראים מה נאמר, ושואלים: זו ברכה, שאלה, הצעה או תודה?",
                "Good morning! >> Good morning! | Good night! ~ night הוא לילה. | Goodbye! ~ כך אומרים כשהולכים.",
                "I'm sorry I'm late. >> That's OK. | Thank you. ~ לא קיבלנו כאן דבר. | I'm nine. ~ לא שאלו על גיל.",
                "Happy birthday! >> Thank you! | I'm sorry. ~ אין כאן על מה להתנצל. | Goodbye! ~ כך אומרים כשהולכים.",
                "Can I have a pen, please? >> Here you are. | I'm fine. ~ לא שאלו מה שלומנו. | Good luck! ~ כך מאחלים הצלחה.",
                "Where are you from? >> I'm from Israel. | I'm in class four. ~ השאלה היא מאיפה. | I'm Dana. ~ השאלה היא מאיפה, ולא מה השם.",
                "I have a test today. >> Good luck! | Happy birthday! ~ זה לא יום הולדת. | Good night! ~ night הוא לילה.",
                "This is my friend Tom. >> Nice to meet you, Tom. | See you, Tom! ~ כך אומרים כשהולכים. | Thank you, Tom. ~ Tom עוד לא עשה דבר."),
            Fill("אלה משפטים קבועים. כדאי לומר אותם בקול, עד שהם נשמעים טבעיים.",
                "___ are you? I'm fine, thanks. >> How | What ~ התשובה אומרת מה שלומנו. | Who ~ התשובה אומרת מה שלומנו, ולא מי אנחנו.",
                "___ is your name? >> What | How ~ בעברית אומרים איך, אבל באנגלית What. | Who ~ שואלים על שם: What.",
                "How ___ are you? I'm ten. >> old | big ~ התשובה היא גיל. | many ~ התשובה היא גיל.",
                "- Thank you! // You're ___. >> welcome | please ~ העונים לתודה אומרים You're welcome. | thank ~ thank הוא להודות.",
                "Nice to ___ you. >> meet | see you ~ you כבר כתוב אחרי המילה החסרה. | name ~ name הוא שם.",
                "See you ___! >> tomorrow | yesterday ~ yesterday הוא אתמול. | hello ~ Hello אומרים כשנפגשים."),
        ],
        ["en4-this-these"] =
        [
            Said("הזה: this. האלה: these. ההוא: that. ההם: those. אחרי אחד בא is, ואחרי כמה בא are.", r =>
            {
                var thing = Any(r, Things);
                var look = Any(r, Looks);
                var (many, far) = (r.Next(2) == 0, r.Next(2) == 0);
                var (one, several) = far ? ("That", "Those") : ("This", "These");
                string Of(bool m, string word) => $"{word} {(m ? thing.Many : thing.En)} {(m ? "are" : "is")} {look.En}.";
                var other = many ? (far ? "These" : "Those") : far ? "This" : "That";
                return (many ? $"ה{thing.HeMany} {(far ? "ההם" : "האלה")} {look.HeMany}." : $"ה{thing.He} {(far ? "ההוא" : "הזה")} {look.He}.",
                    Of(many, many ? several : one),
                    [(Of(many, many ? one : several), many ? $"{one} הוא לדבר אחד, וכאן יש כמה." : $"{several} הוא לכמה דברים, וכאן יש אחד."),
                     (Of(many, other), far ? $"{other} הוא למה שקרוב." : $"{other} הוא למה שרחוק.")]);
            }),
        ],
        ["en4-commands"] =
        [
            Meant("Don't בתחילת המשפט אומר לא לעשות. בלי Don't זו הוראה לעשות.", r =>
            {
                var (deed, other) = TwoOf(r, Deeds);
                var not = r.Next(2) == 0;
                return ($"{(not ? "Don't " + deed.En : char.ToUpperInvariant(deed.En[0]) + deed.En[1..])}, please.", $"{(not ? "לא " : "")}{deed.He}, בבקשה.",
                    [($"{(not ? "" : "לא ")}{deed.He}, בבקשה.", not ? "Don't אומר לא לעשות." : "אין כאן Don't, ולכן זו הוראה לעשות."),
                     ($"{(not ? "לא " : "")}{other.He}, בבקשה.", $"{other.He} הוא {En(other.En)}.")]);
            }),
        ],
        ["en4-plurals"] =
        [
            Filled("לרוב מוסיפים s. אחרי x, s, sh, ch מוסיפים es. אחרי one או a לא מוסיפים דבר.", r =>
            {
                var es = r.Next(2) == 0;
                var noun = es ? Any(r, "box", "bus", "dish", "class", "glass", "sandwich", "watch", "dress") : Any(r, "cat", "book", "girl", "apple", "car", "tree", "window", "friend");
                var many = noun + (es ? "es" : "s");
                if (r.Next(4) == 0)
                    return (Any(r, $"I can see one ___.", "There is only one ___ here."), noun, [(many, "one הוא אחד, ולכן אין סיומת.")]);
                return ($"{Any(r, "I can see", "There are", "We have", "They need")} {Any(r, "two", "three", "four", "five", "ten")} ___.", many,
                    [(noun, "יש יותר מאחד, ולכן צריך סיומת."), (es ? noun + "s" : noun + "es", es ? "האות האחרונה של המילה דורשת es." : "כאן מספיק s.")]);
            }),
        ],

        // ---- Grade 5 ----
        ["en5-pronouns"] =
        [
            Filled("הכינוי מחליף את השם. מי עושה: he, she, it, we, they. את מי או למי: him, her, it, us, them.", r =>
            {
                var who = Any(r, ("Dana", "she", "her", false), ("My mother", "she", "her", false), ("Tom", "he", "him", false), ("My brother", "he", "him", false),
                    ("The children", "they", "them", true), ("My friends", "they", "them", true), ("Dana and I", "we", "us", true));
                string Head(string w) => char.ToUpperInvariant(w[0]) + w[1..];
                var (is1, other) = (who.Item4 ? "are" : "is", Any(r, new[] { ("he", "him"), ("she", "her"), ("they", "them") }.Where(o => o.Item1 != who.Item2).ToArray()));
                return r.Next(2) == 0
                    ? ($"{who.Item1} {is1} {Any(r, "not at school", "not here", "out")}. ___ {is1} {Any(r, "at home", "in the park", "on the bus")}.", Head(who.Item2),
                        [(Head(who.Item3), "הכינוי בא כאן לפני הפועל, ולכן צריך את הצורה של מי שעושה."), (Head(other.Item1), $"בודקים על מי מדברים: {En(who.Item1)}.")])
                    : ($"{who.Item1} {is1} {Any(r, "here", "outside", "at the door")}. {Any(r, "I can see ___.", "Please talk to ___.", "Dad is waiting for ___.", "Look at ___.", "Can you help ___?")}", who.Item3,
                        [(who.Item2, "הכינוי בא כאן אחרי הפועל, ולכן צריך את הצורה של את מי."), (other.Item2, $"בודקים על מי מדברים: {En(who.Item1)}.")]);
            }),
        ],
        ["en5-dont-doesnt"] =
        [
            Filled("don't אחרי I, you, we, they או רבים. doesn't אחרי he, she, it או שם של אחד.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects);
                var verb = Any(r, EnglishBank.Verbs);
                var be = subject == "I" ? "am not" : third ? "isn't" : "aren't";
                return ($"{subject} ___ {verb.Base} {verb.After} {Any(r, "every day", "on Fridays")}.", third ? "doesn't" : "don't",
                    [(third ? "don't" : "doesn't", third ? "מדברים כאן על אחד או אחת, ולכן doesn't." : $"אחרי {En(subject)} בא don't."),
                     (be, $"{En(verb.Base)} הוא פועל רגיל, ולפניו באים don't או doesn't.")]);
            }),
            Filled("ה-s עוברת ל-doesn't. הפועל שאחרי don't ו-doesn't תמיד בצורת הבסיס.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects);
                var verb = Any(r, EnglishBank.Verbs);
                return ($"{subject} {(third ? "doesn't" : "don't")} ___ {verb.After}.", verb.Base,
                    [(verb.S, "אחרי don't ו-doesn't הפועל בלי s."), (verb.Ing, "אחרי don't ו-doesn't הפועל בלי ing.")]);
            }),
        ],
        ["en5-do-does"] =
        [
            Filled("שאלה בהווה: Do עם I, you, we, they או רבים. Does עם he, she, it או שם של אחד.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects.Where(s => s.Word != "I").ToArray());
                var verb = Any(r, EnglishBank.Verbs);
                return ($"___ {Low(subject)} {verb.Base} {verb.After} {Any(r, "every day", "on Fridays")}?", third ? "Does" : "Do",
                    [(third ? "Do" : "Does", third ? "שואלים כאן על אחד או אחת, ולכן Does." : $"עם {En(Low(subject))} בא Do."),
                     (third ? "Is" : "Are", $"{En(verb.Base)} הוא פועל רגיל, ולכן השאלה ב-Do או ב-Does.")]);
            }),
        ],
        ["en5-question-words"] =
        [
            Fill("קוראים קודם את התשובה, ואז בוחרים את מילת השאלה.",
                "- It's under the chair. // ___ is my shoe? >> Where | When ~ התשובה היא מקום. | Why ~ התשובה היא מקום, ולא סיבה.",
                "- On Monday. // ___ is the test? >> When | Where ~ התשובה היא יום, ולא מקום. | Who ~ התשובה היא יום, ולא אדם.",
                "- My cousin. // ___ is in this picture? >> Who | When ~ התשובה היא אדם. | Why ~ התשובה היא אדם, ולא סיבה.",
                "- Because it's cold. // ___ do you need a coat? >> Why | Where ~ Because הוא כי, והוא עונה על Why. | Who ~ Because הוא כי, והוא עונה על Why.",
                "- With a key. // ___ do you open this box? >> How | Who ~ התשובה אומרת באיזו דרך. | When ~ התשובה אומרת באיזו דרך, ולא מתי.",
                "- Some milk. // ___ is in the glass? >> What | Who ~ התשובה היא דבר, ולא אדם. | Why ~ התשובה היא דבר, ולא סיבה.",
                "- Three. // How ___ brothers do you have? >> many | old ~ שואלים כמה, ולא על גיל. | much ~ brothers אפשר לספור, ולכן many.",
                "- Ten shekels. // How ___ is this pen? >> much | many ~ על מחיר שואלים How much. | old ~ התשובה היא מחיר, ולא גיל."),
            Reply("מילת השאלה היא הרמז הראשון: Where מקום, When זמן, Who אדם, Why סיבה.",
                "Where is your school? >> Next to the park. | In the morning. ~ Where שואל על מקום. | My teacher. ~ Where שואל על מקום.",
                "When do you eat lunch? >> At one o'clock. | In the kitchen. ~ When שואל על זמן. | A sandwich. ~ When שואל על זמן, ולא מה.",
                "Who cooks dinner? >> My father. | At seven. ~ Who שואל על אדם. | Soup. ~ Who שואל על אדם, ולא מה.",
                "Why is he running? >> Because he is late. | In the street. ~ Why שואל על סיבה. | Very fast. ~ Why שואל למה, ולא איך.",
                "How do you get to the beach? >> By bus. | On Saturday. ~ How שואל באיזו דרך. | With Tom. ~ How שואל באיזו דרך, ולא עם מי.",
                "What is this? >> It's a map. | It's Dana. ~ What שואל על דבר. | It's here. ~ What שואל מה, ולא איפה.",
                "How old is your sister? >> She is six. | She is tall. ~ How old שואל על גיל. | She is fine. ~ How old שואל על גיל."),
        ],
        ["en5-prepositions"] =
        [
            Said("under = מתחת. on = על. next to = ליד. behind = מאחורי. המילה באה לפני המקום.", r =>
            {
                var thing = Any(r, ("ball", "הכדור"), ("cat", "החתול"), ("book", "הספר"), ("key", "המפתח"), ("dog", "הכלב"));
                var place = Any(r, ("table", "שולחן"), ("chair", "כיסא"), ("bed", "מיטה"), ("box", "קופסה"), ("door", "דלת"));
                var all = new[] { ("under", "מתחת ל"), ("on", "על ה"), ("next to", "ליד ה"), ("behind", "מאחורי ה") }.Where(p => place.Item1 != "door" || p.Item1 is not ("on" or "under")).ToList();
                var right = all[r.Next(all.Count)];
                string Of(string p) => $"The {thing.Item1} is {p} the {place.Item1}.";
                return ($"{thing.Item2} {right.Item2}{place.Item2}.", Of(right.Item1),
                    [.. new[] { ("under", "מתחת"), ("on", "על"), ("next to", "ליד"), ("behind", "מאחורי") }.Where(p => p.Item1 != right.Item1).OrderBy(_ => r.Next()).Take(2).Select(p => (Of(p.Item1), $"{En(p.Item1)} הוא {p.Item2}."))]);
            }),
        ],
        ["en5-adjective-place"] =
        [
            Said("התואר בא לפני הדבר, ולא מקבל s גם כשיש כמה.", r =>
            {
                var (thing, look) = (Any(r, Things), Any(r, Looks));
                return r.Next(2) == 0
                    ? ($"{thing.He} {look.He}", $"a {look.En} {thing.En}", [($"a {thing.En} {look.En}", "התואר בא לפני הדבר."), ($"{look.En} a {thing.En}", "a בא ראשון.")])
                    : ($"{thing.HeMany} {look.HeMany}", $"{look.En} {thing.Many}", [($"{thing.Many} {look.En}", "התואר בא לפני הדבר."), ($"{look.En}s {thing.Many}", "התואר לא מקבל s.")]);
            }),
        ],

        // ---- Grade 6 ----
        ["en6-frequency"] =
        [
            Which("always, often, never ודומיהן באות לפני הפועל. הפועל עצמו מתאים למי שעושה.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects);
                var verb = Any(r, EnglishBank.Verbs);
                var (often, form, not) = (Any(r, "always", "never", "usually", "often"), third ? verb.S : verb.Base, third ? verb.Base : verb.S);
                return ("", $"{subject} {often} {form} {verb.After}.",
                    [($"{subject} {form} {often} {verb.After}.", $"{often} בא לפני הפועל."),
                     ($"{subject} {often} {not} {verb.After}.", third ? "מדברים על אחד או אחת, ולכן הפועל צריך s." : $"אחרי {En(subject)} הפועל בלי s.")]);
            }),
        ],
        ["en6-connectors"] =
        [
            Fill("because לפני הסיבה. so לפני התוצאה. but לפני הפתעה או ניגוד. or בין אפשרויות.",
                "We ran home ___ it started to rain. >> because | so ~ הגשם הוא הסיבה, ולפני סיבה בא because. | or ~ אין כאן בחירה.",
                "The shop was closed, ___ we went home. >> so | because ~ ההליכה הביתה היא התוצאה. | or ~ אין כאן בחירה.",
                "I like this shirt, ___ it is too small. >> but | because ~ זה ניגוד: החולצה יפה, והיא לא במידה. | so ~ זה ניגוד, ולא תוצאה.",
                "You can have soup ___ salad, but not both. >> or | and ~ not both אומר לא את שניהם. | because ~ אין כאן סיבה.",
                "She is happy ___ she got a puppy. >> because | so ~ הגור הוא הסיבה לשמחה. | but ~ אין כאן ניגוד.",
                "My bike is old, ___ it works very well. >> but | because ~ זה מפתיע, ולכן ניגוד. | so ~ הגיל הוא לא הסיבה שהם עובדים טוב.",
                "He was thirsty, ___ he drank some water. >> so | because ~ השתייה היא התוצאה. | but ~ אין כאן ניגוד.",
                "I packed a hat ___ a towel for the beach. >> and | but ~ שני דברים זה לצד זה, בלי ניגוד. | so ~ שני דברים זה לצד זה."),
            Means("because מצביע על מה שבא אחריו: זו הסיבה. so מצביע על מה שבא אחריו: זו התוצאה.",
                "She didn't come because she was ill. >> המחלה היא הסיבה. | המחלה היא התוצאה. ~ אחרי because באה הסיבה. | היא באה אף על פי שהייתה חולה. ~ didn't come הוא לא באה.",
                "It was late, so we took a taxi. >> לקחנו מונית כי היה מאוחר. | היה מאוחר כי לקחנו מונית. ~ אחרי so באה התוצאה. | לא לקחנו מונית. ~ took הוא לקחנו.",
                "He is young, but he reads very well. >> מפתיע שהוא קורא כל כך טוב. | הוא קורא טוב כי הוא צעיר. ~ but הוא אבל, ולא כי. | הוא עוד לא קורא. ~ reads very well הוא קורא טוב מאוד.",
                "We can eat here or go home. >> יש שתי אפשרויות. | נעשה את שני הדברים. ~ or הוא או. | אי אפשר לאכול כאן. ~ We can eat here הוא אפשר לאכול כאן."),
        ],
        ["en6-some-any"] =
        [
            Filled("משפט חיובי: some. שלילה: any.", r =>
            {
                var thing = Any(r, "milk", "bread", "apples", "flowers", "water", "eggs", "money", "new books", "rice", "pens");
                var (lead, end, right) = Any(r, ("We have", ".", "some"), ("I can see", ".", "some"), ("She bought", ".", "some"),
                    ("We don't have", ".", "any"), ("She didn't buy", ".", "any"), ("He doesn't want", ".", "any"), ("They didn't find", ".", "any"));
                return ($"{lead} ___ {thing}{end}", right,
                    [(right == "some" ? "any" : "some", right == "some" ? "המשפט חיובי, ולכן some." : "יש כאן שלילה, ולכן any."),
                     ("a", "a הוא לדבר אחד שאפשר לספור.")]);
            }),
        ],
        ["en6-noun-s"] =
        [
            Said("קודם של מי, עם 's, ואחר כך הדבר. הסדר הפוך מהעברית.", r =>
            {
                var owner = Any(r, ("Dana", "דנה"), ("Tom", "תום"), ("my brother", "אחי"), ("my sister", "אחותי"), ("the teacher", "המורה"), ("my father", "אבא שלי"), ("the girl", "הילדה"));
                var thing = Any(r, ("book", "הספר"), ("bag", "התיק"), ("dog", "הכלב"), ("room", "החדר"), ("phone", "הטלפון"), ("bike", "האופניים"), ("friends", "החברים"));
                return ($"{thing.Item2} של {owner.Item2}", $"{owner.Item1}'s {thing.Item1}",
                    [($"{owner.Item1} {thing.Item1}", "חסר 's אחרי מי שזה שלו."), ($"{(thing.Item1 == "friends" ? "friends'" : thing.Item1 + "'s")} {owner.Item1}", "זה הפוך: 's בא אחרי מי שזה שלו, ולא אחרי הדבר.")]);
            }),
        ],
        ["en6-time-prepositions"] =
        [
            Filled("at לשעה. on ליום ולתאריך. in לחודש, לעונה ולשנה.", r =>
            {
                var (right, time, kind) = Any(r, ("at", "five o'clock", "זו שעה"), ("at", "half past six", "זו שעה"), ("at", "8:15", "זו שעה"), ("on", "Sunday", "זה יום"),
                    ("on", "Thursday", "זה יום"), ("on", "May 3rd", "זה תאריך"), ("on", "my birthday", "זה יום אחד מסוים"), ("in", "March", "זה חודש"), ("in", "winter", "זו עונה"), ("in", "2022", "זו שנה"), ("in", "August", "זה חודש"));
                return ($"{Any(r, "We met", "The party was", "They came home", "Dana called me", "I saw him")} ___ {time}.", right,
                    [.. new[] { "at", "on", "in" }.Where(p => p != right).Select(p => (p, $"{En(time)}: {kind}, ולכן לא {En(p)}."))]);
            }),
        ],

        // ---- Grade 7 ----
        ["en7-must"] =
        [
            Meant("must: חייבים. mustn't: אסור. can: אפשר או מותר. don't have to: לא חייבים.", r =>
            {
                var deed = Any(r, Deeds);
                var all = new[] { ("must", "חייבים"), ("mustn't", "אסור"), ("can", "מותר"), ("don't have to", "לא חייבים") };
                var right = Any(r, all);
                return ($"You {right.Item1} {deed.En}.", $"{right.Item2} {deed.He}.",
                    [.. all.Where(a => a != right).OrderBy(_ => r.Next()).Take(2).Select(a => ($"{a.Item2} {deed.He}.", $"{a.Item2} הוא {En(a.Item1)}."))]);
            }),
        ],
        ["en7-requests"] =
        [
            Said("I'd like to הוא בקשה מנומסת: הייתי רוצה. אחרי to בא הפועל בצורת הבסיס.", r =>
            {
                var deed = Any(r, Deeds);
                return ($"הייתי רוצה {deed.He}.", $"I'd like to {deed.En}.",
                    [($"I'd like {deed.En}.", "אחרי I'd like חסרה המילה to."), ($"I like to {deed.En}.", "I like הוא אוהב. הייתי רוצה הוא I'd like.")]);
            }),
            Filled("בקשה מאחרים: Could you, ואחריו הפועל בלי to. הצעה: Would you like to.", r =>
            {
                var verb = Any(r, EnglishBank.Verbs);
                return r.Next(2) == 0
                    ? ($"Could you ___ {verb.After}, please?", verb.Base, [($"to {verb.Base}", "אחרי could אין to."), (verb.Past == verb.Base ? verb.Ing : verb.Past, "אחרי could בא הבסיס.")])
                    : ($"Would you like ___ {verb.After} with us?", $"to {verb.Base}", [(verb.Base, "אחרי would you like צריך גם to."), (verb.Ing, "אחרי would you like בא to והבסיס.")]);
            }),
        ],
        ["en7-stative"] =
        [
            Filled("know, need, like, want, understand, remember, believe לא מקבלים ing, גם כשזה קורה עכשיו.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects);
                var (verb, ing, after) = Any(r, ("know", "knowing", "the answer"), ("need", "needing", "some help"), ("like", "liking", "this song"), ("want", "wanting", "some water"),
                    ("understand", "understanding", "the question"), ("remember", "remembering", "that day"), ("believe", "believing", "this story"));
                return ($"{subject} ___ {after}{Any(r, " now", "")}.", third ? verb + "s" : verb,
                    [($"{Am(subject, third)} {ing}", $"{En(verb)} לא מקבל ing."), (third ? verb : verb + "s", third ? "מדברים על אחד או אחת, ולכן צריך s." : $"אחרי {En(subject)} הפועל בלי s.")]);
            }),
        ],
        ["en7-time-order"] =
        [
            Filled("before לפני מה שקרה אחר כך. after לפני מה שקרה קודם.", r =>
            {
                var (one, two) = TwoOf(r, EnglishBank.Verbs);
                var who = Any(r, "We", "They", "She", "He");
                string Of(string w, string past, string after) => $"{w} {past} {after}";
                var (first, second) = (Of(who, one.Past, one.After), Of(who, two.Past, two.After));
                var before = r.Next(2) == 0;
                return ($"1. {first}. 2. {second}. // {(before ? first : second)} ___ {Low(before ? second : first)}.", before ? "before" : "after",
                    [(before ? "after" : "before", $"קודם קרה: {En(first)}."), ("because", "כאן כתוב סדר, ולא סיבה.")]);
            }),
        ],
        ["en7-should"] =
        [
            Meant("should: כדאי. shouldn't: לא כדאי. must: חייבים, וזה חזק יותר מעצה.", r =>
            {
                var deed = Any(r, Deeds);
                var all = new[] { ("should", "כדאי"), ("shouldn't", "לא כדאי"), ("must", "חייבים") };
                var right = Any(r, all);
                return ($"We {right.Item1} {deed.En}.", $"{right.Item2} לנו {deed.He}.".Replace("חייבים לנו", "אנחנו חייבים"),
                    [.. all.Where(a => a != right).Select(a => ($"{a.Item2} לנו {deed.He}.".Replace("חייבים לנו", "אנחנו חייבים"), $"{a.Item2} הוא {En(a.Item1)}."))]);
            }),
        ],

        // ---- Grade 8 ----
        ["en8-while-when"] =
        [
            Filled("מה שכבר היה באמצע: was או were ו-ing. מה שקטע אותו: Past Simple.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects);
                var verb = Any(r, EnglishBank.Verbs);
                var be = third || subject == "I" ? "was" : "were";
                return ($"{subject} ___ {verb.After} when {Any(r, "the phone rang", "the lights went out", "the rain started", "the teacher came in", "we heard a noise")}.", $"{be} {verb.Ing}",
                    [($"{Am(subject, third)} {verb.Ing}", "זה היה בעבר, ולכן was או were."), ($"{(be == "was" ? "were" : "was")} {verb.Ing}", $"אחרי {En(subject)} בא {En(be)}.")]);
            }),
            Filled("הפעולה הקצרה, זו שקרתה באמצע, היא ב-Past Simple.", r =>
            {
                var (right, has, now, rest) = Any(r, ("rang", "has rung", "rings", "The phone ___"), ("arrived", "has arrived", "arrives", "Dana ___"), ("fell", "has fallen", "falls", "A book ___"),
                    ("stopped", "has stopped", "stops", "The music ___"), ("broke", "has broken", "breaks", "The glass ___"), ("went", "has gone", "goes", "The light ___ out"));
                var verb = Any(r, EnglishBank.Verbs);
                var who = Any(r, "we", "they", "the children");
                return ($"{rest} while {who} were {verb.Ing} {verb.After}.", right, [(has, "were הוא עבר, ולכן הפעולה הקצרה היא ב-Past Simple, בלי has."), (now, "were הוא עבר, ולכן כל המשפט בעבר.")]);
            }),
        ],
        ["en8-for-since"] =
        [
            Filled("for לפני אורך של זמן. since לפני הרגע שבו זה התחיל.", r =>
            {
                var (length, time) = Any(r, (true, "two years"), (true, "ten minutes"), (true, "three weeks"), (true, "a long time"), (true, "six months"),
                    (false, "Monday"), (false, "2018"), (false, "last summer"), (false, "nine o'clock"), (false, "the beginning of the year"), (false, "yesterday"));
                return ($"{Any(r, "We have been here", "She has been ill", "They have waited", "I have had this bag", "He has worked here", "Dana has been in the team")} ___ {time}.", length ? "for" : "since",
                    [(length ? "since" : "for", length ? $"{En(time)} הוא אורך של זמן." : $"{En(time)} הוא הרגע שבו זה התחיל."), ("at", "at עונה על השאלה מתי, וכאן כתוב כמה זמן או ממתי.")]);
            }),
        ],
        ["en8-arrangements"] =
        [
            Filled("תוכנית שכבר נקבעה: am, is או are ו-ing. מילת הזמן אומרת שזה בעתיד.", r =>
            {
                var (subject, third, _) = Any(r, EnglishBank.Subjects);
                var verb = Any(r, EnglishBank.Verbs);
                var be = Am(subject, third);
                return ($"{subject} ___ {verb.After} {Any(r, "tomorrow evening", "on Friday", "this weekend", "next Sunday")}.", $"{be} {verb.Ing}",
                    [(verb.Ing, $"חסרה המילה {En(be)}."), ($"{(be == "is" ? "are" : "is")} {verb.Ing}", $"אחרי {En(subject)} בא {En(be)}.")]);
            }),
        ],
        ["en8-relative"] =
        [
            Filled("אדם: who. דבר: which או that. מקום: where.", r =>
            {
                var start = Any(r, "This is the", "I remember the", "She is talking about the");
                return r.Next(3) switch
                {
                    0 => ($"{start} {Any(r, "man", "woman", "boy", "girl", "teacher")} ___ {Any(r, "helped me", "found my keys", "lives next door", "won the race")}.", "who",
                        [("which", "which הוא לדברים, וכאן מדובר באדם."), ("where", "where הוא למקום, וכאן מדובר באדם.")]),
                    1 => ($"{start} {Any(r, "book", "bag", "phone", "film", "song")} ___ {Any(r, "I love", "Tom told me about", "everyone likes")}.", "which",
                        [("who", "who הוא לאנשים, וכאן מדובר בדבר."), ("where", "where הוא למקום, וכאן מדובר בדבר.")]),
                    _ => ($"{start} {Any(r, "park", "house", "shop", "school", "street")} ___ {Any(r, "we met", "I lost my keys", "the children play football", "Dana saw him")}.", "where",
                        [("who", "who הוא לאנשים, וכאן מדובר במקום."), ("which", "זה קרה במקום הזה, ולכן where.")]),
                };
            }),
        ],

        // ---- Grade 9 ----
        ["en9-timetable"] =
        [
            Filled("לוח זמנים קבוע נאמר ב-Present Simple, גם כשהזמן הוא מחר.", r =>
            {
                var (thing, verb, past) = Any(r, ("train", "leave", "left"), ("film", "start", "started"), ("lesson", "begin", "began"), ("museum", "open", "opened"), ("bus", "arrive", "arrived"),
                    ("plane", "land", "landed"), ("concert", "end", "ended"), ("bank", "close", "closed"));
                var many = r.Next(3) == 0 && thing is "train" or "lesson" or "bus";
                return ($"The {(many ? thing == "bus" ? "buses" : thing + "s" : thing)} ___ at {Any(r, "8:15", "nine", "half past six", "noon")} {Any(r, "tomorrow", "next Sunday", "next Friday")}.",
                    many ? verb : verb + "s", [(many ? verb + "s" : verb, many ? "יש כאן כמה, ולכן בלי s." : "מדובר בדבר אחד, ולכן צריך s."), (past, "זה עוד לא קרה, ולכן לא עבר.")]);
            }),
        ],
        ["en9-if-when"] =
        [
            Fill("if: אולי כן ואולי לא. when: בטוח שזה יקרה. unless: אלא אם.",
                "___ I grow up, I want to be a pilot. >> When | If ~ להתבגר זה דבר שבטוח יקרה. | Unless ~ Unless הוא אלא אם.",
                "You can't go in ___ you have a ticket. >> unless | if ~ עם if יוצא שאסור להיכנס דווקא עם כרטיס. | because ~ כרטיס הוא לא סיבה לא להיכנס.",
                "___ it rains, we'll play inside. >> If | Unless ~ בגשם נשארים בפנים. Unless אומר את ההפך. | Because ~ זה עוד לא קרה.",
                "We'll miss the bus ___ we hurry. >> unless | if ~ מי שממהר דווקא מספיק. | because ~ המהירות היא לא הסיבה לאיחור.",
                "___ the sun goes down, it gets dark. >> When | Unless ~ כשהשמש שוקעת דווקא נהיה חשוך. | But ~ But הוא אבל.",
                "I'll lend you my book ___ you promise to give it back. >> if | unless ~ unless אומר: אלא אם מבטיחים, וזה ההפך. | but ~ יש כאן תנאי, ולא ניגוד."),
            Fill("אחרי if, when ו-unless אין will, גם כשמדברים על העתיד.",
                "I'll call you when I ___ home. >> get | will get ~ אחרי when אין will. | got ~ זה עוד לא קרה.",
                "We can't start unless Tom ___. >> comes | will come ~ אחרי unless אין will. | come ~ Tom הוא he, ולכן צריך s.",
                "If you ___ the red button, the machine stops. >> press | will press ~ אחרי If אין will. | presses ~ אחרי you אין s.",
                "When the film ___, we'll go for a walk. >> ends | will end ~ אחרי When אין will. | end ~ סרט אחד, ולכן צריך s.",
                "If water ___ very cold, it turns into ice. >> gets | will get ~ אחרי If אין will. | get ~ water הוא it, ולכן צריך s.",
                "Don't open the door unless you ___ who it is. >> know | will know ~ אחרי unless אין will. | knew ~ זו הוראה להווה."),
        ],
        ["en9-all-tenses"] =
        [
            Filled("מוצאים את מילת הזמן: היא קובעת את הצורה.", r =>
            {
                var verb = Any(r, EnglishBank.Verbs.Where(v => v.Past != v.Base).ToArray());
                var who = Any(r, "She", "He", "Dana", "My brother");
                return r.Next(5) switch
                {
                    0 => ($"{who} ___ {verb.After} {Any(r, "every week", "every summer")}.", verb.S, [(verb.Ing, "בלי is אין ing, ומה שחוזר שוב ושוב הוא ב-Present Simple."), (verb.Base, "מדברים על אחד או אחת, ולכן צריך s.")]),
                    1 => ($"Look! {who} ___ {verb.After} right now.", $"is {verb.Ing}", [(verb.S, "right now הוא ממש עכשיו, ולכן is ו-ing."), (verb.Past, "right now הוא עכשיו, ולא עבר.")]),
                    2 => ($"{who} ___ {verb.After} {Any(r, "two days ago", "last week", "yesterday")}.", verb.Past, [($"has {verb.Participle}", "הזמן הזה כבר נגמר, ולכן Past Simple."), (verb.S, "זה היה בעבר.")]),
                    3 => ($"I hope {(who is "Dana" ? who : Low(who))} ___ {verb.After} next month.", $"will {verb.Base}", [(verb.Past, "next month הוא עתיד."), ($"has {verb.Participle}", "next month הוא עתיד.")]),
                    _ => ($"{who} has already ___ {verb.After}.", verb.Participle, [(verb.Base, "אחרי has באה הצורה השלישית."), (verb.Ing, "אחרי has באה הצורה השלישית.")]),
                };
            }),
        ],
    };
}
