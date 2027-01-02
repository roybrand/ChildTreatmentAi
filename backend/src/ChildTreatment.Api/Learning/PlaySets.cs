using System.Collections.Concurrent;
using System.Runtime.CompilerServices;

namespace ChildTreatment.Api.Learning;

/// <summary>One answer that hangs in the goal, or one number of nails that can be painted.</summary>
/// <param name="Hint">What this answer shows, when it is not the right one. It explains, and never marks.</param>
public sealed record PlayAnswer(string Text, bool Right, string? Hint = null);

/// <summary>A nail to paint, from 0 for the thumb, and the bottles that are its colour.</summary>
/// <param name="Hint">The colour's name in both languages.</param>
public sealed record PlayTarget(int Nail, IReadOnlyList<int> Colors, string Hint);

/// <summary>One thing to work out by playing.</summary>
/// <param name="Targets">For an order in English: which nails, and in which colour. Then there are no answers.</param>
/// <param name="Pours">In the lab: what has to be in the glass. With <paramref name="Answers"/> it is one amount to work out,
/// and the other answers are the known mistakes. Without them it is a recipe to read in English.</param>
/// <param name="Most">In the lab: how much the glass holds.</param>
/// <param name="Hint">In the lab: what helps with an amount that no known mistake explains.</param>
/// <param name="HelpId">The question to ask help about. In the lab it is another question on the same idea, since a recipe is
/// not a question of the bank. Null in English.</param>
/// <param name="Words">In the sky: the whole sentence, in pieces to put in order. Null when there is no sentence.</param>
/// <param name="Picture">What the question is about, such as a graph to read, or a drawing of what is given.</param>
public sealed record PlayRound(
    string Text, string? Math, IReadOnlyList<PlayAnswer> Answers, IReadOnlyList<Line> Steps, Visual? Visual = null,
    IReadOnlyList<PlayTarget>? Targets = null, IReadOnlyList<PlayPour>? Pours = null, int? Most = null, string? Hint = null,
    string? HelpId = null, IReadOnlyList<string>? Words = null, Visual? Picture = null);

/// <summary>What is shown before the playing starts: one worked example, or the words that will be used.</summary>
/// <param name="Words">True when each step is a word: its meaning, and the English.</param>
public sealed record PlayTeach(
    string Text, string? Math, IReadOnlyList<Line> Steps, Visual? Visual = null, bool Words = false, string? Answer = null,
    string? HelpId = null, Visual? Picture = null);

/// <summary>A set of rounds on one sub-topic: an explanation, and then rounds that use it.</summary>
/// <param name="SubtopicId">Where the rounds are recorded. Null when they belong to no sub-topic.</param>
/// <param name="Easier">Rounds with smaller numbers, for after one that did not come easily.</param>
/// <param name="Nails">For an order in English: the five fingers, each with its meaning and its English name.</param>
/// <param name="Shelf">For recipes in English: the ingredients to choose from.</param>
public sealed record PlaySet(
    string Subject, string? SubtopicId, string Title, PlayTeach Teach, IReadOnlyList<PlayRound> Rounds,
    IReadOnlyList<PlayRound> Easier, IReadOnlyList<Line>? Nails = null, IReadOnlyList<int>? Shelf = null);

/// <summary>
/// What is learned inside the games of making. The playing is the answer: in the arena the ball is sent to
/// the right answer, in the studio the nails are painted as asked, and in the lab the answer is measured in a glass. The questions are those of the class,
/// made by the same code as everywhere else, and the wrong answers to choose from are the common mistakes, so
/// each has its own explanation. No model is involved. See docs/SHOP_NEXT.md.
/// </summary>
public static class PlaySets
{
    public const string Arena = "arena";
    public const string Studio = "studio";
    public const string Lab = "lab";
    /// <summary>The flight in the sky. It can be played on any sub-topic that has questions, and the learner chooses which.</summary>
    public const string Sky = "sky";
    public const string Math = "math";
    public const string English = "english";

    public const int Rounds = 6;
    private const int EasierRounds = 3;

    // What can be read above the game, and on a board that hangs in the goal.
    private const int LongestText = 100;
    private const int LongestAnswer = 16;
    // A gate in the sky has more room.
    private const int LongestSkyText = 260;
    private const int LongestSkyAnswer = 30;
    private const int MostPieces = 7;

    private static readonly Line[] Fingers =
        [new("אגודל", "thumb"), new("אצבע מורה", "index finger"), new("אמה", "middle finger"), new("קמיצה", "ring finger"), new("זרת", "little finger")];
    private static readonly string[] TheFingers = ["האגודל", "האצבע המורה", "האמה", "הקמיצה", "הזרת"];

