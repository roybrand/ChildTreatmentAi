using System.Globalization;
using System.Text.Json;

namespace ChildTreatment.Api.Learning;

public sealed record CurriculumSource(string Title, string Publisher, string Url, string ReadOn);

/// <param name="Generator">The code that makes the first kind of question. "more" when all its kinds are in
/// <see cref="MoreQuestions"/>, and null when there are no questions yet.</param>
/// <param name="Lesson">A hand-built lesson that teaches this sub-topic, when there is one.</param>
/// <param name="Requires">The sub-topics this one builds on, by id. They are in this grade or an earlier one.
/// The gap finder walks back along them to find where a learner's understanding stopped.</param>
public sealed record Subtopic(
    string Id, string Title, string TitleEn, string? Generator, string? Lesson = null, IReadOnlyList<string>? Requires = null);

public sealed record Topic(
    string Id, string Domain, int Round, int Hours, string Title, string TitleEn, IReadOnlyList<Subtopic> Subtopics);

public sealed record GradeCurriculum(int Grade, string Name, int Hours, IReadOnlyList<Topic> Topics);

public sealed record CurriculumFile(string Subject, string Country, CurriculumSource Source, IReadOnlyList<GradeCurriculum> Grades);

/// <summary>A practice question as the app receives it. The id is enough to rebuild the question and check an answer.</summary>
/// <param name="Choices">When given, the learner picks one of these and sends back its place in the list, from 0.</param>
/// <param name="Game">The numbers of a hands-on game that asks the same question, when there is one.</param>
/// <param name="Options">A few numbers to choose the answer from, the right one among them, for a learner who chooses
/// instead of typing. Sent back like a typed answer.</param>
/// <param name="Story">True when the question is told as a situation in the learner's world. Only then does the
/// person of the world who asks it say who they are: a shop role asking a bare equation would be beside the point.</param>
/// <param name="Method">The steps of the method, with no numbers, to tick while working. Null for one-step questions.</param>
/// <param name="Picture">What the question is about, when it has to be seen, such as a graph to read.</param>
/// <param name="Heard">English to be said aloud by the device, in a question of listening. Each line of a conversation begins
/// with the name of who says it. The app writes it only when it is asked to, or when the device has no English voice.</param>
/// <param name="Write">What to write in English. The answer sent back is what was written.</param>
public sealed record PracticeQuestion(
    string Id, string Text, string? Math, IReadOnlyList<string>? Choices = null, Visual? Game = null, bool Story = false,
    IReadOnlyList<string>? Options = null, IReadOnlyList<string>? Method = null, Visual? Picture = null, string? Heard = null, WriteTask? Write = null);

/// <param name="Hint">When the answer is one a known mistake leads to, a hint about that mistake. Never a mark.</param>
public sealed record PracticeCheck(
    bool Same, string Answer, IReadOnlyList<Line> Steps, Visual? Visual, IReadOnlyList<Line>? More, string? Hint = null);

/// <summary>
/// The skill map: the curriculum by grade, topic, and sub-topic, read from curriculum/math-il.json.
/// Each sub-topic names the code that makes its questions, so what is taught and what is checked
/// come from one record.
/// </summary>
public sealed class Curriculum
{
    private static readonly JsonSerializerOptions Json = new() { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    private readonly Dictionary<string, Subtopic> _subtopics;
    private readonly Dictionary<string, int> _grades;

    /// <summary>One file per subject, mathematics first.</summary>
    public IReadOnlyList<CurriculumFile> Files { get; }

    /// <summary>The mathematics curriculum.</summary>
    public CurriculumFile File => Files[0];

    /// <param name="folder">The folder that holds the curriculum files, one per subject.</param>
    public Curriculum(string folder)
    {
        Files = Directory.GetFiles(folder, "*.json")
            .Select(path => JsonSerializer.Deserialize<CurriculumFile>(System.IO.File.ReadAllText(path), Json)
                            ?? throw new InvalidOperationException($"The curriculum file {path} is empty."))
            .OrderBy(file => file.Subject == "mathematics" ? 0 : 1).ThenBy(file => file.Subject)
            .ToList();
        _subtopics = Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics)
            .ToDictionary(s => s.Id);
        _grades = Files
            .SelectMany(f => f.Grades.SelectMany(g => g.Topics.SelectMany(t => t.Subtopics.Select(s => (s.Id, g.Grade)))))
            .ToDictionary(x => x.Id, x => x.Grade);
    }

    /// <returns>Null when there is no such sub-topic.</returns>
    public Subtopic? Find(string subtopicId) => _subtopics.GetValueOrDefault(subtopicId);

    /// <returns>The grade a sub-topic belongs to, or null when there is no such sub-topic.</returns>
    public int? GradeOf(string subtopicId) => _grades.TryGetValue(subtopicId, out var grade) ? grade : null;

    /// <summary>The sub-topics a sub-topic builds on, in the order the curriculum file lists them.</summary>
    public IReadOnlyList<string> Requires(string subtopicId) => Find(subtopicId)?.Requires ?? [];

