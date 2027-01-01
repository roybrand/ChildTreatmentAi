using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

/// <summary>The drawings beside questions: each shows what is given in its question, and never the answer.</summary>
public class FiguresTests
{
    private static readonly string[] Shapes =
    [
        "rectangle-area", "box-volume", "box-surface", "triangle-area", "adjacent-angle", "triangle-angle", "isosceles-angle", "pythagoras", "similar-side",
        "parallelogram-angle", "midsegment", "median-to-hypotenuse", "quadrilateral-area", "circle", "compare-angles", "parallel-angles", "prism", "congruent",
        "cylinder", "kite", "construction", "trapezoid", "rhombus",
    ];

    public static TheoryData<string> Drawn =>
        [.. QuestionBank.Generators.Where(g => Enumerable.Range(0, 30).Any(seed => Figures.For(g, QuestionBank.Make(g, seed))?.Kind == "figure"))];

    private static IEnumerable<Question> Made(string generator) =>
        Enumerable.Range(0, 300).Select(seed => QuestionBank.Make(generator, seed, easy: seed % 3 == 0));

    /// <summary>Goes over the parts as the app does, and returns the labels that were placed: which, and if it is what is looked for.</summary>
    internal static List<(int Label, bool Asked)> Read(IReadOnlyList<int> n)
    {
        var labels = new List<(int, bool)>();
        var i = 0;
        while (i < n.Count)
        {
            var part = (Figures.Part)n[i];
            if (part == Figures.Part.Label)
                labels.Add((n[i + 3], n[i + 4] == 1));
            i += part switch
            {
                Figures.Part.Shape => 3 + 2 * n[i + 2], Figures.Part.Line => 6, Figures.Part.Label => 5, Figures.Part.Arc => 7,
                Figures.Part.Corner => 5, Figures.Part.Oval => 6, Figures.Part.Ticks => 6, _ => throw new InvalidOperationException($"{part}"),
            };
        }
        Assert.Equal(n.Count, i);
        return labels;
    }

    [Fact]
    public void Every_question_about_a_shape_comes_with_a_picture()
    {
        foreach (var generator in Shapes)
            Assert.All(Made(generator), q => Assert.NotNull(Figures.For(generator, q)));
    }

    [Theory]
    [MemberData(nameof(Drawn))]
    public void A_drawing_shows_only_what_the_question_says(string generator)
    {
        foreach (var q in Made(generator))
        {
            if (Figures.For(generator, q) is not { Kind: "figure" } figure)
                continue;
            var said = $"{q.Ask.Text} {q.Ask.Math}".Replace('−', '-');
            var placed = Read(figure.Numbers);
            Assert.Equal(figure.Labels!.Count, placed.Count);
            Assert.Contains(placed, p => p.Asked);
            foreach (var (at, asked) in placed)
            {
                var label = figure.Labels[at];
                Assert.Equal(asked, label.Contains('?'));
                foreach (Match number in Regex.Matches(label.Replace('−', '-'), @"\d+"))
                    Assert.True(Regex.IsMatch(said, $@"(?<!\d){number.Value}(?!\d)"), $"{generator}: '{label}' is not in: {said}");
            }
            // It is drawn well inside what numbers can hold, and never as a speck or an endless line.
            Assert.All(figure.Numbers, v => Assert.InRange(v, -100000, 100000));
            Assert.StartsWith("ציור: ", figure.Caption);
        }
    }

    [Fact]
    public void The_groups_that_are_asked_about_are_the_ones_in_colour()
    {
        foreach (var q in Made("fraction-of-amount"))
        {
            var n = Regex.Matches(q.Ask.Text, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            var parts = Figures.For("fraction-of-amount", q)!.Numbers;
            // Each group is a shape of four points: what it is, its colour, how many points, and the points.
            var colours = Enumerable.Range(0, n[1]).Select(i => parts[i * 11 + 1]).ToList();
            Assert.Equal(n[2], colours.Count(c => c == 0));
        }
    }

    [Fact]
    public void The_sky_gets_the_drawing_and_every_solution_about_a_shape_ends_with_a_picture()
    {
        foreach (var generator in Shapes)
            Assert.All(Made(generator), q => Assert.NotNull(Figures.Solved(generator, q)));
    }
}
