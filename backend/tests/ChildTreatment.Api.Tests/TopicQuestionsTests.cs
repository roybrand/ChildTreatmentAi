using System.Globalization;
using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

/// <summary>The questions of the topics that are more than one sum, worked out again here from their own words.</summary>
public class TopicQuestionsTests
{
    private static List<int> Numbers(string text) => [.. Regex.Matches(text, "[0-9]+").Select(m => int.Parse(m.Value, CultureInfo.InvariantCulture))];

    private static IEnumerable<Question> Made(string generator, int count = 400) =>
        Enumerable.Range(0, count).SelectMany(seed => new[] { QuestionBank.Make(generator, seed), QuestionBank.Make(generator, seed, easy: true) });

    public static TheoryData<string> Generators() => new(TopicQuestions.Makers.Keys);

    [Theory]
    [MemberData(nameof(Generators))]
    public void A_question_is_taught_and_its_solution_does_not_open_with_the_answer(string generator)
    {
        var (made, told) = (0, 0);
        foreach (var q in Made(generator, 150))
        {
            made++;
            Assert.True(q.Steps.Count >= 2, generator);
            Assert.NotNull(q.Try);
            Assert.NotNull(q.Small);
            var answer = q.Choices is { } choices ? choices[(int)q.Answer.Numerator] : q.Answer.ToString().Replace('-', '−');
            if (Regex.IsMatch(q.Steps[0].Math ?? "", $@"= {Regex.Escape(answer)}$"))
                told++;
            if (q.Choices is not null)
            {
                // Each choice that is not the right one has its own explanation.
                Assert.InRange(q.Choices.Count, 2, 3);
                Assert.Equal(q.Choices.Count, q.Choices.Distinct().Count());
                Assert.Equal(q.Choices.Count - 1, q.Slips!.Count);
                Assert.All(q.Choices, c => Assert.InRange(c.Length, 1, 30));
            }
            // A question that has to be seen says the same in words.
            Assert.True(q.Picture is null || q.Picture.Caption!.Length > 10, generator);
            Assert.InRange(q.Ask.Text.Length, 5, 260);
        }
        // Two numbers on the way may be the same by chance, and no more than that.
        Assert.True(told * 12 < made, $"{generator}: {told} of {made} open with the answer");
    }

    [Fact]
    public void Word_problems_are_solved_by_the_story_itself()
    {
        foreach (var q in Made("word-equation"))
        {
            var n = Numbers(q.Ask.Text);
            var (total, answer) = (n.Max(), (int)q.Answer.Numerator);
            var rest = n.Where(x => x != total).ToList();
            Assert.Contains(total, new[] { rest[0] * answer + rest[1], rest[1] * answer + rest[0] });
        }
        foreach (var q in Made("word-both-sides"))
        {
            var (n, x) = (Numbers(q.Ask.Text), (int)q.Answer.Numerator);
            Assert.Equal(n[0] + n[1] * x, n[2] + n[3] * x);
            Assert.NotEqual(n[0] + n[1] * (x - 1), n[2] + n[3] * (x - 1));
        }
        foreach (var q in Made("word-brackets"))
        {
            var (n, x) = (Numbers(q.Ask.Text), (int)q.Answer.Numerator);
            Assert.Equal(n[2], n[0] * (x + n[1]));
        }
        foreach (var q in Made("word-system"))
        {
            var (n, x) = (Numbers(q.Ask.Text), (int)q.Answer.Numerator);
            if (q.Ask.Text.Contains("כבשים"))
                Assert.Equal(n[1], 4 * x + 2 * (n[0] - x));
            else
                Assert.Equal(n[1], x - (n[0] - x));
        }
    }

