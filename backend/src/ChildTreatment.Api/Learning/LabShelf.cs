using System.Text.Json;
using ChildTreatment.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Learning;

/// <summary>
/// Something the learner mixed in the lab: what it is, the two colours that were mixed, and what was sprinkled on
/// top. Every value is a place in a list that the app draws.
/// </summary>
public sealed record LabMix(int Kind, int First, int Second, int Topping);

/// <summary>The learner's shelf in the lab, kept like the nails in <see cref="NailAlbum"/>: numbers only, and no names.</summary>
public static class LabShelf
{
    /// <summary>How many the shelf holds. The oldest leaves when there is no more room.</summary>
    public const int Most = 60;

    private const int MostChoices = 64;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    public static bool IsFine(LabMix? m) =>
        m is not null && new[] { m.Kind, m.First, m.Second, m.Topping }.All(v => v is >= 0 and < MostChoices);

    /// <returns>What was made, the newest first. Null when the learner is not one of this family's.</returns>
    public static async Task<IReadOnlyList<LabMix>?> GetAsync(AppDbContext db, Guid childId, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return null;
        var rows = await db.LabCreations.Where(l => l.ChildId == childId).OrderByDescending(l => l.CreatedAt).Take(Most).ToListAsync(ct);
        return [.. rows.Select(r => JsonSerializer.Deserialize<LabMix>(r.Mix, Json)!)];
    }

    /// <returns>False when the learner is not one of this family's.</returns>
    public static async Task<bool> AddAsync(
        AppDbContext db, Guid childId, LabMix mix, DateTimeOffset now, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return false;
        db.LabCreations.RemoveRange(await db.LabCreations.Where(l => l.ChildId == childId)
            .OrderByDescending(l => l.CreatedAt).Skip(Most - 1).ToListAsync(ct));
        db.LabCreations.Add(new LabCreation
        {
            Id = Guid.NewGuid(), ChildId = childId, Mix = JsonSerializer.Serialize(mix, Json), CreatedAt = now,
        });
        await db.SaveChangesAsync(ct);
        return true;
    }
}