    /// <summary>The colours an order can ask for, and the bottles of the app that are that colour. From 16 they were mixed in the lab.</summary>
    private static readonly (string En, string He, int[] Bottles)[] Colors =
    [
        ("red", "אדום", [0, 16]), ("pink", "ורוד", [1, 2, 19]), ("green", "ירוק", [7, 22]), ("blue", "כחול", [8, 9, 25, 26, 27]),
        ("purple", "סגול", [10, 11, 18]), ("black", "שחור", [12, 30]), ("white", "לבן", [13, 28]),
    ];

    /// <param name="easier">Sub-topics worth coming back to. They are chosen more often, with smaller numbers.</param>
    /// <param name="not">The sub-topic that was just played, so that another one comes.</param>
    /// <param name="before">A sub-topic that is still too hard: the set is on one it builds on, when there is one to play,
    /// and its numbers are small either way.</param>
    /// <param name="openCircle">How many circles of the world's words are open to this learner.</param>
    /// <param name="topic">The sub-topic the learner chose, of any class, or a circle of words that is open to them.</param>
    /// <returns>Null when there is no such game or subject, or the class has nothing for it.</returns>
    public static PlaySet? Make(
        Curriculum curriculum, WorldGuide guide, string game, string subject, int grade, Random random,
        IReadOnlySet<string>? easier = null, string? not = null, int openCircle = 1, string? before = null, string? topic = null) => (game, subject) switch
    {
        _ when topic is not null => OnTopic(curriculum, guide, game, topic, random, easier, openCircle),
        (Sky, Math) => FromClass(curriculum, game, subject, grade, random, easier, not ?? before, Under(curriculum, game, before), before is not null),
        (Sky, English) => FromClass(curriculum, game, subject, grade, random, easier, not ?? before)
                          ?? Words(guide, random.Next(1, System.Math.Clamp(openCircle, 1, WorldGuide.Circles) + 1), random),
        (Arena or Studio or Lab, Math) => FromClass(curriculum, game, subject, grade, random, easier, not ?? before, Under(curriculum, game, before), before is not null),
        // Grammar and the words of the class are taught from grade 4. The words of the learner's world are for every class.
        (Arena, English) => (random.Next(2) == 0 ? FromClass(curriculum, game, subject, grade, random, easier, not) : null)
                            ?? Words(guide, random.Next(1, System.Math.Clamp(openCircle, 1, WorldGuide.Circles) + 1), random),
        (Studio, English) => Orders(grade, random),
        (Lab, English) => LabRecipes.English(grade, random, Rounds),
        _ => null,
    };

    /// <summary>A set on the sub-topic that was asked for. Null when this game cannot ask it, or its words are not open yet.</summary>
    private static PlaySet? OnTopic(
        Curriculum curriculum, WorldGuide guide, string game, string topic, Random random, IReadOnlySet<string>? easier, int openCircle)
    {
        if (topic.StartsWith(LessonService.WordsPrefix, StringComparison.Ordinal))
            return game is Sky or Arena && int.TryParse(topic[LessonService.WordsPrefix.Length..], out var circle)
                   && circle >= 1 && circle <= System.Math.Min(openCircle, WorldGuide.Circles)
                ? Words(guide, circle, random)
                : null;
        if (game is not (Sky or Arena or Studio or Lab) || !curriculum.HasQuestions(topic)
            || Take(curriculum, game, topic, Rounds, false, new Random(1), []).Count < Rounds)
            return null;
        var file = curriculum.Files.First(f => f.Grades.Any(g => g.Topics.Any(t => t.Subtopics.Any(s => s.Id == topic))));
        return FromClass(curriculum, game, file.Subject == "mathematics" ? Math : English, curriculum.GradeOf(topic)!.Value, random, easier, null, topic);
    }

    /// <summary>The sub-topics of a class that can be played.</summary>
    public static IReadOnlyList<string> Playable(Curriculum curriculum, string game, string subject, int grade) =>
        Known.GetOrCreateValue(curriculum).GetOrAdd((game, subject, grade), _ => Find(curriculum, game, subject, grade));

    /// <summary>What was found playable. It never changes for a curriculum, and finding it makes many questions.</summary>
    private static readonly ConditionalWeakTable<Curriculum, ConcurrentDictionary<(string, string, int), IReadOnlyList<string>>> Known = [];

