using System.Globalization;

namespace ChildTreatment.Api.Learning;

/// <summary>One place of the picture the learner moves: what is written there, and what is said about it.</summary>
/// <param name="Left">For scales, the weight on the left. For a machine, the number that goes in.</param>
/// <param name="Right">For scales, the weight on the right. For a machine, the number that comes out.</param>
public sealed record HelpFrame(string? Math, string? Say = null, int? Left = null, int? Right = null);

/// <summary>A picture to move from place to place until the idea shows itself.</summary>
/// <param name="Kind">What the app draws. Each kind is explained in the app, in games/help_pictures.dart.</param>
/// <param name="Task">What to look for by moving.</param>
/// <param name="Found">What it means, said once <paramref name="Goal"/> was reached.</param>
/// <param name="Start">The frame it opens on. Never the goal.</param>
public sealed record HelpTry(
    string Kind, IReadOnlyList<int> Numbers, string Task, string Found, int Start, int Goal, IReadOnlyList<HelpFrame> Frames,
    IReadOnlyList<string>? Labels = null);

/// <summary>A smaller question, on the idea under the one that was not understood.</summary>
/// <param name="Why">What makes the answer right. It is shown after any choice.</param>
public sealed record HelpSmall(string Text, string? Math, string Answer, IReadOnlyList<string> Options, Line Why);

/// <summary>
/// Help for a learner who read the solution and still does not see it. Saying the same thing again does not help, so
/// each part is another kind of help: something to move, a smaller question, and a similar question to try. The
/// words of the question are explained by the app, from its glossary.
/// </summary>
/// <param name="More">A second explanation, told another way, when the question has one.</param>
public sealed record Help(Line Ask, HelpTry? Try, IReadOnlyList<Line>? More, HelpSmall? Small, PracticeQuestion Similar, string? Heard = null);

/// <summary>
/// The help for each kind of question, made from the numbers of the very question the learner is on. Written by
/// people and worked out by code; no model is involved. A mathematics teacher should read it before release. Every
/// line fits a boy and a girl, and none of them says that something should have been understood by now.
/// </summary>
public static class HelpBank
{
    private const string M = "−";

    public static IReadOnlyCollection<string> Generators => [.. Makers.Keys, .. TopicQuestions.Makers.Keys];

    /// <returns>Nulls when the question did not say which numbers it was made of.</returns>
    public static (HelpTry? Try, HelpSmall? Small) For(string generator, Question question) =>
        question.Try is not null ? (question.Try, question.Small) :
        question.Of is { } n && Makers.TryGetValue(generator, out var make) ? make(n) : (null, null);

    // ---- Writing ----

    internal static string N(int n) => n < 0 ? $"({M}{-n})" : $"{n}";
    internal static string Bare(int n) => n < 0 ? $"{M}{-n}" : $"{n}";
    internal static string Plus(int n) => n < 0 ? $"{M} {-n}" : $"+ {n}";
    internal static string Sup(int n) => string.Concat($"{n}".Select(c => c == '-' ? '⁻' : "⁰¹²³⁴⁵⁶⁷⁸⁹"[c - '0']));
    /// <summary>Mathematics inside a Hebrew sentence, kept in its own order and on one line.</summary>
    internal static string L(string math) => $"\u2066{math.Replace(' ', '\u00A0')}\u2069";
    private static int Pow(int a, int n) => (int)System.Math.Pow(a, n);
    internal static IEnumerable<int> To(int from, int to) => Enumerable.Range(from, to - from + 1);

    internal static HelpTry T(
        string kind, int[] numbers, string task, string found, int goal, IEnumerable<HelpFrame> frames, string[]? labels = null, int? start = null)
    {
        List<HelpFrame> all = [.. frames];
        return new HelpTry(kind, numbers, task, found, start ?? (goal == 0 ? all.Count - 1 : 0), goal, all, labels);
    }

    /// <summary>Pictures that are uncovered one stage after another. The last stage is the goal.</summary>
    internal static HelpTry Stages(string kind, int[] numbers, string task, string found, HelpFrame[] frames, string[]? labels = null) =>
        T(kind, numbers, task, found, frames.Length - 1, frames, labels);

    internal static HelpSmall S(string text, string? math, Rational answer, string why, string? whyMath) =>
        new(text, math, answer.ToString(), AnswerOptions.Around(answer, text.Length + (int)answer.Numerator), new Line(why, whyMath));

    internal static HelpSmall S(string text, string? math, string answer, string[] options, string why, string? whyMath) =>
        new(text, math, answer, options, new Line(why, whyMath));

    /// <summary>Which number was it multiplied by?</summary>
    private static HelpSmall Times(int from, int by) =>
        S("איזה מספר חסר כאן?", $"{from}·□ = {from * by}", by, "בודקים כפולה אחרי כפולה:", $"{from}·{by} = {from * by}");

    private static HelpSmall Half(int not) => not == 10
        ? S("קו באורך 12 ס\"מ, ונקודה בדיוק באמצע שלו. כמה ס\"מ יש מהנקודה עד הקצה?", null, 6, "האמצע מחלק לשני חלקים שווים.", "12 : 2 = 6")
        : S("קו באורך 10 ס\"מ, ונקודה בדיוק באמצע שלו. כמה ס\"מ יש מהנקודה עד הקצה?", null, 5, "האמצע מחלק לשני חלקים שווים.", "10 : 2 = 5");

    internal static IEnumerable<HelpFrame> Scales(int most, Func<int, int> left, Func<int, int> right, Func<int, string> math) =>
        To(0, most).Select(i => new HelpFrame(math(i),
            left(i) == right(i) ? "שני הצדדים שווים." : left(i) < right(i) ? "צד שמאל עוד קל מדי." : "צד שמאל כבר כבד מדי.", left(i), right(i)));

