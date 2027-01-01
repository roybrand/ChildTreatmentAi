using System.Globalization;
using System.Numerics;

namespace ChildTreatment.Api.Learning;

/// <summary>An exact fraction, so an answer is compared without rounding.</summary>
public readonly record struct Rational
{
    public BigInteger Numerator { get; }
    public BigInteger Denominator { get; }

    public Rational(BigInteger numerator, BigInteger denominator)
    {
        if (denominator.IsZero)
            throw new DivideByZeroException();
        if (denominator.Sign < 0)
            (numerator, denominator) = (-numerator, -denominator);
        var gcd = BigInteger.GreatestCommonDivisor(BigInteger.Abs(numerator), denominator);
        Numerator = numerator / gcd;
        Denominator = denominator / gcd;
    }

    public static implicit operator Rational(int value) => new(value, 1);

    /// <summary>Reads what a learner typed: a whole number, a fraction such as 3/8, or a decimal such as 0.375.</summary>
    public static bool TryParse(string? text, out Rational value)
    {
        value = default;
        text = text?.Trim().Replace('−', '-').Replace(',', '.').Replace(" ", "");
        if (string.IsNullOrEmpty(text) || text.Length > 30)
            return false;

        var parts = text.Split('/');
        if (parts.Length == 2 && TryDecimal(parts[0], out var top) && TryDecimal(parts[1], out var bottom) &&
            !bottom.Numerator.IsZero)
        {
            value = new Rational(top.Numerator * bottom.Denominator, top.Denominator * bottom.Numerator);
            return true;
        }
        return parts.Length == 1 && TryDecimal(text, out value);
    }

    private static bool TryDecimal(string text, out Rational value)
    {
        value = default;
        if (!decimal.TryParse(text, NumberStyles.AllowLeadingSign | NumberStyles.AllowDecimalPoint,
                CultureInfo.InvariantCulture, out var number))
            return false;

        var scale = (decimal.GetBits(number)[3] >> 16) & 0xFF;
        var denominator = BigInteger.Pow(10, scale);
        value = new Rational(new BigInteger(number * (decimal)denominator), denominator);
        return true;
    }

    public override string ToString() => Denominator.IsOne ? Numerator.ToString() : $"{Numerator}/{Denominator}";
}

/// <summary>A sentence in Hebrew, with an optional line of mathematics shown left to right under it.</summary>
public sealed record Line(string Text, string? Math = null);

/// <summary>
/// The learner's world, for telling a question as a story: the place, and the things made or sold there
/// as a plural noun. The sentences around them are written in code so that they stay grammatical
/// whatever the noun: no verb or adjective in them agrees with it.
/// </summary>
public sealed record Story(string Place, IReadOnlyList<string> Things)
{
    /// <summary>Reads the things from the world's list, which separates them with commas.</summary>
    public static Story From(string place, string items)
    {
        var things = items.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        return new Story(place, things.Length == 0 ? ["מוצרים"] : things);
    }

    /// <summary>
    /// One of the things, chosen by a number taken from the question itself, so questions vary across the
    /// world and the same question always names the same thing.
    /// </summary>
    public string Thing(int key) => Things[Math.Abs(key) % Things.Count];
}

/// <summary>One question. Every number in it, its answer, and its explanation are made by code.</summary>
/// <param name="More">A second explanation, told another way, for a learner the first one did not reach.</param>
/// <param name="Choices">When given, the learner picks one of these, and the answer is its place in the list, from 0.</param>
/// <param name="Game">The numbers of a hands-on game that asks the same question, for the app to play:
/// balance: Numbers[0]·x + Numbers[1] = Numbers[2], as boxes and single things on two pans.
/// towers: one tower of blocks per number, levelled until all are the same height, which is the mean.</param>
/// <param name="Slips">Common wrong answers to this question, each worked out by code from the same numbers the
/// way the mistake would make it, with a hint about that one mistake.</param>
/// <param name="OfX">The answer is the number before x, so "4x" is as right as "4".</param>
/// <param name="Of">The numbers the question was made of, for the help in <see cref="HelpBank"/>.</param>
/// <param name="Picture">What the question is about, when it has to be seen: a graph to read, a point on axes. Its caption
/// says the same in words, for a learner who listens.</param>
/// <param name="Try">The picture to move for help, when the question was made together with it.</param>
/// <param name="Small">The smaller question that goes with <paramref name="Try"/>.</param>
/// <param name="Figure">A drawing of what is given, from <see cref="Figures"/>. It helps, and the question can be read without it.</param>
public sealed record Question(
    Line Ask, Rational Answer, IReadOnlyList<Line> Steps, Visual? Visual = null, IReadOnlyList<Line>? More = null,
    IReadOnlyList<string>? Choices = null, Visual? Game = null, IReadOnlyList<Slip>? Slips = null, bool OfX = false,
    IReadOnlyList<int>? Of = null, Visual? Picture = null, HelpTry? Try = null, HelpSmall? Small = null,
    Visual? Figure = null);

/// <summary>
/// A known mistake: the wrong answer it leads to, and a hint about that step. The hint points to the step and
/// does not give the answer. It speaks of the mistake, never of the learner, and fits a boy and a girl.
/// </summary>
public sealed record Slip(Rational Wrong, string Hint);

/// <summary>
/// A picture of the solution, as numbers for the app to draw. The drawing is the app's; what it shows
/// is decided here, by code, from the same numbers as the answer.
/// </summary>
/// <param name="Kind">shelves: two shelves holding Numbers[0] and Numbers[1] groups of Numbers[2] things each.
/// percent: Numbers[0] percent of Numbers[1] is Numbers[2].
/// square: (x + Numbers[0])² as a square cut into x², two rectangles of x by Numbers[0], and Numbers[0]².
/// rectangle: Numbers[0]·(x + Numbers[1]) as a rectangle cut into Numbers[0] by x and Numbers[0] by Numbers[1].
/// rows: Numbers[0] rows of Numbers[1] things, a times table.
/// share: Numbers[0] things dealt out in rounds into Numbers[1] equal groups.
/// groups: Numbers[0] things in Numbers[1] equal groups, of which the first Numbers[2] are lit.
/// fraction-split: a bar in Numbers[1] parts, Numbers[0] filled, each part then cut into Numbers[2].
/// fraction-compare: two bars, Numbers[0]/Numbers[1] and Numbers[2]/Numbers[3], in the order of the choices.
/// fraction-add: a bar in Numbers[2] parts: Numbers[0] filled, then Numbers[1] more added, or taken away
/// when Numbers[3] is 0.
/// thermometer: from Numbers[0], Numbers[1] steps up.
/// grid: a rectangle of Numbers[0] by Numbers[1] unit squares.
/// aim: a ball on a straight line, kicked at Numbers[0] degrees from its right side, as a game.
/// wrap: a gift to wrap, as a game: a lid of Numbers[0] by Numbers[1] squares, or a box of Numbers[0] by
/// Numbers[1] by Numbers[2].
/// roots: a parabola from x = 0. Numbers[0] and Numbers[1] are where it is 0, and after them its y for each x.
/// factors: Numbers[0] written Numbers[1] times and then Numbers[2] more times, in one row.
/// pairs: everything two draws can bring, when Numbers[0] of Numbers[1] things fit.
/// parallelogram: with an angle of Numbers[0] degrees and the one beside it.
/// midsegment: a triangle with a side of Numbers[0], and the line between the middles of the other two.
/// diagonals: a right triangle whose longest side is Numbers[0], completed to a rectangle.
/// graph: a curve or a line. Numbers[0] is the first x, and after it is the y of each x from there. A point
/// on it stops at the lowest place.
/// triangle: a triangle with base Numbers[0] and height Numbers[1], as half of the rectangle around it.
/// figure: a drawing made of parts, listed at <see cref="Figures"/>.</param>
/// <param name="Labels">Names for the parts of the picture, when it has named parts: the two sides of a share.</param>
/// <param name="Caption">What the picture shows, in words. With it, the kind is one of the pictures that move, listed at
/// <see cref="HelpTry"/>: it plays from its first frame to frame <paramref name="At"/>, out of <paramref name="Frames"/>.</param>
public sealed record Visual(
    string Kind, IReadOnlyList<int> Numbers, IReadOnlyList<string>? Labels = null, string? Caption = null, int At = 0, int Frames = 1);

