namespace ChildTreatment.Api.Learning;

/// <summary>
/// The arena of a sports world: a game of making a shirt and a ball, and shooting the ball by hand. The same
/// shape as the nail studio (StudioDays.cs): playing is open from the first moment, and three questions of the
/// class each open a treat: the magic balls, the stadiums, and the card to keep. Help opens them too.
///
/// The words fit any ball game and any learner.
/// </summary>
public static partial class Shop
{
    public const string ArenaDayId = "arena-day";

    /// <summary>What an arena day opens, in the order of its requests.</summary>
    public static readonly IReadOnlyList<string> ArenaTreats = ["magic", "stadium", "card"];

    private static readonly Lazy<Dictionary<int, Request[]>> ArenaDays = new(() => new()
    {
        [3] =
        [
            Ask("fd-bags", "g3-times", true, Any, (q, _) =>
                ($"מכינים כדורי קסם! יש {q.Visual!.Numbers[0]} תיקים, ובכל תיק {q.Visual.Numbers[1]} כדורים. כמה כדורים ביחד?", 0, 0)),
            Ask("fd-lamps", "g3-division", true, Any, (q, _) =>
                ($"מדליקים את האצטדיון! {q.Visual!.Numbers[0]} זרקורים מחולקים שווה בשווה על {q.Visual.Numbers[1]} עמודים. כמה זרקורים על כל עמוד?", 0, 0)),
            Ask("fd-sheets", "g3-times", true, Any, (q, _) =>
                ($"מדפיסים קלפים: {q.Visual!.Numbers[0]} דפים, ובכל דף {q.Visual.Numbers[1]} קלפים. כמה קלפים ביחד?", 0, 0)),
        ],
        [4] =
        [
            Ask("fd-energy", "g4-multiply", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"טוענים כדורי קסם! בכל כדור נכנסים {n[0]} ניצוצות. כמה ניצוצות נכנסים ב-{n[1]} כדורים?", 0, 0);
            }),
            Ask("fd-seats", "g4-fraction-of-amount", true, Any, (q, _) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"ביציע {n} מושבים, ו-{taken}/{parts} מהמושבים כבר תפוסים. כמה מושבים תפוסים?", 0, 0);
            }),
            Ask("fd-gold", "g4-fraction-of-amount", true, Any, (q, _) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"בחבילה {n} קלפים, ו-{taken}/{parts} מהקלפים בצבע זהב. כמה קלפי זהב בחבילה?", 0, 0);
            }),
        ],
        [5] =
        [
            Ask("fd-bottle", "g5-fractions-operations", true, Adds, (q, _) =>
            {
                var (x, y) = TwoFractions(q);
                return ($"מכינים משקה קסם לקבוצה: {x} ליטר מים ועוד {y} ליטר מיץ. כמה ליטרים ביחד? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("fd-stands", "g5-natural-order", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"ביציע היו {n[0]} אוהדים. הגיעו {n[1]} אוטובוסים עם {n[2]} אוהדים בכל אוטובוס, ואז {n[3]} אוהדים עברו ליציע אחר. כמה אוהדים ביציע עכשיו?", 0, 0);
            }),
            Ask("fd-print", "g5-geometry-rectangle", true, Long, (q, _) =>
            {
                var n = q.Visual!.Numbers;
                return ($"מדפיסים את הקלף כפוסטר. אורך הפוסטר {n[0]} ס\"מ והרוחב {n[1]} ס\"מ. מה שטח הפוסטר בסמ\"ר?", 0, 0);
            }),
        ],
        [6] =
        [
            Ask("fd-drink", "g6-ratio-share", true, Different, (q, _) => (Drink(q), 0, 0)),
            Ask("fd-full", "g6-percent-of", true, Any, (q, _) => (FullSeats(q), 0, 0)),
            Ask("fd-album", "g6-percent-of", true, Any, (q, _) =>
            {
                var (p, n, _) = Percent(q);
                return ($"באלבום יש מקום ל-{n} קלפים, ו-{p}% מהמקומות כבר מלאים. כמה קלפים באלבום?", 0, 0);
            }),
        ],
        [7] =
        [
            Ask("fd-crates", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"הגיעו {c} כדורי קסם: {a} ארגזים מלאים ושווים, ועוד {b} כדורים בתיק. כמה כדורים בכל ארגז?", 0, 0);
            }),
            Ask("fd-lights", "g7-expressions-substitute", true, q => !Minus(q) && Substituted(q).B > 0, (q, _) =>
            {
                var (a, b, x) = Substituted(q);
                return ($"באצטדיון יש {a} זרקורים על כל עמוד, ועוד {b} זרקורים על הגג. מספר העמודים הוא x. כמה זרקורים ביחד, כשיש {x} עמודים?", 0, 0);
            }),
            Ask("fd-packs", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"באוסף {c} קלפים: {a} חבילות עם אותה כמות קלפים, ועוד {b} קלפים שהתקבלו במתנה. כמה קלפים בכל חבילה?", 0, 0);
            }),
        ],
        [8] =
        [
            Ask("fd-drink", "g8-ratio-share", true, Different, (q, _) => (Drink(q), 0, 0)),
            Ask("fd-full", "g8-percent-of", true, Any, (q, _) => (FullSeats(q), 0, 0)),
            Ask("fd-enlarge", "g8-similar-side", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"מגדילים את הקלף לפוסטר. הרוחב {n[0]} ס\"מ והאורך {n[1]} ס\"מ. בפוסטר הרוחב יהיה {n[2]} ס\"מ, והצורה תישמר. מה יהיה האורך?", 0, 0);
            }),
        ],
        [9] =
        [
            Ask("fd-charge", "g9-quadratic-representations", true,
                q => q.Ask.Math!.Contains(")² +") && Numbers(q.Ask.Math)[1] > 0, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"טוענים כדור קסם. אם עוצמת הטעינה היא x, זמן הטעינה בדקות הוא {Ltr($"(x − {n[0]})² + {n[1]}")}. באיזו עוצמה הטעינה הכי מהירה?", 0, 0);
            }),
            Ask("fd-pitch", "g9-quadratic-equations", true, Any, (q, _) =>
            {
                var (sum, product) = Roots(q);
                return ($"מסמנים מגרש מלבני. שטח המגרש {product} מ\"ר. אם מחברים את האורך ואת הרוחב, מקבלים {sum} מטרים. מה האורך של הצלע הארוכה, במטרים?", 0, 0);
            }),
            Ask("fd-chance", "g9-probability-two-events", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בחבילה {n[0]} קלפים, ומתוכם {n[1]} בצבע זהב. בוחרים קלף בלי להסתכל, מחזירים, ובוחרים שוב. מה ההסתברות לזהב בשתי הפעמים? אפשר לענות בשבר.", 0, 0);
            }),
        ],
    });

    private static string Drink(Question q)
    {
        var (a, b, total) = Ratio(q);
        return $"מכינים {total} מ\"ל של משקה קסם לקבוצה. מערבבים מיץ ומים ביחס {a}:{b}. כמה מ\"ל של מיץ שמים?";
    }

    private static string FullSeats(Question q)
    {
        var (p, n, _) = Percent(q);
        return $"באצטדיון {n} מקומות, ו-{p}% מהמקומות כבר מלאים. כמה מקומות מלאים?";
    }

    /// <summary>A day in the arena: one question for each treat. Null when the class has none.</summary>
    /// <param name="easier">Sub-topics worth coming back to, which are asked with smaller numbers.</param>
    public static ShopDay? MakeArena(
        Curriculum curriculum, LessonWorld world, int grade, Random random, IReadOnlySet<string>? easier = null) =>
        MakeTreats(curriculum, world, ArenaDays.Value, ArenaDayId, "🏆", grade, random, easier);
}
