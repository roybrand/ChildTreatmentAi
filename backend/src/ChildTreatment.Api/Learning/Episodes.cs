namespace ChildTreatment.Api.Learning;

/// <summary>One step of an episode: a game in the learner's world, and the question it answers.</summary>
/// <param name="Kind">balance, towers, or notebook: the same question as the balance, written as in class.</param>
/// <param name="Say">What the person of the world says, in one or two short sentences.</param>
/// <param name="Question">The question, checked like any practice question by its id. Its game holds the numbers.</param>
/// <param name="Answers">Numbers to choose the answer from, when the step ends with a choice. The right one is among them.</param>
public sealed record EpisodeStep(
    string Kind, string SubtopicId, string Say, PracticeQuestion Question, IReadOnlyList<string>? Answers);

/// <summary>The thing the episode is about, from the learner's world: its picture and its Hebrew name, singular.
/// The games draw every single thing as this picture, so the story and the game are about the same thing.</summary>
public sealed record EpisodeItem(string Emoji, string Name);

/// <summary>A short story in the learner's world, a few minutes long, told as hands-on games with a clear end.</summary>
public sealed record Episode(
    string Id, string Title, string Intro, IReadOnlyList<EpisodeStep> Steps, string Outro, EpisodeItem Item);

/// <summary>
/// Builds episodes from the question generators. Every number, answer, and check is code, as in practice;
/// the episode only chooses questions whose numbers fit a game on a phone screen, and tells them as one story.
/// Every sentence here is written so that no word has to agree with a noun from the learner's world.
/// </summary>
public static class Episodes
{
    /// <summary>A big order: pack it on the balance, see how much sells in a day, then write it as in class.</summary>
    public const string BigOrder = "big-order";

    /// <summary>What can be finished: the episodes, and a day in the learner's shop. Each adds to their place.</summary>
    public static readonly IReadOnlySet<string> Known = new HashSet<string> { BigOrder, Shop.DayId, Shop.TeamDayId, Shop.StudioDayId, Shop.ArenaDayId };

    public const string EquationSubtopic = "g7-equations-solve";
    public const string MeanSubtopic = "g6-data-mean";

    /// <summary>The most single things one pan may hold, so they fit a phone and can be counted by eye.</summary>
    public const int MostOnAPan = 24;

    /// <summary>The tallest tower, in blocks.</summary>
    public const int TallestTower = 9;

    /// <param name="item">What the episode is about. Without one, the sentences name no thing.</param>
    public static Episode Make(Curriculum curriculum, Story? story, Random random, EpisodeItem? item = null)
    {
        var place = story?.Place ?? "הסטודיו";
        item ??= new EpisodeItem("⭐", "");
        // The name is singular and its gender is not known, so it is only ever used after "של". Without a name,
        // the sentences simply leave it out.
        var of = string.IsNullOrWhiteSpace(item.Name) ? "" : $" של {item.Name}";

        var balance = Pick(curriculum, EquationSubtopic, story, random, FitsBalance);
        var (a, b, c) = (balance.Made.Game!.Numbers[0], balance.Made.Game.Numbers[1], balance.Made.Game.Numbers[2]);

        var towers = Pick(curriculum, MeanSubtopic, story, random, FitsTowers);
        var days = towers.Made.Game!.Numbers;

        // The notebook asks a new equation of the same kind, in the form used in class, with no story.
        var notebook = Pick(curriculum, EquationSubtopic, null, random,
            q => FitsBalance(q) && q.Answer != balance.Made.Answer);

        return new Episode(
            BigOrder,
            $"הזמנה גדולה ב{place}",
            $"הגיעה הזמנה גדולה{of}! אורזים אותה, בודקים כמה נמכר ביום בממוצע, ורושמים כמו במחברת. עוזרים לי?",
            [
                new EpisodeStep(
                    "balance", EquationSubtopic,
                    $"אורזים יחידות{of} בקופסאות זהות. על המאזניים: {a} קופסאות ועוד {Units(b)}, מול {Units(c)}. " +
                    "המאזניים מאוזנים. כמה יחידות בכל קופסה?",
                    balance.Handed, AnswersAround((int)balance.Made.Answer.Numerator, random)),
                new EpisodeStep(
                    "towers", MeanSubtopic,
                    $"ב{place} רשמו כמה יחידות{of} נמכרו בכל יום: {string.Join(", ", days)}. " +
                    "בכל יום מספר אחר. כמה נמכרו ביום, בממוצע?",
                    towers.Handed, AnswersAround(days.Sum() / days.Count, random)),
                new EpisodeStep(
                    "notebook", EquationSubtopic,
                    "וכך זה נראה במחברת: אותו דבר, עם מספרים. מהו x?",
                    notebook.Handed, AnswersAround((int)notebook.Made.Answer.Numerator, random)),
            ],
            "ההזמנה יצאה בזמן! תודה על העזרה.",
            item);
    }

