using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class ShopTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly IReadOnlyList<ShopProduct> Products = [new("💄", "שפתון"), new("💅", "לק")];

    private static readonly LessonWorld Beauty = LessonWorld.Default with
    {
        World = "סטודיו ללק", Items = "לקים, שפתונים, מברשות", Decor = "💅💄✨",
    };

    private static long[] Numbers(string text) =>
        [.. Regex.Matches(text, "[0-9]+").Select(m => long.Parse(m.Value))];

    /// <summary>The answer worked out again from the sentence the customer says, by a separate sum.</summary>
    private static Rational? FromSays(ShopCustomer c)
    {
        var n = Numbers(c.Says);
        return c.Kind switch
        {
            "buy" => new Rational(n[0] * n[1], 1),
            "card" => new Rational(n[0] - n[1], 1),
            "basket" => new Rational(n[0] + n[1], 1),
            "bags" => new Rational(n[0], n[1]),
            "order" => new Rational(n[0] * n[1], 1),
            "stock" => new Rational(n[0] * n[1], n[2]),
            "average" => new Rational(n.Sum(), n.Length),
            "sold" => new Rational(n[0] * n[1], 100),
            "unit-price" => new Rational(n[0] - n[2], n[1]),
            "sale" => new Rational(n[0] * 100 - n[0] * n[1], 100),
            _ => (Rational?)null,
        };
    }

    public static TheoryData<int> Grades() => new(3, 4, 5, 6, 7, 8, 9);

    [Theory]
    [MemberData(nameof(Grades))]
    public void What_a_customer_says_gives_exactly_the_answer_that_is_checked(int grade)
    {
        for (var seed = 0; seed < 60; seed++)
        {
            var day = Shop.Make(Curriculum, Beauty, Products, grade, new Random(seed));
            Assert.Equal(Shop.CustomersInADay, day.Customers.Count);
            Assert.Equal(day.Customers.Count, day.Customers.Select(c => c.Question.Id).Distinct().Count());
            foreach (var c in day.Customers)
            {
                // Never above the learner's grade.
                Assert.True(Curriculum.GradeOf(c.SubtopicId) <= grade, $"{c.SubtopicId} is above grade {grade}");
                Assert.Contains(c.Product, Products);
                Assert.InRange(c.Carry, 0, Shop.MostInABag);
                Assert.True(c.Paid >= 0);

                var expected = FromSays(c);
                if (expected is { } answer)
                    Assert.True(Curriculum.Check(c.Question.Id, answer.ToString())!.Same, $"{c.Kind}: {c.Says}");
                else
                    Assert.Equal("shop-question", c.Kind);
            }
            // The first customer is a warm-up: an easy question from the foundations.
            Assert.EndsWith(":e", day.Customers[0].Question.Id);
            Assert.Equal("customer", day.Customers[0].Asker);
            Assert.True(day.Customers.Count(c => c.Asker == "helper") <= 2);
        }
    }

    [Fact]
    public void A_young_learner_meets_the_foundations_and_an_older_one_meets_their_grade()
    {
        var young = Enumerable.Range(0, 30).SelectMany(s => Shop.Make(Curriculum, Beauty, Products, 3, new Random(s)).Customers).ToList();
        Assert.All(young, c => Assert.Equal(3, Curriculum.GradeOf(c.SubtopicId)));

        var older = Enumerable.Range(0, 30).SelectMany(s => Shop.Make(Curriculum, Beauty, Products, 8, new Random(s)).Customers).ToList();
        Assert.Contains(older, c => c.Kind == "sale");
        Assert.Contains(older, c => c.Kind == "unit-price");
        // Past the warm-up, nothing is more than two grades below.
        Assert.All(older.Where(c => !c.Question.Id.EndsWith(":e")), c => Assert.True(Curriculum.GradeOf(c.SubtopicId) >= 6));
    }

    [Fact]
    public void The_till_takes_what_the_customer_paid_worked_out_from_the_same_numbers()
    {
        foreach (var c in Enumerable.Range(0, 40).SelectMany(s => Shop.Make(Curriculum, Beauty, Products, 8, new Random(s)).Customers))
        {
            var n = Numbers(c.Says);
            var paid = c.Kind switch
            {
                "buy" or "order" => n[0] * n[1],
                "card" => n[1],
                "basket" => n[0] + n[1],
                "unit-price" => n[0],
                "sale" => n[0] - n[0] * n[1] / 100,
                _ => 0,
            };
            Assert.Equal(paid, c.Paid);
        }
    }

    [Fact]
    public void Customers_speak_in_forms_that_fit_anyone()
    {
        // Words that would agree with the customer's gender, or with the gender of a thing.
        string[] gendered = ["צריכה", "צריך", "קונה אחד", "אחת", "רוצָה", "מעוניינת", "מעוניין", "כזה", "כזאת", "שלו", "שלה"];
        foreach (var grade in new[] { 3, 5, 8 })
        {
            foreach (var c in Enumerable.Range(0, 30).SelectMany(s => Shop.Make(Curriculum, Beauty, Products, grade, new Random(s)).Customers))
            {
                if (c.Kind != "shop-question")
                    Assert.DoesNotContain(gendered, g => c.Says.Contains(g));
            }
        }
    }

    [Fact]
    public void The_shelves_hold_the_heart_of_the_world_and_fall_back_to_its_symbols()
    {
        var guide = WorldGuide.Default;
        var fromGuide = Shop.ProductsFor(guide, guideFits: true, Beauty);
        Assert.Equal(guide.Words.Count(w => w.Circle == 1), fromGuide.Count);
        Assert.All(fromGuide, p => Assert.False(string.IsNullOrWhiteSpace(p.Name)));

        var fromDecor = Shop.ProductsFor(guide, guideFits: false, Beauty);
        Assert.Equal(["💅", "💄", "✨"], fromDecor.Select(p => p.Emoji));
        Assert.All(fromDecor, p => Assert.Equal("", p.Name));
    }

    [Fact]
    public void Ages_map_to_grades_within_the_curriculum()
    {
        Assert.Equal(3, Shop.GradeFor(7));
        Assert.Equal(6, Shop.GradeFor(12));
        Assert.Equal(9, Shop.GradeFor(17));
    }
}