    [Fact]
    public void Shapes_and_solids_are_measured_right()
    {
        foreach (var q in Made("quadrilateral-area"))
        {
            var n = Numbers(q.Ask.Text);
            Assert.Equal(q.Ask.Text.Contains("טרפז") ? new Rational((n[0] + n[1]) * n[2], 2) : n[0] * n[1], q.Answer);
        }
        foreach (var q in Made("circle"))
            Assert.Equal(q.Ask.Text.Contains("ההיקף") ? 2 * Numbers(q.Ask.Text)[0] : Numbers(q.Ask.Text)[0] * Numbers(q.Ask.Text)[0], (int)q.Answer.Numerator);
        foreach (var q in Made("cylinder"))
        {
            var n = Numbers(q.Ask.Text);
            Assert.Equal(q.Ask.Text.Contains("הנפח") ? n[0] * n[0] * n[1] : 2 * n[0] * n[1], (int)q.Answer.Numerator);
        }
        foreach (var q in Made("prism"))
        {
            var n = Numbers(q.Ask.Text);
            Assert.Equal(q.Ask.Text.Contains("הנפח") ? n[0] * n[1] * n[2] / 2 : (n[0] + n[1] + n[2]) * n[3] + n[0] * n[1], (int)q.Answer.Numerator);
        }
        foreach (var q in Made("rhombus").Where(q => q.Ask.Text.Contains("האלכסונים")))
        {
            var n = Numbers(q.Ask.Text);
            var answer = (int)q.Answer.Numerator;
            if (q.Ask.Text.Contains("שטח"))
                Assert.Equal(n[0] * n[1], 2 * answer);
            else
                Assert.Equal(n[0] * n[0] + n[1] * n[1], 4 * answer * answer);
        }
    }

    [Fact]
    public void What_is_seen_in_a_picture_is_what_the_answer_says()
    {
        foreach (var q in Made("point-on-axes"))
        {
            var at = q.Picture!.Numbers;
            Assert.Equal($"({at[0]}, {at[1]})".Replace('-', '−'), q.Choices![(int)q.Answer.Numerator]);
        }
        foreach (var q in Made("read-graph"))
        {
            var (n, ys) = (Numbers(q.Ask.Text.Replace("שעתיים", "2 שעות").Replace("שעה אחת", "1 שעות")), q.Picture!.Numbers);
            Assert.Equal(n.Count == 1 ? ys[n[0]] : ys[n[1]] - ys[n[0]], (int)q.Answer.Numerator);
            Assert.True(q.Answer.Numerator > 0);
        }
        foreach (var q in Made("compare-angles").Where(q => q.Picture is not null))
            Assert.Equal(q.Picture!.Numbers[0] > q.Picture.Numbers[2] ? "זווית א" : "זווית ב", q.Choices![(int)q.Answer.Numerator]);
        foreach (var q in Made("parallel-angles"))
            Assert.Equal(q.Picture!.Numbers[1] == 2 ? 180 - q.Picture.Numbers[0] : q.Picture.Numbers[0], (int)q.Answer.Numerator);
        foreach (var q in Made("data-chart"))
        {
            var (h, names) = (q.Picture!.Numbers, q.Picture.Labels!);
            Assert.Equal(4, h.Distinct().Count());
            if (q.Choices is not null)
                Assert.Equal(names[h.ToList().IndexOf(h.Max())], q.Choices[(int)q.Answer.Numerator]);
            else if (q.Ask.Text.Contains("בסך הכול"))
                Assert.Equal(h.Sum(), (int)q.Answer.Numerator);
            else
            {
                var two = names.Select((name, i) => (i, at: q.Ask.Text.IndexOf($"ב{name}", StringComparison.Ordinal))).Where(x => x.at >= 0).OrderBy(x => x.at).ToList();
                Assert.Equal(h[two[0].i] - h[two[1].i], (int)q.Answer.Numerator);
            }
        }
    }