    private static IReadOnlyList<string> Find(Curriculum curriculum, string game, string subject, int grade) =>
        curriculum.Files.Where(f => f.Subject == "mathematics" == (subject == Math))
            .SelectMany(f => f.Grades).Where(g => g.Grade == grade)
            .SelectMany(g => g.Topics).SelectMany(t => t.Subtopics).Where(s => s.Generator is not null)
            // Seeds that are always the same, so the list is too.
            .Where(s => Take(curriculum, game, s.Id, Rounds, false, new Random(1), []).Count == Rounds)
            .Select(s => s.Id).ToList();

    /// <summary>The nearest sub-topic that <paramref name="topic"/> builds on and that this game can ask.</summary>
    private static string? Under(Curriculum curriculum, string game, string? topic)
    {
        if (topic is null)
            return null;
        var next = new Queue<string>(curriculum.Requires(topic));
        var seen = new HashSet<string>();
        while (next.TryDequeue(out var id))
        {
            if (!seen.Add(id))
                continue;
            if (curriculum.HasQuestions(id) && Take(curriculum, game, id, Rounds, false, new Random(1), []).Count == Rounds)
                return id;
            foreach (var under in curriculum.Requires(id))
                next.Enqueue(under);
        }
        return null;
    }

    private static PlaySet? FromClass(
        Curriculum curriculum, string game, string subject, int grade, Random random, IReadOnlySet<string>? easier, string? not, string? chosen = null, bool gently = false)
    {
        var all = Playable(curriculum, game, subject, grade);
        if (all.Count == 0)
            return null;
        List<string> other = [.. all.Where(id => id != not)];
        if (other.Count == 0)
            other = [.. all];
        List<string> again = [.. other.Where(id => easier?.Contains(id) ?? false)];
        var from = again.Count > 0 && random.Next(2) == 0 ? again : other;
        var id = chosen ?? from[random.Next(from.Count)];
        var gentle = gently || (easier?.Contains(id) ?? false);

        // The example is not asked again in the rounds.
        var seen = new HashSet<string>();
        var example = Take(curriculum, game, id, 1, true, random, seen);
        // It opens with smaller numbers.
        var rounds = Take(curriculum, game, id, 2, true, random, seen);
        rounds.AddRange(Take(curriculum, game, id, Rounds - rounds.Count, gentle, random, seen));
        // A kind with few different questions may ask one again.
        while (rounds.Count < Rounds)
            rounds.AddRange(Take(curriculum, game, id, Rounds - rounds.Count, false, random, []));
        if (example.Count == 0)
            example = Take(curriculum, game, id, 1, false, random, []);
        var easy = subject == Math ? Take(curriculum, game, id, EasierRounds, true, random, seen) : [];
        var first = example[0];
        return new PlaySet(subject, id, curriculum.Find(id)!.Title, new PlayTeach(first.Text, first.Math, first.Steps, first.Visual,
            Answer: first.Answers.Single(a => a.Right).Text, HelpId: first.HelpId, Picture: first.Picture), rounds, easy);
    }

    private static List<PlayRound> Take(Curriculum curriculum, string game, string id, int count, bool easy, Random random, HashSet<string> seen)
    {
        var rounds = new List<PlayRound>();
        for (var attempt = 0; rounds.Count < count && attempt < 60 * count; attempt++)
        {
            // A text needs quiet and room. It is read in practice, and not in the middle of a game.
            if (MoreQuestions.IsForPracticeOnly(id))
                break;
            if (game == Lab)
            {
                // One ingredient after another, and not the same one twice.
                if (LabRecipes.Make(id, random, easy) is { } recipe && recipe.Pours![0].Item != rounds.LastOrDefault()?.Pours![0].Item && seen.Add(recipe.Text + recipe.Math))
                    rounds.Add(recipe with { HelpId = curriculum.Make(id, random.Next(), easy: true)?.Handed.Id });
                continue;
            }
            // In the games too, every kind of question of the sub-topic comes up. Nails are painted by the first kind only.
            var generator = curriculum.Find(id)!.Generator!;
            var others = game is Sky or Arena && generator != MoreQuestions.Only ? MoreQuestions.Count(id) : 0;
            var kind = random.Next(others + 1);
            var (handed, made) = curriculum.Make(id, random.Next(), easy: easy, kind: kind == 0 ? null : kind - 1)!.Value;
            // Only the sky has room for a question that can not be read without its picture. A drawing that helps is in all of them.
            var round = made.Picture is not null && game != Sky ? null : game switch
            {
                Arena => InTheGoal(made, random),
                Sky => InTheGoal(made, random, LongestSkyText, LongestSkyAnswer) is { } gate ? gate with { Words = Pieces(made), Picture = Figures.For(generator, made), Visual = Figures.Solved(generator, made) } : null,
                _ => OnTheHand(made),
            };
            if (round is not null && game != Sky)
                round = round with { Picture = Figures.For(generator, made) };
            if (round is not null && seen.Add(Curriculum.SameAs(made)))
                rounds.Add(HelpBank.Generators.Contains(generator) || generator == MoreQuestions.Only && !MoreQuestions.IsEnglish(id) ? round with { HelpId = handed.Id } : round);
        }
        return rounds;
    }