    private static readonly Dictionary<string, Func<IReadOnlyList<int>, (HelpTry, HelpSmall)>> Makers = new()
    {
        // ---- Grade 9 ----
        ["parabola-vertex"] = n =>
        {
            int p = n[0], q = n[1], from = p - 3, to = p + 3;
            int Y(int x) => (x - p) * (x - p) + q;
            return (T("graph", [from, .. To(from, to).Select(Y)],
                    "הנקודה נמצאת על הפרבולה. הזיזו אותה אל המקום הכי נמוך.",
                    $"זה המקום הכי נמוך, והוא נקרא קודקוד. כאן {L($"x {M} {p}")} הוא 0, ולכן x הוא {p}.", p - from,
                    To(from, to).Select(x => new HelpFrame($"({Bare(x)} {M} {p}){Sup(2)} {Plus(q)} = {Bare(Y(x))}",
                        x == p ? "אי אפשר לרדת יותר." : $"כאן x הוא {L(Bare(x))}. אפשר עוד לרדת."))),
                S("איזה מספר שמים במקום x כדי לקבל 0?", $"x {M} {p} = 0", p, "מספר פחות עצמו הוא 0.", $"{p} {M} {p} = 0"));
        },
        ["quadratic-root"] = n =>
        {
            int s = n[0], l = n[1];
            int Y(int x) => (x - s) * (x - l);
            return (T("graph", [0, .. To(0, l + 2).Select(Y)],
                    "לפתור אומר למצוא איפה יוצא 0. הזיזו את הנקודה עד שהיא פוגשת את הקו של 0, במקום הימני מבין השניים.",
                    $"העקומה פוגשת את הקו של 0 בשני מקומות: ב-{s} וב-{l}. הפתרון הגדול הוא {l}.", l,
                    To(0, l + 2).Select(x => new HelpFrame($"({x} {M} {s})·({x} {M} {l}) = {Bare(Y(x))}",
                        x == l ? "יצא 0." : x == s ? "גם כאן יצא 0. יש עוד מקום כזה, מימין." : $"כאן x הוא {x}, ולא יצא 0."))),
                S("איזה מספר חסר כאן?", "□·7 = 0", 0, "כפל נותן 0 רק כשאחד המספרים הוא 0. לכן מחפשים מתי אחד הסוגריים הוא 0.", "0·7 = 0"));
        },
        ["square-of-sum"] = n =>
        {
            var a = n[0];
            return (Stages("square-cut", [a], "זה ריבוע אחד גדול. חתכו אותו לחלקים, אחד אחרי השני.",
                    $"x מופיע בשני המלבנים: {a} פעמים בכל אחד, ויחד {2 * a}. זה המקדם של x.",
                [
                    new($"(x + {a})·(x + {a})", $"כל צלע של הריבוע היא {L($"x + {a}")}."),
                    new($"x·x = x{Sup(2)}", "החלק הראשון: ריבוע של x על x."),
                    new($"{a}·x", $"החלק השני: מלבן של {a} על x."),
                    new($"{a}·x", "החלק השלישי: עוד מלבן, שווה לקודם."),
                    new($"{a}·{a} = {a * a}", "ונשאר ריבוע קטן, בלי x."),
                    new($"x{Sup(2)} + {2 * a}·x + {a * a}", "כל החלקים יחד."),
                ]),
                S($"מה הכוונה ב-{L($"(x + {a}){Sup(2)}")}?", null, $"(x + {a})·(x + {a})",
                    [$"x{Sup(2)} + {a}{Sup(2)}", $"(x + {a})·(x + {a})", $"2·(x + {a})"], "בריבוע אומר: כפול עצמו. הכול, גם ה-x וגם המספר.", $"5{Sup(2)} = 5·5"));
        },
        ["power-rule"] = n =>
        {
            int a = n[0], m = n[1], k = n[2];
            string Row(int count) => string.Join("·", Enumerable.Repeat(a, count));
            return (T("factors", [a, m, k], $"כל עיגול הוא {a}. העבירו את כולם לשורה אחת.",
                    $"בשורה אחת יש {m} ועוד {k}. זה המעריך: {m + k}.", k,
                    To(0, k).Select(i => new HelpFrame(i == 0 ? $"{a}{Sup(m)} · {a}{Sup(k)}" : i == k ? $"{a}{Sup(m + k)}" : $"{a}{Sup(m + i)} · {a}{Sup(k - i)}",
                        i == 0 ? $"למעלה {a} כתוב {m} פעמים. למטה הוא כתוב {k} פעמים." : $"בשורה הראשונה {a} כתוב עכשיו {m + i} פעמים."))),
                S($"כמה פעמים כופלים כאן את {a}?", $"{a}{Sup(m)}", m, "המספר הקטן למעלה הוא המעריך. הוא אומר כמה פעמים.", $"{a}{Sup(m)} = {Row(m)}"));
        },
        ["negative-exponent"] = n =>
        {
            int a = n[0], k = n[1];
            string V(int e) => e >= 0 ? $"{Pow(a, e)}" : $"1/{Pow(a, -e)}";
            return (Stages("ladder", [], $"רדו במדרגות. בכל מדרגה המעריך קטן ב-1, והמספר מתחלק ב-{a}.",
                    $"המשכנו לחלק ב-{a} גם אחרי 1, ולכן יצא שבר: {L(V(-k))}.",
                    [.. To(-2, k).Select(d => new HelpFrame($"{a}{Sup(-d)} = {V(-d)}",
                        d == -2 ? $"{a} כפול {a}." : d == 0 ? "כאן הגענו ל-1." : $"חילקנו ב-{a}."))]),
                k == 1
                    ? S("כמה זה?", $"{a} : {a}", 1, "מספר לחלק לעצמו הוא 1.", $"{a} : {a} = 1")
                    : S($"חותכים עוגה אחת ל-{a} חלקים שווים. איזה שבר הוא כל חלק?", null, new Rational(1, a), $"חלק אחד מתוך {a}.", $"1 : {a} = 1/{a}"));
        },
        ["two-events"] = n =>
        {
            int red = n[0], t = n[1];
            return (Stages("pairs", [red, t], "כל משבצת היא מה שיצא בשתי הפעמים. גלו באילו משבצות שני הכדורים אדומים.",
                    $"מתוך {t * t} משבצות, מספר המשבצות שבהן שני הכדורים אדומים: {red * red}.",
                [
                    new($"{t}·{t} = {t * t}", "כל המשבצות יחד: כל מה שיכול לצאת."),
                    new($"{red}/{t}", "צבענו את הטורים שבהם הכדור הראשון אדום."),
                    new($"{red}/{t} · {red}/{t} = {red * red}/{t * t}", "ומתוכם, רק השורות שבהן גם השני אדום."),
                ]),
                S($"בפעם הראשונה יכולים לצאת {t} כדורים. אחרי כל אחד מהם יכולים לצאת שוב {t}. כמה זוגות אפשריים יש?", null, t * t,
                    $"לכל אחד מ-{t} הכדורים הראשונים יש {t} המשכים.", $"{t}·{t} = {t * t}"));
        },
        ["parallelogram-angle"] = n => (Turn("parallelogram", n[0], "הזווית הסמוכה", "שתי זוויות סמוכות במקבילית הן תמיד 180° ביחד."),
            S("שתי זוויות יחד הן 180°. אחת מהן היא 100°. כמה מעלות בשנייה?", null, 80, "מה שחסר עד 180.", $"180 {M} 100 = 80")),
        ["midsegment"] = n =>
        {
            var side = n[0];
            string Long(int i) => (side * i / 4m).ToString("0.##", CultureInfo.InvariantCulture);
            return (T("midsegment", [side], "הקו שבתוך המשולש מקביל לצלע שלמטה. הזיזו אותו בדיוק לאמצע הגובה.",
                    $"באמצע, אורך הקו הוא בדיוק חצי מהצלע שלמטה: {side / 2} ס\"מ.", 2,
                    To(0, 4).Select(i => new HelpFrame($"{Long(4 - i)}", i switch
                    {
                        0 => "הקו מונח על הצלע שלמטה, והוא באותו אורך.",
                        2 => "אנחנו באמצע.",
                        4 => "למעלה בקצה לא נשאר ממנו כלום.",
                        _ => "ככל שעולים, הקו מתקצר.",
                    }))),
                Half(side));
        },
        ["median-to-hypotenuse"] = n =>
        {
            var c = n[0];
            return (Stages("median", [c], "הזיזו את הפינה של הזווית הישרה עד הקצה השני. שימו לב לאורך של הקו האדום.",
                    $"המשולש השתנה כל הזמן, והקו האדום נשאר חצי מהיתר: {c / 2} ס\"מ.",
                    [.. To(0, 6).Select(i => new HelpFrame($"{c} : 2 = {c / 2}", i == 0 ? "הקו האדום הוא התיכון ליתר." : "המשולש השתנה. והקו האדום?"))]),
                Half(c));
        },

        // ---- Grade 8 ----
        ["linear-value"] = n =>
        {
            int m = n[0], b = n[1], x = n[2];
            return (T("graph", [-3, .. To(-3, 6).Select(i => m * i + b)], $"הזיזו את הנקודה על הישר עד ש-x הוא {L(Bare(x))}.",
                    $"כש-x הוא {L(Bare(x))}, הגובה של הנקודה הוא {L(Bare(m * x + b))}. זה {L($"f({Bare(x)})")}.", x + 3,
                    To(-3, 6).Select(i => new HelpFrame($"{N(m)}·{N(i)} {Plus(b)} = {Bare(m * i + b)}", $"כאן x הוא {L(Bare(i))}."))),
                S($"שמים {L(Bare(x))} במקום x. קודם רק הכפל:", $"{N(m)}·{N(x)} = □", m * x, "אחרי הכפל נשאר רק להוסיף או להוריד את המספר האחרון.", $"{N(m)}·{N(x)} = {Bare(m * x)}"));
        },
        ["slope"] = n =>
        {
            int m = n[0], x1 = n[1], y1 = n[2], dx = n[3], last = System.Math.Max(dx, 3);
            return (T("graph", [x1, .. To(0, last).Select(i => y1 + m * i)], $"התחילו ב-x = {x1}, וצעדו ימינה עד x = {x1 + dx}. שימו לב מה קורה ל-y בכל צעד.",
                    $"בכל צעד אחד ימינה y {(m > 0 ? "עולה" : "יורד")} ב-{System.Math.Abs(m)}. זה השיפוע: {L(Bare(m))}.", dx,
                    To(0, last).Select(i => new HelpFrame($"x = {x1 + i} ,  y = {Bare(y1 + m * i)}",
                        i == 0 ? "כאן מתחילים." : $"מתחילת הדרך y השתנה ב-{L(Bare(m * i))}."))),
                S($"y היה {L(Bare(y1))}, ועכשיו הוא {L(Bare(y1 + m * dx))}. בכמה הוא השתנה?", null, m * dx, "מה שיש עכשיו, פחות מה שהיה.", $"{N(y1 + m * dx)} {M} {N(y1)} = {Bare(m * dx)}"));
        },
        ["ratio-share"] = n =>
        {
            int a = n[0], b = n[1], k = n[2], total = (a + b) * k;
            return (T("deal", [a, b], $"בכל סיבוב הראשון מקבל {a} והשני מקבל {b}. חלקו עוד ועוד, עד שיתחלקו {total}.",
                    $"היו {k} סיבובים. הראשון קיבל {a} בכל סיבוב, ויחד {a * k}.", k,
                    To(0, 12).Select(i => new HelpFrame($"{a * i} + {b * i} = {(a + b) * i}",
                        i == k ? "הכול חולק." : i < k ? $"סיבובים: {i}. נשארו עוד {total - (a + b) * i}." : "חולק יותר מדי."))),
                S($"בסיבוב אחד הראשון מקבל {a} והשני מקבל {b}. כמה מחלקים בסיבוב?", null, a + b, "מה ששניהם מקבלים, יחד.", $"{a} + {b} = {a + b}"));
        },
        ["proportion"] = n =>
        {
            int a = n[0], b = n[1], k = n[2];
            return (T("deal", [a, b], $"בכל פעם נוספים {a} למעלה ו-{b} למטה. המשיכו עד שלמטה יהיו {b * k}.",
                    $"למטה יש פי {k}, ולכן גם למעלה פי {k}: {a * k}.", k - 1,
                    To(1, 6).Select(i => new HelpFrame($"{a * i} : {b * i}", i == 1 ? "כאן מתחילים." : $"שני המספרים גדלו פי {i}."))),
                Times(b, k));
        },
        ["scale"] = n =>
        {
            int s = n[0], c = n[1];
            return (T("walk", [.. To(0, 12).Select(i => i * s / 100)], $"הזיזו עד {c} ס\"מ במפה, וראו כמה זה במציאות.",
                    $"{c} ס\"מ במפה הם {c * s / 100} מטרים במציאות.", c,
                    To(0, 12).Select(i => new HelpFrame($"{i}·{s} : 100 = {i * s / 100}", $"במפה: {i} ס\"מ. במציאות: {i * s / 100} מטרים."))),
                S($"כמה מטרים הם {s} ס\"מ?", null, s / 100, "במטר אחד יש 100 סנטימטרים.", $"{s} : 100 = {s / 100}"));
        },
        ["isosceles-angle"] = n =>
        {
            int apex = n[0], b = (180 - apex) / 2;
            return (Corners(apex, b, b, $"נשארו {180 - apex}° לשתי זוויות שוות, ולכן כל אחת היא {b}°."),
                S("כמה מעלות נשארות לשתי זוויות הבסיס ביחד?", $"180 {M} {apex}", 180 - apex, "מה שנשאר מ-180 אחרי זווית הראש. עכשיו נשאר לחלק לשתיים.", $"180 {M} {apex} = {180 - apex}"));
        },
        ["linear-equation-brackets"] = n =>
        {
            int a = n[0], b = n[1], x = n[2], total = a * (x + b);
            return (T("scales", [], "x הוא מספר שעוד לא יודעים. שנו אותו עד ששני הצדדים מאוזנים.",
                    $"המאזניים מאוזנים כש-x הוא {x}. זה הפתרון.", x, Scales(12, i => a * (i + b), _ => total, i => $"{a}·({i} + {b}) = {a * (i + b)}")),
                S("כל הסוגריים הם מספר אחד. מהו?", $"{a}·□ = {total}", x + b, $"זה מה ששווה {L($"x + {b}")}. ממנו מורידים {b}.", $"{a}·{x + b} = {total}"));
        },
        ["expand-brackets"] = n =>
        {
            int a = n[0], b = n[1];
            return (Stages("cut-rect", [6, b, a], "זה מלבן אחד. חתכו אותו לשני חלקים.",
                    $"רק בחלק השני אין x: {a} על {b}, כלומר {a * b}. זה המספר החופשי.",
                [
                    new($"{a}·(x + {b})", $"הצלע הקצרה היא {a}, והארוכה היא {L($"x + {b}")}."),
                    new($"{a}·x", $"החלק הראשון: {a} על x."),
                    new($"{a}·{b} = {a * b}", $"החלק השני: {a} על {b}."),
                    new($"{a}·x + {a * b}", "שני החלקים יחד."),
                ], ["x", $"{b}", $"{a}"]),
                S("נשים 10 במקום x. מכפילים קודם את החלק הראשון. כמה יוצא?", $"{a}·10", 10 * a, $"אחר כך מכפילים ב-{a} גם את {b}. שני החלקים מוכפלים.", $"{a}·10 = {10 * a}"));
        },
        ["percent-of"] = n => (Percent(n[0], n[1], $"{n[0]}% הם {n[0] * n[1] / 100}.", (p, part) => $"{p}% = {part}"), Tenth(n[1], n[0] == 10)),
        ["percent-change"] = n => (Percent(n[0], n[1], $"המחיר ירד ב-{n[0] * n[1] / 100}, ונשארו {n[1] - n[0] * n[1] / 100}.", (_, part) => $"{n[1]} {M} {part} = {n[1] - part}"),
            Tenth(n[1], n[0] == 10)),
        ["mean"] = n =>
        {
            // Each move takes from the tallest what it has too much of, or what the lowest lacks.
            var now = n.ToArray();
            var mean = now.Sum() / now.Length;
            List<int> numbers = [now.Length, .. now];
            List<HelpFrame> frames = [new($"{string.Join(" + ", now)} = {now.Sum()}", "המגדלים לא שווים.")];
            while (now.Max() > mean)
            {
                int high = Array.IndexOf(now, now.Max()), low = Array.IndexOf(now, now.Min()), some = System.Math.Min(now[high] - mean, mean - now[low]);
                now[high] -= some;
                now[low] += some;
                numbers.AddRange(now);
                frames.Add(new($"{string.Join(" + ", now)} = {now.Sum()}", now.Max() == mean ? "כולם שווים. הסכום לא השתנה." : "העברנו מהגבוה אל הנמוך. הסכום לא השתנה."));
            }
            // All the same from the start: taken apart by one, so there is something to level.
            if (frames.Count == 1)
            {
                now[0]--;
                now[1]++;
                numbers = [now.Length, .. now, .. n];
                frames = [new($"{string.Join(" + ", now)} = {now.Sum()}", "המגדלים כמעט שווים."), new($"{string.Join(" + ", n)} = {n.Sum()}", "כולם שווים. הסכום לא השתנה.")];
            }
            return (Stages("towers", [.. numbers], "העבירו קוביות מהמגדלים הגבוהים אל הנמוכים, עד שכולם שווים.",
                    $"עכשיו בכל מגדל יש {mean}. זה הממוצע: כמה יש לכל אחד כשמחלקים שווה בשווה.", [.. frames]),
                mean == 5
                    ? S("לאחת יש 5 מדבקות ולשנייה 7. הן מתחלקות שווה בשווה. כמה מדבקות לכל אחת?", null, 6, "מחברים הכול, ומחלקים לשתיים.", "(5 + 7) : 2 = 6")
                    : S("לאחת יש 4 מדבקות ולשנייה 6. הן מתחלקות שווה בשווה. כמה מדבקות לכל אחת?", null, 5, "מחברים הכול, ומחלקים לשתיים.", "(4 + 6) : 2 = 5"));
        },
        ["simple-probability"] = n =>
        {
            int red = n[0], blue = n[1], t = red + blue;
            return (Stages("bag", [red, blue], "אלה כל הכדורים שבשקית. גלו מה כותבים למטה בשבר, ומה למעלה.",
                    "למטה: כל הכדורים. למעלה: רק האדומים.",
                [
                    new(null, "כל כדור יכול לצאת, באותו סיכוי."),
                    new($"{red} + {blue} = {t}", $"סופרים את כולם: {t}. זה המספר שלמטה."),
                    new($"{red}/{t}", $"סופרים רק אדומים: {red}. זה המספר שלמעלה."),
                ]),
                S($"בשקית {red} כדורים אדומים ו-{blue} כחולים. כמה כדורים יש בסך הכול?", null, t, "סופרים את כולם, מכל הצבעים.", $"{red} + {blue} = {t}"));
        },
        ["similar-side"] = n =>
        {
            int a = n[0], b = n[1], k = n[2];
            return (T("twins", [a, b], $"הגדילו את המשולש עד שהצלע הראשונה תהיה {a * k} ס\"מ.",
                    $"הצלע הראשונה גדלה פי {k}, וגם השנייה גדלה פי {k}: {b * k} ס\"מ.", k - 1,
                    To(1, 5).Select(i => new HelpFrame($"{a}·{i} = {a * i} ,  {b}·{i} = {b * i}", i == 1 ? "זה המשולש הקטן." : $"כל הצלעות גדלו פי {i}."))),
                Times(a, k));
        },
        ["system"] = n =>
        {
            int x = n[0], y = n[1], sum = x + y, gap = x - y;
            return (T("scales", [], $"x ו-y הם יחד תמיד {sum}. שנו את x עד שההפרש ביניהם יהיה {gap}.",
                    $"רק כש-x הוא {x} ו-y הוא {y} שתי המשוואות נכונות.", x,
                    To(0, sum).Select(i => new HelpFrame($"{i} + {sum - i} = {sum} ,  {i} {M} {sum - i} = {Bare(2 * i - sum)}",
                        2 * i - sum == gap ? $"ההפרש הוא {gap}." : 2 * i - sum < gap ? $"ההפרש עוד קטן מ-{gap}." : $"ההפרש כבר גדול מ-{gap}.", 2 * i - sum, gap)),
                    start: sum / 2),
                S("שני מספרים שווים, ויחד הם 10. כמה הוא כל אחד?", "2·x = 10", 5, "מחלקים לשניים. גם בשאלה מגיעים לשני x.", "10 : 2 = 5"));
        },
        ["absolute-value"] = n =>
        {
            int far = n[1] - n[0], other = far == 3 ? 2 : 3;
            return (T("walk", [.. To(0, far).Select(i => i - far)], $"התחילו ב-{L(Bare(-far))}, וספרו כמה צעדים יש עד 0.",
                    $"המרחק עד 0 הוא {far} צעדים. זה הערך המוחלט.", far,
                    To(0, far).Select(i => new HelpFrame(Bare(i - far), i == far ? "הגענו ל-0." : $"צעדים עד עכשיו: {i}."))),
                S($"כמה צעדים יש מ-{L(Bare(-other))} עד 0?", null, other, "מרחק הוא תמיד מספר חיובי, גם כשמתחילים משמאל לאפס.", $"|{M}{other}| = {other}"));
        },
        ["pythagoras"] = n =>
        {
            int a = n[0], b = n[1], c = n[2];
            return (Stages("side-squares", [a, b, c], "בנו ריבוע על כל צלע, אחת אחרי השנייה.",
                    $"שני הריבועים הקטנים יחד הם {c * c}, בדיוק כמו הגדול. הצלע של הגדול היא {c}.",
                [
                    new(null, "משולש עם זווית ישרה. היתר הוא הצלע הארוכה."),
                    new($"{a}·{a} = {a * a}", $"ריבוע על הצלע של {a}."),
                    new($"{b}·{b} = {b * b}", $"ריבוע על הצלע של {b}."),
                    new($"{a * a} + {b * b} = {c * c}", "הריבוע על היתר שווה לשניהם יחד."),
                ]),
                S("כמה ריבועים קטנים יש בריבוע שהצלע שלו כתובה כאן?", $"{a}{Sup(2)}", a * a, "בריבוע אומר: כפול עצמו.", $"{a}·{a} = {a * a}"));
        },

        // ---- Grade 7 ----
        ["sequence-term"] = n => (Machine(n[0], n[1], n[2], 1, 12, "n", $"המכונה מכפילה ב-{n[0]} ומוסיפה {n[1]}. הכניסו את המקום {n[2]}."), Product(n[0], n[2])),
        ["substitute"] = n => (Machine(n[0], n[1], n[2], 1, 8, "x", $"המכונה מכפילה ב-{n[0]} ו{(n[1] < 0 ? "מורידה" : "מוסיפה")} {System.Math.Abs(n[1])}. הכניסו את {n[2]} במקום x."), Product(n[0], n[2])),
        ["function-value"] = n => (Machine(n[0], n[1], n[2], 1, 10, "x", $"המכונה מכפילה ב-{n[0]} ומוסיפה {n[1]}. הכניסו לתוכה את {n[2]}."), Product(n[0], n[2])),
        ["like-terms"] = n =>
        {
            int a = n[0], b = n[1], c = n[2];
            return (Stages("dots", [a, a + b, a + b - c], "כל עיגול הוא x אחד. הוסיפו והורידו, וספרו כמה x נשארו.",
                    $"נשארו {a + b - c} עיגולים של x. זה המקדם.",
                [
                    new($"{a}·x", $"מתחילים עם {a} עיגולים של x."),
                    new($"{a}·x + {b}·x = {a + b}·x", $"מוסיפים עוד {b}."),
                    new($"{a + b}·x {M} {c}·x = {a + b - c}·x", $"מורידים {c}."),
                ], ["x"]),
                S($"בקערה {a} תפוחים, ומוסיפים עוד {b}. כמה תפוחים יש?", null, a + b, "עם x זה אותו דבר: סופרים כמה x יש.", $"{a}·x + {b}·x = {a + b}·x"));
        },
        ["order-of-operations"] = n =>
        {
            int a = n[0], b = n[1], c = n[2], d = n[3], end = a + b * c - d;
            return (Stages("walk", [.. To(0, b).Select(i => a + c * i), end], $"התחילו ב-{a}. קפצו {c} בכל פעם, {b} פעמים, ואז חזרו {d} אחורה.",
                    $"הכפל הוא כל הקפיצות יחד: {b * c}. לכן עושים אותו קודם. הגענו ל-{end}.",
                    [.. To(0, b).Select(i => new HelpFrame(i == 0 ? $"{a}" : $"{a} + {i}·{c} = {a + i * c}", i == 0 ? "כאן מתחילים." : $"קפיצות: {i} מתוך {b}.")),
                     new($"{a + b * c} {M} {d} = {end}", $"וחוזרים {d} אחורה.")]),
                Product(b, c));
        },
        ["power"] = n =>
        {
            int b = n[0], k = n[1];
            string Row(int count) => string.Join("·", Enumerable.Repeat(b, count));
            return (Stages("dots", [.. To(0, k).Select(i => Pow(b, i))], $"התחילו מאחד. בכל צעד כל עיגול הופך ל-{b}.",
                    $"כפלנו ב-{b} בדיוק {k} פעמים, והגענו ל-{Pow(b, k)}.",
                    [new("1", "עיגול אחד."), .. To(1, k).Select(i => new HelpFrame($"{(i == 1 ? $"1·{b}" : Row(i))} = {Pow(b, i)}", $"כפלנו ב-{b}. פעמים עד עכשיו: {i}."))]),
                S($"מה הכוונה ב-{L($"{b}{Sup(k)}")}?", null, Row(k), [b == 2 && k == 2 ? Row(3) : $"{b}·{k}", Row(k), $"{b} + {(b == 2 && k == 2 ? 1 : k)}"], $"המספר הקטן אומר כמה פעמים כותבים את {b} בכפל.", $"{b}{Sup(k)} = {Row(k)}"));
        },
        ["square-root"] = n =>
        {
            int x = n[0], other = x == 3 ? 4 : 3;
            return (T("square", [x * x], $"הגדילו את הריבוע עד שיהיו בו בדיוק {x * x} משבצות.",
                    $"בריבוע של {x * x} משבצות, הצלע היא {x}. זה השורש.", x - 1,
                    To(1, 15).Select(i => new HelpFrame($"{i}·{i} = {i * i}", i == x ? "בדיוק." : i < x ? "עוד מעט מדי משבצות." : "כבר יותר מדי משבצות."))),
                S("איזה מספר כפול עצמו נותן את זה?", $"□·□ = {other * other}", other, "אותו מספר פעמיים, בכפל.", $"{other}·{other} = {other * other}"));
        },
        ["box-surface"] = n =>
        {
            int a = n[0], b = n[1], c = n[2];
            int[] each = [a * b, a * b, b * c, b * c, a * c, a * c];
            return (Stages("faces", [a, b, c], "פתחנו את הקופסה. הניחו את הפאות אחת אחרי השנייה.",
                    $"יש 6 פאות, בשלושה זוגות שווים. יחד השטח הוא {each.Sum()}.",
                    [new(null, "לקופסה יש 6 פאות."), .. To(1, 6).Select(i => new HelpFrame($"{(i == 1 ? "" : $"{each.Take(i - 1).Sum()} + ")}{each[i - 1]}{(i == 1 ? "" : $" = {each.Take(i).Sum()}")}",
                        i % 2 == 1 ? $"פאה חדשה, מספר {i}." : "ועוד אחת, שווה לה, מהצד השני."))]),
                S($"פאה אחת היא מלבן של {a} על {b} ס\"מ. מהו השטח שלה בסמ\"ר?", null, a * b, "שטח של מלבן הוא אורך כפול רוחב.", $"{a}·{b} = {a * b}"));
        },
        ["linear-equation"] = n =>
        {
            int a = n[0], b = n[1], x = n[2], c = a * x + b;
            return (T("scales", [], "x הוא מספר שעוד לא יודעים. שנו אותו עד ששני הצדדים מאוזנים.",
                    $"המאזניים מאוזנים כש-x הוא {x}. זה הפתרון.", x, Scales(12, i => a * i + b, _ => c, i => $"{a}·{i} + {b} = {a * i + b}")),
                S("איזה מספר חסר כאן?", $"□ + {b} = {c}", a * x, $"זה מה ששווה {L($"{a}·x")}.", $"{c} {M} {b} = {a * x}"));
        },
        ["linear-equation-both-sides"] = n =>
        {
            int a = n[0], b = n[1], c = n[2], d = n[3], x = n[4];
            return (T("scales", [], "x הוא אותו מספר בשני הצדדים. שנו אותו עד ששני הצדדים מאוזנים.",
                    $"המאזניים מאוזנים כש-x הוא {x}. זה הפתרון.", x,
                    Scales(12, i => a * i + b, i => c * i + d, i => $"{a}·{i} + {b} = {a * i + b} ,  {c}·{i} + {d} = {c * i + d}")),
                S($"מצד אחד x מופיע {a} פעמים, ומצד שני {c}. מורידים את אותו מספר פעמים משני הצדדים. כמה פעמים x נשארו בצד הראשון?", $"{a} {M} {c}", a - c,
                    "כך x נשאר רק בצד אחד.", $"{a}·x {M} {c}·x = {(a - c == 1 ? "" : $"{a - c}·")}x"));
        },
        ["signed-add"] = n =>
        {
            int a = n[1], b = n[2];
            return n[0] == 0
                ? (T("walk", [.. To(0, b).Select(i => i - a)], $"התחילו ב-{L(Bare(-a))}, וצעדו {b} צעדים ימינה.", $"הגענו ל-{L(Bare(b - a))}.", b,
                        To(0, b).Select(i => new HelpFrame($"({M}{a}) + {i} = {Bare(i - a)}", $"צעדים: {i} מתוך {b}."))),
                    S($"הטמפרטורה הייתה {L(Bare(-a))} מעלות, ועלתה במעלה אחת. מהי עכשיו?", null, 1 - a, "כשעולים, מתקרבים לאפס.", $"({M}{a}) + 1 = {Bare(1 - a)}"))
                : (T("walk", [.. To(0, b + 2).Select(i => a - 2 + i)], $"בכל צעד מורידים מספר קטן יותר. המשיכו עד {L($"{a} {M} ({M}{b})")}.",
                        $"כשמורידים פחות, נשאר יותר. להוריד {L($"{M}{b}")} זה כמו להוסיף {b}: {a + b}.", b + 2,
                        To(0, b + 2).Select(i => new HelpFrame($"{a} {M} {N(2 - i)} = {Bare(a - 2 + i)}", i == 0 ? "כאן מתחילים." : "הורדנו פחות ב-1, ולכן נשאר יותר ב-1."))),
                    S("מה בא אחרי השניים האלה?", $"{a} {M} 1 = {a - 1} ,  {a} {M} 0 = {a} ,  {a} {M} ({M}1) = □", a + 1, "בכל פעם התוצאה גדלה ב-1.", $"{a} {M} ({M}1) = {a + 1}"));
        },
        ["signed-multiply"] = n =>
        {
            int a = n[1], b = n[2];
            return n[0] == 1
                ? (T("walk", [.. To(0, b).Select(i => -a * i)], $"התחילו ב-0, וקפצו {a} שמאלה, {b} פעמים.", $"הגענו ל-{L(Bare(-a * b))}. כל הקפיצות היו שמאלה, ולכן התוצאה שלילית.", b,
                        To(0, b).Select(i => new HelpFrame($"({M}{a})·{i} = {Bare(-a * i)}", $"קפיצות: {i} מתוך {b}."))),
                    S("כמה זה?", $"({M}{a}) + ({M}{a})", -2 * a, "פעמיים אותה קפיצה שמאלה.", $"({M}{a})·2 = {M}{2 * a}"))
                : (T("walk", [.. To(-2, b).Select(i => a * i)], $"בכל צעד כופלים במספר קטן יותר ב-1. המשיכו עד {L($"({M}{a})·({M}{b})")}.",
                        $"התוצאה עלתה ב-{a} בכל צעד, עברה את 0, והגיעה ל-{a * b}. לכן שלילי כפול שלילי הוא חיובי.", b + 2,
                        To(-2, b).Select(i => new HelpFrame($"({M}{a})·{N(-i)} = {Bare(a * i)}", i == -2 ? "כאן מתחילים." : $"התוצאה עלתה ב-{a}."))),
                    S("מה בא אחרי השניים האלה?", $"({M}{a})·1 = {M}{a} ,  ({M}{a})·0 = 0 ,  ({M}{a})·({M}1) = □", a, $"בכל פעם התוצאה גדלה ב-{a}.", $"({M}{a})·({M}1) = {a}"));
        },
        ["triangle-area"] = n =>
        {
            int b = n[0], h = n[1];
            return (Stages("half", [b, h], "סביב המשולש יש מלבן. גלו איזה חלק ממנו הוא המשולש.",
                    $"המשולש הוא בדיוק חצי מהמלבן: {b * h / 2}.",
                [
                    new($"{b}·{h} = {b * h}", "זה השטח של כל המלבן."),
                    new($"{b}·{h} = {b * h}", "חותכים את המלבן לאורך הגובה. מכל צד יש שני חלקים שווים."),
                    new($"{b * h} : 2 = {b * h / 2}", "מכל זוג, רק חלק אחד שייך למשולש."),
                ]),
                S($"מהו השטח של מלבן של {b} על {h} ס\"מ, בסמ\"ר?", null, b * h, "אורך כפול רוחב. המשולש הוא חצי מזה.", $"{b}·{h} = {b * h}"));
        },
        ["adjacent-angle"] = n => (Turn("angle", n[0], "הזווית הצמודה", "שתי הזוויות יחד ממלאות קו ישר, וזה תמיד 180°."),
            S("כמה מעלות יש בקו ישר, כשפותחים את הזווית עד הסוף?", null, "180", ["90", "180", "360"], "קו ישר הוא שתי זוויות ישרות.", "90 + 90 = 180")),
        ["triangle-angle"] = n =>
        {
            int a = n[0], b = n[1];
            return (Corners(a, b, 180 - a - b, $"עד הקו הישר חסרות {180 - a - b} מעלות. זו הזווית השלישית."),
                S("כמה מעלות יש בשתי הזוויות שכבר ידועות, ביחד?", $"{a} + {b}", a + b, "מה שחסר מכאן ועד 180 הוא הזווית השלישית.", $"{a} + {b} = {a + b}"));
        },

        // ---- Grades 5 and 6 ----
        ["equivalent-fraction"] = n =>
        {
            int a = n[0], b = n[1], k = n[2];
            return (T("cuts", [a, b], $"חתכו כל חלק לחלקים קטנים יותר, עד שיהיו {b * k} חלקים. הצבע לא זז.",
                    $"הצבוע נשאר באותו גודל, ועכשיו יש בו {a * k} חלקים. זה x.", k - 1,
                    To(1, 6).Select(i => new HelpFrame($"{a}/{b} = {a * i}/{b * i}", i == 1 ? "כאן מתחילים." : $"חתכנו כל חלק ל-{i}."))),
                Times(b, k));
        },
        ["fraction-add-subtract"] = n =>
        {
            int x = n[0], y = n[1], common = n[2];
            var add = n[3] == 1;
            return (T("parts", [x, common, n[3]], add ? $"כל החלקים באותו גודל. צבעו עוד {y}." : $"כל החלקים באותו גודל. הורידו {y}.",
                    $"מספר החלקים הצבועים: {(add ? x + y : x - y)}. גודל כל חלק לא השתנה, ולכן המספר שלמטה נשאר {common}.{((add ? x + y : x - y) == common ? " כל הפס צבוע: זה 1 שלם." : "")}", y,
                    To(0, y).Select(i => new HelpFrame($"{(add ? x + i : x - i)}/{common}",
                        i == 0 ? $"הפס חתוך ל-{common} חלקים שווים." : $"{(add ? "צבענו" : "הורדנו")} עד עכשיו: {i}."))),
                S($"מספר החלקים הצבועים: {x}. {(add ? "צובעים עוד" : "מורידים")}: {y}. כמה חלקים צבועים עכשיו?", null, add ? x + y : x - y,
                    "סופרים חלקים באותו גודל, כמו שסופרים תפוחים.", $"{x} {(add ? "+" : M)} {y} = {(add ? x + y : x - y)}"));
        },
        ["rectangle-area"] = n => (Rows(n[0], n[1], 12, $"בכל שורה {n[0]} ריבועים. הוסיפו שורות עד הרוחב, {n[1]}.",
                $"המלבן מלא: {n[1]} שורות של {n[0]} ריבועים, ויחד {n[0] * n[1]}. זה השטח."),
            S($"בשורה אחת יש {n[0]} ריבועים. כמה יש בשתי שורות?", null, 2 * n[0], "פעמיים אותה שורה.", $"{n[0]} + {n[0]} = {2 * n[0]}")),
        ["box-volume"] = n =>
        {
            int a = n[0], b = n[1], c = n[2];
            return (T("layers", [a, b], $"בכל שכבה {a * b} קוביות. הוסיפו שכבות עד הגובה, {c}.",
                    $"הקופסה מלאה: {c} שכבות של {a * b} קוביות, ויחד {a * b * c}. זה הנפח.", c,
                    To(0, 6).Select(i => new HelpFrame($"{a * b}·{i} = {a * b * i}", $"שכבות: {i}."))),
                S($"בשכבה אחת יש {b} שורות, ובכל שורה {a} קוביות. כמה קוביות בשכבה?", null, a * b, "שורות כפול מה שיש בכל שורה.", $"{a}·{b} = {a * b}"));
        },

        // ---- Grades 3 and 4 ----
        ["add-subtract"] = n =>
        {
            int a = n[0], sign = n[1], b = n[2];
            List<int> at = [a];
            List<HelpFrame> frames = [new($"{a}", "כאן מתחילים.")];
            foreach (var jump in new[] { b / 100 * 100, b % 100 / 10 * 10, b % 10 }.Where(j => j > 0))
            {
                var next = at[^1] + sign * jump;
                frames.Add(new($"{at[^1]} {(sign > 0 ? "+" : M)} {jump} = {next}", $"קופצים {jump} {(sign > 0 ? "קדימה" : "אחורה")}."));
                at.Add(next);
            }
            return (Stages("walk", [.. at], $"התחילו ב-{a}, וקפצו {b} {(sign > 0 ? "קדימה" : "אחורה")}, בקפיצות קלות.", $"אחרי כל הקפיצות הגענו ל-{at[^1]}.", [.. frames]),
                S("רק קפיצה אחת של עשר. לאן מגיעים?", $"{a} {(sign > 0 ? "+" : M)} 10", a + 10 * sign, "רק ספרת העשרות משתנה, ולפעמים גם המאות.", $"{a} {(sign > 0 ? "+" : M)} 10 = {a + 10 * sign}"));
        },
        ["times-table"] = n => (Rows(n[0], n[1], 10, $"בכל שורה {n[0]}. הוסיפו שורות עד שיהיו {n[1]}.", $"{n[1]} שורות של {n[0]} הן יחד {n[0] * n[1]}."),
            S($"בשורה אחת יש {n[0]}. כמה יש בשתי שורות?", $"{n[0]} + {n[0]}", 2 * n[0], "פעמיים אותה שורה. משם ממשיכים להוסיף שורות.", $"{n[0]}·2 = {2 * n[0]}")),
        ["division-facts"] = n => (Rows(n[0], n[1], 10, $"בכל שורה {n[0]}. הוסיפו שורות עד שיהיו בדיוק {n[0] * n[1]}.", $"נכנסו {n[1]} שורות. לכן זו התשובה: {n[1]}."),
            S($"יש {2 * n[0]} עיגולים, ובכל שורה {n[0]}. כמה שורות יש?", $"{2 * n[0]} : {n[0]}", 2, $"שורה אחת היא {n[0]}, ושתי שורות הן {2 * n[0]}.", $"{n[0]}·2 = {2 * n[0]}")),
        ["multiply-digits"] = n =>
        {
            int tens = n[0], ones = n[1], b = n[2];
            return (Stages("cut-rect", [System.Math.Max(8, tens / 4), System.Math.Max(3, ones / 2), 5], "זה מלבן אחד. חתכו אותו לשני חלקים קלים.",
                    $"שני החלקים יחד: {(tens + ones) * b}.",
                [
                    new($"{tens + ones}·{b}", $"הצלע הארוכה היא {tens + ones}, והקצרה היא {b}."),
                    new($"{tens}·{b} = {tens * b}", "החלק של העשרות."),
                    new($"{ones}·{b} = {ones * b}", "החלק של האחדות."),
                    new($"{tens * b} + {ones * b} = {(tens + ones) * b}", "מחברים את שני החלקים."),
                ], [$"{tens}", $"{ones}", $"{b}"]),
                S("מתחילים מהחלק של העשרות. כמה זה?", $"{tens}·{b}", tens * b, $"קודם {L($"{tens / 10}·{b}")}, ואז פי 10.", $"{tens / 10}·{b} = {tens / 10 * b} ,  {tens}·{b} = {tens * b}"));
        },
        ["fraction-of-amount"] = n =>
        {
            int all = n[0], b = n[1], a = n[2], k = n[3];
            return (T("groups", [b, k], $"כל {all} הילדים מחולקים ל-{b} קבוצות שוות. סמנו את הקבוצות שיצאו לטיול: {a}.",
                    $"בכל קבוצה {k}, ומספר הקבוצות שיצאו הוא {a}. יחד {a * k}.", a,
                    To(0, b).Select(i => new HelpFrame($"{i}·{k} = {i * k}", $"קבוצות מסומנות: {i} מתוך {b}."))),
                S($"מחלקים {all} ילדים ל-{b} קבוצות שוות. כמה ילדים בכל קבוצה?", $"{all} : {b}", k, "מחלקים שווה בשווה.", $"{all} : {b} = {k}"));
        },
        ["compare-fractions"] = n =>
        {
            int a = n[0], b = n[1], c = n[2], d = n[3];
            var first = a * d > c * b;
            var big = first ? $"{a}/{b}" : $"{c}/{d}";
            return (Stages("two-fractions", [a, b, c, d], "שני פסים באותו אורך. צבעו בכל אחד את השבר שלו.",
                    $"הצבוע של {L(big)} ארוך יותר, ולכן הוא השבר הגדול.",
                [
                    new(null, b == d ? "שני הפסים חתוכים לחלקים באותו גודל." : "בפס שחתוך ליותר חלקים, כל חלק קטן יותר."),
                    new($"{a}/{b}", "צבענו את הפס הראשון."),
                    new(first ? $"{a}/{b} > {c}/{d}" : $"{a}/{b} < {c}/{d}", "צבענו גם את השני. איזה צבע ארוך יותר?"),
                ]),
                b == d
                    ? S("כל החלקים באותו גודל. מה יותר?", null, $"{System.Math.Max(a, c)}", [$"{a}", $"{c}"], "כשהחלקים באותו גודל, יותר חלקים זה יותר.", $"{System.Math.Max(a, c)} > {System.Math.Min(a, c)}")
                    : S($"חותכים עוגה אחת ל-{b} פרוסות שוות, ועוגה שנייה ל-{d}. באיזו חלוקה כל פרוסה גדולה יותר?", null, $"{System.Math.Min(b, d)}", [$"{b}", $"{d}"],
                        "פחות פרוסות, אז כל פרוסה גדולה יותר.", $"1/{System.Math.Min(b, d)} > 1/{System.Math.Max(b, d)}"));
        },
    };

