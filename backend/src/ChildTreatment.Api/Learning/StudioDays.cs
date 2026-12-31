namespace ChildTreatment.Api.Learning;

/// <summary>
/// The nail-art studio of a beauty world: a game of making something beautiful by hand. The learner paints,
/// and three questions of their class each open the next treat: the polishes that glow, the box of gems, and
/// the photo studio. See docs/SHOP_NEXT.md.
///
/// The questions are the same ones, made and checked the same way, and are about what is done in the studio.
/// Help opens the treat too, so nobody is kept outside: a treat is never a prize for being right.
/// </summary>
public static partial class Shop
{
    public const string StudioDayId = "studio-day";

    /// <summary>What a studio day opens, in the order of its requests.</summary>
    public static readonly IReadOnlyList<string> Treats = ["polish", "gems", "photo"];

    private static readonly Lazy<Dictionary<int, Request[]>> StudioDays = new(() => new()
    {
        [3] =
        [
            Ask("st-drops", "g3-times", true, Any, (q, _) =>
                ($"מכינים לק קסם! ממלאים {q.Visual!.Numbers[0]} בקבוקים, ובכל בקבוק שמים {q.Visual.Numbers[1]} כפיות נצנצים. כמה כפיות נצנצים ביחד?", 0, 0)),
            Ask("st-gems", "g3-division", true, q => q.Visual!.Numbers[1] <= 10, (q, _) =>
                ($"בקופסה יש {q.Visual!.Numbers[0]} אבנים נוצצות. מחלקים שווה בשווה ל-{q.Visual.Numbers[1]} ציפורניים. כמה אבנים על כל ציפורן?", 0, 0)),
            Ask("st-lights", "g3-times", true, Any, (q, _) =>
                ($"מדליקים את האורות בפינת הצילום: {q.Visual!.Numbers[0]} שורות, ובכל שורה {q.Visual.Numbers[1]} מנורות. כמה מנורות ביחד?", 0, 0)),
        ],
        [4] =
        [
            Ask("st-bottles", "g4-multiply", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"מכינים לק קסם! ממלאים {n[1]} בקבוקים, ובכל בקבוק נכנסים {n[0]} מ\"ל. כמה מ\"ל ביחד?", 0, 0);
            }),
            Ask("st-stars", "g4-fraction-of-amount", true, Any, (q, _) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"בקופסה יש {n} אבנים נוצצות, ו-{taken}/{parts} מהכמות בצורת כוכב. כמה כוכבים בקופסה?", 0, 0);
            }),
            Ask("st-battery", "g4-fraction-of-amount", true, Any, (q, _) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"הסוללה של המצלמה מספיקה ל-{n} תמונות. כבר צילמו {taken}/{parts} מהכמות. כמה תמונות צילמו?", 0, 0);
            }),
        ],
        [5] =
        [
            Ask("st-mix", "g5-fractions-operations", true, Adds, (q, _) =>
            {
                var (x, y) = TwoFractions(q);
                return ($"מכינים לק קסם! מערבבים {x} כפית של אבקת כסף ועוד {y} כפית של נצנצים. כמה כפיות ביחד? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("st-box", "g5-natural-order", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בקופסת האבנים היו {n[0]}. מוסיפים {n[1]} שקיות עם {n[2]} אבנים בכל שקית, ואז {n[3]} אבנים עוברות לקופסה אחרת. כמה אבנים נשארות?", 0, 0);
            }),
            Ask("st-print", "g5-geometry-rectangle", true, Long, (q, _) =>
            {
                var n = q.Visual!.Numbers;
                return ($"מדפיסים תמונה של הציפורניים. אורך התמונה {n[0]} ס\"מ והרוחב {n[1]} ס\"מ. מה שטח התמונה בסמ\"ר?", 0, 0);
            }),
        ],
        [6] =
        [
            Ask("st-shade", "g6-ratio-share", true, Different, (q, _) => (Shade(q), 0, 0)),
            Ask("st-percent", "g6-percent-of", true, Any, (q, _) => (Hearts(q), 0, 0)),
            Ask("st-likes", "g6-percent-of", true, Any, (q, _) =>
            {
                var (p, n, _) = Percent(q);
                return ($"בקיר של הסטודיו יש מקום ל-{n} תמונות, ו-{p}% מהמקומות כבר מלאים. כמה תמונות על הקיר?", 0, 0);
            }),
        ],
        [7] =
        [
            Ask("st-equation", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"הכנו {c} מ\"ל של לק קסם: {a} בקבוקים מלאים ושווים, ועוד {b} מ\"ל בקערית. כמה מ\"ל בכל בקבוק?", 0, 0);
            }),
            Ask("st-rule", "g7-expressions-substitute", true, q => !Minus(q) && Substituted(q).B > 0, (q, _) =>
            {
                var (a, b, x) = Substituted(q);
                return ($"על כל ציפורן שמים {a} אבנים, ועל הטבעת {b} אבנים. מספר הציפורניים הוא x. כמה אבנים ביחד, כשיש {x} ציפורניים?", 0, 0);
            }),
            Ask("st-album", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"באלבום {c} תמונות: {a} עמודים עם אותה כמות תמונות, ועוד {b} תמונות על הכריכה. כמה תמונות בכל עמוד?", 0, 0);
            }),
        ],
        [8] =
        [
            Ask("st-shade", "g8-ratio-share", true, Different, (q, _) => (Shade(q), 0, 0)),
            Ask("st-percent", "g8-percent-of", true, Any, (q, _) => (Hearts(q), 0, 0)),
            Ask("st-enlarge", "g8-similar-side", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"מגדילים את התמונה של הציפורניים לפוסטר. הרוחב {n[0]} ס\"מ והאורך {n[1]} ס\"מ. בפוסטר הרוחב יהיה {n[2]} ס\"מ, והצורה תישמר. מה יהיה האורך?", 0, 0);
            }),
        ],
        [9] =
        [
            Ask("st-dry", "g9-quadratic-representations", true,
                q => q.Ask.Math!.Contains(")² +") && Numbers(q.Ask.Math)[1] > 0, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"זמן הייבוש של לק קסם תלוי במספר הטיפות של חומר הברק. אם שמים x טיפות, הזמן בדקות הוא {Ltr($"(x − {n[0]})² + {n[1]}")}. עם כמה טיפות הלק מתייבש הכי מהר?", 0, 0);
            }),
            Ask("st-chance", "g9-probability-two-events", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בקופסה {n[0]} אבנים, ומתוכן {n[1]} בצורת לב. בוחרים אבן בלי להסתכל, מחזירים, ובוחרים שוב. מה ההסתברות ללב בשתי הפעמים? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("st-frame", "g9-quadratic-equations", true, Any, (q, _) =>
            {
                var (sum, product) = Roots(q);
                return ($"מכינים מסגרת לתמונה. שטח התמונה {product} סמ\"ר. אם מחברים את האורך ואת הרוחב, מקבלים {sum} ס\"מ. מה האורך של הצלע הארוכה, בס\"מ?", 0, 0);
            }),
        ],
    });

    private static string Shade(Question q)
    {
        var (a, b, total) = Ratio(q);
        return $"מכינים {total} מ\"ל של לק קסם. מערבבים ורוד וכסף ביחס {a}:{b}. כמה מ\"ל של ורוד שמים?";
    }

    private static string Hearts(Question q)
    {
        var (p, n, _) = Percent(q);
        return $"בקופסה יש {n} אבנים נוצצות, ו-{p}% מהן בצורת לב. כמה לבבות בקופסה?";
    }

    /// <summary>A day in the studio: one question for each treat. Null when the class has none.</summary>
    /// <param name="easier">Sub-topics worth coming back to, which are asked with smaller numbers.</param>
    public static ShopDay? MakeStudio(
        Curriculum curriculum, LessonWorld world, int grade, Random random, IReadOnlySet<string>? easier = null) =>
        MakeTreats(curriculum, world, StudioDays.Value, StudioDayId, "💅", grade, random, easier);

    private static ShopDay? MakeTreats(
        Curriculum curriculum, LessonWorld world, Dictionary<int, Request[]> days, string id, string symbol, int grade,
        Random random, IReadOnlySet<string>? easier) =>
        days.TryGetValue(grade, out var requests)
            ? new ShopDay(id, world.World, [new ShopProduct(symbol, "")],
                Serve(curriculum, [new ShopProduct(symbol, "")], requests, null, null, random,
                    // The first treat opens gently.
                    easy: (r, i) => i == 0 || (easier?.Contains(r.SubtopicId) ?? false)))
            : null;
}
