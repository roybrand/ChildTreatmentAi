using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

/// <summary>The drawings beside what is asked in the shop, the lab, and the days of the studio and the team.</summary>
public class StoryFiguresTests
{
    private static readonly Curriculum Curriculum = new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));
    private static readonly IReadOnlyList<ShopProduct> Products = [new("💄", "שפתון"), new("💅", "לק")];

    /// <summary>Games with a picture of their own, stories that are acted out, and a code of two numbers, which has no shape.</summary>
    private static readonly string[] Without = ["gift-squares", "gift-lid", "gift-box", "ta-shot", "story-groups", "story-left", "qd-numbers"];

    private static IEnumerable<ShopCustomer> Everyone()
    {
        var world = LessonWorld.Default;
        foreach (var grade in Enumerable.Range(Shop.FirstGrade, Shop.LastGrade - Shop.FirstGrade + 1))
            for (var seed = 0; seed < 30; seed++)
            {
                var random = new Random(seed * 10 + grade);
                var topics = Shop.TopicsFor(Curriculum, grade);
                List<ShopDay?> days =
                [
                    Shop.Make(Curriculum, world, Products, grade, random, surprises: true), Shop.MakeStudio(Curriculum, world, grade, random),
                    Shop.MakeTeam(Curriculum, world, grade, null, random),
                    .. topics.Topics.Select(t => Shop.MakeTopic(Curriculum, world, Products, t.Id, random)),
                    .. topics.Stories!.Select(t => Shop.MakeStory(Curriculum, world, Products, t.Id, random)),
                    .. Shop.TeamTopicsFor(Curriculum, grade).Topics.Select(t => Shop.MakeTeam(Curriculum, world, grade, t.Id, random)),
                ];
                foreach (var customer in days.Where(d => d is not null).SelectMany(d => d!.Customers))
                    yield return customer;
            }
    }

    /// <summary>A drawing says only numbers of its question, has one thing that is looked for, and keeps to a size that can be drawn.</summary>
    private static void Fits(Visual drawing, string said, string what)
    {
        Assert.Equal("figure", drawing.Kind);
        Assert.StartsWith("ציור: ", drawing.Caption);
        var asked = drawing.Labels!.Where(l => l.Contains('?')).Distinct().ToList();
        Assert.True(asked.Count == 1, $"{what}: {string.Join(" | ", asked)}");
        foreach (Match number in Regex.Matches(string.Join(' ', drawing.Labels!), @"\d+"))
            // Zero stands on every number line.
            Assert.True(number.Value == "0" || Regex.IsMatch(said, $@"(?<!\d){number.Value}(?!\d)"), $"{what}: {number.Value} is not in: {said}");
        Assert.All(drawing.Numbers, v => Assert.InRange(v, -100000, 100000));
        FiguresTests.Read(drawing.Numbers);
    }

    [Fact]
    public void Every_request_has_a_drawing_that_says_only_what_it_says()
    {
        var kinds = new HashSet<string>();
        foreach (var c in Everyone())
        {
            kinds.Add(c.Kind);
            if (Without.Contains(c.Kind))
            {
                Assert.Null(c.Question.Picture);
                continue;
            }
            Assert.True(c.Question.Picture is not null, $"{c.Kind}: {c.Says}");
            Fits(c.Question.Picture!, c.Says, c.Kind);
        }
        Assert.True(kinds.Count > 150, $"{kinds.Count}");
    }

    [Fact]
    public void Every_recipe_has_a_drawing_except_a_product_that_is_zero()
    {
        foreach (var id in LabRecipes.Topics)
            for (var seed = 0; seed < 300; seed++)
            {
                if (LabRecipes.Make(id, new Random(seed), seed % 3 == 0) is not { } round)
                    continue;
                if (round.Math?.EndsWith("= 0", StringComparison.Ordinal) == true)
                {
                    Assert.Null(round.Picture);
                    continue;
                }
                Assert.True(round.Picture is not null, id);
                // Small raised digits say how many times, so they count as said.
                var said = string.Concat($"{round.Text} {round.Math}".Select(c => "⁰¹²³⁴⁵⁶⁷⁸⁹".IndexOf(c) is >= 0 and var d ? $"{d}" : c == 'x' ? " " : $"{c}"));
                Fits(round.Picture!, Regex.Replace($"{said} {round.Text}", "[⁰¹²³⁴⁵⁶⁷⁸⁹]", " "), id);
            }
    }
}