    /// <summary>
    /// What an episode is about: a word from the heart of the learner's world, with its picture. The words are
    /// taken from the guide only when the guide belongs to this world; otherwise the world's own first symbol is
    /// used, with no name, and the sentences leave the name out.
    /// </summary>
    /// <param name="guideFits">True when the guide was written for this world, or both are the built-in ones.</param>
    public static EpisodeItem ItemFor(WorldGuide? guide, bool guideFits, LessonWorld world, Random random)
    {
        if (guide is not null && guideFits)
        {
            var heart = guide.Words
                .Where(w => w.Circle == 1 && !string.IsNullOrWhiteSpace(w.Emoji) && !string.IsNullOrWhiteSpace(w.He))
                .ToList();
            if (heart.Count > 0)
            {
                var word = heart[random.Next(heart.Count)];
                return new EpisodeItem(word.Emoji, word.He);
            }
        }
        var symbols = System.Globalization.StringInfo.GetTextElementEnumerator(world.Decor ?? "");
        return new EpisodeItem(symbols.MoveNext() ? (string)symbols.Current : "⭐", "");
    }

    /// <summary>A number of units in Hebrew: one is "יחידה אחת", never "1 יחידות".</summary>
    public static string Units(int n) => n == 1 ? "יחידה אחת" : $"{n} יחידות";

    /// <summary>An equation with things on both pans, few enough to fit and to count.</summary>
    public static bool FitsBalance(Question question) =>
        question.Game is { Kind: "balance", Numbers: [_, var b, var c] } && b >= 1 && c <= MostOnAPan;

    /// <summary>Towers that fit, and are not level from the start.</summary>
    public static bool FitsTowers(Question question) =>
        question.Game is { Kind: "towers", Numbers: var n } && n.Count >= 3 && n.All(h => h is >= 1 and <= TallestTower) &&
        n.Distinct().Count() > 1;

    /// <summary>The answer and two numbers near it, in a random order, none below one.</summary>
    public static List<string> AnswersAround(int answer, Random random)
    {
        var near = new[] { answer - 1, answer + 1, answer + 2, answer - 2 }.Where(n => n >= 1).Take(2);
        return [.. near.Append(answer).OrderBy(_ => random.Next()).Select(n => n.ToString())];
    }

    /// <summary>An easy question of the sub-topic whose numbers fit the game. Easy questions have small
    /// numbers, so a fitting one is found within a few tries.</summary>
    private static (PracticeQuestion Handed, Question Made) Pick(
        Curriculum curriculum, string subtopicId, Story? story, Random random, Func<Question, bool> fits)
    {
        for (var attempt = 0; attempt < 2000; attempt++)
        {
            var made = curriculum.Make(subtopicId, random.Next(), story, easy: true)
                       ?? throw new InvalidOperationException($"The sub-topic {subtopicId} has no questions.");
            if (fits(made.Made))
                return made;
        }
        throw new InvalidOperationException($"No question of {subtopicId} fits its game.");
    }
}