    [Fact]
    public void An_inequality_is_solved_by_the_numbers_that_fit_it_and_by_no_others()
    {
        foreach (var q in Made("inequality"))
        {
            var n = Numbers(q.Ask.Math!);
            var right = q.Choices![(int)q.Answer.Numerator];
            var k = Numbers(right)[0];
            for (var x = 0; x <= 20; x++)
            {
                var left = q.Ask.Math!.Contains('−') ? n[0] - n[1] * x : n[0] * x + n[1];
                Assert.Equal(q.Ask.Math.Contains('>') ? left > n[2] : left < n[2], right.Contains('>') ? x > k : x < k);
            }
        }
        foreach (var q in Made("quadratic-inequality"))
        {
            var (n, right) = (Numbers(q.Ask.Math!.Replace("> 0", "").Replace("< 0", "")), q.Choices![(int)q.Answer.Numerator]);
            for (var x = -5; x <= 20; x++)
            {
                var y = (x - n[0]) * (x - n[1]);
                Assert.Equal(q.Ask.Math.Contains('>') ? y > 0 : y < 0, right.StartsWith("בין", StringComparison.Ordinal) ? x > n[0] && x < n[1] : x < n[0] || x > n[1]);
            }
        }
    }

    [Fact]
    public void Roots_factors_and_fractions_come_back_to_what_they_were()
    {
        foreach (var q in Made("root-rules"))
        {
            var (n, a) = (Numbers(q.Ask.Math!), (int)q.Answer.Numerator);
            Assert.Equal(q.Ask.Math!.Contains('□') ? n[0] : a * a, q.Ask.Math.Contains('□') ? a * a * n[1] : n[0] * n[1]);
        }
        foreach (var q in Made("factor"))
        {
            var (n, a) = (Numbers(q.Ask.Math!.Replace("²", "")), (int)q.Answer.Numerator);
            if (q.Ask.Math!.Contains('²'))
                Assert.Equal((n[0], n[1]), (n[2] + a, n[2] * a));
            else
                Assert.Equal((n[0], n[1]), (a * n[2], a * n[3]));
        }
        foreach (var q in Made("algebra-fraction"))
        {
            var n = Numbers(q.Ask.Math!.Replace("²", ""));
            Assert.Equal(new Rational(n[1], n[2]), q.Answer);
            Assert.Equal(n[0], n[2]);
        }
        foreach (var q in Made("irrational-root").Where(q => q.Ask.Math is not null))
        {
            var (n, between) = (Numbers(q.Ask.Math!)[0], Numbers(q.Choices![(int)q.Answer.Numerator]));
            Assert.True(between[0] * between[0] < n && n < between[1] * between[1] && between[1] == between[0] + 1);
        }
        foreach (var q in Made("fraction-multiply"))
        {
            var n = Numbers(q.Ask.Math!);
            Assert.Equal(q.Ask.Math!.Contains(':') ? n[0] * n[2] : new Rational(n[0] * n[2], n[1] * n[3]), q.Answer);
        }
        foreach (var q in Made("decimals"))
        {
            decimal Read(string s) => decimal.Parse(s, CultureInfo.InvariantCulture);
            var right = Read(q.Choices![(int)q.Answer.Numerator]);
            Assert.Equal(q.Ask.Math is { } sum ? sum.Split(" + ").Sum(Read) : q.Choices.Max(Read), right);
        }
    }

    [Fact]
    public void A_proof_rests_on_numbers_that_hold()
    {
        foreach (var q in Made("algebra-proof").Where(q => q.Ask.Text.Contains("קסם")))
            foreach (var n in new[] { 1, 7, 100 })
            {
                var s = Numbers(q.Ask.Text);
                Assert.Equal((n * s[0] + s[1]) / s[2] - n, (int)q.Answer.Numerator);
            }
        foreach (var q in Made("contradiction").Where(q => q.Choices is null))
        {
            var n = Numbers(q.Ask.Text);
            // What the robot says really cannot be: there are more balls than there is room for. One ball is written as a word.
            var each = n.Count > 2 ? n[2] : 1;
            Assert.True(q.Answer.Numerator == n[1] * each && n[0] > q.Answer.Numerator);
        }
        foreach (var q in Made("kite").Where(q => q.Ask.Text.Contains("זוויות הצד")))
        {
            var n = Numbers(q.Ask.Text);
            Assert.True(n[0] + n[1] + 2 * (int)q.Answer.Numerator == 360 && n[1] > 0);
        }
        foreach (var q in Made("conditional-probability"))
        {
            var n = Numbers(q.Ask.Text);
            Assert.Equal(new Rational(n[0], n[0] + n[1]), q.Answer);
        }
    }
}