    /// <summary>The curriculum files shipped with the application.</summary>
    public static Curriculum Load() => new(Path.Combine(AppContext.BaseDirectory, "curriculum"));

    /// <param name="mixed">All the kinds of question of the sub-topic, one after another, and not only its first kind.</param>
    /// <returns>Null when the sub-topic does not exist or has no questions yet.</returns>
    public IReadOnlyList<PracticeQuestion>? Questions(
        string subtopicId, int count, Random random, Story? story = null, bool easy = false, bool mixed = false)
    {
        if (!_subtopics.TryGetValue(subtopicId, out var subtopic) || subtopic.Generator is null)
            return null;

        var questions = new List<PracticeQuestion>();
        var seen = new HashSet<string>();
        // It opens with the first kind, the plain one, and then every set has the others in another order.
        int?[] kinds = mixed && subtopic.Generator != MoreQuestions.Only
            ? [null, .. Enumerable.Range(0, MoreQuestions.Count(subtopicId)).OrderBy(_ => random.Next()).Select(k => (int?)k)]
            : [null];
        // A text is read once, and its questions come one after another. Which text comes first changes.
        var first = MoreQuestions.IsReading(subtopicId) ? random.Next(MoreQuestions.Count(subtopicId) / MoreQuestions.QuestionsPerText) * MoreQuestions.QuestionsPerText : 0;
        // A few extra tries, so the same question is not handed out twice in one set.
        for (var attempt = 0; questions.Count < count && attempt < count * 5; attempt++)
        {
            var seed = random.Next();
            // A sub-topic with kinds of its own takes them in turn, from a seed that gives the one that is due.
            if (subtopic.Generator == MoreQuestions.Only)
                seed = MoreQuestions.SeedFor(subtopicId, seed, first + attempt);
            var (handed, question) = Make(subtopicId, seed, story, easy, kind: kinds[attempt % kinds.Length])!.Value;
            if (seen.Add(SameAs(question)))
                questions.Add(handed);
        }
        return questions;
    }

    /// <summary>One question made from a chosen seed, both as the app receives it and as code made it.</summary>
    /// <returns>Null when the sub-topic does not exist or has no questions yet.</returns>
    /// <param name="small">Small enough to act out with things in the hand. Only some generators have such questions.</param>
    /// <param name="kind">One of the other kinds of question of the sub-topic, from <see cref="MoreQuestions"/>.</param>
    public (PracticeQuestion Handed, Question Made)? Make(
        string subtopicId, int seed, Story? story = null, bool easy = false, bool small = false, int? kind = null)
    {
        if (!_subtopics.TryGetValue(subtopicId, out var subtopic) || subtopic.Generator is null)
            return null;
        if (kind is { } k || subtopic.Generator == MoreQuestions.Only)
        {
            var own = MoreQuestions.Make(subtopicId, kind, seed, easy);
            var given = Handed(subtopicId, subtopic.Generator, seed, easy, own, false);
            return (kind is null ? given : given with { Id = $"{subtopicId}:{seed}:k{kind}{(easy ? "e" : "")}", Method = null }, own);
        }
        if (small)
        {
            var made = QuestionBank.MakeSmall(subtopic.Generator, seed);
            var handed = Handed(subtopicId, subtopic.Generator, seed, false, made, false);
            // Like an easy question, a small one says so in its id. The method of the class is for bigger numbers.
            return (handed with { Id = $"{handed.Id}:s", Method = null }, made);
        }
        var question = QuestionBank.Make(subtopic.Generator, seed, story, easy);
        return (Handed(subtopicId, subtopic.Generator, seed, easy, question, Told(subtopic, story)), question);
    }

    /// <summary>What tells one question from another. Some are asked in the same words, and differ in their answers or their picture.</summary>
    internal static string SameAs(Question question) =>
        question.Ask.Text + question.Ask.Math + question.Heard + string.Join('|', (question.Choices ?? []).Order(StringComparer.Ordinal)) + string.Join(',', question.Picture?.Numbers ?? []);

    // An easy question says so in its id, so it is rebuilt as an easy one when its answer is checked.
    private static PracticeQuestion Handed(string subtopicId, string generator, int seed, bool easy, Question question, bool story) =>
        new($"{subtopicId}:{seed}{(easy ? ":e" : "")}", question.Ask.Text, question.Ask.Math, question.Choices, question.Game, story,
            question.Choices is null && question.Writing is null ? AnswerOptions.Around(question.Answer, seed, question.Decimal) : null, MethodBank.For(generator), Figures.For(generator, question), question.Heard, question.Writing?.Task);

    private static bool Told(Subtopic subtopic, Story? story) =>
        story is not null && QuestionBank.WithStory.Contains(subtopic.Generator!);

    public bool HasQuestions(string subtopicId) =>
        _subtopics.TryGetValue(subtopicId, out var subtopic) && subtopic.Generator is not null;