    private static HelpSmall Product(int a, int b) =>
        S("קודם רק הכפל. כמה זה?", $"{a}·{b}", a * b, "אחרי הכפל ממשיכים בשאר התרגיל.", $"{a}·{b} = {a * b}");

    private static HelpSmall Tenth(int whole, bool half) => half
        ? S($"50% הם חצי. כמה הם 50% מתוך {whole}?", null, whole / 2, "חצי: מחלקים לשתיים.", $"{whole} : 2 = {whole / 2}")
        : S($"10% הם חלק אחד מתוך עשרה. כמה הם 10% מתוך {whole}?", null, whole / 10, "מחלקים ל-10 חלקים שווים. מכאן קל להגיע לשאר האחוזים.", $"{whole} : 10 = {whole / 10}");

    private static HelpTry Percent(int p, int whole, string found, Func<int, int, string> math) =>
        T("percent", [whole], $"כל הפס הוא {whole}, כלומר 100%. צבעו {p}% ממנו.", found, p / 5,
            To(0, 20).Select(i => new HelpFrame(math(i * 5, i * whole / 20), $"צבועים {i * 5}%, וזה {i * whole / 20}.")));

    private static HelpTry Machine(int a, int b, int x, int from, int to, string letter, string task) =>
        T("machine", [], task, $"נכנס {x}, ויצא {L(Bare(a * x + b))}.", x - from,
            To(from, to).Select(i => new HelpFrame($"{a}·{i} {Plus(b)} = {Bare(a * i + b)}", $"במקום {letter} יש עכשיו {i}.", i, a * i + b)), start: x == from ? to - from : 0);

