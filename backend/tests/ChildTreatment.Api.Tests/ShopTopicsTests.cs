using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class ShopTopicsTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly IReadOnlyList<ShopProduct> Products = [new("💄", "שפתון"), new("💅", "לק")];

    /// <summary>The answer worked out again from what is said, by a separate sum for each kind.</summary>
    private static Rational FromSays(ShopCustomer c)
    {
        var n = Regex.Matches(c.Says, "[0-9]+").Select(m => int.Parse(m.Value)).ToArray();
        return c.Kind switch
        {
            "ex-rule" or "ex-tower" or "fn-delivery" or "fn-weeks" => n[0] * n[2] + n[1],
            "ex-collect" => n[0] + n[1] - n[2],
            "ex-coupon" => n[0] * n[1] - n[2],
            "ex-stock" or "fn-stand" => n[0] + n[1] * n[2],
            "ar-till" or "ar-shelf" => n[0] + n[1] * n[2] - n[3],
            "ar-crate" or "sh-box" => n[0] * n[1] * n[2],
            "ar-sticker" => (int)Math.Round(Math.Sqrt(n[0])),
            "ar-boxes" => n[0] * n[1] * n[2] * n[3],
            "sh-sign" => n[0] * n[1],
            "sh-pennant" or "sh-half" => new Rational(n[0] * n[1], 2),
            "gift-box" => 2 * (n[0] * n[1] + n[1] * n[2] + n[0] * n[2]),
            "eq-boxes" or "eq-price" or "eq-card" or "eq-shelf" or "tw-price" => new Rational(n[0] - n[2], n[1]),
            "eq-time" => new Rational(n[0] - n[1], n[2]),
            "sg-cooler" or "sg-debt" => n[1] - n[0],
            "sg-drop" => -n[0] * n[1],
            "sg-gap" or "sg-cancel" => n[0] + n[1],
            "fn-back" => new Rational(n[2] - n[0], n[1]),
            "tw-balance" or "tw-suppliers" or "tw-shelves" => new Rational(n[3] - n[1], n[0] - n[2]),
            "tw-savings" or "fn-same" => new Rational(n[2] - n[0], n[1] - n[3]),
            // The other classes.
            "as-basket" or "as-stock" => n[0] + n[1],
            "as-card" or "as-sold" or "as-fewer" => n[0] - n[1],
            "tm-buy" or "tm-shelves" or "tm-packs" or "tm-days" or "gift-squares" => n[0] * n[1],
            "dv-bags" or "dv-shelves" or "dv-price" or "dv-money" or "dv-boxes" => new Rational(n[0], n[1]),
            "ml-order" or "ml-shelves" or "ml-days" or "ml-saving" or "ml-buses" => n[0] * n[1],
            "fr-shelf" or "fr-gold" or "fr-sold" or "fr-price" or "fr-time" => new Rational(n[0] * n[1], n[2]),
            "or-wallet" or "or-workshop" or "or-packing" => n[0] + n[1] * n[2] - n[3],
            "ef-box" or "ef-order" => new Rational(n[0] * n[1], n[2]),
            "fa-ribbon" or "fa-mix" => new Rational(n[0] * n[3] + n[2] * n[1], n[1] * n[3]),
            "fa-roll" => new Rational(n[0] * n[3] - n[2] * n[1], n[1] * n[3]),
            "mn-sales" or "mn-price" or "mn-wait" or "mn-pack" or "mn-orders" => new Rational(n.Sum(), n.Length),
            "rc-carpet" or "gift-lid" => n[0] * n[1],
            "bx-layers" => n[0] * n[1] * n[2],
            "pc-sold" or "pc-deposit" or "pc-goal" or "pc-off" or "pc-coming" => new Rational(n[0] * n[1], 100),
            "ch-sale" or "ch-supplier" => new Rational(n[0] * (100 - n[1]), 100),
            "rt-shelves" or "rt-gold" or "rt-paint" or "rt-tips" or "rt-boxes" => new Rational(n[0] * n[1], n[1] + n[2]),
            "sc-wall" or "sc-hall" or "sc-street" or "sc-home" or "sc-station" => new Rational(n[1] * n[2], 100),
            "tr-sticker" or "tr-shelf" or "tr-pocket" => new Rational(n[0] * n[1], 2),
            "ln-price" => n[0] + n[1] * n[2],
            "ln-cooling" => n[0] - n[1] * n[2],
            "ln-warming" => n[1] * n[2] - n[0],
            "sl-stock" or "sl-balance" => new Rational(n[3] - n[1], n[2] - n[0]),
            "pp-rate" or "pp-party" => new Rational(n[0] * n[2], n[1]),
            "br-kits" => new Rational(n[0] - n[1] * n[2], n[1]),
            "br-boxes" => new Rational(n[2] - n[0] * n[1], n[0]),
            "br-tables" => new Rational(n[2] - n[0] * n[1], n[0]),
            "br-shelf" => new Rational(n[0] - n[1] * n[2], n[1]),
            "ex-wraps" => n[0] * n[1],
            "pr-surprise" => new Rational(n[0], n[0] + n[1]),
            "sm-pennant" or "sm-photo" or "sm-logo" or "sm-bunting" => new Rational(n[1] * n[2], n[0]),
            // This one names the first side twice.
            "sm-card" => new Rational(n[1] * n[3], n[0]),
            "sy-price" or "sy-shelves" or "sy-ribbon" or "sy-days" or "sy-room" => new Rational(n[0] + n[1], 2),
            "py-sign" or "py-route" or "py-triangle" or "py-rope" or "py-lights" => (int)Math.Round(Math.Sqrt(n[0] * n[0] + n[1] * n[1])),
            "pb-coupon" or "pb-wheel" or "pb-ribbon" or "pb-music" or "pb-code" => new Rational(n[1] * n[1], n[0] * n[0]),
            "qd-sign" or "qd-numbers" => LargerRoot(n[0], n[1]),
            "qd-rows" => LargerRoot(n[1], n[0]),
            "qd-corner" => LargerRoot(n[1] / 2, n[0]),
            "vx-cost" => n[0],
            "ms-ribbon" or "ms-scarf" or "ms-tent" or "md-shelf" or "md-card" => new Rational(n[0], 2),
            // With the team.
            "ta-gate" or "ta-pole" or "ta-shot" => 180 - n[0],
            "ta-pass" or "ta-roof" => 180 - n[0] - n[1],
            "ts-behind" or "ts-cold" => n[1] - n[0],
            "ts-fouls" => -n[0] * n[1],
            "ts-gap" or "ts-cancel" => n[0] + n[1],
            "te-points" or "te-seats" => n[0] * n[2] + n[1],
            "te-tickets" => n[0] + n[1] - n[2],
            "te-late" => n[0] * n[1] - n[2],
            "te-drills" => n[0] + n[1] * n[2],
            "tq-wins" or "tq-drills" or "tq-vans" => new Rational(n[0] - n[1], n[2]),
            "tq-tickets" or "tq-runs" or "tb-stickers" => new Rational(n[0] - n[2], n[1]),
            "tb-race" or "tb-pitches" => new Rational(n[2] - n[0], n[1] - n[3]),
            "tb-bags" or "tb-sprints" => new Rational(n[3] - n[1], n[0] - n[2]),
            "tr-field" => n[0] * n[1],
            "tr-pennant" or "tr-zones" => new Rational(n[0] * n[1], 2),
            "tr-case" => n[0] * n[1] * n[2],
            "tr-cover" => 2 * (n[0] * n[1] + n[1] * n[2] + n[0] * n[2]),
            _ => throw new InvalidOperationException($"No sum for {c.Kind}."),
        };
    }

    private static int LargerRoot(int sum, int product) =>
        Enumerable.Range(1, sum).Where(x => x * (sum - x) == product).Max();

    private static readonly string[] TopicIds =
        [.. Enumerable.Range(Shop.FirstGrade, Shop.LastGrade - Shop.FirstGrade + 1)
            .SelectMany(grade => Shop.TopicsFor(Curriculum, grade).Topics.Select(t => t.Id))];

    public static TheoryData<string> Topics() => new(TopicIds);

    [Fact]
    public void Every_class_has_topics_of_its_own()
    {
        int[] counts = [3, 2, 4, 5, 7, 7, 3];
        for (var grade = Shop.FirstGrade; grade <= Shop.LastGrade; grade++)
        {
            var topics = Shop.TopicsFor(Curriculum, grade);
            Assert.Equal(counts[grade - Shop.FirstGrade], topics.Topics.Count);
            Assert.NotEqual("", topics.GradeName);
            // Each is a topic or a sub-topic of that class in the curriculum.
            var known = Curriculum.File.Grades.Single(g => g.Grade == grade).Topics
                .SelectMany(t => t.Subtopics.Select(s => s.Id).Append(t.Id)).ToHashSet();
            Assert.All(topics.Topics, t => Assert.Contains(t.Id, known));
        }
        Assert.Equal(TopicIds.Length, TopicIds.Distinct().Count());
        Assert.Null(Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, "g7-angles", new Random(1)));
    }

    private static readonly string[] Gendered =
        ["צריכה", "צריך", "אחת", "מעוניינת", "מעוניין", "כזה", "כזאת", "שלו", "שלה", "אותו מוצר", "לוקח", "לוקחת"];

    private static bool HasGendered(string text) => Gendered.Any(g => Regex.IsMatch(text, @"(?<!\p{L})" + g + @"(?!\p{L})"));

    /// <summary>A letter is explained wherever the mathematics has one, without telling the answer.</summary>
    private static void LettersAreExplained(ShopCustomer c)
    {
        var letters = Regex.Matches(c.Question.Math ?? "", "[a-z]").Select(m => m.Value).Distinct().ToList();
        if (letters.Count == 0)
        {
            Assert.Null(c.Meaning);
            return;
        }
        Assert.NotNull(c.Meaning);
        // "f(x) = …" is named as a whole; the others each in their own words.
        Assert.All(letters, l => Assert.Contains(l, c.Meaning));
        Assert.False(HasGendered(c.Meaning), c.Meaning);
        Assert.Equal(c.Meaning.Count(ch => ch == '\u2066'), c.Meaning.Count(ch => ch == '\u2069'));
        // No mathematics outside the marks that keep it left to right.
        Assert.DoesNotMatch("[a-z=·]", Regex.Replace(c.Meaning, "\u2066[^\u2069]*\u2069", ""));
    }

    [Theory]
    [MemberData(nameof(Topics))]
    public void A_topic_day_asks_what_is_checked_and_goes_from_first_meeting_to_a_new_situation(string topic)
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var day = Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, topic, new Random(seed), surprises: true)!;
            Assert.Equal(Shop.CustomersInADay, day.Customers.Count);
            // Five different situations, and five different questions.
            Assert.Equal(5, day.Customers.Select(c => c.Kind).Distinct().Count());
            Assert.Equal(5, day.Customers.Select(c => c.Question.Id).Distinct().Count());
            Assert.True(day.Customers.Count(c => c.Asker == "helper") <= 2);
            Assert.EndsWith(":e", day.Customers[0].Question.Id);

            for (var i = 0; i < day.Customers.Count; i++)
            {
                var c = day.Customers[i];
                Assert.Equal(topic[1] - '0', Curriculum.GradeOf(c.SubtopicId));
                // "1 שקלים" is not Hebrew, and what is called the length is not the shorter side.
                Assert.DoesNotMatch(@"(?<![0-9/:.])1 \p{L}", c.Says);
                if (c.Kind is "sh-sign" or "rc-carpet" or "sh-box" or "sh-half")
                {
                    var sides = Regex.Matches(c.Says, "[0-9]+").Select(m => int.Parse(m.Value)).ToArray();
                    Assert.True(sides[0] >= sides[1], c.Says);
                }
                var answer = FromSays(c);
                Assert.True(Curriculum.Check(c.Question.Id, answer.ToString())!.Same, $"{c.Kind}: {c.Says}");
                // How it is written in class fades out before the end.
                Assert.Equal(i < Shop.WrittenUntil ? c.Question.Math : null, c.Written);
                Assert.False(HasGendered(c.Says), c.Says);
                LettersAreExplained(c);
                Assert.InRange(c.Carry, 0, Shop.MostInABag);
                if (c.Paid > 0)
                {
                    var n = Regex.Matches(c.Says, "[0-9]+").Select(m => int.Parse(m.Value)).ToArray();
                    Assert.Equal(c.Kind switch
                    {
                        "eq-price" or "tw-price" or "dv-price" or "dv-money" or "br-kits" or "sy-price" => n[0],
                        "eq-card" => n[0] - n[2],
                        "as-card" => n[1],
                        "or-wallet" => n[3],
                        _ => (int)answer.Numerator,
                    }, c.Paid);
                }
            }
            if (day.Surprise is { } guest)
            {
                Assert.Equal("vip", guest.Kind);
                var at = Assert.Single(guest.Customers);
                Assert.InRange(at, 1, 3);
                Assert.Equal("customer", day.Customers[at].Asker);
            }
        }
    }

    [Fact]
    public void A_mixed_day_explains_its_letters_too()
    {
        for (var grade = Shop.FirstGrade; grade <= Shop.LastGrade; grade++)
            for (var seed = 0; seed < 300; seed++)
                Assert.All(Shop.Make(Curriculum, LessonWorld.Default, Products, grade, new Random(seed), surprises: true).Customers,
                    LettersAreExplained);
    }

    [Fact]
    public void A_team_has_days_of_its_own_for_grade_seven_only()
    {
        Assert.Equal(6, Shop.TeamTopicsFor(Curriculum, 7).Topics.Count);
        foreach (var grade in new[] { 3, 4, 5, 6, 8, 9 })
        {
            Assert.Empty(Shop.TeamTopicsFor(Curriculum, grade).Topics);
            Assert.Null(Shop.MakeTeam(Curriculum, LessonWorld.Default, grade, null, new Random(1)));
        }
        Assert.Null(Shop.MakeTeam(Curriculum, LessonWorld.Default, 7, "g7-functions", new Random(1)));
        Assert.Contains(Shop.TeamDayId, Episodes.Known);

        string?[] topics = [null, .. Shop.TeamTopicsFor(Curriculum, 7).Topics.Select(t => t.Id)];
        foreach (var topic in topics)
            for (var seed = 0; seed < 300; seed++)
            {
                var day = Shop.MakeTeam(Curriculum, LessonWorld.Default, 7, topic, new Random(seed))!;
                Assert.Equal(Shop.TeamDayId, day.Id);
                Assert.Equal(5, day.Customers.Select(c => c.Kind).Distinct().Count());
                Assert.Equal(5, day.Customers.Select(c => c.Question.Id).Distinct().Count());
                Assert.True(day.Customers.Count(c => c.Asker == "helper") <= 2);
                Assert.EndsWith(":e", day.Customers[0].Question.Id);
                for (var i = 0; i < 5; i++)
                {
                    var c = day.Customers[i];
                    Assert.Equal(7, Curriculum.GradeOf(c.SubtopicId));
                    Assert.True(Curriculum.Check(c.Question.Id, FromSays(c).ToString())!.Same, $"{c.Kind}: {c.Says}");
                    Assert.False(HasGendered(c.Says), c.Says);
                    Assert.DoesNotMatch(@"(?<![0-9/:.])1 \p{L}", c.Says);
                    LettersAreExplained(c);
                    Assert.Equal(topic is not null && i < Shop.WrittenUntil ? c.Question.Math : null, c.Written);
                    // Nothing is sold here.
                    Assert.Equal((0, 0), (c.Carry, c.Paid));
                    // The kick is aimed at the angle that was said, and closes a mixed day.
                    var angle = c.Kind == Shop.ShotKind ? int.Parse(Regex.Match(c.Says, "[0-9]+").Value) : (int?)null;
                    Assert.Equal(angle, c.Question.Game is { Kind: "aim" } game ? Assert.Single(game.Numbers) : null);
                    Assert.True(topic is not null || (i == 4) == (angle is not null));
                }
            }
    }

    [Theory]
    [MemberData(nameof(Topics))]
    public void A_topic_that_did_not_go_well_still_makes_a_whole_day(string topic)
    {
        var all = Curriculum.File.Grades.SelectMany(g => g.Topics).SelectMany(t => t.Subtopics).Select(s => s.Id).ToHashSet();
        for (var seed = 0; seed < 100; seed++)
            Assert.Equal(5, Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, topic, new Random(seed), all, true)!.Customers.Count);
    }

    [Theory]
    [InlineData("g7-expressions-like-terms")]
    [InlineData("g9-technique-product")]
    public void The_number_before_x_may_be_written_with_its_x(string subtopic)
    {
        for (var seed = 0; seed < 50; seed++)
        {
            var id = $"{subtopic}:{seed}";
            var n = Curriculum.Check(id, "")!.Answer;
            Assert.All(new[] { n, $"{n}x", $"{n}·x", $"{n} X", $" {n}*x " }, a => Assert.True(Curriculum.Check(id, a)!.Same, a));
            Assert.All(new[] { "x", $"{n}y", $"{n}9x", $"x{n}x" }, a => Assert.False(Curriculum.Check(id, a)!.Same, a));
        }
        // Elsewhere an x is not a number.
        Assert.False(Curriculum.Check("g7-equations-solve:1", Curriculum.Check("g7-equations-solve:1", "")!.Answer + "x")!.Same);
    }

    [Fact]
    public void What_did_not_go_well_lately_comes_with_smaller_numbers()
    {
        var day = Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, "g7-equations-2", new Random(3),
            new HashSet<string> { "g7-equations-both-sides" })!;
        Assert.All(day.Customers, c => Assert.EndsWith(":e", c.Question.Id));
    }
}
