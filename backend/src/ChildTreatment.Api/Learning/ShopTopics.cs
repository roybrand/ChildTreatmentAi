using System.Text.RegularExpressions;

namespace ChildTreatment.Api.Learning;

/// <summary>A topic a learner can choose for a day in the shop.</summary>
/// <param name="Id">Its topic in the curriculum file, or the first of the topics it joins.</param>
/// <param name="Title">What it is called in class, in short.</param>
/// <param name="InShop">What it does in the shop.</param>
public sealed record ShopTopic(string Id, string Symbol, string Title, string InShop);

/// <summary>The topics open to a learner's class. Empty for a class whose topics are not written yet.</summary>
/// <param name="Stories">Days that act out one kind of story with small numbers. They belong to no class.</param>
public sealed record ShopTopics(
    int Grade, string GradeName, IReadOnlyList<ShopTopic> Topics, IReadOnlyList<ShopTopic>? Stories = null);

/// <summary>
/// A day on one topic: five requests in a fixed order, from first meeting to a new situation. The first is
/// easy; the first three also show how the request is written in class, and the last two do not, so the
/// learner moves from reading the mathematics to finding it in a situation.
///
/// A topic is here only when a shop asks its questions honestly. Angles and proofs are not: a customer who
/// needs a proof would be a story glued onto an exercise. They stay in the class tree.
/// </summary>
public static partial class Shop
{
    /// <summary>How many of a topic day's requests show how they are written in class.</summary>
    public const int WrittenUntil = 3;

    private sealed record TopicDay(int Grade, ShopTopic Topic, Request[] Requests);

    private static Request Ask(
        string kind, string subtopic, bool byHelper, Func<Question, bool> fits,
        Func<Question, string, (string Says, int Carry, int Paid)> tell) =>
        new(kind, subtopic, subtopic[1] - '0', byHelper, false,
            // "1 שקלים" is not Hebrew, so a question that would say it is passed over.
            q => fits(q) && !OneOfMany().IsMatch(tell(q, "").Says), (q, thing, _) => tell(q, thing));

    [GeneratedRegex(@"(?<![0-9/:.])1 \p{L}")]
    private static partial Regex OneOfMany();

    private static bool Any(Question q) => true;
    private static bool Minus(Question q) => q.Ask.Math!.Contains('−');
    /// <summary>What is called the length is not the shorter side.</summary>
    private static bool Long(Question q) => q.Visual!.Numbers[0] >= q.Visual.Numbers[1];
    private static bool BoxLong(Question q) => Numbers(q.Ask.Text) is var n && n[0] >= n[1];

    private static Request Pennant(string subtopic) => Ask("sh-pennant", subtopic, true, Any, (q, _) =>
    {
        var n = q.Visual!.Numbers;
        return ($"תולים דגלון משולש בחלון. צלע הדגלון {n[0]} ס\"מ, והגובה לצלע הזאת {n[1]} ס\"מ. מה שטח הדגלון בסמ\"ר?", 0, 0);
    });
    private static Request HalfSheet(string subtopic) => Ask("sh-half", subtopic, false, Long, (q, _) =>
    {
        var n = q.Visual!.Numbers;
        return ($"גוזרים נייר זהב מלבני לאורך האלכסון, לשני משולשים שווים. אורך הנייר {n[0]} ס\"מ והרוחב {n[1]} ס\"מ. מה השטח של כל משולש בסמ\"ר?", 1, 0);
    });

    // Where each kind of question keeps its numbers.
    private static (int A, int B, int X) Substituted(Question q) =>
        (Numbers(q.Ask.Math)[0], Numbers(q.Ask.Math)[1], Numbers(q.Ask.Text)[0]);
    private static (int A, int B, int C) Equation(Question q) => (q.Game!.Numbers[0], q.Game.Numbers[1], q.Game.Numbers[2]);
    private static (int A, int B, int C, int D) BothSides(Question q)
    {
        var n = Numbers(q.Ask.Math);
        return (n[0], n[1], n[2], n[3]);
    }
    /// <summary>How many times a power multiplies its base, read from its own step, where it is a plain number.</summary>
    private static int Exponent(Question q) => Numbers(q.Steps[0].Text)[1];

    // Made on first use: it borrows the gift from the other file of this class, which must be ready by then.
    private static readonly Lazy<TopicDay[]> Days = new(() => [.. ClassesThreeToSix(), .. ClassSeven(), .. ClassesEightAndNine()]);

