using System.Text.Json;
using ChildTreatment.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Learning;

/// <summary>
/// A card the learner made in the arena: a shirt with a number, a ball, a stadium, and a frame. Every value is a
/// place in a list that the app draws, but <paramref name="Number"/>, which is written on the shirt.
/// </summary>
public sealed record SportDesign(
    int Sport, int Shirt, int Trim, int Pattern, int Number, int Ball, int Panels, int Magic, int Stadium, int Frame);

/// <summary>The learner's cards, kept like the nails in <see cref="NailAlbum"/>: numbers only, and no names.</summary>
public static class SportAlbum
{
    /// <summary>How many the album holds. The oldest leaves when there is no more room.</summary>
    public const int Most = 60;

    private const int MostChoices = 64;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    public static bool IsFine(SportDesign? d) =>
        d is { Number: >= 0 and <= 99 }
        && new[] { d.Sport, d.Shirt, d.Trim, d.Pattern, d.Ball, d.Panels, d.Magic, d.Stadium, d.Frame }
            .All(v => v is >= 0 and < MostChoices);

    /// <returns>The cards, the newest first. Null when the learner is not one of this family's.</returns>
    public static async Task<IReadOnlyList<SportDesign>?> GetAsync(AppDbContext db, Guid childId, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return null;
        var rows = await db.SportCards.Where(l => l.ChildId == childId).OrderByDescending(l => l.CreatedAt).Take(Most).ToListAsync(ct);
        return [.. rows.Select(r => JsonSerializer.Deserialize<SportDesign>(r.Design, Json)!)];
    }

    /// <returns>False when the learner is not one of this family's.</returns>
    public static async Task<bool> AddAsync(
        AppDbContext db, Guid childId, SportDesign design, DateTimeOffset now, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return false;
        db.SportCards.RemoveRange(await db.SportCards.Where(l => l.ChildId == childId)
            .OrderByDescending(l => l.CreatedAt).Skip(Most - 1).ToListAsync(ct));
        db.SportCards.Add(new SportCard
        {
            Id = Guid.NewGuid(), ChildId = childId, Design = JsonSerializer.Serialize(design, Json), CreatedAt = now,
        });
        await db.SaveChangesAsync(ct);
        return true;
    }
}