    /// <summary>What a solution begins with: it helps with any answer that no known mistake explains. When the first
    /// step is the whole solution its sum is left out, so the answer is still the learner's to find.</summary>
    private static string Start(Question q) => q.Steps.Count > 1 && q.Steps[0].Math is { } math ? $"{q.Steps[0].Text} {Ltr(math)}" : q.Steps[0].Text;

    private static string Ltr(string math) => $"\u2066{math}\u2069";

    /// <summary>A whole English sentence in its order, in pieces that are picked up one after another. An article stays with its noun.</summary>
    private static IReadOnlyList<string>? Pieces(Question q)
    {
        if (q.Ask.Math?.Contains("___") != true || q.Steps[^1].Math is not { } sentence)
            return null;
        var pieces = new List<string>();
        foreach (var word in sentence.Split(' ', StringSplitOptions.RemoveEmptyEntries))
            if (pieces.Count > 0 && pieces[^1].ToLowerInvariant() is ("a" or "an" or "the"))
                pieces[^1] += $" {word}";
            else
                pieces.Add(word);
        while (pieces.Count > MostPieces)
        {
            pieces[^2] += $" {pieces[^1]}";
            pieces.RemoveAt(pieces.Count - 1);
        }
        return pieces;
    }

    private static PlayRound? InTheGoal(Question q, Random random, int longestText = LongestText, int longestAnswer = LongestAnswer)
    {
        if (q.Ask.Text.Length > longestText)
            return null;
        List<PlayAnswer> answers;
        if (q.Choices is { } choices)
            answers = [.. choices.Select((c, i) => new PlayAnswer(c, q.Answer == i,
                q.Answer == i ? null : q.Slips?.FirstOrDefault(s => s.Wrong == i)?.Hint ?? Start(q)))];
        else
        {
            // The common mistakes come first, since each has its own explanation. A number near the answer fills in.
            var wrong = (q.Slips ?? []).Where(s => s.Wrong != q.Answer).DistinctBy(s => s.Wrong)
                .Select(s => (s.Wrong, s.Hint)).Take(2).ToList();
            foreach (var near in AnswerOptions.Around(q.Answer, random.Next(), q.Decimal))
                if (wrong.Count < 2 && Rational.TryParse(near, out var n) && n != q.Answer && wrong.All(w => w.Wrong != n))
                    wrong.Add((n, Start(q)));
            if (wrong.Count < 2)
                return null;
            answers = [new PlayAnswer(q.Written(q.Answer), true), .. wrong.Select(w => new PlayAnswer(q.Written(w.Wrong), false, w.Hint))];
            answers = [.. answers.OrderBy(_ => random.Next())];
        }
        return answers.Any(a => a.Text.Length > longestAnswer) ? null : new PlayRound(q.Ask.Text, q.Ask.Math, answers, q.Steps, q.Visual);
    }

    /// <summary>A question whose answer can be painted: as many nails as the answer, from one to five.</summary>
    private static PlayRound? OnTheHand(Question q)
    {
        var fits = q.Choices is null && q.Answer.Denominator.IsOne && q.Answer.Numerator >= 1 && q.Answer.Numerator <= Fingers.Length;
        return !fits || q.Ask.Text.Length > LongestText
            ? null
            : new PlayRound(q.Ask.Text, q.Ask.Math,
                [.. Enumerable.Range(1, Fingers.Length).Select(n => new PlayAnswer($"{n}", q.Answer == n,
                    q.Answer == n ? null : q.Slips?.FirstOrDefault(s => s.Wrong == n)?.Hint ?? Start(q)))],
                q.Steps, q.Visual);
    }

