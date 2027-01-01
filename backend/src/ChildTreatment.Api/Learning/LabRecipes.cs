namespace ChildTreatment.Api.Learning;

/// <summary>What goes into the glass: an ingredient by its place in <see cref="LabRecipes.Items"/>, and how much of it.</summary>
/// <param name="Hint">For a recipe in English: what its number words mean, for when another amount was poured.</param>
public sealed record PlayPour(int Item, int Amount, string? Hint = null);

/// <summary>
/// The recipes of the lab in the nail studio, where the learner mixes polish, cream, bubble bath and perfume. The
/// amount of every ingredient has to be worked out, and then it is measured in a glass. Each recipe is a question of
/// the class that is really about amounts: groups of drops, a part of a jug, a ratio, an equation for one press of a
/// pump. The numbers, the answers, the steps and the known mistakes are made here by code. The ingredients are only
/// pretend, and the app says so.
/// </summary>
public static class LabRecipes
{
    /// <summary>The ingredients, in both languages. The app draws them by their place here: add to the end only.</summary>
    public static readonly IReadOnlyList<Line> Items =
    [
        new("דבש", "honey"), new("חלב", "milk"), new("נענע", "mint"), new("ורד", "rose"),
        new("לימון", "lemon"), new("קוקוס", "coconut"), new("לבנדר", "lavender"), new("וניל", "vanilla"),
    ];

    /// <summary>The largest glass.</summary>
    public const int Largest = 100;

    private const string M = "−";

    private delegate PlayRound? Recipe(Random r, bool easy, int item);

    /// <summary>The sub-topics that have a recipe.</summary>
    public static IReadOnlyCollection<string> Topics => Recipes.Keys;

    public static PlayRound? Make(string subtopicId, Random random, bool easy) =>
        Recipes.TryGetValue(subtopicId, out var recipe) ? recipe(random, easy, random.Next(Items.Count)) : null;

    private static int R(Random r, int from, int to) => r.Next(from, to + 1);
    private static string He(int item) => Items[item].Text;
    private static string Sup(int n) => string.Concat($"{n}".Select(c => "⁰¹²³⁴⁵⁶⁷⁸⁹"[c - '0']));
    private static string X(int a) => a == 1 ? "x" : $"{a}x";

    /// <summary>A round, unless its answer does not fit the glass. A mistake that comes out as no whole amount is left out.</summary>
    private static PlayRound? Round(
        string text, string? math, int item, int answer, Line[] steps, (double Wrong, string Hint)[] slips, Visual? visual = null,
        Visual? picture = null)
    {
        if (answer is < 1 or > Largest)
            return null;
        var known = slips.Where(s => s.Wrong != answer && s.Wrong is >= 1 and <= Largest && s.Wrong == System.Math.Floor(s.Wrong))
            .DistinctBy(s => s.Wrong).ToList();
        // The glass has room for the mistakes too, so its size says nothing about the answer.
        var most = System.Math.Max(answer, known.Count == 0 ? 0 : (int)known.Max(s => s.Wrong));
        // The first step helps with any other amount. When its sum is already the answer, only its words are given.
        var first = steps[0];
        var tells = steps.Length == 1 || first.Math is null || first.Math.EndsWith($"= {answer}", StringComparison.Ordinal);
        return new PlayRound(text, math,
            [new PlayAnswer($"{answer}", true), .. known.Select(s => new PlayAnswer($"{(int)s.Wrong}", false, s.Hint))],
            steps, visual, Pours: [new PlayPour(item, answer)],
            Most: new[] { 10, 20, 40, 60, Largest }.First(size => size >= most),
            Hint: tells ? first.Text : $"{first.Text} \u2066{first.Math}\u2069", Picture: picture);
    }