/// <summary>
/// Makes questions for the sub-topics of the curriculum. A question is rebuilt from its generator's
/// name and a seed, so an answer can be checked later without storing the question.
/// </summary>
public static class QuestionBank
{
    private const string M = "−";

    /// <summary>Every generator: the mathematics ones here and in <see cref="TopicQuestions"/>, and the English ones in <see cref="EnglishBank"/>.</summary>
    public static IReadOnlyCollection<string> Generators => [.. Makers.Keys, .. TopicQuestions.Makers.Keys, .. EnglishBank.Makers.Keys];

    /// <param name="story">When given, a question that has a story is told in this world. The numbers, the
    /// answer, and the steps are the same either way, so an answer is checked without knowing the world.</param>
    /// <param name="easy">Smaller numbers, for the question that follows one the learner did not get.</param>
    public static Question Make(string generator, int seed, Story? story = null, bool easy = false) =>
        EnglishBank.Makers.TryGetValue(generator, out var english)
            ? english(new Random(seed))
            : TopicQuestions.Makers.TryGetValue(generator, out var topic)
            ? topic(easy ? new EasyRandom(seed) : new Random(seed))
            : Makers[generator](easy ? new EasyRandom(seed) : new Random(seed), story);

    /// <summary>The generators that also have questions small enough to be acted out with things in the hand.</summary>
    public static bool HasSmall(string generator) => generator is "times-table" or "add-subtract";

    /// <summary>
    /// A question small enough to be acted out: up to four groups of up to five, or taking some away from no more
    /// than twelve. The steps speak of what can be seen and counted, and not of a method for big numbers.
    /// </summary>
    public static Question MakeSmall(string generator, int seed)
    {
        var r = new Random(seed);
        if (generator == "times-table")
        {
            int groups = r.Next(2, 5), each = r.Next(2, 6);
            var all = groups * each;
            return Q("כמה ביחד?", $"{groups}·{each}", all,
                new Line($"יש {groups} קבוצות, ובכל קבוצה {each}."),
                new Line("מוסיפים קבוצה אחרי קבוצה.", $"{string.Join(" + ", Enumerable.Repeat(each, groups))} = {all}"),
                new Line("כותבים את זה בקצרה.", $"{groups}·{each} = {all}")) with
            {
                Visual = new Visual("rows", [groups, each]),
                Slips = Slips(all,
                    (groups + each, $"יש {groups} קבוצות, ובכל קבוצה {each}. סופרים את מה שבתוך כל הקבוצות."),
                    (all - each, "קרוב מאוד: חסרה עוד קבוצה."),
                    (each, "זה מה שיש בקבוצה הראשונה. סופרים גם את האחרות.")),
            };
        }
        if (generator != "add-subtract")
            throw new ArgumentException($"{generator} has no small questions.", nameof(generator));

        var start = r.Next(5, 13);
        var taken = r.Next(2, Math.Min(start - 1, 7));
        return Q("כמה נשארו?", $"{start} {M} {taken}", start - taken,
            new Line($"בהתחלה יש {start}."),
            new Line($"מורידים {taken}, וסופרים את מה שנשאר.", $"{start} {M} {taken} = {start - taken}")) with
        {
            Slips = Slips(start - taken,
                (start + taken, "נראה שהמספרים חוברו. כשמורידים, נשארים פחות."),
                (taken, "זה מה שירד. סופרים את מה שנשאר."),
                (start, "זה מה שהיה בהתחלה. סופרים את מה שנשאר.")),
        };
    }

    /// <summary>Marks a question as an easy one. Every range a generator draws from is narrowed to its low end.</summary>
    private sealed class EasyRandom(int seed) : Random(seed);

    /// <summary>The generators whose questions can be told as a story from the learner's world.</summary>
    public static readonly IReadOnlySet<string> WithStory = new HashSet<string>
    {
        "order-of-operations", "rectangle-area", "box-volume", "linear-equation", "ratio-share",
        "proportion", "percent-of", "percent-change", "mean",
    };

    /// <summary>The question is to be an easy one.</summary>
    internal static bool IsEasy(Random r) => r is EasyRandom;

    internal static int R(Random r, int from, int to)
    {
        if (r is not EasyRandom)
            return r.Next(from, to + 1);

        // An easy question keeps the small end of each range, with at least two values to choose from.
        // A range that crosses zero keeps its small positive numbers, since a negative is not easier.
        var low = from < 0 && to > 0 ? 1 : from;
        return r.Next(low, Math.Min(to, low + Math.Max(1, (to - low) / 3)) + 1);
    }
    internal static T Pick<T>(Random r, params T[] options) => options[r.Next(options.Length)];
    /// <summary>A number as a term after the first: "+ 5" or "− 5".</summary>
    private static string Plus(int n) => n < 0 ? $"{M} {-n}" : $"+ {n}";
    /// <summary>A number that may be negative, in brackets when it is.</summary>
    private static string N(int n) => n < 0 ? $"({M}{-n})" : $"{n}";
    private static string Sup(int n) => string.Concat(n.ToString().Select(c => c == '-' ? '⁻' : "⁰¹²³⁴⁵⁶⁷⁸⁹"[c - '0']));
    private static Question Q(string ask, string? math, Rational answer, params Line[] steps) =>
        new(new Line(ask, math), answer, steps);
    private static Question Q(int[] of, string ask, string? math, Rational answer, params Line[] steps) =>
        Q(ask, math, answer, steps) with { Of = of };

    /// <summary>
    /// The slips of a question. A slip that would land on the right answer is dropped, and so are two slips
    /// that land on the same wrong answer: a hint is given only when the answer can mean that one mistake.
    /// </summary>
    internal static List<Slip> Slips(Rational answer, params (Rational? Wrong, string Hint)[] slips) =>
        slips
            .Where(s => s.Wrong is { } w && w != answer)
            .Select(s => new Slip(s.Wrong!.Value, s.Hint))
            .GroupBy(s => s.Wrong)
            .Where(g => g.Count() == 1)
            .Select(g => g.First())
            .ToList();

    /// <summary>The slips of a length that is half of another: the whole length, and twice of it.</summary>
    private static List<Slip> Halves(int whole, string same) =>
        Slips(whole / 2, (whole, same), (2 * whole, "כאן מחפשים חצי, אז מחלקים ב-2 ולא כופלים."));

    /// <summary>A fraction, or nothing when its denominator would not be a positive number.</summary>
    internal static Rational? Frac(int numerator, int denominator) =>
        denominator > 0 ? new Rational(numerator, denominator) : null;

    /// <summary>A whole-number quotient, or nothing when it does not divide.</summary>
    internal static Rational? Whole(int numerator, int denominator) =>
        denominator != 0 && numerator % denominator == 0 ? numerator / denominator : null;

