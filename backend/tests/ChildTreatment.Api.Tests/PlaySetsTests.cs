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
        foreach (var game in new[] { PlaySets.Arena, PlaySets.Studio })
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
                Assert.Single(round.Answers, a => a.Right);
                Assert.InRange(round.Answers.Count, 2, game == PlaySets.Arena ? 3 : 5);
                Assert.Equal(round.Answers.Count, round.Answers.Select(a => a.Text).Distinct().Count());
                // Every answer that is not the right one has something to teach.
                Assert.All(round.Answers, a => Assert.Equal(a.Right, a.Hint is null));
                // A solution of one step is not given away by a hint.
                if (round.Steps.Count == 1 && round.Steps[0].Math is { } whole)
                    Assert.DoesNotContain(round.Answers, a => a.Hint?.Contains(whole) ?? false);
            }
        }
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