    private static TopicDay[] ClassSeven() =>
    [
        new(7, new("g7-expressions", "🏷️", "ביטויים עם x", "מחירים שמשתנים לפי הכמות"),
        [
            Ask("ex-rule", "g7-expressions-substitute", false, q => !Minus(q) && Substituted(q).B > 0, (q, thing) =>
            {
                var (a, b, x) = Substituted(q);
                return ($"כל יחידה של {thing} עולה {a} שקלים, והאריזה עולה {b} שקלים. מספר היחידות הוא x. כמה לשלם על {x} יחידות?", x, a * x + b);
            }),
            Ask("ex-tower", "g7-expressions-variables", true, Any, (q, thing) =>
            {
                var (n, row) = (Numbers(q.Ask.Math), Numbers(q.Ask.Text)[0]);
                return ($"בונים מגדל תצוגה. בשורה מספר {N} עומדים {Ltr($"{n[0]}·n + {n[1]}")} כאלה {thing}. כמה עומדים בשורה מספר {row}?", 0, 0);
            }),
            Ask("ex-collect", "g7-expressions-like-terms", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"כל יחידה של {thing} עולה x שקלים. בבוקר נמכרו {n[0]}, אחר הצהריים נמכרו {n[1]}, ו-{n[2]} הוחזרו. ההכנסה בשקלים היא \u2066__·x\u2069. איזה מספר חסר?", 0, 0);
            }),
            Ask("ex-coupon", "g7-expressions-substitute", false, q => Minus(q) && Whole(q.Answer) > 0, (q, thing) =>
            {
                var (a, b, x) = Substituted(q);
                return ($"אפשר {x} כאלה {thing}? כל יחידה עולה {a} שקלים, ויש לי קופון של {b} שקלים הנחה על הכול. כמה לשלם?", x, a * x - b);
            }),
            Ask("ex-stock", "g7-expressions-variables", false, Any, (q, thing) =>
            {
                var (n, days) = (Numbers(q.Ask.Math), Numbers(q.Ask.Text)[0]);
                return ($"במחסן כבר יש {n[1]} כאלה {thing}, ובכל יום מגיעים עוד {n[0]}. כמה יהיו במחסן אחרי {days} ימים?", 0, 0);
            }),
        ]),
        new(7, new("g7-arithmetic", "🧮", "סדר פעולות, חזקות ושורשים", "הקופה, הארגזים והמדבקות"),
        [
            Ask("ar-till", "g7-arithmetic-laws", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בקופה היו {n[0]} שקלים. נכנסו {n[1]} הזמנות של {n[2]} שקלים, ויצאו {n[3]} שקלים על חומרים. כמה שקלים בקופה עכשיו?", 0, 0);
            }),
            Ask("ar-crate", "g7-arithmetic-powers", true, q => Exponent(q) == 3, (q, thing) =>
            {
                var b = Numbers(q.Ask.Math)[0];
                return ($"בארגז יש {b} שכבות, בכל שכבה {b} שורות, ובכל שורה {b} כאלה {thing}. כמה יש בארגז?", 0, 0);
            }),
            Ask("ar-sticker", "g7-arithmetic-roots", false, Any, (q, thing) =>
                ($"אפשר מדבקה ריבועית עם {thing}? המקום על הקופסה הוא {Numbers(q.Ask.Math)[0]} סמ\"ר. מה אורך הצלע של המדבקה בס\"מ?", 1, 0)),
            Ask("ar-shelf", "g7-arithmetic-laws", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"על המדף {n[0]} כאלה {thing}. מוסיפים {n[1]} מארזים עם {n[2]} בכל מארז, ואז נמכרים {n[3]}. כמה נשארו על המדף?", 3, 0);
            }),
            Ask("ar-boxes", "g7-arithmetic-powers", false, q => Exponent(q) == 4, (q, thing) =>
            {
                var b = Numbers(q.Ask.Math)[0];
                return ($"הזמנה גדולה: {b} ארגזים, בכל ארגז {b} קופסאות, בכל קופסה {b} שקיות, ובכל שקית {b} כאלה {thing}. כמה יש בהזמנה?", 4, 0);
            }),
        ]),
        // Rectangles, triangles, and boxes are three topics in the file. In the shop they are one kind of work.
        new(7, new("g7-rectangle-box", "📐", "מלבן, משולש ותיבה", "מדבקות, דגלונים וקופסאות"),
        [
            Ask("sh-sign", "g7-rectangle-perimeter-area", true, Long, (q, _) =>
            {
                var n = q.Visual!.Numbers;
                return ($"מכינים מדבקה מלבנית לקופסה. האורך {n[0]} ס\"מ והרוחב {n[1]} ס\"מ. מה שטח המדבקה בסמ\"ר?", 0, 0);
            }),
            Pennant("g7-areas-triangle"),
            Ask("sh-box", "g7-box-volume", false, BoxLong, (q, thing) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"אפשר קופסה ל-{thing}? האורך {n[0]} ס\"מ, הרוחב {n[1]} ס\"מ והגובה {n[2]} ס\"מ. מה נפח הקופסה בסמ\"ק?", 1, 0);
            }),
            HalfSheet("g7-areas-triangle"),
            // The day on shapes ends with the wrapping game, on a whole box.
            Gifts[^1].Request,
        ]),
        new(7, new("g7-equations", "⚖️", "משוואות", "למצוא מספר שלא כתוב על התג"),
        [
            Ask("eq-boxes", "g7-equations-solve", true, Any, (q, thing) =>
            {
                var (a, b, c) = Equation(q);
                return ($"ספרנו {c} כאלה {thing}: {a} קופסאות מלאות ושוות, ועוד {b} מחוץ לקופסאות. כמה בכל קופסה?", 0, 0);
            }),
            Ask("eq-price", "g7-equations-solve", false, Any, (q, thing) =>
            {
                var (a, b, c) = Equation(q);
                return ($"שילמתי {c} שקלים: על {a} כאלה {thing}, ועוד {b} שקלים על עטיפת מתנה. כמה עלתה כל יחידה?", a, c);
            }),
            Ask("eq-time", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"הכנת ההזמנה לקחה {c} דקות: {b} דקות לסידור השולחן, ואחר כך {a} חבילות בזמן שווה. כמה דקות לקחה כל חבילה?", 0, 0);
            }),
            Ask("eq-card", "g7-equations-solve", false, Any, (q, thing) =>
            {
                var (a, b, c) = Equation(q);
                return ($"בכרטיס המתנה שלי היו {c} שקלים. קניתי {a} כאלה {thing} באותו מחיר, ונשארו {b} שקלים. כמה עלתה כל יחידה?", a, c - b);
            }),
            Ask("eq-shelf", "g7-equations-solve", false, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"מדף באורך {c} ס\"מ. עומדות עליו {a} קופסאות ברוחב שווה, ונשארו {b} ס\"מ ריקים. מה הרוחב של כל קופסה בס\"מ?", 0, 0);
            }),
        ]),
        new(7, new("g7-signed", "🌡️", "מספרים שליליים", "קירור, חובות וירידות"),
        [
            Ask("sg-cooler", "g7-signed-add", false, q => q.Ask.Math!.Contains('+'), (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"המשלוח של {thing} הגיע בארגז קירור, בטמפרטורה של {n[0]} מעלות מתחת לאפס. בחנות היא עלתה ב-{n[1]} מעלות. מה הטמפרטורה עכשיו?", 0, 0);
            }),
            Ask("sg-drop", "g7-signed-multiply", true, q => Whole(q.Answer) < 0, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בחשבון החנות יורדים {n[0]} שקלים בכל יום. מה השינוי בחשבון אחרי {n[1]} ימים? ירידה כותבים עם מינוס.", 0, 0);
            }),
            Ask("sg-debt", "g7-signed-add", true, q => q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"לחנות היה חוב של {n[0]} שקלים, ונכנסו {n[1]} שקלים. כמה בחשבון עכשיו? חוב כותבים עם מינוס.", 0, 0);
            }),
            Ask("sg-gap", "g7-signed-add", false, q => !q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בחנות {n[0]} מעלות, ובארגז הקירור {n[1]} מעלות מתחת לאפס. בכמה מעלות חם יותר בחנות?", 0, 0);
            }),
            Ask("sg-cancel", "g7-signed-add", false, q => !q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"אחרי שנרשם חוב בטעות, נשארו בחשבון {n[0]} שקלים. מבטלים את החוב, שהיה {n[1]} שקלים. כמה בחשבון עכשיו?", 0, 0);
            }),
        ]),
        new(7, new("g7-functions", "📈", "פונקציות", "מחיר לפי כלל"),
        [
            Ask("fn-delivery", "g7-functions-representations", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"מחיר המשלוח נקבע לפי כלל: מכפילים את מספר החבילות ב-{n[0]} ומוסיפים {n[1]}. כמה עולה משלוח של {n[2]} חבילות?", 0, 0);
            }),
            Ask("fn-weeks", "g7-expressions-variables", true, Any, (q, thing) =>
            {
                var (n, week) = (Numbers(q.Ask.Math), Numbers(q.Ask.Text)[0]);
                return ($"המכירות של {thing} גדלות לפי כלל. בשבוע מספר {N} נמכרים {Ltr($"{n[0]}·n + {n[1]}")}. כמה יימכרו בשבוע מספר {week}?", 0, 0);
            }),
            Ask("fn-stand", "g7-functions-representations", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"דוכן ביריד עולה {n[1]} שקלים קבועים, ועוד {n[0]} שקלים לכל שעה. כמה עולה הדוכן ל-{n[2]} שעות?", 0, 0);
            }),
            // The rule the other way round: from what came out to what went in.
            Ask("fn-back", "g7-equations-solve", false, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"הדוכן שלי עלה {b} שקלים קבועים, ועוד {a} שקלים לכל שעה. שילמתי {c} שקלים. לכמה שעות?", 0, 0);
            }),
            // Two rules that give the same price.
            Ask("fn-same", "g7-equations-both-sides", false, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"הדוכן הקטן: {b} שקלים קבועים ועוד {a} לכל שעה. הדוכן הגדול: {d} שקלים קבועים ועוד {c} לכל שעה. לכמה שעות המחיר שלהם שווה?", 0, 0);
            }),
        ]),
        new(7, new("g7-equations-2", "🤝", "משוואות עם x בשני הצדדים", "מתי שתי הצעות שוות"),
        [
            Ask("tw-price", "g7-equations-solve", false, Any, (q, thing) =>
            {
                var (a, b, c) = Equation(q);
                return ($"שילמתי {c} שקלים: על {a} כאלה {thing}, ועוד {b} שקלים על משלוח. כמה עלתה כל יחידה?", a, c);
            }),
            Ask("tw-balance", "g7-equations-both-sides", true, q => BothSides(q).C > 1, (q, thing) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"המאזניים ישרים. מצד ימין {a} קופסאות שוות ועוד {b} כאלה {thing}. מצד שמאל {c} קופסאות כאלה ועוד {d} {thing}. כמה בכל קופסה?", 0, 0);
            }),
            Ask("tw-suppliers", "g7-equations-both-sides", true, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"ספק ראשון: {a} שקלים ליחידה ועוד {b} על משלוח. ספק שני: {c} שקלים ליחידה ועוד {d} על משלוח. לכמה יחידות המחיר של שני הספקים שווה?", 0, 0);
            }),
            Ask("tw-savings", "g7-equations-both-sides", false, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"בקופה הכחולה {b} שקלים, ובכל יום נכנסים אליה {a}. בקופה הירוקה {d} שקלים, ובכל יום נכנסים אליה {c}. אחרי כמה ימים יש בשתיהן אותו סכום?", 0, 0);
            }),
            Ask("tw-shelves", "g7-equations-both-sides", false, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"שני מדפים באותו אורך, וקופסאות ברוחב שווה. על העליון {a} קופסאות ונשארו {b} ס\"מ. על התחתון {c} קופסאות ונשארו {d} ס\"מ. מה הרוחב של כל קופסה בס\"מ?", 0, 0);
            }),
        ]),
    ];

    /// <summary>The topics a class can choose from.</summary>
    public static ShopTopics TopicsFor(Curriculum curriculum, int grade) => new(
        grade,
        curriculum.File.Grades.FirstOrDefault(g => g.Grade == grade)?.Name ?? "",
        [.. Days.Value.Where(d => d.Grade == grade).Select(d => d.Topic)],
        [.. StoryDays.Value.Select(d => d.Topic)]);

    /// <summary>A day on one topic.</summary>
    /// <param name="easier">The sub-topics that have not gone well lately. Their questions come with smaller
    /// numbers, without saying so.</param>
    /// <param name="surprises">Whether a special guest may come in the middle of the day, as about half the time.</param>
    /// <returns>Null when there is no such topic.</returns>
    public static ShopDay? MakeTopic(
        Curriculum curriculum, LessonWorld world, IReadOnlyList<ShopProduct> products, string topicId, Random random,
        IReadOnlySet<string>? easier = null, bool surprises = false)
    {
        if (Days.Value.FirstOrDefault(d => d.Topic.Id == topicId) is not { } day)
            return null;

        ShopSurprise? surprise = null;
        var guests = Enumerable.Range(1, day.Requests.Length - 2).Where(i => !day.Requests[i].ByHelper).ToList();
        if (surprises && guests.Count > 0 && random.Next(2) == 0)
            surprise = new ShopSurprise("vip", VipSays, [guests[random.Next(guests.Count)]]);

        var customers = Serve(curriculum, products, day.Requests, null, surprise, random,
            easy: (request, i) => i == 0 || (easier?.Contains(request.SubtopicId) ?? false));
        return new ShopDay(DayId, world.World, products, WithWritten(customers), surprise);
    }

    /// <summary>The first requests of a topic day also show how they are written in class.</summary>
    private static IReadOnlyList<ShopCustomer> WithWritten(List<ShopCustomer> customers) =>
        [.. customers.Select((c, i) => i < WrittenUntil ? c with { Written = c.Question.Math } : c)];
}
