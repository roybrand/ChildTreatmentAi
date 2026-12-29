using ChildTreatment.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Learning;

/// <summary>Where one of the things the learner earned stands in the shop.</summary>
/// <param name="Thing">Which thing, from 0, in the order they were earned.</param>
/// <param name="Spot">One of <see cref="ShopPlaces.Room"/>, or <see cref="ShopPlaces.Cupboard"/>.</param>
public sealed record PlacedThing(int Thing, string Spot);

/// <summary>
/// The learner arranges the shop with the things that finished days and episodes brought. Nothing is bought:
/// the money in the till has no part in it, so it never turns into a score. Nothing is lost either: a thing
/// with no room in the shop waits in the cupboard.
/// </summary>
public static class ShopPlaces
{
    public const string Cupboard = "cupboard";

    /// <summary>The spots and how many things each holds, in the order new things fill them. The shelf holds
    /// few, so it keeps room for what the customers ask for. The app draws the same numbers.</summary>
    public static readonly IReadOnlyList<(string Spot, int Holds)> Room =
        [("counter", 4), ("window", 3), ("door", 3), ("shelf", 2)];

    /// <summary>
    /// A place for every thing the learner has. What was asked for is kept where the thing and the spot exist
    /// and there is room; a thing asked for where there is no room goes to the cupboard. A thing nobody placed
    /// yet takes the first free spot, so a new one is seen before it is given a place.
    /// </summary>
    public static IReadOnlyList<PlacedThing> Arrange(int built, IEnumerable<PlacedThing> asked)
    {
        var free = Room.ToDictionary(r => r.Spot, r => r.Holds);
        var spots = new string?[Math.Max(0, built)];
        foreach (var (thing, spot) in asked)
        {
            if (thing < 0 || thing >= spots.Length || spots[thing] is not null || (spot != Cupboard && !free.ContainsKey(spot)))
                continue;
            spots[thing] = spot != Cupboard && free[spot]-- > 0 ? spot : Cupboard;
        }
        for (var i = 0; i < spots.Length; i++)
        {
            if (spots[i] is not null)
                continue;
            spots[i] = Room.Select(r => r.Spot).FirstOrDefault(s => free[s] > 0) ?? Cupboard;
            if (spots[i] != Cupboard)
                free[spots[i]!]--;
        }
        return [.. spots.Select((spot, thing) => new PlacedThing(thing, spot!))];
    }

    /// <returns>Null when the learner is not one of this family's.</returns>
    public static async Task<IReadOnlyList<PlacedThing>?> GetAsync(AppDbContext db, Guid childId, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return null;
        var stored = await db.ShopPlacements.Where(p => p.ChildId == childId).OrderBy(p => p.Thing).ToListAsync(ct);
        return Arrange(await BuiltAsync(db, childId, ct), stored.Select(p => new PlacedThing(p.Thing, p.Spot)));
    }

    /// <summary>Keeps the arrangement asked for, as far as it is possible, and returns what was kept.</summary>
    /// <returns>Null when the learner is not one of this family's.</returns>
    public static async Task<IReadOnlyList<PlacedThing>?> SetAsync(
        AppDbContext db, Guid childId, IReadOnlyList<PlacedThing> asked, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return null;
        var arranged = Arrange(await BuiltAsync(db, childId, ct), asked);
        // Every thing is written down, so putting one away never makes another move by itself.
        var stored = await db.ShopPlacements.Where(p => p.ChildId == childId).ToDictionaryAsync(p => p.Thing, ct);
        foreach (var (thing, spot) in arranged)
        {
            if (stored.TryGetValue(thing, out var row))
                row.Spot = spot;
            else
                db.ShopPlacements.Add(new ShopPlacement { Id = Guid.NewGuid(), ChildId = childId, Thing = thing, Spot = spot });
        }
        await db.SaveChangesAsync(ct);
        return arranged;
    }

    private static Task<int> BuiltAsync(AppDbContext db, Guid childId, CancellationToken ct) =>
        db.EpisodeCompletions.CountAsync(e => e.ChildId == childId, ct);
}
