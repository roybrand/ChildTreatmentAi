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
            _ => throw new InvalidOperationException($"No sum for {c.Kind}."),
        };
    }

    public static TheoryData<string> Topics() => new(Shop.TopicsFor(Curriculum, 7).Topics.Select(t => t.Id));

    [Fact]
    public void Grade_seven_has_its_topics_and_other_classes_have_none_yet()
    {
        var topics = Shop.TopicsFor(Curriculum, 7);
        Assert.Equal(7, topics.Topics.Count);
        Assert.NotEqual("", topics.GradeName);
        // Each is a topic of that class in the curriculum.
        var known = Curriculum.File.Grades.Single(g => g.Grade == 7).Topics.Select(t => t.Id).ToHashSet();
        Assert.All(topics.Topics, t => Assert.Contains(t.Id, known));
        Assert.Empty(Shop.TopicsFor(Curriculum, 6).Topics);
        Assert.Null(Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, "g7-angles", new Random(1)));
    }

    [Theory]
    [MemberData(nameof(Topics))]
    public void A_topic_day_asks_what_is_checked_and_goes_from_first_meeting_to_a_new_situation(string topic)
    {
        string[] gendered = ["צריכה", "צריך", "אחת", "מעוניינת", "מעוניין", "כזה", "כזאת", "שלו", "שלה", "אותו מוצר", "לוקח", "לוקחת"];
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
                Assert.Equal(7, Curriculum.GradeOf(c.SubtopicId));
                var answer = FromSays(c);
                Assert.True(Curriculum.Check(c.Question.Id, answer.ToString())!.Same, $"{c.Kind}: {c.Says}");
                // How it is written in class fades out before the end.
                Assert.Equal(i < Shop.WrittenUntil ? c.Question.Math : null, c.Written);
                Assert.DoesNotContain(gendered, g => Regex.IsMatch(c.Says, @"(?<!\p{L})" + g + @"(?!\p{L})"));
                Assert.InRange(c.Carry, 0, Shop.MostInABag);
                if (c.Paid > 0)
                {
                    var n = Regex.Matches(c.Says, "[0-9]+").Select(m => int.Parse(m.Value)).ToArray();
                    Assert.Equal(c.Kind switch { "eq-price" or "tw-price" => n[0], "eq-card" => n[0] - n[2], _ => (int)answer.Numerator }, c.Paid);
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
    public void What_did_not_go_well_lately_comes_with_smaller_numbers()
    {
        var day = Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, "g7-equations-2", new Random(3),
            new HashSet<string> { "g7-equations-both-sides" })!;
        Assert.All(day.Customers, c => Assert.EndsWith(":e", c.Question.Id));
    }
}