    /// <summary>Words of the learner's world: first the six words of a circle, and then playing with them.</summary>
    private static PlaySet Words(WorldGuide guide, int circle, Random random)
    {
        var words = guide.Words.Where(w => w.Circle == circle).ToList();
        var rounds = new List<PlayRound>();
        var seen = new HashSet<string>();
        for (var attempt = 0; rounds.Count < Rounds && attempt < 200; attempt++)
        {
            var q = WordQuestions.Make(guide, circle, random.Next());
            if (!seen.Add(q.Ask.Text + q.Ask.Math))
                continue;
            rounds.Add(new PlayRound(q.Ask.Text, q.Ask.Math,
                [.. q.Choices!.Select((c, i) => new PlayAnswer(c, q.Answer == i, q.Answer == i ? null : Meaning(words, c)))], q.Steps));
        }
        return new PlaySet(English, $"{LessonService.WordsPrefix}{circle}", "מילים באנגלית",
            new PlayTeach("אלה המילים של המשחק.", null, [.. words.Select(w => new Line($"{w.Emoji} {w.He}", w.En))], Words: true), rounds, []);
    }

    private static string? Meaning(List<GuideWord> words, string choice) =>
        words.FirstOrDefault(w => w.En == choice || $"{w.Emoji} {w.He}" == choice) is { } w ? $"{Ltr(w.En)} = {w.Emoji} {w.He}" : null;

    // ---- Orders in English ----

    private static PlaySet Orders(int grade, Random random)
    {
        int[] levels = grade <= 4 ? [1, 1, 1, 1, 2, 2] : grade <= 6 ? [1, 1, 2, 2, 2, 2] : [1, 2, 2, 3, 3, 3];
        // A few colours at a time.
        var colors = Colors.OrderBy(_ => random.Next()).Take(4).ToList();
        var rounds = new List<PlayRound>();
        var seen = new HashSet<string>();
        for (var attempt = 0; rounds.Count < Rounds && attempt < 300; attempt++)
        {
            var round = Order(levels[rounds.Count], colors, random);
            if (seen.Add(round.Math!))
                rounds.Add(round);
        }
        return new PlaySet(English, null, "אצבעות וצבעים באנגלית",
            new PlayTeach("אלה המילים של ההזמנות.", null, [.. Fingers, .. colors.Select(c => new Line(c.He, c.En))], Words: true),
            rounds, [], Fingers);
    }

    private static PlayRound Order(int level, List<(string En, string He, int[] Bottles)> colors, Random random)
    {
        var f = Enumerable.Range(0, Fingers.Length).OrderBy(_ => random.Next()).ToArray();
        var (c, d) = (colors[random.Next(colors.Count)], colors[random.Next(colors.Count)]);
        string En(int i) => Fingers[i].Math!;
        PlayTarget On(int nail, (string En, string He, int[] Bottles) color) => new(nail, color.Bottles, $"{Ltr(color.En)} = {color.He}");

        var (en, he, targets) = (level, random.Next(level == 3 ? 3 : 2)) switch
        {
            (1, _) => ($"Paint the {En(f[0])} {c.En}.", $"צובעים את {TheFingers[f[0]]} ב{c.He}.", [On(f[0], c)]),
            (2, 0) => ($"Paint the {En(f[0])} and the {En(f[1])} {c.En}.",
                $"צובעים את {TheFingers[f[0]]} ואת {TheFingers[f[1]]} ב{c.He}.", [On(f[0], c), On(f[1], c)]),
            (2, _) => ($"Paint the {En(f[0])} {c.En} and the {En(f[1])} {d.En}.",
                $"צובעים את {TheFingers[f[0]]} ב{c.He} ואת {TheFingers[f[1]]} ב{d.He}.", [On(f[0], c), On(f[1], d)]),
            (_, 0) => ($"Paint all the nails {c.En} except the {En(f[0])}.",
                $"צובעים את כל הציפורניים ב{c.He}, חוץ מ{TheFingers[f[0]]}.",
                [.. Enumerable.Range(0, Fingers.Length).Where(i => i != f[0]).Select(i => On(i, c))]),
            (_, 1) => ($"Don't paint the {En(f[0])}. Paint the {En(f[1])} {c.En}.",
                $"לא צובעים את {TheFingers[f[0]]}. צובעים את {TheFingers[f[1]]} ב{c.He}.", [On(f[1], c)]),
            _ => Between(f[0]),
        };
        return new PlayRound("קוראים את ההזמנה, וצובעים.", en, [], [new Line(he, en)], Targets: targets);

        (string, string, PlayTarget[]) Between(int any)
        {
            var middle = System.Math.Clamp(any, 1, 3);
            return ($"Paint the nail between the {En(middle - 1)} and the {En(middle + 1)} {c.En}.",
                $"צובעים ב{c.He} את הציפורן שבין {TheFingers[middle - 1]} ובין {TheFingers[middle + 1]}.", [On(middle, c)]);
        }
    }
}
