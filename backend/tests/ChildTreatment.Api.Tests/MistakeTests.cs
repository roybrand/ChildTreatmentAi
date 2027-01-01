using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class MistakeTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    /// <summary>The generators that know their common mistakes.</summary>
    private static readonly string[] WithSlips =
    [
        "fraction-add-subtract", "signed-add", "multiply-digits", "times-table", "linear-equation", "mean",
        "percent-of", "rectangle-area", "triangle-area", "square-of-sum", "equivalent-fraction",
        "box-surface", "parabola-vertex", "power-rule", "negative-exponent", "two-events", "quadratic-root",
        "parallelogram-angle", "midsegment", "median-to-hypotenuse",
        .. TopicQuestions.Makers.Keys,
    ];

    public static TheoryData<string> Generators() => new(WithSlips);

    private static string SubtopicOf(string generator) =>
        Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics)
            .First(s => s.Generator == generator).Id;

    [Theory]
    [MemberData(nameof(Generators))]
    public void A_known_mistake_gets_its_hint_and_nothing_else_gets_one(string generator)
    {
        var subtopic = SubtopicOf(generator);
        var withSlips = 0;
        foreach (var easy in new[] { false, true })
        {
            for (var seed = 0; seed < 300; seed++)
            {
                var (handed, made) = Curriculum.Make(subtopic, seed, easy: easy)!.Value;
                var slips = made.Slips ?? [];
                if (slips.Count > 0)
                    withSlips++;

                // Each slip is wrong, and no two slips share a wrong answer.
                Assert.All(slips, s => Assert.NotEqual(made.Answer, s.Wrong));
                Assert.Equal(slips.Count, slips.Select(s => s.Wrong).Distinct().Count());

                foreach (var slip in slips)
                {
                    var check = Curriculum.Check(handed.Id, slip.Wrong.ToString())!;
                    Assert.False(check.Same);
                    Assert.Equal(slip.Hint, check.Hint);
                }
                Assert.Null(Curriculum.Check(handed.Id, made.Answer.ToString())!.Hint);
                Assert.Null(Curriculum.Check(handed.Id, "987654")!.Hint);
                Assert.Null(Curriculum.Check(handed.Id, "not a number")!.Hint);
            }
        }
        // Most questions of these kinds know at least one mistake.
        Assert.True(withSlips > 450, $"{generator}: only {withSlips} of 600 questions have a slip");
    }

    [Fact]
    public void Hints_speak_of_the_step_never_of_the_learner()
    {
        // Second-person words, which in Hebrew also carry a gender, and words of failure.
        string[] banned = ["שכחת", "טעית", "חיברת", "כפלת", "חילקת", "אתה", "שלך", "טעות", "לא נכון", "שגוי"];
        foreach (var generator in WithSlips)
        {
            var subtopic = SubtopicOf(generator);
            for (var seed = 0; seed < 100; seed++)
            {
                foreach (var slip in Curriculum.Make(subtopic, seed)!.Value.Made.Slips ?? [])
                    Assert.DoesNotContain(banned, b => slip.Hint.Contains(b));
            }
        }
    }

    [Fact]
    public void Adding_the_denominators_is_recognised()
    {
        // 1/2 + 1/4 is 3/4; adding tops and bottoms gives 2/6.
        for (var seed = 0; seed < 2000; seed++)
        {
            var (handed, made) = Curriculum.Make(SubtopicOf("fraction-add-subtract"), seed)!.Value;
            if (made.Ask.Math != "1/2 + 1/4")
                continue;
            Assert.Contains("המכנים", Curriculum.Check(handed.Id, "2/6")!.Hint);
            Assert.Contains("המונה", Curriculum.Check(handed.Id, "2/4")!.Hint);
            return;
        }
        Assert.Fail("No seed made 1/2 + 1/4.");
    }
}
