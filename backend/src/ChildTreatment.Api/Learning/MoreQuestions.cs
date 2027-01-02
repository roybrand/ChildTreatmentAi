using System.Globalization;
using System.Text.RegularExpressions;
using static ChildTreatment.Api.Learning.HelpBank;
using static ChildTreatment.Api.Learning.QuestionBank;

namespace ChildTreatment.Api.Learning;

/// <summary>
/// The other kinds of question of each sub-topic. The first kind asks for the plain skill. These ask for the same idea
/// another way: a missing number, working backwards, a story of two steps, an estimate, a slip to find in a solution,
/// and a choice that has to be reasoned. Every number, answer and explanation is made by code, and no model is involved.
/// The questions are our own, written to the topics of the Ministry's programmes, and not taken from any textbook.
/// A mathematics teacher should read them before release.
/// </summary>
public static partial class MoreQuestions
{
    /// <summary>What a sub-topic names as its generator when all its kinds are here.</summary>
    public const string Only = "more";

    private const string M = "−";

    private static IReadOnlyDictionary<string, Func<Random, Question>[]> Kinds => Every.Value;

    // Put together at the first question, when the lists of every file of this class are ready.
    private static readonly Lazy<IReadOnlyDictionary<string, Func<Random, Question>[]>> Every = new(() =>
        new Dictionary<string, Func<Random, Question>[]>([.. Grades3And4(), .. Grades5And6(), .. Grade7(), .. Grades8And9(), .. English()]));

    public static IEnumerable<string> Subtopics => Kinds.Keys;

    public static int Count(string subtopicId) => Kinds.TryGetValue(subtopicId, out var kinds) ? kinds.Length : 0;

    /// <param name="kind">Nothing when the seed chooses it, for a sub-topic that has all its kinds here.</param>
    public static Question Make(string subtopicId, int? kind, int seed, bool easy)
    {
        var kinds = Kinds[subtopicId];
        return Finished(kinds[kind ?? (seed % kinds.Length + kinds.Length) % kinds.Length](From(seed, easy)));
    }

    /// <summary>The answer as the solution writes it: with a decimal point, or as a fraction that is also shown in its shortest form.</summary>
    private static Question Finished(Question question)
    {
        question = question with
        {
            Ask = question.Ask with { Text = Said(question.Ask.Text) },
            Steps = [.. question.Steps.Select(s => s with { Text = Said(s.Text) })],
            Slips = question.Slips?.Select(s => s with { Hint = Said(s.Hint) }).ToList(),
        };
        if (question.Choices is not null || question.Writing is not null)
            return question;
        var told = string.Join(" ", question.Steps.Select(s => s.Math));
        var point = question.Answer.ToDecimalText();
        if (point.Contains('.') && told.EndsWith($" {point}", StringComparison.Ordinal))
            return question with { Decimal = true };
        var last = told.Split(' ')[^1];
        return last.Contains('/') && last != question.Answer.ToString() && Rational.TryParse(last, out var same) && same == question.Answer
            ? question with { Steps = [.. question.Steps, St("זה אותו שבר, כתוב במספרים קטנים יותר:", $"{last} = {question.Answer}")] }
            : question;
    }

    /// <summary>A seed near this one that gives the kind whose turn it is.</summary>
    internal static int SeedFor(string subtopicId, int seed, int turn)
    {
        var count = Count(subtopicId);
        // Kept below the largest seed there is.
        var low = seed / 2;
        return low - low % count + turn % count;
    }

    /// <summary>A new seed for the same kind as a question that was asked. About a text, it is another question on the same text.</summary>
    internal static int Like(string subtopicId, string questionId, Random random)
    {
        var kind = int.Parse(questionId.Split(':')[1], CultureInfo.InvariantCulture) % Count(subtopicId);
        if (IsReading(subtopicId))
            kind += (kind % QuestionsPerText + random.Next(1, QuestionsPerText)) % QuestionsPerText - kind % QuestionsPerText;
        return SeedFor(subtopicId, random.Next(), kind);
    }

    /// <summary>The same sentence where a number came out as one, or as a number below zero after a letter that joins it.</summary>
    private static string Said(string text)
    {
        foreach (var (many, one) in new[] { ("חלקים", "חלק אחד"), ("צעדים", "צעד אחד"), ("פעמים", "פעם אחת"), ("עשרות", "עשרת אחת"), ("שבועות", "שבוע אחד") })
            text = Regex.Replace(text, $@"(?<![\d.,/·:=−-]|[א-ת]-)1 {many}(?![א-ת])", one);
        text = text.Replace("נשארו עוד חלק אחד", "נשאר עוד חלק אחד");
        return Regex.Replace(text, @"(?<![א-ת])([מלב])-(\u2066?−)", m => m.Groups[1].Value switch { "מ" => "מן ", "ל" => "אל ", _ => "במספר " } + m.Groups[2].Value);
    }

    // ---- Writing ----

    private static Line St(string text, string? math = null) => new(text, math);

    private static Question Ans(string ask, string? math, Rational answer, params Line[] steps) => new(new Line(ask, math), answer, steps);

    private static Question Wrong(this Question question, params (Rational? Wrong, string Hint)[] slips) =>
        question with { Slips = Slips(question.Answer, slips) };

    private static Question Drawn(this Question question, string like, params int[] of) =>
        question with { Figure = Figures.For(like, question with { Of = of }) };

    /// <summary>A question whose answer is chosen. Each wrong choice has its own hint.</summary>
    private static Question One(Random r, string ask, string? math, string right, (string Text, string Hint)[] wrong, params Line[] steps)
    {
        List<(string Text, string? Hint)> all =
            [(right, null), .. wrong.Where(w => w.Text != right).DistinctBy(w => w.Text).Take(2).Select(w => (w.Text, (string?)w.Hint))];
        all = [.. all.OrderBy(_ => r.Next())];
        return new Question(new Line(ask, math), all.FindIndex(c => c.Hint is null), steps, Choices: [.. all.Select(c => c.Text)],
            Slips: [.. all.Select((c, i) => (c.Hint, i)).Where(c => c.Hint is not null).Select(c => new Slip(c.i, c.Hint!))]);
    }

    /// <summary>A claim to agree with or not.</summary>
    private static Question TrueOr(Random r, string ask, string? math, bool right, string hint, params Line[] steps) =>
        One(r, ask, math, right ? "נכון" : "לא נכון", [(right ? "לא נכון" : "נכון", hint)], steps);

    /// <summary>A number of hundredths, written as a decimal.</summary>
    private static string D(int hundredths) => (hundredths / 100m).ToString("0.##", CultureInfo.InvariantCulture);

    /// <summary>A number of thousandths, written as a decimal.</summary>
    private static string Th(int thousandths) => (thousandths / 1000m).ToString("0.###", CultureInfo.InvariantCulture);

    /// <summary>One of a unit that is named in the plural.</summary>
    private static string Single(string units) => units switch
    {
        "קילומטרים" => "קילומטר אחד", "קילוגרמים" => "קילוגרם אחד", "מטרים" => "מטר אחד", "ליטרים" => "ליטר אחד",
        "סנטימטרים" => "סנטימטר אחד", "שעות" => "שעה אחת", "שקלים" => "שקל אחד",
        _ => throw new ArgumentException(units),
    };

    private static int Gcd(int a, int b) => b == 0 ? a : Gcd(b, a % b);

    private static T[] Mixed<T>(Random r, params T[] items) => [.. items.OrderBy(_ => r.Next())];
}
