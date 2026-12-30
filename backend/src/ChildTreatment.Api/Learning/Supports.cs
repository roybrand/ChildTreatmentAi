namespace ChildTreatment.Api.Learning;

/// <summary>
/// The ways the app can fit how a learner learns. Each is named for the help it gives, never for a
/// difficulty or a condition: "read the questions to me", not a label. See docs/LEARNING_NEEDS.md.
/// </summary>
public static class Supports
{
    /// <summary>Every question, and every step of a solution, is read aloud as it appears.</summary>
    public const string ReadAloud = "read-aloud";

    /// <summary>Larger text with more room between the lines.</summary>
    public const string BigText = "big-text";

    /// <summary>Nothing moves in the background, and things appear without flying or bouncing.</summary>
    public const string Calm = "calm";

    /// <summary>Three questions in a set instead of five.</summary>
    public const string ShortSets = "short-sets";

    /// <summary>A few answers to choose from on every question, so nothing has to be typed.</summary>
    public const string ChooseAnswers = "choose-answers";

    /// <summary>A short pause is offered after every three questions.</summary>
    public const string FrequentBreaks = "frequent-breaks";

    /// <summary>Tools to count and draw with, a ten-frame, a number line, and a fraction bar, beside every question.</summary>
    public const string Tools = "tools";

    /// <summary>The steps of the method as boxes to tick while working.</summary>
    public const string StepsChecklist = "steps-checklist";

    /// <summary>A font drawn for easy reading, when the app has one.</summary>
    public const string ReadableFont = "readable-font";

    /// <summary>Days in the shop that act out one kind of story with small numbers, in every class.</summary>
    public const string ShowStory = "show-story";

    public static readonly IReadOnlyList<string> All =
        [ReadAloud, BigText, Calm, ShortSets, ChooseAnswers, FrequentBreaks, Tools, StepsChecklist, ReadableFont, ShowStory];

    /// <summary>Reads what is stored, keeping only names this version knows, in a fixed order.</summary>
    public static IReadOnlyList<string> Parse(string? stored) =>
        [.. All.Where(s => (stored ?? "").Split(',', StringSplitOptions.TrimEntries).Contains(s))];

    /// <returns>Null when any name is not one of <see cref="All"/>.</returns>
    public static string? Join(IEnumerable<string>? chosen)
    {
        var list = (chosen ?? []).ToList();
        return list.All(All.Contains) ? string.Join(',', All.Where(list.Contains)) : null;
    }
}