    private static readonly Dictionary<string, Recipe> Recipes = new()
    {
        ["g3-times"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 5 : 9), b = R(r, 2, easy ? 5 : 10);
            return Round($"בכל בקבוקון יש {b} טיפות {He(i)}. כמה טיפות צריך ל-{a} בקבוקונים?", null, i, a * b,
                [new($"אותו מספר, {b}, חוזר בכל אחד מ-{a} הבקבוקונים. זה כפל.", $"{a}·{b}"), new("ביחד:", $"{a}·{b} = {a * b}")],
                [(a + b, $"נראה שהמספרים חוברו. כאן יש {a} בקבוקונים, ובכל אחד {b} טיפות."),
                 (a * b - b, "חסר בקבוקון אחד. סופרים שוב כמה בקבוקונים יש."), (a * b + b, "יש כאן בקבוקון אחד יותר מדי.")],
                new Visual("rows", [a, b]), picture: Figures.Shelves(a, b));
        },
        ["g3-division"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 5 : 9), b = R(r, 2, easy ? 5 : 10), n = a * b;
            return Round($"מחלקים {n} טיפות {He(i)} ל-{a} בקבוקונים, שווה בשווה. כמה טיפות לכל בקבוקון?", null, i, b,
                [new($"איזה מספר כפול {a} נותן {n}?", $"{a}·□ = {n}"), new("ולכן:", $"{n} : {a} = {b}")],
                [(n - a, $"נראה שהמספרים חוסרו. כאן מחלקים את {n} ל-{a} חלקים שווים."), (a, $"{a} הוא מספר הבקבוקונים. שואלים כמה טיפות יש באחד.")],
                new Visual("share", [n, a]), picture: Figures.GroupsOf(n, a));
        },
        ["g3-add-subtract"] = (r, easy, i) =>
        {
            var n = easy ? 10 * R(r, 2, 6) : R(r, 31, 98);
            var had = easy ? R(r, 2, n - 3) : R(r, 12, n - 6);
            var up = (10 - had % 10) % 10;
            var steps = up > 0 && had + up < n
                ? new Line[]
                {
                    new($"משלימים מ-{had} לעשרת הבאה.", $"{had} + {up} = {had + up}"),
                    new($"ומשם עד {n}.", $"{had + up} + {n - had - up} = {n}"),
                    new("ביחד:", $"{up} + {n - had - up} = {n - had}"),
                }
                : [new($"החלק שחסר הוא ההפרש בין {n} ובין {had}.", $"{n} {M} {had}"), new("ולכן:", $"{n} {M} {had} = {n - had}")];
            var backwards = System.Math.Abs(n / 10 - had / 10) * 10 + System.Math.Abs(n % 10 - had % 10);
            return Round($"במתכון יש {n} טיפות {He(i)}. כבר נמזגו {had}. כמה טיפות עוד חסרות?", null, i, n - had, steps,
                [(n + had, "נראה שהמספרים חוברו. חלק כבר נמזג, ושואלים רק מה חסר."),
                 (backwards, "בספרת היחידות חוסר הגדול מהקטן לפי הסדר ההפוך. אפשר להשלים קודם לעשרת הבאה."),
                 (n - had + 10, "יש כאן עשרת אחת יותר מדי. אפשר להשלים קודם לעשרת הבאה.")], picture: Figures.Rest(n, had));
        },
        ["g4-multiply"] = (r, easy, i) =>
        {
            int a = R(r, 11, easy ? 15 : 33), b = R(r, 2, easy ? 3 : 6);
            if (a % 10 == 0)
                a++;
            int tens = a - a % 10, ones = a % 10;
            return Round($"בכל כד יש {a} טיפות {He(i)}. כמה טיפות יש ב-{b} כדים?", $"{b}·{a}", i, a * b,
                [new($"מפרקים את {a}: קודם העשרות.", $"{b}·{tens} = {b * tens}"), new("ועכשיו היחידות.", $"{b}·{ones} = {b * ones}"),
                 new("מחברים את שני החלקים.", $"{b * tens} + {b * ones} = {a * b}")],
                [(b * tens + ones, $"נראה שהיחידות, {ones}, לא הוכפלו ב-{b}. מכפילים כל חלק, ואז מחברים."),
                 (b * tens, $"חסר החלק של היחידות: גם {b}·{ones} נכנס לסכום."), (a + b, $"נראה שהמספרים חוברו. כאן יש {b} כדים, ובכל אחד {a} טיפות.")], picture: Figures.Equal(b, a));
        },
        ["g4-fraction-of-amount"] = (r, easy, i) =>
        {
            int b = R(r, 2, easy ? 5 : 8), a = R(r, 1, b - 1), k = R(r, 2, easy ? 5 : 10), n = b * k;
            return Round($"במתכון יש {n} מ״ל. {Bar(a, b)} מהם {He(i)}. כמה מ״ל {He(i)}?", null, i, a * k,
                [new($"מחלקים את {n} ל-{b} חלקים שווים.", $"{n} : {b} = {k}"), new($"לוקחים {a} חלקים כאלה.", $"{a}·{k} = {a * k}")],
                [(k, $"זה חלק אחד מתוך {b}. לוקחים {a} חלקים כאלה."), (n - a * k, "זה החלק שנשאר. שואלים על החלק האחר."),
                 ((double)n / a, $"נראה שחילקו ב-{a}. המספר שלמטה, {b}, אומר לכמה חלקים מחלקים.")],
                new Visual("groups", [n, b, a]), picture: Figures.GroupsOf(n, b, a));
        },
        ["g5-natural-order"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 9 : 20), b = R(r, 2, easy ? 4 : 8), c = R(r, 2, easy ? 5 : 9);
            return Round($"מתחילים עם {a} מ״ל {He(i)}, ומוסיפים {b} כפות של {c} מ״ל. כמה מ״ל {He(i)} יש ביחד?", $"{a} + {b}·{c}", i, a + b * c,
                [new("קודם הכפל: כמה יש בכל הכפות.", $"{b}·{c} = {b * c}"), new("ואז מוסיפים את מה שהיה בהתחלה.", $"{a} + {b * c} = {a + b * c}")],
                [((a + b) * c, $"נראה שקודם חיברו {a} ועוד {b}. רק הכפות מכילות {c} מ״ל כל אחת, אז הכפל קודם."),
                 (b * c, $"זה מה שיש בכפות. היו כבר {a} מ״ל בהתחלה."), (a + b + c, $"נראה שהכול חובר. {b} כפות של {c} מ״ל הן כפל.")], picture: Figures.Till(a, b, c));
        },
        ["g5-fractions-equal"] = (r, easy, i) => Equal(r, easy, i),
        ["g6-fractions-equal"] = (r, easy, i) => Equal(r, easy, i),
        ["g5-data-mean"] = (r, easy, i) => Mean(r, easy, i),
        ["g6-data-mean"] = (r, easy, i) => Mean(r, easy, i),
        ["g6-percent-of"] = (r, easy, i) => Percent(r, easy, i),
        ["g8-percent-of"] = (r, easy, i) => Percent(r, easy, i),
        ["g6-ratio-share"] = (r, easy, i) => Ratio(r, easy, i),
        ["g8-ratio-share"] = (r, easy, i) => Ratio(r, easy, i),
        ["g7-expressions-substitute"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 4 : 9), x = R(r, 2, easy ? 5 : 9), b = R(r, 1, easy ? 9 : 20);
            return Round($"כמות ה{He(i)} לפי מספר הבקבוקים, x, היא הביטוי שלמטה. כמה מ״ל צריך כש-x הוא {x}?", $"{a}x + {b}", i, a * x + b,
                [new($"{a}x הוא {a} כפול x. מציבים {x} במקום x.", $"{a}·{x} = {a * x}"), new("ומוסיפים את המספר החופשי.", $"{a * x} + {b} = {a * x + b}")],
                [(a + x + b, $"נראה ש-{a} ו-{x} חוברו. {a}x הוא כפל."), (a * 10 + x + b, $"{a}x איננו מספר עם שתי ספרות. הוא {a} כפול x."),
                 (a * (x + b), $"רק x מוכפל ב-{a}. את {b} מוסיפים בסוף."), (a * x, $"נשאר עוד להוסיף {b}.")], picture: Figures.Till(b, x, a));
        },
        ["g7-equations-solve"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 4 : 9), x = R(r, 2, easy ? 6 : 12), b = R(r, 1, easy ? 9 : 20), c = a * x + b;
            return Round($"{a} לחיצות על המשאבה ועוד {b} מ״ל {He(i)} הם ביחד {c} מ״ל. כמה מ״ל יוצאים בלחיצה אחת?", $"{a}x + {b} = {c}", i, x,
                [new($"מורידים את {b} המ״ל שנוספו בלי המשאבה.", $"{a}x = {c} {M} {b} = {c - b}"), new($"מחלקים ל-{a} לחיצות.", $"x = {c - b} : {a} = {x}")],
                [(c - b, $"זה מה שיצא בכל {a} הלחיצות. שואלים על לחיצה אחת."),
                 ((double)(c + b) / a, $"נראה ש-{b} נוסף. הוא כבר בתוך {c}, אז מורידים אותו."),
                 ((double)c / a, $"גם {b} המ״ל שנוספו בלי המשאבה חולקו. קודם מורידים אותם."), (c - b - a, $"{a}x הוא כפל, אז בסוף מחלקים ב-{a}.")], picture: Figures.Parts(a, b, c));
        },
        ["g7-equations-both-sides"] = (r, easy, i) =>
        {
            int c = R(r, 1, easy ? 2 : 5), more = R(r, 2, easy ? 3 : 4), a = c + more, x = R(r, 2, easy ? 5 : 10), b = R(r, 1, 10), d = more * x + b;
            return Round($"בשני הכדים יש אותה כמות {He(i)}. x הוא הכמות במ״ל בכוס אחת. כמה מ״ל בכוס?", $"{a}x + {b} = {X(c)} + {d}", i, x,
                [new($"מורידים {X(c)} מכל צד, והכדים נשארים שווים.", $"{more}x + {b} = {d}"), new($"מורידים {b} מכל צד.", $"{more}x = {d - b}"),
                 new($"מחלקים ב-{more}.", $"x = {x}")],
                [(d - b, $"זה הערך של {more}x. נשאר עוד לחלק."), ((double)(d - b) / (a + c), $"ה-x נמצא בשני הצדדים. מורידים {X(c)} מכל צד, ולא מוסיפים."),
                 ((double)(d + b) / more, $"את {b} מורידים משני הצדדים, ולא מוסיפים.")], picture: Figures.SameLength(a, b, c, d));
        },
        ["g7-arithmetic-powers"] = (r, easy, i) =>
        {
            var (a, n) = Pick<(int, int)>(r, easy ? [(2, 2), (2, 3), (3, 2), (4, 2), (5, 2)] : [(2, 3), (2, 4), (2, 5), (2, 6), (3, 3), (3, 4), (4, 3), (6, 2), (7, 2), (8, 2), (9, 2)]);
            var value = (int)System.Math.Pow(a, n);
            return Round($"מתחילים מטיפה אחת של {He(i)}. בכל ערבוב הכמות גדלה פי {a}. כמה טיפות יש אחרי {n} ערבובים?", $"{a}{Sup(n)}", i, value,
                [new($"המעריך {n} אומר כמה פעמים {a} מופיע בכפל.", string.Join('·', Enumerable.Repeat($"{a}", n))),
                 new("מכפילים אחד אחרי השני.", string.Join(" → ", Enumerable.Range(1, n).Select(k => $"{(int)System.Math.Pow(a, k)}"))),
                 new("ולכן:", $"{a}{Sup(n)} = {value}")],
                [(a * n, $"נראה ש-{a} הוכפל ב-{n}. חזקה היא {a} כפול עצמו, שוב ושוב."), ((int)System.Math.Pow(a, n - 1), "חסר ערבוב אחד."),
                 (value * a, "יש כאן ערבוב אחד יותר מדי.")], picture: Figures.Nested(a, n));
        },
        ["g8-percent-change"] = (r, easy, i) =>
        {
            var p = Pick<int>(r, easy ? [10, 50] : [10, 20, 25, 30, 40, 50, 75]);
            var n = R(r, 2, 19) * (p % 20 == 0 ? 5 : p % 10 == 0 ? 10 : 4);
            if (n > 90 || n * p % 100 != 0)
                return null;
            var part = n * p / 100;
            var up = r.Next(2) == 0;
            return Round($"היו {n} מ״ל {He(i)}. מכינים {(up ? "גרסה גדולה יותר" : "גרסה קטנה יותר")} ב-{p}%. כמה מ״ל {He(i)} צריך?", null, i, up ? n + part : n - part,
                [new($"קודם מוצאים כמה הם {p}% מ-{n}.", $"{n}·{p} : 100 = {part}"),
                 up ? new("הגרסה גדולה יותר, אז מוסיפים.", $"{n} + {part} = {n + part}") : new("הגרסה קטנה יותר, אז מחסרים.", $"{n} {M} {part} = {n - part}")],
                [(part, "זה רק השינוי. שואלים כמה צריך בסוף."), (up ? n + p : n - p, $"{p}% הם לא {p} מ״ל. מוצאים קודם כמה הם {p}% מ-{n}."),
                 (up ? n - part : n + part, up ? "כאן הגרסה גדולה יותר." : "כאן הגרסה קטנה יותר.")],
                new Visual("percent", [p, n, part]), picture: up ? Figures.PercentMore(p, n) : Figures.PercentLess(p, n));
        },
        ["g8-proportion"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 4 : 8), k = R(r, 2, easy ? 5 : 12), b = R(r, 2, easy ? 6 : 12);
            if (a == b)
                b++;
            return Round($"ל-{a} בקבוקים צריך {a * k} מ״ל {He(i)}. כמה מ״ל צריך ל-{b} בקבוקים?", $"{a} : {a * k} = {b} : x", i, b * k,
                [new("קודם מוצאים כמה צריך לבקבוק אחד.", $"{a * k} : {a} = {k}"), new($"ואז ל-{b} בקבוקים.", $"{b}·{k} = {b * k}")],
                [(a * k + b - a, "נראה שההפרש במספר הבקבוקים נוסף לכמות. ביחס ישר מכפילים, ולא מוסיפים."), (k, "זו הכמות לבקבוק אחד.")], picture: Figures.Rate(a * k, a, b, "בקבוקים", "מ״ל"));
        },
        ["g8-linear-value"] = (r, easy, i) =>
        {
            int m = R(r, 2, easy ? 4 : 9), x = R(r, 2, easy ? 5 : 9), b = R(r, 2, easy ? 9 : 20);
            return Round($"בכד יש {b} מ״ל {He(i)}, ובכל דקה נוספים {m} מ״ל. כמה מ״ל יש אחרי {x} דקות?", $"y = {m}x + {b}", i, m * x + b,
                [new($"מה שנוסף ב-{x} דקות.", $"{m}·{x} = {m * x}"), new("ועוד מה שהיה בהתחלה.", $"y = {m * x} + {b} = {m * x + b}")],
                [(m * x, $"זה רק מה שנוסף. בכד היו כבר {b} מ״ל."), ((m + b) * x, $"רק {m} המ״ל נוספים בכל דקה. {b} המ״ל היו שם פעם אחת, בהתחלה."), (m + x + b, $"{m} מ״ל בכל דקה, {x} דקות: זה כפל.")], picture: Figures.Till(b, x, m));
        },
        ["g8-equations-brackets"] = (r, easy, i) =>
        {
            int a = R(r, 2, easy ? 3 : 7), x = R(r, 2, easy ? 6 : 12), b = R(r, 1, easy ? 5 : 10), c = a * (x + b);
            return Round($"{a} צנצנות זהות. בכל אחת {b} מ״ל מים ועוד x מ״ל {He(i)}. ביחד {c} מ״ל. כמה {He(i)} בצנצנת?", $"{a}(x + {b}) = {c}", i, x,
                [new($"מחלקים ב-{a}: כמה יש בצנצנת אחת.", $"x + {b} = {c} : {a} = {x + b}"), new("מורידים את המים.", $"x = {x + b} {M} {b} = {x}")],
                [(x + b, $"זה כל מה שיש בצנצנת. {b} מ״ל מתוכו הם מים."), ((double)(c - b) / a, $"בכל צנצנת יש {b} מ״ל מים, ולא רק באחת. קודם מחלקים ב-{a}."),
                 (c - a * b, $"זו הכמות בכל {a} הצנצנות. שואלים על אחת.")], picture: Figures.Kits(a, b, c));
        },
        ["g8-systems-solve"] = (r, easy, i) =>
        {
            int y = R(r, 2, easy ? 10 : 35), d = R(r, 2, easy ? 8 : 25), x = y + d, s = x + y;
            var other = He((i + 1 + r.Next(Items.Count - 1)) % Items.Count);
            return Round($"{He(i)} (x) ו{other} (y) הם ביחד {s} מ״ל. יש {d} מ״ל יותר {He(i)}. כמה מ״ל {He(i)}?", $"x + y = {s},  x {M} y = {d}", i, x,
                [new("מחברים את שתי המשוואות, וה-y מתבטל.", $"2x = {s} + {d} = {s + d}"), new("מחלקים ב-2.", $"x = {s + d} : 2 = {x}")],
                [(y, $"זו הכמות של ה{other}. שואלים על המרכיב האחר."), (s - d, $"זה הערך של 2y. נשאר עוד לחלק ב-2, ושואלים על x."),
                 (s + d, "זה הערך של 2x. נשאר עוד לחלק ב-2."), (s / 2.0, $"זה חצי. כאן אחד המרכיבים גדול ב-{d} מהאחר.")], picture: Figures.SumAndGap(s, d));
        },
        ["g9-powers-natural"] = (r, easy, i) =>
        {
            int a = R(r, 2, 5), m = R(r, 2, easy ? 4 : 9), n = R(r, 2, easy ? 4 : 9);
            return Round($"בכל ערבוב הכמות גדלה פי {a}. ערבבו {m} פעמים ואז עוד {n}. מוזגים {He(i)} כמספר המעריך החסר.", $"{a}{Sup(m)}·{a}{Sup(n)} = {a}^□", i, m + n,
                [new($"המעריך אומר כמה פעמים כופלים ב-{a}. סופרים את כולן: {m} פעמים, ועוד {n}."), new("בכפל של חזקות עם אותו בסיס מחברים את המעריכים.", $"{a}{Sup(m)}·{a}{Sup(n)} = {a}{Sup(m + n)}"),
                 new("המעריך הוא:", $"{m} + {n} = {m + n}")],
                [(m * n, "נראה שהמעריכים הוכפלו. כאן יש ערבובים, ואחריהם עוד ערבובים."), (System.Math.Abs(m - n), "מחסרים מעריכים בחילוק. כאן יש כפל.")], picture: Figures.Factors(a, m, n));
        },
        ["g9-powers-negative"] = (r, easy, i) =>
        {
            var (a, n) = Pick<(int, int)>(r, easy ? [(2, 1), (2, 2), (3, 1), (2, 3), (3, 2), (5, 1)] : [(2, 3), (2, 4), (2, 5), (2, 6), (3, 2), (3, 3), (3, 4), (4, 2), (4, 3), (5, 2), (6, 2), (7, 2), (10, 2)]);
            var value = (int)System.Math.Pow(a, n);
            return Round($"מוזגים {He(i)} כמספר החסר במכנה.", $"{a}⁻{Sup(n)} = 1/□", i, value,
                [new($"כשהמעריך קטן ב-1, מחלקים ב-{a}. כשהוא 0 יוצא 1, וכשממשיכים לחלק יוצא שבר."), new("לכן מעריך שלילי הוא אחד חלקי החזקה עם המעריך החיובי.", $"{a}⁻{Sup(n)} = 1/{a}{Sup(n)}"), new("ובמכנה:", $"{a}{Sup(n)} = {value}")],
                [(a * n, $"{a}{Sup(n)} הוא {a} כפול עצמו, ולא {a}·{n}."), (n, "זה המעריך. במכנה עומדת כל החזקה.")], picture: Figures.Nested(a, n));
        },
        ["g9-quadratic-equations"] = (r, easy, i) =>
        {
            if (easy || r.Next(2) == 0)
            {
                int x = R(r, 2, easy ? 6 : 12), b = R(r, 1, easy ? 9 : 40), c = x * x + b;
                return Round($"כמות ה{He(i)} היא x מ״ל. כמות היא תמיד חיובית. כמה מוזגים?", $"x² + {b} = {c}", i, x,
                    [new($"מחפשים איזו כמות מקיימת את המשוואה. קודם משאירים את \u2066x²\u2069 לבד: מורידים {b} משני הצדדים.", $"x² = {c - b}"), new($"איזה מספר כפול עצמו הוא {c - b}?", $"x = {x},  x = {M}{x}"), new("כמות היא חיובית, ולכן:", $"x = {x}")],
                    [(c - b, $"זה הערך של x². מחפשים מספר שכפול עצמו הוא {c - b}."), ((c - b) / 2.0, "נראה שחילקו ב-2. x² הוא x כפול x, ולא 2 כפול x.")], picture: Figures.SquareAndMore(b, c));
            }
            int p = R(r, 2, 12), q = R(r, 1, 12);
            if (p == q)
                q++;
            return Round($"כמות ה{He(i)} היא x מ״ל. כמות היא תמיד חיובית. כמה מוזגים?", $"(x {M} {p})(x + {q}) = 0", i, p,
                [new("מחפשים איזה x נותן 0. כפל נותן 0 רק כשאחד הסוגריים הוא 0."), new("בודקים איזה x הופך כל אחד מהסוגריים ל-0:", $"x = {p},  x = {M}{q}"), new("כמות היא חיובית, ולכן:", $"x = {p}")],
                [(q, $"כשמציבים {q} בסוגריים השניים יוצא {q + q}, ולא 0. הפתרון שלהם שלילי."), (p * q, "זו המכפלה של המספרים. מחפשים x שמאפס את אחד הסוגריים.")]);
        },
    };

    private static T Pick<T>(Random r, T[] from) => from[r.Next(from.Length)];

    /// <summary>A fraction inside a Hebrew sentence, kept from left to right.</summary>
    private static string Bar(int a, int b) => $"\u2066{a}/{b}\u2069";

    private static PlayRound? Equal(Random r, bool easy, int i)
    {
        int b = R(r, 2, easy ? 5 : 9), a = R(r, 1, b - 1), k = R(r, 2, easy ? 4 : 9);
        if ((int)System.Numerics.BigInteger.GreatestCommonDivisor(a, b) > 1)
            return null;
        return Round($"{Bar(a, b)} מהתערובת הם {He(i)}. מכינים {b * k} כפיות. כמה מהן {He(i)}?", $"{a}/{b} = □/{b * k}", i, a * k,
            [new($"פי כמה גדל המספר שלמטה, מ-{b} ל-{b * k}?", $"{b * k} : {b} = {k}"), new($"גם המספר שלמעלה גדל פי {k}.", $"{a}·{k} = {a * k}")],
            [(a + b * k - b, "נראה שנוסף אותו מספר למעלה ולמטה. בשברים שווים מכפילים את שניהם."), (k, $"זה פי כמה גדלה הכמות. גם {a} גדל פי {k}."), (a, "המספר שלמטה גדל, אז גם שלמעלה גדל.")],
            new Visual("fraction-split", [a, b, k]), picture: Figures.SameFraction(a, b, b * k));
    }

    private static PlayRound? Mean(Random r, bool easy, int i)
    {
        var count = easy ? 2 : R(r, 3, 4);
        var numbers = Enumerable.Range(0, count).Select(_ => R(r, 2, easy ? 12 : 24)).ToArray();
        var sum = numbers.Sum();
        if (sum % count != 0 || numbers.Distinct().Count() < count)
            return null;
        return Round($"ניסו {count} גרסאות. כמות ה{He(i)} במ״ל הייתה: {string.Join(", ", numbers)}. מוזגים את הממוצע.", null, i, sum / count,
            [new("מחברים את כל הכמויות.", $"{string.Join(" + ", numbers)} = {sum}"), new($"מחלקים שווה בשווה בין {count} הגרסאות.", $"{sum} : {count} = {sum / count}")],
            [(sum, $"זה הסכום. נשאר לחלק אותו ב-{count}."), (numbers.Max(), "זו הכמות הגדולה ביותר. הממוצע נמצא בין הקטנה לגדולה."),
             (numbers[count / 2], "זו אחת הגרסאות. בממוצע מאחדים את כולן ומחלקים שווה בשווה.")], picture: Figures.Columns(numbers));
    }

    private static PlayRound? Percent(Random r, bool easy, int i)
    {
        var p = Pick<int>(r, easy ? [10, 50, 25] : [5, 10, 15, 20, 25, 30, 40, 50, 60, 70, 75, 80, 90]);
        var n = Pick<int>(r, easy ? [20, 40, 60, 80, 100] : [20, 40, 50, 60, 80, 100, 120, 200]);
        if (n * p % 100 != 0)
            return null;
        var part = n * p / 100;
        return Round($"בבקבוק של {n} מ״ל, {p}% הם {He(i)}. כמה מ״ל {He(i)}?", null, i, part,
            n % 10 == 0 && p % 10 == 0
                ? [new("10% הם עשירית.", $"{n} : 10 = {n / 10}"), new($"{p}% הם {p / 10} עשיריות כאלה.", $"{p / 10}·{n / 10} = {part}")]
                : [new($"{p}% הם {p} מתוך 100.", $"{n}·{p} = {n * p}"), new("מחלקים ב-100.", $"{n * p} : 100 = {part}")],
            [(p, $"{p}% הם לא {p} מ״ל. זה {p} מתוך כל 100, ובבקבוק יש {n}."), (n - part, "זה כל השאר. שואלים על החלק הזה."), ((double)n / p, $"נראה ש-{n} חולק ב-{p}. אפשר להתחיל מ-10%, שהם עשירית.")],
            new Visual("percent", [p, n, part]), picture: Figures.PercentOf(p, n));
    }

    private static PlayRound? Ratio(Random r, bool easy, int i)
    {
        int a = R(r, 1, easy ? 3 : 6), b = R(r, 1, easy ? 3 : 6), k = R(r, 2, easy ? 5 : 12), n = (a + b) * k;
        if ((int)System.Numerics.BigInteger.GreatestCommonDivisor(a, b) > 1)
            return null;
        var other = He((i + 1 + r.Next(Items.Count - 1)) % Items.Count);
        return Round($"מערבבים {He(i)} ו{other} ביחס \u2066{a}:{b}\u2069. ביחד {n} מ״ל. כמה מ״ל {He(i)}?", null, i, a * k,
            [new($"על כל {a} מ״ל {He(i)} יש {b} מ״ל {other}. כמה זה בסיבוב אחד?", $"{a} + {b} = {a + b}"), new($"כמה סיבובים צריך עד {n}?", $"{n} : {a + b} = {k}"),
             new($"בכל סיבוב יש {a} מ״ל {He(i)}.", $"{a}·{k} = {a * k}")],
            [(b * k, $"זו הכמות של ה{other}. המספר הראשון ביחס הוא של ה{He(i)}."), (k, $"זה מספר הסיבובים. בכל סיבוב יש {a} מ״ל {He(i)}."),
             (a == 1 ? 0 : (double)n / a, $"נראה ש-{n} חולק ב-{a}. בסיבוב אחד יש גם {other}."), ((double)n / 2, "זה חצי. היחס אומר ששתי הכמויות לא שוות.")],
            new Visual("shelves", [a, b, k], [He(i), other]), picture: Figures.Share(a, b, k));
    }

    // ---- Recipes in English ----

    private static readonly string[] Words = ["", "one", "two", "three", "four", "five", "six"];
    private static readonly string[] Numbers = ["", "אחת", "שתיים", "שלוש", "ארבע", "חמש", "שש"];

    /// <summary>The largest number of drops in one recipe in English.</summary>
    public const int MostDrops = 12;

    internal static PlaySet English(int grade, Random random, int count)
    {
        int[] levels = grade <= 4 ? [1, 1, 1, 2, 2, 2] : grade <= 6 ? [1, 2, 2, 3, 3, 3] : [2, 2, 3, 4, 4, 4];
        int[] shelf = [.. Enumerable.Range(0, Items.Count).OrderBy(_ => random.Next()).Take(4)];
        var rounds = new List<PlayRound>();
        var seen = new HashSet<string>();
        for (var attempt = 0; rounds.Count < count && attempt < 300; attempt++)
        {
            var round = Read(levels[rounds.Count], shelf, random);
            if (seen.Add(round.Math!))
                rounds.Add(round);
        }
        List<Line> words = [.. shelf.Select(i => Items[i]), new("טיפה", "drop"), new("מוסיפים", "add")];
        if (grade <= 4)
            words.AddRange(Enumerable.Range(1, 6).Select(n => new Line(Numbers[n], Words[n])));
        else
            words.Add(new("לא מוסיפים", "don't add"));
        if (grade >= 7)
            words.AddRange([new("פי שניים", "twice as many"), new("חצי מהכמות", "half as many"), new("אותו מספר", "the same number")]);
        return new PlaySet(PlaySets.English, null, "מתכונים באנגלית", new PlayTeach("אלה המילים של המתכונים.", null, words, Words: true), rounds, [], Shelf: shelf);
    }

    private static PlayRound Read(int level, int[] shelf, Random random)
    {
        var i = shelf.OrderBy(_ => random.Next()).ToArray();
        int a = random.Next(1, 7), b = random.Next(1, 7);
        static string Drops(int n) => n == 1 ? "one drop" : $"{Words[n]} drops";
        static string Tipot(int n) => n == 1 ? "טיפה אחת" : $"{n} טיפות";
        string En(int k) => Items[i[k]].Math!;
        string Heb(int k) => He(i[k]);
        static string Is(string en, string he) => $"\u2066{en}\u2069 = {he}";
        PlayPour Pour(int k, int n) => new(i[k], n, Is(Drops(n), Tipot(n)));

        var twice = random.Next(1, 4);
        var half = 2 * random.Next(1, 4);
        var (en, he, pours) = (level, random.Next(3)) switch
        {
            (1, _) => ($"Add {Drops(a)} of {En(0)}.", $"מוסיפים {Tipot(a)} {Heb(0)}.", new[] { Pour(0, a) }),
            (2, _) => ($"Add {Drops(a)} of {En(0)} and {Drops(b)} of {En(1)}.", $"מוסיפים {Tipot(a)} {Heb(0)} ו-{Tipot(b)} {Heb(1)}.", [Pour(0, a), Pour(1, b)]),
            (3, 0) => ($"Add {Drops(a)} of {En(0)}. Don't add {En(1)}.", $"מוסיפים {Tipot(a)} {Heb(0)}. לא מוסיפים {Heb(1)}.", [Pour(0, a)]),
            (3, 1) => ($"Don't add {En(0)}. Add {Drops(a)} of {En(1)} and {Drops(b)} of {En(2)}.", $"לא מוסיפים {Heb(0)}. מוסיפים {Tipot(a)} {Heb(1)} ו-{Tipot(b)} {Heb(2)}.", [Pour(1, a), Pour(2, b)]),
            (3, _) => ($"First, add {Drops(a)} of {En(0)}. Then add {Drops(b)} of {En(1)}.", $"קודם מוסיפים {Tipot(a)} {Heb(0)}. אחר כך מוסיפים {Tipot(b)} {Heb(1)}.", [Pour(0, a), Pour(1, b)]),
            (_, 0) => ($"Add {Drops(twice)} of {En(0)}, and twice as many drops of {En(1)}.", $"מוסיפים {Tipot(twice)} {Heb(0)}, ופי שניים יותר טיפות {Heb(1)}.",
                [Pour(0, twice), new(i[1], 2 * twice, Is("twice as many", "פי שניים"))]),
            (_, 1) => ($"Add {Drops(half)} of {En(0)}, and half as many drops of {En(1)}.", $"מוסיפים {Tipot(half)} {Heb(0)}, ועוד חצי מהכמות הזאת של {Heb(1)}.",
                [Pour(0, half), new(i[1], half / 2, Is("half as many", "חצי מהכמות"))]),
            _ => ($"Add {Drops(a)} of {En(0)}, and the same number of drops of {En(1)}.", $"מוסיפים {Tipot(a)} {Heb(0)}, ואותו מספר טיפות {Heb(1)}.",
                [Pour(0, a), new(i[1], a, Is("the same number", "אותו מספר"))]),
        };
        return new PlayRound("קוראים את המתכון, ומטפטפים.", en, [], [new Line(he, en)], Pours: pours, Most: MostDrops);
    }
}