    /// <summary>Checks an answer by rebuilding the question. The comparison is exact arithmetic, done by code.</summary>
    /// <returns>Null when the question id is not one this curriculum handed out.</returns>
    public PracticeCheck? Check(string questionId, string? answer)
    {
        if (Rebuild(questionId) is not var (_, question))
            return null;
        if (question.Writing is { } writing)
            return new PracticeCheck(writing.Same(answer), writing.Fits[0], question.Steps, null, null, writing.Hint(answer));
        // Asked for the number before x, "4x" says the same as "4".
        if (question.OfX && answer?.Trim() is { Length: > 1 } text && text[^1] is 'x' or 'X')
            answer = answer!.Trim()[..^1].TrimEnd(' ', '·', '*');
        var read = Rational.TryParse(answer, out var given);
        var same = read && given == question.Answer;
        // A wrong answer that one known mistake leads to gets a hint about that mistake. Any other gets none.
        var hint = read && !same ? question.Slips?.FirstOrDefault(s => s.Wrong == given)?.Hint : null;
        return new PracticeCheck(same, question.Written(question.Answer), question.Steps, question.Visual, question.More, hint);
    }

    /// <summary>Help for a learner who read the solution of a question and still does not see it.</summary>
    /// <returns>Null when the question id is not one this curriculum handed out.</returns>
    public Help? Help(string questionId, Random random)
    {
        if (Rebuild(questionId) is not var (generator, question))
            return null;
        var id = questionId.Split(':')[0];
        var kind = Kind(questionId);
        if (kind is not null || generator == MoreQuestions.Only || MoreQuestions.IsEnglish(id))
        {
            // These kinds have no picture to move. What helps is the same kind with gentle numbers: once solved step by
            // step, and once for the learner to try.
            var known = new HashSet<(Line, string?)> { (question.Ask, question.Heard) };
            (PracticeQuestion Handed, Question Made) Another()
            {
                for (var turns = 0; ; turns++)
                {
                    var other = Make(id, generator == MoreQuestions.Only ? MoreQuestions.Like(id, questionId, random) : random.Next(), easy: true, kind: kind)!.Value;
                    if (known.Add((other.Made.Ask, other.Made.Heard)) || turns > 20)
                        return other;
                }
            }
            var example = Another().Made;
            // The text is already in sight, so only the other question about it is added.
            var asked = MoreQuestions.IsReading(id) && question.Writing is null ? new Line(question.Heard is null ? "שאלה אחרת על אותו טקסט:" : "שאלה אחרת על מה ששמענו:", example.Ask.Math!.Split("\n\n")[^1]) : example.Ask;
            return new Help(question.Ask, question.Try, [asked, .. example.Steps], question.Small, Another().Handed, question.Heard);
        }
        if (!HelpBank.Generators.Contains(generator))
            return null;
        var small = questionId.EndsWith(":s", StringComparison.Ordinal);
        var (move, step) = HelpBank.For(generator, question);
        // A similar question, with gentle numbers. It is not the one that was just explained.
        PracticeQuestion similar;
        var tries = 0;
        do
            similar = Make(id, random.Next(), easy: !small, small: small)!.Value.Handed;
        while (similar.Text == question.Ask.Text && similar.Math == question.Ask.Math && question.Choices is null && ++tries < 20);
        return new Help(question.Ask, move, question.More, step, similar);
    }

    /// <summary>The kind an id names, such as the 2 of "g5-data-mean:123:k2", or nothing when it is the first kind.</summary>
    private static int? Kind(string questionId) =>
        questionId.Split(':') is [_, _, ['k', .. var rest]] && int.TryParse(rest.TrimEnd('e'), NumberStyles.None, CultureInfo.InvariantCulture, out var kind) ? kind : null;

    /// <summary>The question an id was given to, made again from its seed.</summary>
    private (string Generator, Question Question)? Rebuild(string questionId)
    {
        var parts = questionId.Split(':');
        var easy = parts.Length == 3 && parts[2] == "e";
        var small = parts.Length == 3 && parts[2] == "s";
        if (Kind(questionId) is { } kind)
            return int.TryParse(parts[1], out var from) && _subtopics.TryGetValue(parts[0], out var of) && of.Generator is not null && kind < MoreQuestions.Count(parts[0])
                ? (of.Generator, MoreQuestions.Make(parts[0], kind, from, parts[2].EndsWith('e')))
                : null;
        if ((parts.Length != 2 && !easy && !small) || !int.TryParse(parts[1], out var seed) ||
            !_subtopics.TryGetValue(parts[0], out var subtopic) || subtopic.Generator is null ||
            (small && !QuestionBank.HasSmall(subtopic.Generator)))
            return null;
        if (subtopic.Generator == MoreQuestions.Only)
            return (subtopic.Generator, MoreQuestions.Make(parts[0], null, seed, easy));
        return (subtopic.Generator, small
            ? QuestionBank.MakeSmall(subtopic.Generator, seed)
            : QuestionBank.Make(subtopic.Generator, seed, easy: easy));
    }
}
