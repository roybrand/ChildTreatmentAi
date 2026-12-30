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
            "sale" or "vip-sale" or "party-sale" => new Rational(n[0] * 100 - n[0] * n[1], 100),
            "vip-part" or "delivery-part" => new Rational(n[0] * n[1], n[2]),
            "vip-ratio" or "party-ratio" or "delivery-ratio" => new Rational(n[0] * n[1], n[1] + n[2]),
            "vip-unit" or "party-unit" or "party-boxes" or "delivery-boxes" => new Rational(n[0] - n[2], n[1]),
            "party-tables" or "party-order" => new Rational(n[0] * n[1], 1),
            "party-coming" => new Rational(n[0] * n[1], 100),
            "party-rate" => new Rational(n[0] * n[2], n[1]),
            "party-basket" => new Rational(n[0] + n[1], 1),
            "gift-squares" or "gift-lid" => new Rational(n[0] * n[1], 1),
            "gift-box" => new Rational(2 * (n[0] * n[1] + n[1] * n[2] + n[0] * n[2]), 1),
            "party-pack" or "delivery-shelves" => new Rational(n[0], n[1]),
            _ => (Rational?)null,
        };
    }

    public static TheoryData<int> Grades() => new(3, 4, 5, 6, 7, 8, 9);

    [Theory]
    [MemberData(nameof(Grades))]
    public void What_a_customer_says_gives_exactly_the_answer_that_is_checked(int grade)
    {
        for (var seed = 0; seed < 200; seed++)
        {
            // Even seeds are first days, odd ones may bring a surprise.
            var day = Shop.Make(Curriculum, Beauty, Products, grade, new Random(seed), surprises: seed % 2 == 1);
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
        foreach (var c in new[] { 3, 4, 6, 7, 8 }.SelectMany(g => Enumerable.Range(0, 80)
                     .SelectMany(s => Shop.Make(Curriculum, Beauty, Products, g, new Random(s), surprises: true).Customers)))
        {
            var n = Numbers(c.Says);
            var paid = c.Kind switch
            {
                "buy" or "order" or "party-order" => n[0] * n[1],
                "card" => n[1],
                "basket" or "party-basket" => n[0] + n[1],
                "unit-price" or "vip-unit" or "party-unit" => n[0],
                "sale" or "vip-sale" or "party-sale" => n[0] - n[0] * n[1] / 100,
                _ => 0,
            };
            Assert.Equal(paid, c.Paid);
        }
    }

    [Fact]
    public void Customers_speak_in_forms_that_fit_anyone()
    {
        // Words that would agree with the customer's gender, or with the gender of a thing.
        string[] gendered = ["צריכה", "צריך", "קונה אחד", "אחת", "רוצָה", "מעוניינת", "מעוניין", "כזה", "כזאת", "שלו", "שלה",
            "אורח", "אורחת", "שליח", "אותם", "אותן", "אותו", "אותה"];
        // Whole words: "שלו" is also inside "משלוח".
        static bool Says(string line, string word) => Regex.IsMatch(line, @"(?<!\p{L})" + word + @"(?!\p{L})");
        foreach (var grade in new[] { 3, 4, 5, 6, 7, 8 })
        {
            var days = Enumerable.Range(0, 80).Select(s => Shop.Make(Curriculum, Beauty, Products, grade, new Random(s), surprises: true)).ToList();
            Assert.All(days.Where(d => d.Surprise is not null), d => Assert.DoesNotContain(gendered, g => Says(d.Surprise!.Says, g)));
            foreach (var c in days.SelectMany(d => d.Customers))
            {
                if (c.Kind != "shop-question")
                    Assert.DoesNotContain(gendered, g => Says(c.Says, g));
            }
        }
    }

    [Theory]
    [MemberData(nameof(Grades))]
    public void Some_days_bring_one_surprise_near_the_learners_grade(int grade)
    {
        var days = Enumerable.Range(0, 300)
            .Select(s => Shop.Make(Curriculum, Beauty, Products, grade, new Random(s), surprises: true)).ToList();
        var surprises = days.Select(d => d.Surprise).OfType<ShopSurprise>().ToList();
        Assert.InRange(surprises.Count, 100, 200);

        // No question of two steps is within the third grade, so a third grader has no special guest.
        string[] kinds = grade == 3 ? ["delivery", "party"] : ["delivery", "party", "vip"];
        Assert.Equal(kinds, surprises.Select(s => s.Kind).Distinct().Order());

        foreach (var day in days)
        {
            Assert.Equal(Shop.CustomersInADay, day.Customers.Count);
            var of = day.Surprise?.Customers ?? [];
            for (var i = 0; i < day.Customers.Count; i++)
            {
                // Exactly the customers the surprise names are the ones that belong to it.
                var c = day.Customers[i];
                var belongs = c.Kind.StartsWith("vip-") || c.Kind.StartsWith("party-") || c.Kind.StartsWith("delivery-");
                Assert.Equal(of.Contains(i), belongs);
                Assert.Equal(c.Kind.StartsWith("delivery-"), c.Asker == "courier");
            }
            if (day.Surprise is not { } surprise)
                continue;
            // After the warm-up, in a row, and within two grades of the learner's.
            Assert.True(of[0] > 0);
            Assert.Equal(Enumerable.Range(of[0], of.Count), of);
            Assert.Equal(surprise.Kind == "party" ? 3 : 1, of.Count);
            Assert.All(of, i => Assert.StartsWith(surprise.Kind + "-", day.Customers[i].Kind));
            Assert.All(of, i => Assert.InRange(Curriculum.GradeOf(day.Customers[i].SubtopicId)!.Value, grade - 2, grade));
            Assert.Equal(of.Count, of.Select(i => day.Customers[i].SubtopicId).Distinct().Count());
        }
    }

    [Theory]
    [MemberData(nameof(Grades))]
    public void Every_day_ends_with_a_gift_to_wrap_drawn_from_the_same_numbers(int grade)
    {
        var kind = grade >= 7 ? "gift-box" : grade >= 5 ? "gift-lid" : "gift-squares";
        for (var seed = 0; seed < 200; seed++)
        {
            var day = Shop.Make(Curriculum, Beauty, Products, grade, new Random(seed), surprises: seed % 2 == 1);
            var gift = day.Customers[^1];
            Assert.Equal(kind, gift.Kind);
            Assert.Equal("customer", gift.Asker);
            Assert.All(day.Customers.SkipLast(1), c => Assert.False(c.Kind.StartsWith("gift-")));

            // The game shows what was said: its squares are the answer that is checked.
            var game = gift.Question.Game!;
            Assert.Equal("wrap", game.Kind);
            Assert.Equal(Numbers(gift.Says).Order(), game.Numbers.Select(n => (long)n).Order());
            var s = game.Numbers;
            var paper = s.Count == 2 ? s[0] * s[1] : 2 * (s[0] * s[1] + s[1] * s[2] + s[0] * s[2]);
            Assert.True(Curriculum.Check(gift.Question.Id, paper.ToString())!.Same, gift.Says);
            Assert.All(s, n => Assert.InRange(n, 1, 20));
        }
    }

    [Fact]
    public void A_first_day_has_no_surprise()
    {
        Assert.All(Enumerable.Range(0, 100), s =>
            Assert.Null(Shop.Make(Curriculum, Beauty, Products, 6, new Random(s)).Surprise));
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
        static DateTimeOffset On(int year, int month) => new(year, month, 15, 0, 0, 0, TimeSpan.Zero);
        static int Grade(int born, DateTimeOffset now, int shift = 0) =>
            Shop.GradeOf(new Data.ChildProfile { BirthYear = born, GradeShift = shift }, now);

        // Born in 2014: the first grade in September 2020, so the seventh from September 2026 to August 2027.
        Assert.Equal(6, Grade(2014, On(2026, 8)));
        Assert.Equal(7, Grade(2014, On(2026, 9)));
        Assert.Equal(7, Grade(2014, On(2026, 12)));
        Assert.Equal(7, Grade(2014, On(2027, 1)));
        Assert.Equal(8, Grade(2014, On(2027, 9)));
        // A correction moves with the years.
        Assert.Equal(6, Grade(2014, On(2026, 12), shift: -1));
        Assert.Equal(7, Grade(2014, On(2027, 9), shift: -1));
        // Outside the classes the shop has, the nearest one.
        Assert.Equal(3, Grade(2020, On(2026, 12)));
        Assert.Equal(9, Grade(2009, On(2026, 12)));
    }
}
