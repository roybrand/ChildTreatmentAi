using System.Text.RegularExpressions;
using ChildTreatment.Api.Data;
using ChildTreatment.Api.Learning;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Tests;

public class ArenaTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly string[] Gendered =
        ["צריכה", "צריך", "אחת", "מעוניינת", "מעוניין", "כזה", "כזאת", "שלו", "שלה", "אותו מוצר", "לוקח", "לוקחת"];

    /// <summary>The answer worked out again from what is said, by a separate sum for each kind.</summary>
    private static Rational FromSays(ShopCustomer c)
    {
        var n = Regex.Matches(c.Says, "[0-9]+").Select(m => int.Parse(m.Value)).ToArray();
        return c.Kind switch
        {
            "fd-bags" or "fd-sheets" or "fd-energy" or "fd-print" => n[0] * n[1],
            "fd-lamps" => new Rational(n[0], n[1]),
            "fd-seats" or "fd-gold" => new Rational(n[0] * n[1], n[2]),
            "fd-bottle" => new Rational(n[0] * n[3] + n[2] * n[1], n[1] * n[3]),
            "fd-stands" => n[0] + n[1] * n[2] - n[3],
            "fd-drink" => new Rational(n[0] * n[1], n[1] + n[2]),
            "fd-full" or "fd-album" => new Rational(n[0] * n[1], 100),
            "fd-crates" or "fd-packs" => new Rational(n[0] - n[2], n[1]),
            "fd-lights" => n[0] * n[2] + n[1],
            "fd-enlarge" => new Rational(n[1] * n[2], n[0]),
            "fd-charge" => n[0],
            "fd-chance" => new Rational(n[1] * n[1], n[0] * n[0]),
            "fd-pitch" => Enumerable.Range(1, n[1]).Where(x => x * (n[1] - x) == n[0]).Max(),
            _ => throw new InvalidOperationException($"No sum for {c.Kind}."),
        };
    }

    [Theory]
    [InlineData(3), InlineData(4), InlineData(5), InlineData(6), InlineData(7), InlineData(8), InlineData(9)]
    public void Every_class_has_a_question_for_each_treat(int grade)
    {
        Assert.Contains(Shop.ArenaDayId, Episodes.Known);
        for (var seed = 0; seed < 400; seed++)
        {
            var day = Shop.MakeArena(Curriculum, LessonWorld.Default, grade, new Random(seed))!;
            Assert.Equal(Shop.ArenaDayId, day.Id);
            Assert.Equal(Shop.ArenaTreats.Count, day.Customers.Select(c => c.Question.Id).Distinct().Count());
            Assert.EndsWith(":e", day.Customers[0].Question.Id);
            Assert.All(day.Customers, c =>
            {
                Assert.Equal(grade, Curriculum.GradeOf(c.SubtopicId));
                Assert.True(Curriculum.Check(c.Question.Id, FromSays(c).ToString())!.Same, $"{c.Kind}: {c.Says}");
                Assert.DoesNotContain(Regex.Split(c.Says, @"[\s,.?!:]+"), w => Gendered.Contains(w));
                Assert.DoesNotMatch(@"(?<![0-9/:.])1 \p{L}", c.Says);
                Assert.True(c.Question.Math?.Any(char.IsAsciiLetter) != true || c.Meaning is not null, c.Kind);
            });
        }
    }

    [Fact]
    public async Task The_cards_are_kept_newest_first_and_only_for_their_family()
    {
        var card = new SportDesign(0, 1, 2, 3, 99, 4, 5, 6, 7, 1);
        Assert.True(SportAlbum.IsFine(card));
        Assert.False(SportAlbum.IsFine(null));
        Assert.False(SportAlbum.IsFine(card with { Number = 100 }));
        Assert.False(SportAlbum.IsFine(card with { Magic = -1 }));
        Assert.False(SportAlbum.IsFine(card with { Frame = 64 }));

        var (database, family, child) = (Guid.NewGuid().ToString(), Guid.NewGuid(), Guid.NewGuid());
        await using (var db = TestSupport.Db(database, family))
        {
            db.Children.Add(new ChildProfile { Id = child, Nickname = "A", BirthYear = 2015, CreatedAt = DateTimeOffset.UtcNow });
            await db.SaveChangesAsync();
            var now = DateTimeOffset.UtcNow;
            for (var i = 0; i < SportAlbum.Most + 2; i++)
                Assert.True(await SportAlbum.AddAsync(db, child, card with { Number = i }, now.AddMinutes(i)));
        }
        await using (var db = TestSupport.Db(database, family))
        {
            var album = (await SportAlbum.GetAsync(db, child))!;
            Assert.Equal(SportAlbum.Most, album.Count);
            Assert.Equal(card with { Number = SportAlbum.Most + 1 }, album[0]);
        }
        await using var other = TestSupport.Db(database, Guid.NewGuid());
        Assert.Null(await SportAlbum.GetAsync(other, child));
        Assert.False(await SportAlbum.AddAsync(other, child, card, DateTimeOffset.UtcNow));
        Assert.Empty(await other.SportCards.ToListAsync());
    }
}
