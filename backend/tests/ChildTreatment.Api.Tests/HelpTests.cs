using System.Data;
using System.Globalization;
using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class HelpTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly string[] Kinds =
    [
        "graph", "square-cut", "factors", "ladder", "pairs", "parallelogram", "angle", "midsegment", "median", "deal", "walk", "corners", "scales",
        "cut-rect", "percent", "towers", "bag", "twins", "side-squares", "machine", "dots", "square", "faces", "half", "cuts", "parts", "grid",
        "layers", "groups", "two-fractions",
        "hundred", "fraction-area", "plane", "to-rectangle", "two-trapezoids", "roll", "circle-slices", "two-angles", "parallel", "prism", "net",
        "story-graph", "try-line", "congruent", "bars", "cylinder", "unroll", "tile-square", "given", "tiles-rect", "trick", "kite", "compass", "bisect",
        "trapezoid-mid", "rhombus",
    ];

    public static TheoryData<string> Topics() =>
        new(Curriculum.File.Grades.SelectMany(g => g.Topics).SelectMany(t => t.Subtopics).Where(s => s.Generator is not null and not MoreQuestions.Only).Select(s => s.Id));

    [Fact]
    public void Every_kind_of_mathematics_question_has_help() =>
        Assert.Empty(Curriculum.File.Grades.SelectMany(g => g.Topics).SelectMany(t => t.Subtopics)
            .Select(s => s.Generator).OfType<string>().Except(HelpBank.Generators).Except([MoreQuestions.Only]));

    [Theory]
    [MemberData(nameof(Topics))]
    public void Help_is_about_the_question_itself_and_its_sums_are_right(string topic)
    {
        for (var seed = 0; seed < 120; seed++)
        {
            var id = $"{topic}:{seed}{(seed % 2 == 0 ? "" : ":e")}";
            var check = Curriculum.Check(id, "")!;
            var help = Curriculum.Help(id, new Random(seed))!;
            var made = help.Try!;
            Assert.Contains(made.Kind, Kinds);
            Assert.InRange(made.Goal, 0, made.Frames.Count - 1);
            Assert.InRange(made.Start, 0, made.Frames.Count - 1);
            Assert.NotEqual(made.Start, made.Goal);
            Assert.All(made.Frames, f => Assert.False(string.IsNullOrWhiteSpace(f.Say)));
            var numbers = made.Kind switch
            {
                "graph" => made.Frames.Count + 1,
                "walk" or "dots" or "angle" or "parallelogram" or "story-graph" => made.Frames.Count,
                "try-line" => made.Frames.Count + 1,
                "bars" => 4 + made.Frames.Count - 1,
                "towers" => 1 + made.Numbers[0] * made.Frames.Count,
                _ => made.Numbers.Count,
            };
            Assert.Equal(numbers, made.Numbers.Count);
            if (made.Kind == "scales")
                Assert.All(made.Frames.Select((f, i) => (f, i)), x => Assert.Equal(x.i == made.Goal, x.f.Left == x.f.Right));

            // What was found by moving is the answer to the question.
            var answer = check.Answer.Replace("-", "−");
            if (Curriculum.Make(topic, seed, easy: seed % 2 != 0)!.Value.Made.Choices is null && !answer.Contains('/'))
                Assert.Matches($@"(?<![\d−]){Regex.Escape(answer)}(?!\d)", made.Found);

            var small = help.Small!;
            Assert.InRange(small.Options.Count, 2, 3);
            Assert.Equal(small.Options.Count, small.Options.Distinct().Count());
            Assert.Contains(small.Answer, small.Options);
            Assert.NotEqual((help.Ask.Text, help.Ask.Math), (small.Text, small.Math));

            foreach (var math in made.Frames.Select(f => f.Math).Append(small.Why.Math).OfType<string>())
                Right(math);
            // The missing number of the small question is its answer.
            if (small.Math is { } asked && asked.Contains('□') && !asked.EndsWith('□'))
                Right(asked.Replace("□", small.Answer));

            // The similar question can be asked and checked like any other.
            Assert.Equal(topic, help.Similar.Id.Split(':')[0]);
            Assert.True(help.Similar.Options is not null || help.Similar.Choices is not null);
            if (help.Similar.Choices is null)
                Assert.NotEqual((help.Ask.Text, help.Ask.Math), (help.Similar.Text, help.Similar.Math));
        }
    }

    /// <summary>Works out both sides of every sum that has only numbers in it.</summary>
    internal static void Right(string line)
    {
        foreach (var math in line.Split(" ,  "))
        {
            if (Regex.IsMatch(math, "[a-zA-Zא-ת□|/%π√≤≥?°→,]") || !Regex.IsMatch(math, "[=<>]"))
                continue;
            var values = Regex.Split(math, "[=<>]").Select(Value).ToList();
            if (math.Contains('='))
                Assert.True(values.All(v => System.Math.Abs(v - values[0]) < 1e-9), math);
            else
                Assert.True(values.Zip(values.Skip(1)).All(p => math.Contains('>') ? p.First > p.Second : p.First < p.Second), math);
        }
    }

    private static double Value(string side)
    {
        var plain = Regex.Replace(side.Replace('−', '-').Replace('·', '*').Replace(':', '/'), @"(\([^()]*\)|\d+)([⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+)", m =>
        {
            var power = int.Parse(string.Concat(m.Groups[2].Value.Select(c => c == '⁻' ? '-' : (char)('0' + "⁰¹²³⁴⁵⁶⁷⁸⁹".IndexOf(c)))), CultureInfo.InvariantCulture);
            return System.Math.Pow(Value(m.Groups[1].Value), power).ToString("0.##########", CultureInfo.InvariantCulture);
        });
        // Written as decimals, since a large power does not fit in a whole number of the calculator.
        plain = Regex.Replace(plain, @"(?<![\d.])\d+(?![\d.])", "$0.0");
        return Convert.ToDouble(new DataTable().Compute(plain, null), CultureInfo.InvariantCulture);
    }

    [Fact]
    public void The_parabola_is_explained_by_its_lowest_point()
    {
        var seed = Enumerable.Range(0, 5000).First(s => Curriculum.Make("g9-quadratic-representations", s)!.Value.Handed.Math == "f(x) = (x − 1)² + 3");
        var help = Curriculum.Help($"g9-quadratic-representations:{seed}", new Random(1))!;
        Assert.Equal([-2, 12, 7, 4, 3, 4, 7, 12], help.Try!.Numbers);
        Assert.Equal(3, help.Try.Goal);
        Assert.Equal(("x − 1 = 0", "1"), (help.Small!.Math, help.Small.Answer));
    }

    [Fact]
    public void The_solution_of_the_parabola_begins_with_what_a_vertex_is_and_checks_the_numbers_beside_it()
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var made = Curriculum.Make("g9-quadratic-representations", seed)!.Value.Made;
            var x = int.Parse(made.Answer.ToString(), CultureInfo.InvariantCulture);
            Assert.StartsWith("הקודקוד הוא המקום הכי נמוך", made.Steps[0].Text);
            Assert.Equal($"x = {x}", made.Steps[^1].Math);

            // The checked numbers are worked out again from the question as it is written.
            var checks = made.Steps[^2].Math!.Split('\n');
            Assert.Equal(3, checks.Length);
            var values = checks.Select((check, i) =>
            {
                var at = x - 1 + i;
                Assert.StartsWith($"f({at}) = ", check);
                var value = Value(check.Split(" = ")[1]);
                Assert.Equal(Value(made.Ask.Math!.Split(" = ")[1].Replace("x", $"{at}")), value);
                return value;
            }).ToList();
            Assert.True(values[1] < values[0] && values[1] < values[2]);

            // The picture shows the same curve, and its lowest place is the answer.
            var (from, ys) = (made.Visual!.Numbers[0], made.Visual.Numbers.Skip(1).ToList());
            Assert.Equal(values, ys.Skip(x - 1 - from).Take(3).Select(y => (double)y));
            Assert.Equal(x, from + ys.IndexOf(ys.Min()));
        }
    }

    [Fact]
    public void A_solution_in_grade_9_says_what_is_looked_for_and_its_sums_are_right()
    {
        foreach (var subtopic in Curriculum.File.Grades.Single(g => g.Grade == 9).Topics.SelectMany(t => t.Subtopics).Where(s => s.Generator is not null))
        {
            for (var seed = 0; seed < 200; seed++)
            {
                var made = Curriculum.Make(subtopic.Id, seed)!.Value.Made;
                // A rule alone is not an explanation: what is looked for, why, and then the sum.
                Assert.True(made.Steps.Count >= 3, subtopic.Id);
                Assert.True(made.Visual is not null || subtopic.Generator == "negative-exponent", subtopic.Id);
                // A sum on its own, and not the answer, opens no solution.
                if (made.Choices is null)
                    Assert.DoesNotContain($"= {made.Answer}", made.Steps[0].Math ?? "");
                foreach (var line in made.Steps.Select(s => s.Math).OfType<string>().SelectMany(m => m.Split('\n')))
                    Right(line.Replace('/', ':'));
            }
        }
    }

    [Fact]
    public void Every_solution_in_mathematics_goes_step_by_step_and_its_sums_are_right()
    {
        foreach (var subtopic in Curriculum.File.Grades.SelectMany(g => g.Topics).SelectMany(t => t.Subtopics).Where(s => s.Generator is not null))
        {
            var opened = 0;
            for (var seed = 0; seed < 120; seed++)
            {
                var made = Curriculum.Make(subtopic.Id, seed)!.Value.Made;
                Assert.True(made.Steps.Count >= 2, subtopic.Id);
                if (made.Choices is null && Regex.IsMatch(made.Steps[0].Math ?? "", $@"= {Regex.Escape(made.Answer.ToString().Replace('-', '−'))}$"))
                    opened++;
                foreach (var line in made.Steps.Select(s => s.Math).OfType<string>().SelectMany(m => m.Split('\n')))
                    Right(line.Replace('/', ':'));
            }
            // Now and then a first sum has the same number as the answer by chance.
            Assert.True(opened <= 12, $"{subtopic.Id} opens with its answer");
        }
    }

    [Fact]
    public void A_construction_is_told_together_with_its_picture()
    {
        for (var seed = 0; seed < 200; seed++)
        {
            var made = QuestionBank.Make("construction", seed);
            var places = made.Steps.Select(s => s.At ?? -1).ToList();
            Assert.Equal(places.Order(), places);
            Assert.Equal(Enumerable.Range(0, made.Visual!.Frames), places.Distinct());
            Assert.Equal(made.Visual.At, places[^1]);
            // The word is explained where it is first used.
            Assert.Contains(made.Steps, s => s.Text.Contains("קשת היא חלק ממעגל"));
        }
    }

    [Fact]
    public void A_question_nobody_handed_out_has_no_help_and_one_in_English_has_an_example_and_a_similar_one()
    {
        Assert.Null(Curriculum.Help("nothing:1", new Random(1)));
        Assert.Null(Curriculum.Help("g3-times", new Random(1)));
        var english = Curriculum.Files.First(f => f.Subject != "mathematics").Grades.SelectMany(g => g.Topics).SelectMany(t => t.Subtopics).First(s => s.Generator is not null);
        var help = Curriculum.Help($"{english.Id}:1", new Random(1))!;
        Assert.Null(help.Try);
        Assert.True(help.More!.Count >= 3);
        Assert.NotEqual(help.Ask.Math, help.Similar.Math);
    }

    [Fact]
    public void A_question_to_act_out_has_a_similar_one_to_act_out()
    {
        var help = Curriculum.Help("g3-times:4:s", new Random(1))!;
        Assert.Null(help.Try);
        Assert.EndsWith(":s", help.Similar.Id);
    }

    [Theory]
    [InlineData(PlaySets.Arena)]
    [InlineData(PlaySets.Studio)]
    [InlineData(PlaySets.Lab)]
    public void A_round_in_mathematics_can_be_asked_about_and_an_easier_topic_can_be_played(string game)
    {
        for (var grade = 3; grade <= 9; grade++)
        {
            var set = PlaySets.Make(Curriculum, WorldGuide.Default, game, PlaySets.Math, grade, new Random(grade))!;
            Assert.All(set.Rounds.Concat(set.Easier).Select(r => r.HelpId).Append(set.Teach.HelpId), id => Assert.NotNull(Curriculum.Help(id!, new Random(1))));
            var english = PlaySets.Make(Curriculum, WorldGuide.Default, game, PlaySets.English, grade, new Random(grade))!;
            Assert.All(english.Rounds, r => Assert.Null(r.HelpId));
        }
        var under = PlaySets.Make(Curriculum, WorldGuide.Default, game, PlaySets.Math, 9, new Random(3), before: "g9-quadratic-equations")!;
        Assert.NotEqual("g9-quadratic-equations", under.SubtopicId);
        Assert.Equal(PlaySets.Rounds, under.Rounds.Count);
        // The studio asks grade 3 about one topic only. It comes again, and all its numbers are small.
        if (game == PlaySets.Studio)
        {
            var again = PlaySets.Make(Curriculum, WorldGuide.Default, game, PlaySets.Math, 3, new Random(3), before: "g3-division")!;
            Assert.All(again.Rounds, r => Assert.EndsWith(":e", r.HelpId));
        }
        // A topic that builds on nothing: another one of the class comes.
        Assert.NotEqual("g9-midsegment", PlaySets.Make(Curriculum, WorldGuide.Default, game, PlaySets.Math, 9, new Random(3), before: "g9-midsegment")!.SubtopicId);
    }
}
