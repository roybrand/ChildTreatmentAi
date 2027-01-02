using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class PlaySetsTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static PlaySet Make(string game, string subject, int grade, int seed, IReadOnlySet<string>? easier = null, string? not = null) =>
        PlaySets.Make(Curriculum, WorldGuide.Default, game, subject, grade, new Random(seed), easier, not, openCircle: 3)!;

    public static TheoryData<string, string, int> Every()
    {
        var data = new TheoryData<string, string, int>();
        foreach (var game in new[] { PlaySets.Arena, PlaySets.Studio, PlaySets.Lab, PlaySets.Sky })
            foreach (var subject in new[] { PlaySets.Math, PlaySets.English })
                for (var grade = 3; grade <= 9; grade++)
                    data.Add(game, subject, grade);
        return data;
    }

    [Theory]
    [MemberData(nameof(Every))]
    public void Every_class_is_taught_and_then_plays(string game, string subject, int grade)
    {
        for (var seed = 0; seed < 25; seed++)
        {
            var set = Make(game, subject, grade, seed);
            Assert.Equal(PlaySets.Rounds, set.Rounds.Count);
            // Something is explained before anything is asked.
            Assert.NotEmpty(set.Teach.Steps);
            Assert.Equal(set.Teach.Words, set.Teach.Answer is null);
            Assert.False(string.IsNullOrWhiteSpace(set.Title));
            if (set.SubtopicId is { } id && !id.StartsWith(LessonService.WordsPrefix, StringComparison.Ordinal))
                Assert.Equal(grade, Curriculum.GradeOf(id));

            foreach (var round in set.Rounds.Concat(set.Easier))
            {
                Assert.NotEmpty(round.Steps);
                if (round.Targets is { } targets)
                {
                    Assert.Empty(round.Answers);
                    Assert.Equal(targets.Count, targets.Select(t => t.Nail).Distinct().Count());
                    Assert.All(targets, t => Assert.InRange(t.Nail, 0, 4));
                    continue;
                }
                if (round.Pours is { } pours)
                {
                    CheckGlass(round, pours);
                    continue;
                }
                Assert.Single(round.Answers, a => a.Right);
                Assert.InRange(round.Answers.Count, 2, game is PlaySets.Arena or PlaySets.Sky ? 3 : 5);
                Assert.Equal(round.Answers.Count, round.Answers.Select(a => a.Text).Distinct().Count());
                // Every answer that is not the right one has something to teach.
                Assert.All(round.Answers, a => Assert.Equal(a.Right, a.Hint is null));
                // A solution of one step is not given away by a hint.
                if (round.Steps.Count == 1 && round.Steps[0].Math is { } whole)
                    Assert.DoesNotContain(round.Answers, a => a.Hint?.Contains(whole) ?? false);
            }
        }
    }

    /// <summary>The promise of the sky: every sub-topic that has questions, in both subjects, can be chosen and played.</summary>
    [Fact]
    public void Every_sub_topic_with_questions_can_be_flown()
    {
        var played = 0;
        foreach (var topic in Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics))
        {
            for (var seed = 0; seed < 8; seed++)
            {
                var set = PlaySets.Make(Curriculum, WorldGuide.Default, PlaySets.Sky, PlaySets.Math, 3, new Random(seed), topic: topic.Id);
                // A text is read in practice only.
                Assert.Equal(topic.Generator is not null && !MoreQuestions.IsForPracticeOnly(topic.Id), set is not null);
                if (set is null)
                    continue;
                Assert.Equal(topic.Id, set.SubtopicId);
                Assert.Equal(PlaySets.Rounds, set.Rounds.Count);
                Assert.Equal(topic.Id.StartsWith("en", StringComparison.Ordinal) ? PlaySets.English : PlaySets.Math, set.Subject);
                foreach (var round in set.Rounds)
                {
                    Assert.Single(round.Answers, a => a.Right);
                    if (set.Subject == PlaySets.Math)
                    {
                        // There is a picture to move for the first kind, every kind has help, and there is no sentence.
                        Assert.NotNull(round.HelpId);
                        var help = Curriculum.Help(round.HelpId!, new Random(1))!;
                        Assert.True(help.Try is not null || round.HelpId!.Contains(":k") || topic.Generator == MoreQuestions.Only, round.HelpId);
                        Assert.Null(round.Words);
                        continue;
                    }
                    // A question without a gap has no sentence to build.
                    if (round.Words is null)
                    {
                        Assert.DoesNotContain("___", round.Math ?? "");
                        continue;
                    }
                    // The pieces are the sentence, and the sentence holds the right answer.
                    Assert.Equal(round.Steps[^1].Math, string.Join(' ', round.Words!));
                    Assert.InRange(round.Words!.Count, 3, 7);
                    Assert.Equal(round.Math!.Replace("___", round.Answers.Single(a => a.Right).Text), string.Join(' ', round.Words));
                }
                played++;
            }
        }
        Assert.True(played >= 8 * 190, $"{played}");
    }

    [Fact]
    public void Words_are_flown_only_in_a_circle_that_is_open()
    {
        PlaySet? Fly(string topic) => PlaySets.Make(Curriculum, WorldGuide.Default, PlaySets.Sky, PlaySets.English, 3, new Random(1), openCircle: 2, topic: topic);
        Assert.Equal("en-words-2", Fly("en-words-2")!.SubtopicId);
        Assert.All(new[] { "en-words-3", "en-words-0", "en-words-x", "no-such-topic" }, t => Assert.Null(Fly(t)));
    }

    [Fact]
    public void An_island_holds_numbers_within_its_shore()
    {
        Assert.True(SkyIsland.IsFine([]));
        Assert.True(SkyIsland.IsFine([new IslandPiece(3, 0, 1000)]));
        Assert.False(SkyIsland.IsFine(null));
        Assert.False(SkyIsland.IsFine([new IslandPiece(64, 5, 5)]));
        Assert.False(SkyIsland.IsFine([new IslandPiece(1, -1, 5)]));
        Assert.False(SkyIsland.IsFine([.. Enumerable.Repeat(new IslandPiece(1, 5, 5), SkyIsland.Most + 1)]));
    }

    [Fact]
    public void A_mix_is_made_of_different_ingredients()
    {
        for (var seed = 0; seed < 60; seed++)
        {
            var items = Make(PlaySets.Lab, PlaySets.Math, 3 + seed % 7, seed).Rounds.Select(r => r.Pours![0].Item).ToList();
            Assert.True(items.Zip(items.Skip(1)).Count(p => p.First == p.Second) <= 1, string.Join(' ', items));
        }
    }

    private static void CheckGlass(PlayRound round, IReadOnlyList<PlayPour> pours)
    {
        Assert.All(pours, p => Assert.InRange(p.Item, 0, LabRecipes.Items.Count - 1));
        Assert.All(pours, p => Assert.InRange(p.Amount, 1, round.Most!.Value));
        Assert.Equal(pours.Count, pours.Select(p => p.Item).Distinct().Count());
        if (round.Answers.Count == 0)
        {
            Assert.True(pours.Sum(p => p.Amount) <= round.Most);
            Assert.All(pours, p => Assert.False(string.IsNullOrWhiteSpace(p.Hint)));
            return;
        }
        var answer = $"{Assert.Single(pours).Amount}";
        Assert.Equal(answer, Assert.Single(round.Answers, a => a.Right).Text);
        Assert.Equal(round.Answers.Count, round.Answers.Select(a => a.Text).Distinct().Count());
        Assert.All(round.Answers, a => Assert.Equal(a.Right, a.Hint is null));
        // Every mistake can really be poured, and the help never ends in the answer.
        Assert.All(round.Answers, a => Assert.InRange(int.Parse(a.Text), 1, round.Most!.Value));
        Assert.False(string.IsNullOrWhiteSpace(round.Hint));
        Assert.False(round.Hint!.EndsWith($"= {answer}\u2069", StringComparison.Ordinal));
        // It ends with what is poured.
        Assert.Matches($@"(= |→ |\^|{Regex.Escape(LabSup(int.Parse(answer)))}){answer}?$", round.Steps[^1].Math!);
        Assert.True(round.Text.Length <= 130, round.Text);
    }

    private static string LabSup(int n) => string.Concat($"{n}".Select(c => "⁰¹²³⁴⁵⁶⁷⁸⁹"[c - '0']));

    /// <summary>The amounts of the lab, worked out again from the words and the numbers of each recipe.</summary>
    [Fact]
    public void What_is_poured_in_the_lab_is_right()
    {
        var checks = new Dictionary<string, int>();
        foreach (var id in LabRecipes.Topics)
        {
            Assert.NotNull(Curriculum.Find(id));
            for (var seed = 0; seed < 400; seed++)
                foreach (var easy in new[] { true, false })
                {
                    if (LabRecipes.Make(id, new Random(seed), easy) is not { } round)
                        continue;
                    CheckGlass(round, round.Pours!);
                    double pour = round.Pours![0].Amount;
                    double[] t = [.. Regex.Matches(round.Text, @"\d+").Select(m => double.Parse(m.Value))];
                    double[] m = [.. Regex.Matches(round.Math ?? "", @"\d+").Select(x => double.Parse(x.Value))];
                    int Power(string s) => int.Parse(string.Concat(s.Select(c => "⁰¹²³⁴⁵⁶⁷⁸⁹".IndexOf(c))));
                    var sups = Regex.Matches(round.Math ?? "", "[⁰¹²³⁴⁵⁶⁷⁸⁹]+").Select(x => Power(x.Value)).ToArray();
                    double? expected = id switch
                    {
                        "g3-times" => t[0] * t[1],
                        "g3-division" => t[0] / t[1],
                        "g3-add-subtract" => t[0] - t[1],
                        "g4-multiply" => t[0] * t[1],
                        "g4-fraction-of-amount" => t[0] * t[1] / t[2],
                        "g5-natural-order" => t[0] + t[1] * t[2],
                        "g5-fractions-equal" or "g6-fractions-equal" => t[2] * t[0] / t[1],
                        "g5-data-mean" or "g6-data-mean" => t.Skip(1).Average(),
                        "g6-percent-of" or "g8-percent-of" => t[0] * t[1] / 100,
                        "g6-ratio-share" or "g8-ratio-share" => t[2] * t[0] / (t[0] + t[1]),
                        "g7-expressions-substitute" => m[0] * t[0] + m[1],
                        "g7-equations-solve" => (t[2] - t[1]) / t[0],
                        "g7-arithmetic-powers" => Math.Pow(t[0], t[1]),
                        "g8-percent-change" => t[0] * (1 + (round.Text.Contains("גדולה") ? 1 : -1) * t[1] / 100),
                        "g8-proportion" => t[1] / t[0] * t[2],
                        "g8-linear-value" => t[0] + t[1] * t[2],
                        "g8-equations-brackets" => t[2] / t[0] - t[1],
                        "g8-systems-solve" => (t[0] + t[1]) / 2,
                        "g9-powers-natural" => sups[0] + sups[1],
                        "g9-powers-negative" => Math.Pow(m[0], sups[0]),
                        "g9-quadratic-equations" => round.Math!.Contains('(') ? m[0] : Math.Sqrt(m[1] - m[0]),
                        // Both sides of the equation are worth the same.
                        _ => null,
                    };
                    if (expected is { } e)
                        Assert.True(Math.Abs(e - pour) < 1e-9, $"{id}: {round.Text} {round.Math} -> {pour}, not {e}");
                    else
                    {
                        Assert.Equal("g7-equations-both-sides", id);
                        double Side(string s) { var p = s.Split(" + "); var x = p[0].Replace("x", ""); return (x == "" ? 1 : double.Parse(x)) * pour + double.Parse(p[1]); }
                        var sides = round.Math!.Split(" = ");
                        Assert.Equal(Side(sides[0]), Side(sides[1]));
                    }
                    checks[id] = checks.GetValueOrDefault(id) + 1;
                }
        }
        Assert.All(LabRecipes.Topics, id => Assert.True(checks[id] > 50, $"{id}: {checks[id]}"));
        // Every class has something to choose from.
        for (var grade = 3; grade <= 9; grade++)
            Assert.True(PlaySets.Playable(Curriculum, PlaySets.Lab, PlaySets.Math, grade).Count >= 3 || grade == 4, $"{grade}");
    }

    [Fact]
    public void A_recipe_in_english_asks_for_the_drops_it_names()
    {
        string[] numbers = ["", "one", "two", "three", "four", "five", "six"];
        for (var seed = 0; seed < 300; seed++)
        {
            var set = Make(PlaySets.Lab, PlaySets.English, 3 + seed % 7, seed);
            foreach (var round in set.Rounds)
            {
                // Everything that is asked for or refused is on the shelf, and was explained.
                Assert.All(round.Pours!, p => Assert.Contains(p.Item, set.Shelf!));
                Assert.All(set.Shelf!, i => Assert.Contains(LabRecipes.Items[i], set.Teach.Steps));
                var english = Regex.Replace(round.Math!, @"Don't add \w+\.", "");
                var named = LabRecipes.Items.Select((x, i) => (At: english.IndexOf(x.Math!, StringComparison.Ordinal), i)).Where(x => x.At >= 0).OrderBy(x => x.At).Select(x => x.i).ToList();
                Assert.Equal(named, round.Pours!.Select(p => p.Item));
                var amounts = Regex.Matches(english, @"(one|two|three|four|five|six) drop").Select(x => Array.IndexOf(numbers, x.Groups[1].Value)).ToList();
                if (english.Contains("twice")) amounts.Add(2 * amounts[0]);
                if (english.Contains("half")) amounts.Add(amounts[0] / 2);
                if (english.Contains("the same number")) amounts.Add(amounts[0]);
                Assert.Equal(amounts, round.Pours!.Select(p => p.Amount));
            }
        }
    }

    [Fact]
    public void The_shelf_keeps_only_places_in_lists()
    {
        Assert.True(LabShelf.IsFine(new LabMix(3, 4, 0, 5)));
        Assert.False(LabShelf.IsFine(null));
        Assert.False(LabShelf.IsFine(new LabMix(-1, 0, 0, 0)));
        Assert.False(LabShelf.IsFine(new LabMix(0, 0, 64, 0)));
    }

    /// <summary>The right answer worked out again from what is written, for the kinds that are plain sums.</summary>
    [Fact]
    public void The_right_answer_is_right()
    {
        var times = 0;
        var equations = 0;
        for (var seed = 0; seed < 300; seed++)
        {
            foreach (var round in Make(PlaySets.Arena, PlaySets.Math, 3, seed).Rounds)
                if (Regex.Match(round.Math ?? "", @"^(\d+)·(\d+)$") is { Success: true } m)
                {
                    times++;
                    Assert.Equal($"{int.Parse(m.Groups[1].Value) * int.Parse(m.Groups[2].Value)}", round.Answers.Single(a => a.Right).Text);
                }
            foreach (var round in Make(PlaySets.Studio, PlaySets.Math, 7, seed).Rounds)
                if (Regex.Match(round.Math ?? "", @"^(\d+)·x \+ (\d+) = (\d+)$") is { Success: true } m)
                {
                    equations++;
                    int N(int i) => int.Parse(m.Groups[i].Value);
                    Assert.Equal(N(3), N(1) * int.Parse(round.Answers.Single(a => a.Right).Text) + N(2));
                }
        }
        Assert.True(times > 50 && equations > 20, $"{times} {equations}");
    }

    [Fact]
    public void An_order_in_english_asks_for_the_nails_it_names()
    {
        string[] names = ["thumb", "index finger", "middle finger", "ring finger", "little finger"];
        var colors = new Dictionary<string, int> { ["red"] = 0, ["pink"] = 1, ["green"] = 7, ["blue"] = 8, ["purple"] = 10, ["black"] = 12, ["white"] = 13 };
        for (var seed = 0; seed < 200; seed++)
            foreach (var round in Make(PlaySets.Studio, PlaySets.English, 3 + seed % 7, seed).Rounds)
            {
                var english = round.Math!;
                var named = names.Select((n, i) => (Name: n, i)).Where(x => english.Contains(x.Name)).Select(x => x.i).ToList();
                var nails = round.Targets!.Select(t => t.Nail).Order().ToList();
                List<int> expected = english.Contains("except") ? [.. Enumerable.Range(0, 5).Except(named)]
                    : english.Contains("between") ? [named.Sum() / 2]
                    : english.StartsWith("Don't") ? [Array.FindIndex(names, n => english.Split(". ")[1].Contains(n))]
                    : named;
                Assert.Equal(expected, nails);
                Assert.All(round.Targets!, t => Assert.Contains(colors, c => english.Contains(c.Key) && t.Colors.Contains(c.Value)));
            }
    }

    [Fact]
    public void Another_set_is_about_something_else_and_what_was_hard_comes_back()
    {
        for (var seed = 0; seed < 40; seed++)
            Assert.NotEqual("g7-equations-solve", Make(PlaySets.Arena, PlaySets.Math, 7, seed, not: "g7-equations-solve").SubtopicId);
        var hard = new HashSet<string> { "g7-equations-solve" };
        Assert.True(Enumerable.Range(0, 100).Count(seed => Make(PlaySets.Arena, PlaySets.Math, 7, seed, hard).SubtopicId == "g7-equations-solve") > 35);
        Assert.Null(PlaySets.Make(Curriculum, WorldGuide.Default, "chess", PlaySets.Math, 7, new Random(1)));
        Assert.Null(PlaySets.Make(Curriculum, WorldGuide.Default, PlaySets.Arena, "history", 7, new Random(1)));
    }
}
