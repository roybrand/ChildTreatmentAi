using ChildTreatment.Api.Data;
using ChildTreatment.Api.Learning;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Tests;

public class ShopPlacesTests
{
    private readonly string _database = Guid.NewGuid().ToString();
    private readonly Guid _family = Guid.NewGuid();
    private readonly Guid _otherFamily = Guid.NewGuid();
    private readonly Guid _child = Guid.NewGuid();

    private async Task Earn(int things)
    {
        await using var db = TestSupport.Db(_database, _family);
        if (!await db.Children.AnyAsync())
            db.Children.Add(new ChildProfile { Id = _child, Nickname = "A", BirthYear = 2015, CreatedAt = DateTimeOffset.UtcNow });
        for (var i = 0; i < things; i++)
            db.EpisodeCompletions.Add(new EpisodeCompletion
            {
                Id = Guid.NewGuid(), ChildId = _child, EpisodeId = Shop.DayId, CreatedAt = DateTimeOffset.UtcNow,
            });
        await db.SaveChangesAsync();
    }

    [Fact]
    public void Every_thing_has_a_place_and_no_spot_holds_more_than_it_can()
    {
        var room = ShopPlaces.Room.Sum(r => r.Holds);
        for (var built = 0; built < room + 5; built++)
        {
            var placed = ShopPlaces.Arrange(built, []);
            Assert.Equal(Enumerable.Range(0, built), placed.Select(p => p.Thing));
            Assert.All(ShopPlaces.Room, r => Assert.True(placed.Count(p => p.Spot == r.Spot) <= r.Holds));
            // The cupboard is used only once the shop is full.
            Assert.Equal(Math.Max(0, built - room), placed.Count(p => p.Spot == ShopPlaces.Cupboard));
        }
    }

    [Fact]
    public void Only_spots_that_exist_and_things_the_learner_has_are_kept()
    {
        var placed = ShopPlaces.Arrange(2,
            [new(0, "roof"), new(1, "window"), new(1, "door"), new(2, "window"), new(-1, "window"), new(99, "door")]);
        Assert.Equal([new(0, "counter"), new(1, "window")], placed);
    }

    [Fact]
    public void A_thing_put_where_there_is_no_room_waits_in_the_cupboard()
    {
        var placed = ShopPlaces.Arrange(3, [new(0, "shelf"), new(1, "shelf"), new(2, "shelf")]);
        Assert.Equal(["shelf", "shelf", ShopPlaces.Cupboard], placed.Select(p => p.Spot));
    }

    [Fact]
    public async Task An_arrangement_is_kept_and_a_new_thing_joins_without_moving_the_others()
    {
        await Earn(3);
        await using (var db = TestSupport.Db(_database, _family))
            await ShopPlaces.SetAsync(db, _child, [new(0, "door"), new(1, ShopPlaces.Cupboard), new(2, "window")]);
        await Earn(1);

        await using (var db = TestSupport.Db(_database, _family))
            Assert.Equal(["door", ShopPlaces.Cupboard, "window", "counter"], (await ShopPlaces.GetAsync(db, _child))!.Select(p => p.Spot));

        // Moving again changes the same rows.
        await using (var db = TestSupport.Db(_database, _family))
            await ShopPlaces.SetAsync(db, _child, [new(0, "shelf"), new(1, "door"), new(2, "window"), new(3, "counter")]);
        await using (var db = TestSupport.Db(_database, _family))
        {
            Assert.Equal(["shelf", "door", "window", "counter"], (await ShopPlaces.GetAsync(db, _child))!.Select(p => p.Spot));
            Assert.Equal(4, await db.ShopPlacements.CountAsync());
        }
    }

    [Fact]
    public async Task Another_family_can_neither_read_nor_change_it()
    {
        await Earn(1);
        await using (var db = TestSupport.Db(_database, _family))
            await ShopPlaces.SetAsync(db, _child, [new(0, "door")]);

        await using (var other = TestSupport.Db(_database, _otherFamily))
        {
            Assert.Null(await ShopPlaces.GetAsync(other, _child));
            Assert.Null(await ShopPlaces.SetAsync(other, _child, [new(0, "window")]));
            Assert.Empty(await other.ShopPlacements.ToListAsync());
        }

        await using var mine = TestSupport.Db(_database, _family);
        Assert.Equal([new(0, "door")], await ShopPlaces.GetAsync(mine, _child));
    }
}
