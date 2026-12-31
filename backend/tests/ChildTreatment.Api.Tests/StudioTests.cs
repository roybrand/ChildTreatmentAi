using System.Text.RegularExpressions;
using ChildTreatment.Api.Data;
using ChildTreatment.Api.Learning;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Tests;

public class StudioTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly string[] Gendered =
        ["צריכה", "צריך", "אחת", "מעוניינת", "מעוניין", "כזה", "כזאת", "שלו", "שלה", "אותו מוצר", "לוקח", "לוקחת"];

    private readonly string _database = Guid.NewGuid().ToString();
    private readonly Guid _family = Guid.NewGuid();
    private readonly Guid _child = Guid.NewGuid();

    /// <summary>The answer worked out again from what is said, by a separate sum for each kind.</summary>
    private static Rational FromSays(ShopCustomer c)
    {
        var n = Regex.Matches(c.Says, "[0-9]+").Select(m => int.Parse(m.Value)).ToArray();
        return c.Kind switch
        {
            "st-drops" or "st-lights" or "st-bottles" or "st-print" => n[0] * n[1],
            "st-gems" => new Rational(n[0], n[1]),
            "st-stars" or "st-battery" => new Rational(n[0] * n[1], n[2]),
            "st-mix" => new Rational(n[0] * n[3] + n[2] * n[1], n[1] * n[3]),
            "st-box" => n[0] + n[1] * n[2] - n[3],
            "st-shade" => new Rational(n[0] * n[1], n[1] + n[2]),
            "st-percent" or "st-likes" => new Rational(n[0] * n[1], 100),
            "st-equation" or "st-album" => new Rational(n[0] - n[2], n[1]),
            "st-rule" => n[0] * n[2] + n[1],
            "st-enlarge" => new Rational(n[1] * n[2], n[0]),
            "st-dry" => n[0],
            "st-chance" => new Rational(n[1] * n[1], n[0] * n[0]),
            "st-frame" => Enumerable.Range(1, n[1]).Where(x => x * (n[1] - x) == n[0]).Max(),
            _ => throw new InvalidOperationException($"No sum for {c.Kind}."),
        };
    }

    [Theory]
    [InlineData(3), InlineData(4), InlineData(5), InlineData(6), InlineData(7), InlineData(8), InlineData(9)]
    public void Every_class_has_a_question_for_each_treat(int grade)
    {
        for (var seed = 0; seed < 400; seed++)
        {
            var day = Shop.MakeStudio(Curriculum, LessonWorld.Default, grade, new Random(seed))!;
            Assert.Equal(Shop.StudioDayId, day.Id);
            Assert.Equal(Shop.Treats.Count, day.Customers.Count);
            Assert.Equal(day.Customers.Count, day.Customers.Select(c => c.Question.Id).Distinct().Count());
            Assert.EndsWith(":e", day.Customers[0].Question.Id);
            Assert.All(day.Customers, c =>
            {
                Assert.Equal(grade, Curriculum.GradeOf(c.SubtopicId));
                Assert.True(Curriculum.Check(c.Question.Id, FromSays(c).ToString())!.Same, $"{c.Kind}: {c.Says}");
                Assert.DoesNotContain(Regex.Split(c.Says, @"[\s,.?!:]+"), w => Gendered.Contains(w));
                Assert.DoesNotMatch(@"(?<![0-9/:.])1 \p{L}", c.Says);
                Assert.Equal((0, 0), (c.Carry, c.Paid));
                // A letter in the question is a letter that is explained.
                Assert.True(c.Question.Math?.Any(char.IsAsciiLetter) != true || c.Meaning is not null, c.Kind);
            });
        }
    }

    [Fact]
    public void A_topic_worth_coming_back_to_is_asked_gently()
    {
        var day = Shop.MakeStudio(Curriculum, LessonWorld.Default, 3, new Random(1), new HashSet<string> { "g3-division" })!;
        Assert.EndsWith(":e", day.Customers[1].Question.Id);
        Assert.Contains(Shop.StudioDayId, Episodes.Known);
    }

    private static NailDesign Look(int color = 1, int gemX = 50, int nails = NailAlbum.Nails, int gems = 1) =>
        new(0, 0, 0, [.. Enumerable.Range(0, nails).Select(_ =>
            new NailPaint(color, 0, 0, [.. Enumerable.Range(0, gems).Select(_ => new NailGem(0, gemX, 50))]))]);

    [Fact]
    public void Only_choices_the_studio_has_are_kept()
    {
        Assert.True(NailAlbum.IsFine(Look()));
        Assert.True(NailAlbum.IsFine(Look(color: -1, gems: 0)));
        Assert.False(NailAlbum.IsFine(null));
        Assert.False(NailAlbum.IsFine(Look(color: -2)));
        Assert.False(NailAlbum.IsFine(Look(color: 1000)));
        Assert.False(NailAlbum.IsFine(Look(gemX: 101)));
        Assert.False(NailAlbum.IsFine(Look(nails: 4)));
        Assert.False(NailAlbum.IsFine(Look(gems: NailAlbum.MostGems + 1)));
        Assert.False(NailAlbum.IsFine(new NailDesign(0, 0, 0, null!)));
    }

    [Fact]
    public async Task The_album_keeps_what_was_made_newest_first_and_only_for_its_family()
    {
        await using (var db = TestSupport.Db(_database, _family))
        {
            db.Children.Add(new ChildProfile { Id = _child, Nickname = "A", BirthYear = 2015, CreatedAt = DateTimeOffset.UtcNow });
            await db.SaveChangesAsync();
            var now = DateTimeOffset.UtcNow;
            for (var i = 0; i < NailAlbum.Most + 2; i++)
                Assert.True(await NailAlbum.AddAsync(db, _child, Look(color: i % 60), now.AddMinutes(i)));
        }
        await using (var db = TestSupport.Db(_database, _family))
        {
            var album = (await NailAlbum.GetAsync(db, _child))!;
            Assert.Equal(NailAlbum.Most, album.Count);
            Assert.Equal((NailAlbum.Most + 1) % 60, album[0].Nails[0].Color);
            Assert.Equal(new NailGem(0, 50, 50), Assert.Single(album[0].Nails[0].Gems!));
            Assert.Equal(NailAlbum.Most, await db.NailLooks.CountAsync());
        }
        await using var other = TestSupport.Db(_database, Guid.NewGuid());
        Assert.Null(await NailAlbum.GetAsync(other, _child));
        Assert.False(await NailAlbum.AddAsync(other, _child, Look(), DateTimeOffset.UtcNow));
        Assert.Empty(await other.NailLooks.ToListAsync());
    }
}