    private static readonly Dictionary<string, Func<Random, Story?, Question>> Makers = new()
    {
        // ---- Grades 3 and 4: the foundations that later grades stand on ----
        ["add-subtract"] = (r, w) =>
        {
            var add = r.Next(2) == 0;
            int a = R(r, 200, 780), b = R(r, 45, 199);
            if (b % 10 == 0)
                b++;
            var tens = b - b % 10;
            var ones = b % 10;
            var sign = add ? "+" : M;
            var middle = add ? a + tens : a - tens;
            var end = add ? middle + ones : middle - ones;
            return Q([a, add ? 1 : -1, b], "חשבו.", $"{a} {sign} {b}", end,
                new Line($"מפרקים את {b} ל-{tens} ול-{ones}. קודם {(add ? "מוסיפים" : "מחסרים")} {tens}.", $"{a} {sign} {tens} = {middle}"),
                new Line($"ועכשיו {(add ? "מוסיפים" : "מחסרים")} {ones}.", $"{middle} {sign} {ones} = {end}"));
        },
        ["times-table"] = (r, w) =>
        {
            int a = R(r, 3, 10), b = R(r, 3, 10);
            return Q([a, b], "חשבו.", $"{a}·{b}", a * b,
                new Line($"אפשר להתחיל ממכפלה שכבר מכירים: {a} פעמים {b - 1}.", $"{a}·{b - 1} = {a * (b - 1)}"),
                new Line($"ועוד קבוצה אחת של {a}.", $"{a * (b - 1)} + {a} = {a * b}")) with
            {
                Visual = new Visual("rows", [b, a]),
                Slips = Slips(a * b,
                    (a + b, $"נראה שהמספרים חוברו. בכפל לוקחים {b} קבוצות, ובכל אחת {a}."),
                    (a * (b - 1), $"קרוב מאוד: חסרה עוד קבוצה אחת של {a}."),
                    (a * (b + 1), $"קרוב מאוד: יש כאן קבוצה אחת של {a} יותר מדי."),
                    (b * (a - 1), $"קרוב מאוד: חסרה עוד קבוצה אחת של {b}."),
                    (b * (a + 1), $"קרוב מאוד: יש כאן קבוצה אחת של {b} יותר מדי.")),
            };
        },
        ["division-facts"] = (r, w) =>
        {
            int a = R(r, 2, 9), b = R(r, 2, 10);
            return Q([a, b], "חשבו.", $"{a * b} : {a}", b,
                new Line($"חילוק הוא ההפך של כפל. שואלים: במה מכפילים את {a} כדי לקבל {a * b}?"),
                new Line("מוצאים בלוח הכפל.", $"{a}·{b} = {a * b}"),
                new Line("ולכן:", $"{a * b} : {a} = {b}")) with { Visual = new Visual("share", [a * b, a]) };
        },
        ["multiply-digits"] = (r, w) =>
        {
            int a = R(r, 12, 49), b = R(r, 2, 9);
            if (a % 10 == 0)
                a++;
            var tens = a - a % 10;
            var ones = a % 10;
            return Q([tens, ones, b], "חשבו.", $"{a}·{b}", a * b,
                new Line($"מפרקים את {a} לעשרות ולאחדות.", $"{a} = {tens} + {ones}"),
                new Line("מכפילים כל חלק בנפרד.", $"{tens}·{b} = {tens * b}"),
                new Line("ועוד חלק אחד.", $"{ones}·{b} = {ones * b}"),
                new Line("מחברים את שני החלקים.", $"{tens * b} + {ones * b} = {a * b}")) with
            {
                Slips = Slips(a * b,
                    (tens * b + ones, $"נראה שהאחדות, {ones}, לא הוכפלו ב-{b}. מכפילים כל חלק, ואז מחברים."),
                    (tens * b, $"חסר החלק של האחדות: גם {ones}·{b} נכנס לסכום."),
                    (tens / 10 * b + ones * b, $"הספרה {tens / 10} עומדת במקום העשרות, אז היא {tens}. מכפילים את {tens} ב-{b}.")),
            };
        },
        ["fraction-of-amount"] = (r, w) =>
        {
            int b = R(r, 2, 8), a = R(r, 1, b - 1), k = R(r, 2, 9);
            var n = b * k;
            // The number of groups that went is given after a colon, so no word has to agree with it.
            return Q([n, b, a, k], $"בכיתה {n} ילדים. מחלקים אותם ל-{b} קבוצות שוות. מספר הקבוצות שיצאו לטיול: {a}. כמה ילדים יצאו לטיול?", null, a * k,
                new Line($"קודם מחלקים את {n} ל-{b} קבוצות שוות.", $"{n} : {b} = {k}"),
                new Line("זה הגודל של כל קבוצה. עכשיו מכפילים במספר הקבוצות ששואלים עליהן.", $"{a}·{k} = {a * k}")) with { Visual = new Visual("groups", [n, b, a]) };
        },
        ["compare-fractions"] = (r, w) =>
        {
            string first, second, why;
            bool firstBigger;
            if (r.Next(2) == 0)
            {
                // The same denominator: the parts are the same size, so more parts is more.
                int d = R(r, 3, 12), x = R(r, 1, d - 1), y = R(r, 1, d - 1);
                if (x == y)
                    y = x == d - 1 ? x - 1 : x + 1;
                first = $"{x}/{d}";
                second = $"{y}/{d}";
                firstBigger = x > y;
                var (big, small) = firstBigger ? (x, y) : (y, x);
                why = $"{big}/{d} > {small}/{d}";
            }
            else
            {
                // The same numerator: the more pieces the whole is cut into, the smaller each piece.
                int n = R(r, 1, 3), d = R(r, 4, 10), e = R(r, 4, 10);
                if (d == e)
                    e = d + 1;
                first = $"{n}/{d}";
                second = $"{n}/{e}";
                firstBigger = d < e;
                var (big, small) = firstBigger ? (d, e) : (e, d);
                why = $"{n}/{big} > {n}/{small}";
            }
            // The two choices are shown in a random order; the answer is the place of the bigger one.
            var swap = r.Next(2) == 0;
            List<string> choices = swap ? [second, first] : [first, second];
            var answer = choices.IndexOf(firstBigger ? first : second);
            var sameDenominator = first.Split('/')[1] == second.Split('/')[1];
            return new Question(
                new Line("איזה שבר גדול יותר?"), answer,
                [
                    new Line(sameDenominator
                        ? "במכנה אותו מספר, כלומר החלקים באותו גודל. כשיש יותר חלקים, יש יותר."
                        : "במונה אותו מספר. כשמחלקים לחלקים רבים יותר, כל חלק קטן יותר, ולכן השבר קטן יותר.", why),
                ],
                Choices: choices,
                Of: [.. choices.SelectMany(c => c.Split('/').Select(int.Parse))],
                Visual: new Visual("fraction-compare", [.. choices.SelectMany(c => c.Split('/').Select(int.Parse))]));
        },
        ["fraction-add-subtract"] = (r, w) =>
        {
            int d = R(r, 2, 6), k = R(r, 1, 3);
            var common = d * k;
            var add = r.Next(2) == 0;
            (int Num, int Den) x = (R(r, 1, d - 1), d), y = (R(r, 1, common - 1), common);
            // A subtraction takes the smaller from the larger, so nothing falls below zero.
            var cross = x.Num * y.Den - y.Num * x.Den;
            if (!add && cross < 0)
                (x, y) = (y, x);
            if (!add && cross == 0)
                add = true;

            var sign = add ? "+" : M;
            int xn = x.Num * (common / x.Den), yn = y.Num * (common / y.Den);
            var total = add ? xn + yn : xn - yn;
            var answer = new Rational(total, common);

            var steps = new List<Line>();
            foreach (var (num, den, expanded) in new[] { (x.Num, x.Den, xn), (y.Num, y.Den, yn) })
            {
                if (den != common)
                    steps.Add(new Line($"כדי שיהיה מכנה משותף, מרחיבים את {num}/{den} כך שהמכנה יהיה {common}.",
                        $"{num}/{den} = {expanded}/{common}"));
            }
            steps.Add(new Line(
                add ? "המכנים שווים, אז מחברים את המונים. המכנה נשאר." : "המכנים שווים, אז מחסרים את המונים. המכנה נשאר.",
                $"{xn}/{common} {sign} {yn}/{common} = {total}/{common}"));
            if (answer.Numerator != total || answer.Denominator != common)
                steps.Add(new Line("אם אפשר, מצמצמים.", $"{total}/{common} = {answer}"));
            var verb = add ? "מחברים" : "מחסרים";
            return Q([xn, yn, common, add ? 1 : 0], "חשבו. אפשר לכתוב את התשובה כשבר.", $"{x.Num}/{x.Den} {sign} {y.Num}/{y.Den}", answer, [.. steps])
                with
                {
                    Visual = new Visual("fraction-add", [xn, yn, common, add ? 1 : 0]),
                    Slips = Slips(answer,
                        (Frac(add ? x.Num + y.Num : x.Num - y.Num, add ? x.Den + y.Den : x.Den - y.Den),
                            $"נראה ש{(add ? "חוברו" : "חוסרו")} גם המכנים. המכנה אומר לכמה חלקים חתכו את השלם, והוא נשאר. מביאים למכנה משותף, ו{verb} רק את המונים."),
                        (Frac(add ? x.Num + y.Num : x.Num - y.Num, common),
                            "המכנה המשותף נכון. כשמרחיבים שבר, כופלים גם את המונה באותו מספר שבו כפלו את המכנה.")),
                };
        },

        // ---- Grades 5 and 6 ----
        ["equivalent-fraction"] = (r, w) =>
        {
            int b = R(r, 2, 8), a = R(r, 1, b - 1), k = R(r, 2, 6);
            return Q([a, b, k], "השלימו כך שיתקבלו שברים שווים. מהו x?", $"{a}/{b} = x/{b * k}", a * k,
                new Line($"המכנה הוכפל ב-{k}.", $"{b}·{k} = {b * k}"),
                new Line("כדי שהשבר יישאר שווה, מכפילים גם את המונה באותו מספר.", $"x = {a}·{k} = {a * k}")) with
            {
                Visual = new Visual("fraction-split", [a, b, k]),
                Slips = Slips(a * k,
                    (a + (b * k - b), $"המכנה לא גדל בחיבור אלא בכפל: הוא הוכפל ב-{k}. את המונה כופלים באותו מספר."),
                    (a, "המכנה השתנה, ולכן גם המונה משתנה, באותו כפל.")),
            };
        },

        // ---- Grade 7 ----
        ["sequence-term"] = (r, w) =>
        {
            int a = R(r, 2, 6), b = R(r, 1, 9), k = R(r, 5, 12);
            return Q([a, b, k], $"בסדרה, האיבר במקום ה-n נתון בביטוי שלמטה. מהו האיבר במקום ה-{k}?", $"{a}·n + {b}", a * k + b,
                new Line($"מציבים n = {k} בביטוי.", $"{a}·{k} + {b} = {a * k} + {b} = {a * k + b}"));
        },
        ["substitute"] = (r, w) =>
        {
            int a = R(r, 2, 9), b = R(r, -9, 9), x = R(r, 2, 8);
            return Q([a, b, x], $"מהו ערך הביטוי כאשר x = {x}?", $"{a}·x {Plus(b)}", a * x + b,
                new Line($"מציבים {x} במקום x.", $"{a}·{x} {Plus(b)}"),
                new Line("קודם כפל, ואחר כך חיבור או חיסור.", $"{a * x} {Plus(b)} = {a * x + b}"));
        },
        ["like-terms"] = (r, w) =>
        {
            int a = R(r, 2, 9), b = R(r, 2, 9), c = R(r, 1, a + b - 1);
            return Q([a, b, c], "אוספים את כל ה-x יחד. איזה מספר כופל את x בתוצאה?", $"{a}·x + {b}·x {M} {c}·x", a + b - c,
                new Line("לכל האיברים אותו משתנה, אז מחברים ומחסרים את המקדמים.", $"{a} + {b} {M} {c} = {a + b - c}"),
                new Line("הביטוי המכונס:", $"{a + b - c}·x")) with { OfX = true };
        },
        ["order-of-operations"] = (r, w) =>
        {
            int a = R(r, 2, 20), b = R(r, 2, 9), c = R(r, 2, 9), d = R(r, 1, a + b * c - 1);
            return Q([a, b, c, d], 
                w is null
                    ? "חשבו לפי סדר פעולות החשבון."
                    : $"ב{w.Place}: בקופה {a} שקלים. נכנסו {b} הזמנות של {c} שקלים כל אחת, ויצאו {d} שקלים על חומרים. כמה שקלים יש בקופה עכשיו?",
                $"{a} + {b}·{c} {M} {d}", a + b * c - d,
                new Line("כפל קודם לחיבור ולחיסור.", $"{b}·{c} = {b * c}"),
                new Line("עכשיו משמאל לימין.", $"{a} + {b * c} {M} {d} = {a + b * c - d}"));
        },
        ["power"] = (r, w) =>
        {
            int b = R(r, 2, 5), n = R(r, 2, b <= 3 ? 4 : 3);
            var value = (int)Math.Pow(b, n);
            return Q([b, n], "חשבו את החזקה.", $"{b}{Sup(n)}", value,
                new Line($"חזקה היא כפל חוזר: {b} כפול עצמו {n} פעמים.", $"{string.Join("·", Enumerable.Repeat(b, n))} = {value}"));
        },
        ["square-root"] = (r, w) =>
        {
            int n = R(r, 2, 15);
            return Q([n], "חשבו את השורש הריבועי.", $"√{n * n}", n,
                new Line("מחפשים מספר חיובי שכפול עצמו נותן את המספר שמתחת לשורש.", $"{n}·{n} = {n * n}"));
        },
        ["rectangle-area"] = (r, w) =>
        {
            int a = R(r, 3, 15), b = R(r, 2, 12);
            return Q([a, b], 
                w is null
                    ? $"מלבן שאורכו {a} ס\"מ ורוחבו {b} ס\"מ. מהו שטחו בסמ\"ר?"
                    : $"מכינים שלט מלבני ל{w.Place}: אורכו {a} ס\"מ ורוחבו {b} ס\"מ. מהו שטח השלט בסמ\"ר?",
                null, a * b,
                new Line("שטח מלבן הוא אורך כפול רוחב.", $"{a}·{b} = {a * b}")) with
            {
                Visual = new Visual("grid", [a, b]),
                Slips = Slips(a * b,
                    (2 * (a + b), "זה ההיקף, הדרך מסביב למלבן. השטח הוא כמה ריבועים של סנטימטר על סנטימטר ממלאים אותו: אורך כפול רוחב."),
                    (a + b, "נראה שהאורך והרוחב חוברו. בשטח כופלים אותם.")),
            };
        },
        ["box-volume"] = (r, w) =>
        {
            int a = R(r, 2, 10), b = R(r, 2, 8), c = R(r, 2, 6);
            return Q([a, b, c], 
                w is null
                    ? $"תיבה שממדיה {a} ס\"מ, {b} ס\"מ ו-{c} ס\"מ. מהו נפחה בסמ\"ק?"
                    : $"קופסת משלוח של {w.Thing(a)} מ{w.Place}: ממדיה {a} ס\"מ, {b} ס\"מ ו-{c} ס\"מ. מהו נפח הקופסה בסמ\"ק?",
                null, a * b * c,
                new Line("נפח תיבה הוא מכפלת שלושת הממדים.", $"{a}·{b}·{c} = {a * b * c}"));
        },
        ["box-surface"] = (r, w) =>
        {
            int a = R(r, 2, 8), b = R(r, 2, 6), c = R(r, 2, 5);
            var area = 2 * (a * b + b * c + a * c);
            return Q([a, b, c], $"תיבה שממדיה {a} ס\"מ, {b} ס\"מ ו-{c} ס\"מ. מהו שטח הפנים שלה בסמ\"ר?", null, area,
                new Line("לתיבה שלושה זוגות של פאות שוות.", $"{a}·{b} = {a * b},  {b}·{c} = {b * c},  {a}·{c} = {a * c}"),
                new Line("מחברים את שלוש הפאות ומכפילים בשתיים.", $"2·({a * b} + {b * c} + {a * c}) = {area}")) with
            {
                Slips = Slips(area,
                    (area / 2, "אלה שלוש פאות. לכל פאה יש פאה שווה מולה, אז יש עוד שלוש."),
                    (a * b * c, "זה הנפח, כמה נכנס לתוך התיבה. שטח הפנים הוא סכום השטחים של כל הפאות.")),
            };
        },
        ["linear-equation"] = (r, w) =>
        {
            int a = R(r, 2, 9), x = R(r, 1, 12), b = R(r, 1, 20);
            return Q([a, b, x], 
                w is null
                    ? "פתרו את המשוואה. מהו x?"
                    // Packing into boxes, and not a price: a unit price of a few shekels would be absurd.
                    : $"ב{w.Place} אורזים {w.Thing(a)} למשלוח: {a} קופסאות מלאות, ועוד {b} מחוץ לקופסאות, יחד {a * x + b}. כמה יש בכל קופסה? במשוואה, x הוא המספר בכל קופסה.",
                $"{a}·x + {b} = {a * x + b}", x,
                new Line($"מחסרים {b} משני האגפים.", $"{a}·x = {a * x}"),
                new Line($"מחלקים את שני האגפים ב-{a}.", $"x = {x}")) with
            {
                Game = new Visual("balance", [a, b, a * x + b]),
                Slips = Slips(x,
                    (a * x, $"חצי מהדרך: זה {a}·x. נשאר לחלק את שני האגפים ב-{a}."),
                    (Whole(a * x + 2 * b, a), $"כדי לבטל את ה-{b}, מחסרים {b} משני האגפים, ולא מוסיפים."),
                    // Dividing first, and only the right side: c : a, then taking b away.
                    ((a * x + b) % a == 0 ? (a * x + b) / a - b : null,
                        $"הסדר חשוב: קודם מחסרים {b} משני האגפים, ורק אחר כך מחלקים ב-{a}.")),
            };
        },
        ["signed-add"] = (r, w) =>
        {
            int a = R(r, 2, 15), b = R(r, 2, 15);
            return Pick(r, 0, 1) == 0
                ? Q([0, a, b], "חשבו.", $"({M}{a}) + {b}", b - a,
                    new Line($"על ציר המספרים: מתחילים ב-{M}{a} וזזים {b} צעדים ימינה.", $"({M}{a}) + {b} = {N(b - a)}")) with
                {
                    Visual = new Visual("thermometer", [-a, b]),
                    Slips = Slips(b - a,
                        (a + b, $"נראה שהמינוס של {M}{a} נשמט. מתחילים מתחת לאפס, ב-{M}{a}."),
                        (a - b, $"המספר נכון, והסימן לא. מתחילים ב-{M}{a}, זזים {b} צעדים ימינה, ובודקים אם עברו את האפס."),
                        (-(a + b), $"כשמוסיפים {b}, זזים ימינה, לכיוון האפס, ולא שמאלה.")),
                }
                : Q([1, a, b], "חשבו.", $"{a} {M} ({M}{b})", a + b,
                    new Line("לחסר מספר שלילי זה כמו לחבר את המספר הנגדי לו.", $"{a} {M} ({M}{b}) = {a} + {b} = {a + b}")) with
                {
                    Visual = new Visual("thermometer", [a, b]),
                    Slips = Slips(a + b,
                        (a - b, "לחסר מספר שלילי זה כמו להוסיף את המספר הנגדי לו: שני המינוסים יחד הם פלוס."),
                        (-(a + b), $"המספר נכון, והסימן לא. לחסר מספר שלילי מוסיף, אז התוצאה גדולה מ-{a}.")),
                };
        },
        ["signed-multiply"] = (r, w) =>
        {
            int a = R(r, 2, 9), b = R(r, 2, 9);
            return Pick(r, 0, 1) == 0
                ? Q([0, a, b], "חשבו.", $"({M}{a})·({M}{b})", a * b,
                    new Line("מכפלה של שני מספרים שליליים היא חיובית.", $"({M}{a})·({M}{b}) = {a * b}"))
                : Q([1, a, b], "חשבו.", $"({M}{a})·{b}", -a * b,
                    new Line("מכפלה של מספר שלילי במספר חיובי היא שלילית.", $"({M}{a})·{b} = {M}{a * b}"));
        },
        ["triangle-area"] = (r, w) =>
        {
            int b = 2 * R(r, 2, 8), h = R(r, 3, 12);
            return Q([b, h], $"במשולש, אורך צלע הוא {b} ס\"מ והגובה לצלע זו הוא {h} ס\"מ. מהו שטח המשולש בסמ\"ר?", null, b * h / 2,
                new Line("שטח משולש הוא צלע כפול הגובה אליה, חלקי שתיים.", $"{b}·{h} : 2 = {b * h} : 2 = {b * h / 2}")) with
            {
                Visual = new Visual("triangle", [b, h]),
                Slips = Slips(b * h / 2,
                    (b * h, "זה השטח של המלבן שמסביב למשולש. המשולש הוא בדיוק חצי ממנו."),
                    (b + h, "נראה שהצלע והגובה חוברו. בשטח כופלים אותם, ואז מחלקים בשתיים.")),
            };
        },
        ["adjacent-angle"] = (r, w) =>
        {
            int a = R(r, 20, 160);
            return Q([a], $"זווית היא בת {a}°. בת כמה מעלות הזווית הצמודה לה?", null, 180 - a,
                new Line("סכום זוויות צמודות הוא 180°.", $"180 {M} {a} = {180 - a}"));
        },
        ["function-value"] = (r, w) =>
        {
            int a = R(r, 2, 6), b = R(r, 1, 9), x = R(r, 2, 10);
            return Q([a, b, x], $"חוק ההתאמה: מכפילים את המספר ב-{a} ומוסיפים {b}. איזה מספר מתאים ל-{x}?", null, a * x + b,
                new Line($"מכפילים את {x} ב-{a}, ואז מוסיפים {b}.", $"{a}·{x} + {b} = {a * x + b}"));
        },
        ["linear-equation-both-sides"] = (r, w) =>
        {
            int c = R(r, 1, 5), a = c + R(r, 1, 5), x = R(r, 1, 10), b = R(r, 1, 15), d = (a - c) * x + b;
            return Q([a, b, c, d, x], "פתרו את המשוואה. מהו x?", $"{a}·x + {b} = {c}·x + {d}", x,
                new Line($"מחסרים {c}·x משני האגפים.", $"{a - c}·x + {b} = {d}"),
                new Line($"מחסרים {b} משני האגפים.", $"{a - c}·x = {d - b}"),
                new Line($"מחלקים את שני האגפים ב-{a - c}.", $"x = {x}"));
        },
        ["triangle-angle"] = (r, w) =>
        {
            int a = R(r, 25, 90), b = R(r, 25, 150 - a);
            return Q([a, b], $"במשולש, שתי זוויות הן {a}° ו-{b}°. בת כמה מעלות הזווית השלישית?", null, 180 - a - b,
                new Line("סכום הזוויות במשולש הוא 180°.", $"180 {M} {a} {M} {b} = {180 - a - b}"));
        },

        // ---- Grade 8 ----
        ["linear-value"] = (r, w) =>
        {
            int m = Pick(r, -4, -3, -2, 2, 3, 4, 5), b = R(r, -8, 8), x = R(r, -3, 6);
            return Q([m, b, x], $"נתונה פונקציה קווית. מהו f({x})?", $"f(x) = {N(m)}·x {Plus(b)}", m * x + b,
                new Line($"מציבים x = {x}.", $"{N(m)}·{N(x)} {Plus(b)} = {N(m * x)} {Plus(b)} = {N(m * x + b)}"));
        },
        ["slope"] = (r, w) =>
        {
            int m = Pick(r, -3, -2, -1, 1, 2, 3, 4), x1 = R(r, 0, 4), dx = R(r, 1, 4), y1 = R(r, -3, 6);
            int x2 = x1 + dx, y2 = y1 + m * dx;
            return Q([m, x1, y1, dx], $"ישר עובר דרך הנקודות ({x1}, {y1}) ו-({x2}, {y2}). מהו שיפוע הישר?", null, m,
                new Line("שיפוע הוא השינוי ב-y חלקי השינוי ב-x.", $"({N(y2)} {M} {N(y1)}) : ({x2} {M} {x1}) = {N(y2 - y1)} : {dx} = {N(m)}"));
        },
        ["ratio-share"] = (r, w) =>
        {
            int a = R(r, 1, 5), b = R(r, 1, 5), k = R(r, 2, 12), total = (a + b) * k;
            // Two situations from running the place: a delivery of two different products, or one product
            // ordered in two kinds by what customers buy. Which one is decided by the numbers, so the same
            // question always reads the same.
            var twoProducts = w is { Things.Count: >= 2 } && (a + b + k) % 2 == 0;
            var first = w is null ? "הראשון" : twoProducts ? w.Thing(a) : "הסוג הראשון";
            var second = w is null ? "השני" : twoProducts ? w.Thing(a + 1) : "הסוג השני";
            return Q([a, b, k], 
                w is null
                    ? $"מחלקים {total} שקלים בין שניים ביחס {a}:{b}. כמה שקלים מקבל הראשון?"
                    : twoProducts
                        ? $"ל{w.Place} הגיע משלוח של {total} מוצרים: {first} ו{second}, ביחס {a}:{b}. כמה {first} הגיעו?"
                        : $"ב{w.Place} מזמינים {total} {w.Thing(k)} בשני סוגים. הלקוחות קונים {a} מהסוג הראשון על כל {b} מהסוג השני, אז מזמינים באותו יחס. כמה להזמין מהסוג הראשון?",
                null, a * k,
                // Told as dealing out in rounds, which a learner can picture. "Equal parts" was not clear.
                new Line($"היחס {a}:{b} אומר: בכל פעם שהראשון מקבל {a}, השני מקבל {b}."),
                new Line("אז מחלקים בסיבובים. כמה מחלקים בסיבוב אחד?", $"{a} + {b} = {a + b}"),
                new Line($"כמה סיבובים צריך עד שכל ה-{total} מחולקים?", $"{total} : {a + b} = {k}"),
                new Line($"הראשון מקבל {a} בכל סיבוב, ויש {k} סיבובים.", $"{a}·{k} = {a * k}")) with
            {
                Visual = new Visual("shelves", [a, b, k], [first, second]),
                // A second explanation, with a different example: the same sum, about something else that
                // matters in a business. A learner the first example did not reach gets a fresh way in.
                More =
                [
                    new Line("ננסה דוגמה אחרת, מהעבודה עצמה: שתי עובדות מתחלקות בטיפים לפי שעות העבודה."),
                    new Line($"הטיפים: {total} שקלים. שעות העבודה של הראשונה: {a}. של השנייה: {b}."),
                    new Line("על כל שעת עבודה מגיע אותו סכום. כמה שעות עבדו שתיהן יחד?", $"{a} + {b} = {a + b}"),
                    new Line("כמה שקלים מגיעים על כל שעה?", $"{total} : {a + b} = {k}"),
                    new Line("הראשונה מקבלת את הסכום הזה על כל שעה שעבדה.", $"{a}·{k} = {a * k}"),
                    new Line("זה בדיוק אותו חשבון כמו בשאלה. שם המספרים היו של מוצרים, וכאן של שקלים."),
                ],
            };
        },
        ["proportion"] = (r, w) =>
        {
            int a = R(r, 1, 9), b = R(r, 2, 9), k = R(r, 2, 6);
            return Q([a, b, k], 
                w is null
                    ? "מצאו את x בפרופורציה."
                    // A rate of selling, and not a price: with these small numbers a price would be absurd.
                    : $"ב{w.Place} מוכרים {a} {w.Thing(b)} ב-{b} ימים. באותו קצב, כמה מוכרים ב-{b * k} ימים?",
                $"{a} : {b} = x : {b * k}", a * k,
                new Line($"המספר השני הוכפל ב-{k}.", $"{b}·{k} = {b * k}"),
                new Line("כדי שהיחס יישמר, מכפילים גם את המספר הראשון באותו מספר.", $"x = {a}·{k} = {a * k}"));
        },
        ["scale"] = (r, w) =>
        {
            int s = Pick(r, 100, 200, 500, 1000, 2000), c = R(r, 2, 12);
            return Q([s, c], $"במפה בקנה מידה 1:{s}, המרחק בין שתי נקודות הוא {c} ס\"מ. מהו המרחק במציאות, במטרים?", null, c * s / 100,
                new Line($"כל ס\"מ במפה הוא {s} ס\"מ במציאות.", $"{c}·{s} = {c * s}"),
                new Line("מעבירים מסנטימטרים למטרים: מחלקים ב-100.", $"{c * s} : 100 = {c * s / 100}"));
        },
        ["isosceles-angle"] = (r, w) =>
        {
            int apex = 2 * R(r, 10, 70);
            return Q([apex], $"במשולש יש שתי צלעות שוות. הזווית שביניהן היא {apex}°. בת כמה מעלות כל אחת משתי הזוויות האחרות?", null, (180 - apex) / 2,
                new Line("סכום הזוויות במשולש הוא 180°, ושתי זוויות הבסיס שוות זו לזו.", $"(180 {M} {apex}) : 2 = {180 - apex} : 2 = {(180 - apex) / 2}"));
        },
        ["linear-equation-brackets"] = (r, w) =>
        {
            int a = R(r, 2, 6), b = R(r, 1, 9), x = R(r, 1, 10);
            return Q([a, b, x], "פתרו את המשוואה. מהו x?", $"{a}·(x + {b}) = {a * (x + b)}", x,
                new Line("פותחים סוגריים בעזרת חוק הפילוג.", $"{a}·x + {a * b} = {a * (x + b)}"),
                new Line($"מחסרים {a * b} משני האגפים.", $"{a}·x = {a * x}"),
                new Line($"מחלקים את שני האגפים ב-{a}.", $"x = {x}"));
        },
        ["expand-brackets"] = (r, w) =>
        {
            int a = R(r, 2, 9), b = R(r, 2, 9);
            // Told as the area of a rectangle, so "opening brackets" is something that can be seen.
            return Q([a, b], "פותחים סוגריים. מהו המספר החופשי, זה שבלי x, בביטוי שמתקבל?", $"{a}·(x + {b})", a * b,
                new Line($"{a}·(x + {b}) הוא שטח של מלבן: רוחבו {a}, ואורכו x + {b}.", $"{a}·(x + {b})"),
                new Line($"חותכים את המלבן לשני חלקים: {a} על x, ו-{a} על {b}. זה חוק הפילוג.", $"{a}·x + {a}·{b}"),
                new Line("החלק שבלי x הוא המספר החופשי.", $"{a}·{b} = {a * b}")) with { Visual = new Visual("rectangle", [a, b]) };
        },
        ["percent-of"] = (r, w) =>
        {
            int p = Pick(r, 10, 20, 25, 30, 40, 50, 60, 75), n = 20 * R(r, 2, 25);
            return Q([p, n], 
                w is null
                    ? $"כמה הם {p}% מתוך {n}?"
                    : $"ב{w.Place} יש {n} {w.Thing(n / 20)}, ו-{p}% כבר נמכרו. כמה נמכרו?",
                null, n * p / 100,
                new Line("אחוז הוא חלק ממאה: מכפילים באחוז ומחלקים ב-100.", $"{n}·{p} : 100 = {n * p / 100}")) with
            {
                Visual = new Visual("percent", [p, n, n * p / 100]),
                Slips = Slips(n * p / 100,
                    (n - n * p / 100, $"זה החלק שנשאר, {100 - p}%. השאלה שואלת על ה-{p}% עצמם."),
                    (n * p, "עוד צעד אחד: מחלקים ב-100, כי אחוז הוא חלק ממאה."),
                    (Whole(n, p), "כאן לא מחלקים באחוז. מכפילים באחוז, ואז מחלקים ב-100."),
                    (p, $"{p} הוא האחוז עצמו. מחפשים כמה זה מתוך {n}.")),
            };
        },
        ["percent-change"] = (r, w) =>
        {
            int p = Pick(r, 10, 20, 25, 30, 50), n = 20 * R(r, 3, 20);
            return Q([p, n], 
                w is null
                    ? $"מחיר של מוצר הוא {n} שקלים. הוא מוזל ב-{p}%. מהו המחיר אחרי ההוזלה?"
                    : $"ב{w.Place}, חבילה של {w.Thing(n / 20)} עולה {n} שקלים. היום יש הנחה של {p}%. מה המחיר אחרי ההנחה?",
                null, n - n * p / 100,
                new Line("מחשבים את גודל ההוזלה.", $"{n}·{p} : 100 = {n * p / 100}"),
                new Line("מחסרים אותה מהמחיר.", $"{n} {M} {n * p / 100} = {n - n * p / 100}")) with { Visual = new Visual("percent", [p, n, n * p / 100]) };
        },
        ["mean"] = (r, w) =>
        {
            var count = Pick(r, 4, 5);
            var mean = R(r, 5, 12);
            var numbers = Enumerable.Range(0, count - 1).Select(_ => R(r, 2, 15)).ToList();
            var last = mean * count - numbers.Sum();
            // The last number makes the mean a whole number; when it would fall out of range, a simple set is used.
            if (last is < 1 or > 30)
            {
                numbers = Enumerable.Repeat(mean, count - 1).ToList();
                last = mean;
                numbers[0] -= 2;
                numbers[1] += 2;
            }
            numbers.Add(last);
            return Q([.. numbers], 
                w is null
                    ? $"מהו הממוצע של המספרים: {string.Join(", ", numbers)}?"
                    : $"ב{w.Place} רשמו כמה {w.Thing(mean)} נמכרו בכל יום: {string.Join(", ", numbers)}. מה הממוצע ליום?",
                null, mean,
                new Line("מחברים את כל המספרים.", $"{string.Join(" + ", numbers)} = {numbers.Sum()}"),
                new Line($"מחלקים במספר המספרים, {count}.", $"{numbers.Sum()} : {count} = {mean}")) with
            {
                Game = new Visual("towers", numbers),
                Slips = Slips(mean,
                    (numbers.Sum(), $"זה הסכום של כל המספרים. הממוצע הוא הסכום מחולק במספר המספרים, {count}."),
                    (Whole(numbers.Sum(), count - 1), "מחלקים במספר כל המספרים. כדאי לספור אותם שוב."),
                    (Whole(numbers.Sum(), count + 1), "מחלקים במספר כל המספרים. כדאי לספור אותם שוב.")),
            };
        },
        ["simple-probability"] = (r, w) =>
        {
            int red = R(r, 1, 6), blue = R(r, 1, 6);
            var answer = new Rational(red, red + blue);
            return Q([red, blue], $"בשקית {red} כדורים אדומים ו-{blue} כדורים כחולים. מוציאים כדור אחד בלי להסתכל. מהי ההסתברות שהוא אדום? אפשר לכתוב שבר.", null, answer,
                new Line("ההסתברות היא מספר התוצאות המתאימות חלקי מספר כל התוצאות.", $"{red} : ({red} + {blue}) = {red}/{red + blue}"),
                new Line("אם אפשר, מצמצמים.", $"{answer}"));
        },
        ["similar-side"] = (r, w) =>
        {
            int a = R(r, 2, 6), b = a + R(r, 1, 5), k = R(r, 2, 4);
            return Q([a, b, k], $"שני משולשים דומים: אותה צורה בדיוק, אחד קטן ואחד גדול. בקטן, הצלע שלמטה היא {a} ס\"מ והצלע שמשמאל היא {b} ס\"מ. בגדול, הצלע שלמטה היא {a * k} ס\"מ. מהו אורך הצלע שמשמאל, בס\"מ?", null, b * k,
                new Line("מוצאים את יחס הדמיון.", $"{a * k} : {a} = {k}"),
                new Line("כל צלע בצורה הגדולה גדולה פי אותו מספר.", $"{b}·{k} = {b * k}"));
        },
        ["system"] = (r, w) =>
        {
            int x = R(r, 3, 12), y = R(r, 1, x - 1);
            return Q([x, y], "פתרו את מערכת המשוואות. מהו x?", $"x + y = {x + y}   ,   x {M} y = {x - y}", x,
                new Line("מחברים את שתי המשוואות, ו-y מתבטל.", $"2·x = {2 * x}"),
                new Line("מחלקים ב-2.", $"x = {x}"),
                new Line("אפשר למצוא גם את y בהצבה.", $"y = {x + y} {M} {x} = {y}"));
        },
        ["absolute-value"] = (r, w) =>
        {
            int a = R(r, 1, 9), b = a + R(r, 1, 9);
            return Q([a, b], "חשבו.", $"|{a} {M} {b}|", b - a,
                new Line("קודם מחשבים את מה שבתוך הערך המוחלט.", $"{a} {M} {b} = {M}{b - a}"),
                new Line("ערך מוחלט הוא המרחק מאפס, והוא אף פעם לא שלילי.", $"|{M}{b - a}| = {b - a}"));
        },
        ["pythagoras"] = (r, w) =>
        {
            var (a, b, c) = Pick(r, (3, 4, 5), (5, 12, 13), (8, 15, 17), (6, 8, 10), (9, 12, 15), (7, 24, 25));
            return Q([a, b, c], $"במשולש ישר זווית, אורכי הניצבים הם {a} ס\"מ ו-{b} ס\"מ. מהו אורך היתר?", null, c,
                new Line("משפט פיתגורס: סכום ריבועי הניצבים שווה לריבוע היתר.", $"{a}{Sup(2)} + {b}{Sup(2)} = {a * a} + {b * b} = {c * c}"),
                new Line("מוציאים שורש.", $"√{c * c} = {c}"));
        },

        // ---- Grade 9 ----
        ["power-rule"] = (r, w) =>
        {
            int a = R(r, 2, 9), m = R(r, 2, 7), n = R(r, 2, 7);
            string Row(int times) => string.Join("·", Enumerable.Repeat(a, times));
            return Q([a, m, n], "כותבים את המכפלה כחזקה אחת של אותו בסיס. מהו המעריך?", $"{a}{Sup(m)} · {a}{Sup(n)}", m + n,
                new Line($"המעריך אומר כמה פעמים כופלים את הבסיס בעצמו. לכן השאלה היא: כמה פעמים {a} מופיע כאן בסך הכול?"),
                new Line("כותבים כל חזקה ככפל ארוך:", $"{a}{Sup(m)} = {Row(m)}\n{a}{Sup(n)} = {Row(n)}"),
                new Line($"כופלים את שתי השורות, אז {a} מופיע {m} פעמים ועוד {n} פעמים:", $"{m} + {n} = {m + n}"),
                new Line("זה הכלל: כשהבסיס הוא אותו בסיס, מחברים את המעריכים.", $"{a}{Sup(m)} · {a}{Sup(n)} = {a}{Sup(m + n)}")) with
            {
                Visual = new Visual("factors", [a, m, n]),
                Slips = Slips(m + n,
                    (m * n, "נראה שהמעריכים הוכפלו. כאן סופרים את השורה הראשונה, ועוד את השנייה."),
                    (m, "זה המעריך של החזקה הראשונה בלבד. יש כאן עוד חזקה."),
                    (n, "זה המעריך של החזקה השנייה בלבד. יש כאן עוד חזקה.")),
            };
        },
        ["negative-exponent"] = (r, w) =>
        {
            int a = Pick(r, 2, 3, 5, 10), n = R(r, 1, a == 2 ? 4 : 2);
            var value = (int)Math.Pow(a, n);
            string Fall(int from, int to) => string.Join("\n", Enumerable.Range(0, from - to + 1).Select(i => from - i)
                .Select(e => $"{a}{Sup(e)} = {(e < 0 ? "1/" : "")}{(int)Math.Pow(a, Math.Abs(e))}"));
            return Q([a, n], "חשבו את החזקה. אפשר לכתוב שבר.", $"{a}{Sup(-n)}", new Rational(1, value),
                new Line("אי אפשר לכפול מספר בעצמו מינוס פעם. לכן בודקים מה קורה לחזקה כשהמעריך הולך וקטן."),
                new Line($"בכל פעם שהמעריך קטן ב-1, התוצאה מתחלקת ב-{a}:", Fall(2, 0)),
                new Line($"ממשיכים לחלק ב-{a} גם אחרי 1, ולכן יוצא שבר:", Fall(-1, -n)),
                new Line("זה הכלל: מעריך שלילי הוא אחד חלקי אותה חזקה עם מעריך חיובי.", $"{a}{Sup(-n)} = 1/{a}{Sup(n)} = 1/{value}")) with
            {
                Slips = Slips(new Rational(1, value),
                    (-value, "המינוס במעריך לא הופך את התוצאה לשלילית. הוא אומר לחלק במקום לכפול."),
                    (value, "זו החזקה עם מעריך חיובי. המינוס במעריך אומר לחלק במקום לכפול.")),
            };
        },
        ["two-events"] = (r, w) =>
        {
            int red = R(r, 1, 4), total = red + R(r, 1, 4);
            var answer = new Rational(red * red, total * total);
            var product = $"{red * red}/{total * total}";
            return Q([red, total], $"בשקית {total} כדורים, ומהם {red} אדומים. מוציאים כדור, מחזירים אותו, ומוציאים שוב. מהי ההסתברות ששני הכדורים אדומים? אפשר לכתוב שבר.", null, answer,
                new Line("הסתברות היא איזה חלק מכל האפשרויות מתאים. בפעם אחת:", $"{red}/{total}"),
                new Line($"כאן יש שתי פעמים. אחרי כל תוצאה ראשונה יכולות לצאת שוב כל {total} האפשרויות. לכן מספר הזוגות האפשריים הוא:", $"{total}·{total} = {total * total}"),
                new Line("באותה דרך סופרים את הזוגות שמתאימים גם בפעם הראשונה וגם בשנייה:", $"{red}·{red} = {red * red}"),
                new Line("ההסתברות היא הזוגות שמתאימים מתוך כל הזוגות. זה בדיוק כפל של שני השברים:",
                    $"{red}/{total} · {red}/{total} = {product}" + (answer.ToString() == product ? "" : $" = {answer}"))) with
            {
                Visual = new Visual("pairs", [red, total]),
                Slips = Slips(answer,
                    (new Rational(red, total), "זו ההסתברות בפעם אחת. כאן זה צריך לקרות גם בפעם השנייה."),
                    (new Rational(2 * red, total), "כשצריך שיקרה גם זה וגם זה, כופלים את ההסתברויות ולא מחברים אותן.")),
            };
        },
        ["square-of-sum"] = (r, w) =>
        {
            int a = R(r, 1, 12);
            // Told as the area of a square cut into four, so the formula is seen and not only remembered.
            return Q([a], "פותחים את הסוגריים. איזה מספר כופל את x בתוצאה?", $"(x + {a}){Sup(2)}", 2 * a,
                new Line($"המקדם של x הוא המספר שכופל את x. כדי לראות אותו פותחים את הסוגריים. \u2066(x\u00A0+\u00A0{a}){Sup(2)}\u2069 הוא שטח של ריבוע שהצלע שלו \u2066x\u00A0+\u00A0{a}\u2069:", $"(x + {a}){Sup(2)} = (x + {a})·(x + {a})"),
                new Line($"חותכים את הריבוע לארבעה חלקים: ריבוע x על x, שני מלבנים של x על {a}, וריבוע קטן {a} על {a}.",
                    $"x{Sup(2)} + {a}·x + {a}·x + {a * a}"),
                new Line("ה-x נמצא בשני המלבנים. הם שווים, ומחברים אותם:", $"{a}·x + {a}·x = {2 * a}·x"),
                new Line("המספר שליד x הוא המקדם:", $"2·{a} = {2 * a}")) with
            {
                Visual = new Visual("square", [a]),
                OfX = true,
                Slips = Slips(2 * a,
                    (a, $"יש שני מלבנים של x על {a}, ושניהם נכנסים למקדם."),
                    (a * a, "זה הריבוע הקטן, המספר שבלי x. מחפשים את המספר שליד x."),
                    (0, $"נראה שהמלבנים שבאמצע נשכחו: (x + {a}){Sup(2)} הוא לא רק x{Sup(2)} + {a * a}.")),
            };
        },
        ["parabola-vertex"] = (r, w) =>
        {
            int p = R(r, 1, 9), q = R(r, -9, 9);
            return Q([p, q], "מהו שיעור ה-x של קודקוד הפרבולה?", $"f(x) = (x {M} {p}){Sup(2)} {Plus(q)}", p,
                // The idea first: a vertex is the lowest place. Without it the rest is a trick with a bracket.
                new Line("הקודקוד הוא המקום הכי נמוך בפרבולה הזו. לכן מחפשים את ה-x שנותן את התוצאה הכי קטנה."),
                new Line((q == 0 ? "" : $"המספר \u2066{Plus(q).Replace(" ", "")}\u2069 לא משתנה. רק הריבוע משתנה. ")
                    + "ריבוע אף פעם לא שלילי, ולכן הכי קטן שהוא יכול להיות הוא 0.", $"(x {M} {p}){Sup(2)} = 0"),
                new Line("ריבוע הוא 0 כשמה שבתוך הסוגריים הוא\u00A00.", $"x {M} {p} = 0"),
                new Line("בודקים גם את המספר שלפני ואת המספר שאחרי. בשניהם התוצאה גדולה יותר:",
                    string.Join("\n", new[] { p - 1, p, p + 1 }.Select(x => $"f({x}) = {Whole(Y(x))}"))),
                new Line("לכן שיעור ה-x של הקודקוד הוא:", $"x = {p}")) with
            {
                Visual = new Visual("graph", [p - 3, .. Enumerable.Range(p - 3, 7).Select(Y)]),
                Slips = Slips(p,
                    (-p, $"כדאי לבדוק את הסימן: איזה x הופך את \u2066x {M} {p}\u2069 ל-0?"),
                    (q, "זה המספר שמחוץ לסוגריים. הוא אומר כמה גבוה הקודקוד, וכאן מחפשים את ה-x שלו.")),
            };

            int Y(int x) => (x - p) * (x - p) + q;
            static string Whole(int n) => n < 0 ? $"{M}{-n}" : $"{n}";
        },
        ["quadratic-root"] = (r, w) =>
        {
            int small = R(r, 1, 6), large = small + R(r, 1, 6), sum = small + large, product = small * large;
            return Q([small, large], "פתרו את המשוואה הריבועית. מהו הפתרון הגדול מבין השניים?", $"x{Sup(2)} {M} {sum}·x + {product} = 0", large,
                new Line("לפתור אומר: למצוא איזה מספר אפשר לשים במקום x כדי שיצא 0."),
                new Line($"כפל נותן 0 רק כשאחד המספרים הוא 0. לכן כותבים את המשוואה ככפל. בשביל זה מחפשים שני מספרים שמכפלתם {product} וסכומם {sum}:",
                    $"{small}·{large} = {product}\n{small} + {large} = {sum}"),
                new Line("עם שני המספרים האלה כותבים את אותה משוואה ככפל:", $"(x {M} {small})·(x {M} {large}) = 0"),
                new Line("אחד מהסוגריים צריך להיות 0. לכן יש שני פתרונות:", $"x = {small}   ,   x = {large}"),
                new Line("בודקים את הגדול מביניהם במשוואה שבשאלה. יוצא 0:", $"{large * large} {M} {sum * large} + {product} = 0")) with
            {
                Visual = new Visual("roots", [small, large, .. Enumerable.Range(0, large + 3).Select(x => (x - small) * (x - large))]),
                Slips = Slips(large,
                    (small, "זה המספר הקטן מבין השניים. כאן מחפשים את הגדול."),
                    (sum, "זה הסכום של שני המספרים. מחפשים את הגדול מביניהם."),
                    (product, "זו המכפלה של שני המספרים. מחפשים את הגדול מביניהם."),
                    (-large, $"כדאי לבדוק את הסימן: איזה x הופך את \u2066x {M} {large}\u2069 ל-0?")),
            };
        },
        ["parallelogram-angle"] = (r, w) =>
        {
            int a = R(r, 35, 145);
            return Q([a], $"במקבילית, אחת הזוויות היא {a}°. בת כמה מעלות הזווית הסמוכה לה?", null, 180 - a,
                new Line("הזווית הסמוכה היא הזווית שליד. כדי למצוא אותה צריך לדעת כמה מעלות יש לשתיהן ביחד."),
                new Line("שתי הזוויות נמצאות בין שתי צלעות מקבילות. כשאחת נפתחת, השנייה נסגרת באותה מידה. לכן ביחד הן תמיד כמו קו ישר: 180°."),
                new Line("הזווית הסמוכה היא מה שחסר עד 180:", $"180 {M} {a} = {180 - a}")) with
            {
                Visual = new Visual("parallelogram", [a]),
                Slips = Slips(180 - a,
                    (a, "הזוויות השוות במקבילית הן אלה שנמצאות זו מול זו. הזווית הסמוכה היא זו שליד."),
                    (360 - a, "360° הוא הסכום של כל ארבע הזוויות. כאן יש רק שתיים."),
                    (a < 90 ? 90 - a : null, "שתי זוויות סמוכות במקבילית הן ביחד 180°, ולא 90°.")),
            };
        },
        ["midsegment"] = (r, w) =>
        {
            int side = 2 * R(r, 3, 15);
            return Q([side], $"במשולש, אורך אחת הצלעות הוא {side} ס\"מ. מסמנים נקודה באמצע של כל אחת משתי הצלעות האחרות, ומחברים את הנקודות בקו. מהו אורך הקו, בס\"מ?", null, side / 2,
                new Line("קטע אמצעים מחבר את האמצע של צלע אחת לאמצע של צלע אחרת. מחפשים איזה חלק הוא מהצלע השלישית."),
                new Line("הקטע חותך משולש קטן, באותה צורה כמו המשולש הגדול. חתכנו באמצע, ולכן כל צלע במשולש הקטן היא חצי מהצלע המתאימה בגדול."),
                new Line("גם קטע האמצעים הוא צלע של המשולש הקטן, ולכן הוא חצי מהצלע השלישית:", $"{side} : 2 = {side / 2}")) with
            {
                Visual = new Visual("midsegment", [side]),
                Slips = Halves(side, "זה האורך של הצלע השלישית. הקטע שבין האמצעים קצר ממנה."),
            };
        },
        ["median-to-hypotenuse"] = (r, w) =>
        {
            int c = 2 * R(r, 3, 15);
            return Q([c], $"במשולש ישר זווית, אורך הצלע הכי ארוכה הוא {c} ס\"מ. מותחים קו מהפינה הישרה בדיוק עד האמצע שלה. מהו אורך הקו, בס\"מ?", null, c / 2,
                new Line("היתר הוא הצלע הכי ארוכה. התיכון ליתר הוא קו מהפינה הישרה אל האמצע של היתר. מחפשים איזה חלק הוא מהיתר."),
                new Line("מצמידים ליתר עוד משולש כזה, הפוך, ומקבלים מלבן. היתר הוא אלכסון אחד של המלבן, והתיכון הוא חצי מהאלכסון השני."),
                new Line("במלבן שני האלכסונים שווים, ולכן התיכון הוא חצי מהיתר:", $"{c} : 2 = {c / 2}")) with
            {
                Visual = new Visual("diagonals", [c]),
                Slips = Halves(c, "זה האורך של הצלע הארוכה עצמה. הקו אל האמצע שלה קצר ממנה."),
            };
        },
    };
}