    private static HelpTry Rows(int across, int rows, int most, string task, string found) =>
        T("grid", [across], task, found, rows, To(0, most).Select(i => new HelpFrame($"{across}·{i} = {across * i}", $"שורות: {i}.")));

    /// <summary>A line that turns until one angle is as in the question; the other angle is what is asked for.</summary>
    internal static HelpTry Turn(string kind, int angle, string other, string why)
    {
        List<int> at = [.. To(1, 17).Select(i => 10 * i).Append(angle).Distinct().Order()];
        return T(kind, [.. at], $"סובבו עד שהזווית הצבועה תהיה {angle}°.", $"{why} {other} היא {180 - angle}°.", at.IndexOf(angle),
            at.Select(d => new HelpFrame($"{d} + {180 - d} = 180", d == angle ? "זו הזווית שבשאלה." : $"עכשיו הזווית הצבועה היא {d}°.")));
    }

    /// <summary>The corners of a triangle, put side by side until they fill a straight line.</summary>
    private static HelpTry Corners(int a, int b, int c, string found) =>
        Stages("corners", [a, b, c], "גזרו את הפינות של המשולש, והניחו אותן אחת ליד השנייה.", $"שלוש הפינות ממלאות קו ישר, 180°. {found}",
        [
            new(null, "אלה שלוש הפינות של המשולש."),
            new($"{a}", $"הנחנו פינה של {a}°."),
            new($"{a} + {b} = {a + b}", $"הנחנו לידה פינה של {b}°."),
            new($"{a} + {b} + {c} = 180", "הפינה השלישית סוגרת בדיוק קו ישר."),
        ]);
}
