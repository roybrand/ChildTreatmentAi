namespace ChildTreatment.Api.Learning;

/// <summary>A request as a scene: things on the counter that the learner moves, one short sentence at a time.</summary>
/// <param name="Kind">groups: Numbers[0] holders with Numbers[1] things in each. left: Numbers[0] things on a
/// shelf, of which Numbers[1] are taken.</param>
/// <param name="Item">The thing that is moved.</param>
/// <param name="Holder">What the things go into, or beside.</param>
/// <param name="Lines">The story in three sentences: what there is, what happens, and what is asked.</param>
/// <param name="Math">The same story as it is written, without its answer.</param>
public sealed record ShopStory(
    string Kind, IReadOnlyList<int> Numbers, string Item, string Holder, IReadOnlyList<string> Lines, string Math);

/// <summary>
/// Stories to act out, for a learner who needs to see what happens before the numbers. See
/// docs/LEARNING_NEEDS.md. Two kinds of story only: equal groups, and taking away.
///
/// A story day is five requests with the same story, word for word, and other small numbers, so all the effort
/// goes into the mathematics. How much help comes with each is up to the app. The numbers are far below
/// the class of the sub-topic, so nothing from a story day is written in the learner's record.
///
/// Ordinary requests of the times table get a scene too, when the numbers are small enough to move.
/// </summary>
public static partial class Shop
{
    public const string StoryGroups = "story-groups";
    public const string StoryLeft = "story-left";

    private static readonly Lazy<TopicDay[]> StoryDays = new(() =>
    [
        new(0, new(StoryGroups, "🛍️", "כמה ביחד?", "ממלאים שקיות שוות"),
            [.. Enumerable.Repeat(Told(StoryGroups, "g3-times"), CustomersInADay)]),
        new(0, new(StoryLeft, "🧺", "כמה נשארו?", "קונים מהמדף"),
            [.. Enumerable.Repeat(Told(StoryLeft, "g3-add-subtract"), CustomersInADay)]),
    ]);

    /// <summary>A request that is its story: the three sentences, and nothing else.</summary>
    private static Request Told(string kind, string subtopic) =>
        Ask(kind, subtopic, false, Any, (q, thing) => (string.Join(' ', StoryOf(kind, q, thing)!.Lines), 4, 0));

    /// <summary>A day of one story. Null when there is no such story.</summary>
    public static ShopDay? MakeStory(
        Curriculum curriculum, LessonWorld world, IReadOnlyList<ShopProduct> products, string storyId, Random random) =>
        StoryDays.Value.FirstOrDefault(d => d.Topic.Id == storyId) is { } day
            ? new ShopDay(DayId, world.World, products,
                Serve(curriculum, products, day.Requests, null, null, random, easy: (_, _) => false, small: true))
            : null;

    /// <summary>The scene of a request, or null when it has none or its numbers are too many to move by hand.</summary>
    private static ShopStory? StoryOf(string kind, Question q, string thing)
    {
        // For a story of groups: how many, how many in each, the thing, its holder, and the sentences.
        ShopStory? Groups(int groups, int each, string item, string holder, params string[] lines) =>
            groups is >= 2 and <= 6 && each is >= 2 and <= 6 && groups * each <= 24
                ? new ShopStory("groups", [groups, each], item, holder, lines, $"{groups}·{each}")
                : null;

        if (kind == StoryLeft)
        {
            var n = Numbers(q.Ask.Math);
            return new ShopStory("left", [n[0], n[1]], thing, "🧺",
                [$"על המדף {n[0]} {thing}.", $"קונים {n[1]}.", $"כמה {thing} נשארו על המדף?"], q.Ask.Math!);
        }
        if (q.Visual is not { Kind: "rows" } rows)
            return null;

        var (a, b) = (rows.Numbers[0], rows.Numbers[1]);
        return kind switch
        {
            StoryGroups => Groups(a, b, thing, "🛍️", $"יש {a} שקיות.", $"בכל שקית {b} {thing}.", $"כמה {thing} ביחד?"),
            "tm-packs" => Groups(a, b, thing, "📦", $"יש {a} חבילות.", $"בכל חבילה {b} {thing}.", $"כמה {thing} ביחד?"),
            "tm-shelves" => Groups(a, b, thing, "🗄️", $"יש {a} מדפים.", $"על כל מדף {b} {thing}.", $"כמה {thing} ביחד?"),
            "party-tables" => Groups(a, b, thing, "🎈", $"יש {a} שולחנות.", $"על כל שולחן {b} {thing}.", $"כמה {thing} ביחד?"),
            // A price is coins beside each thing. Here the second number of the question is how many are bought.
            "buy" or "tm-buy" => Groups(b, a, "🪙", thing, $"קונים {b} {thing}.", $"על כל {thing} משלמים {a} 🪙.", "כמה 🪙 משלמים ביחד?"),
            _ => null,
        };
    }
}
