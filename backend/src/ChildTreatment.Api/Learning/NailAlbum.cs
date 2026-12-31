using System.Text.Json;
using ChildTreatment.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Learning;

/// <summary>A gem on a nail: which one, and where, in hundredths of the nail's width and length.</summary>
public sealed record NailGem(int Kind, int X, int Y);

/// <summary>One nail. Every value is a place in a list that the app draws; -1 for a colour is a bare nail.</summary>
public sealed record NailPaint(int Color, int Finish, int Pattern, IReadOnlyList<NailGem>? Gems);

/// <summary>A finished set of nails, as the learner made it: choices only, never a picture and never words.</summary>
public sealed record NailDesign(int Shape, int Skin, int Backdrop, IReadOnlyList<NailPaint> Nails);

/// <summary>
/// The learner's album: what they made in the studio. It has no marks and no count to reach. Only numbers from
/// short lists are kept, so nothing personal can be written in it.
/// </summary>
public static class NailAlbum
{
    public const int Nails = 5;
    public const int MostGems = 12;

    /// <summary>How many the album holds. The oldest leaves when there is no more room.</summary>
    public const int Most = 60;

    // Room for the app to add to its lists without a change here.
    private const int MostChoices = 64;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    public static bool IsFine(NailDesign? d) =>
        d is { Nails: { Count: Nails } nails }
        && Choice(d.Shape) && Choice(d.Skin) && Choice(d.Backdrop)
        && nails.All(n => n is not null
            && n.Color is >= -1 and < MostChoices && Choice(n.Finish) && Choice(n.Pattern)
            && (n.Gems is null || (n.Gems.Count <= MostGems
                && n.Gems.All(g => g is not null && Choice(g.Kind) && g.X is >= 0 and <= 100 && g.Y is >= 0 and <= 100))));

    private static bool Choice(int value) => value is >= 0 and < MostChoices;

    /// <returns>The album, the newest first. Null when the learner is not one of this family's.</returns>
    public static async Task<IReadOnlyList<NailDesign>?> GetAsync(AppDbContext db, Guid childId, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return null;
        var rows = await db.NailLooks.Where(l => l.ChildId == childId).OrderByDescending(l => l.CreatedAt).Take(Most).ToListAsync(ct);
        return [.. rows.Select(r => JsonSerializer.Deserialize<NailDesign>(r.Design, Json)!)];
    }

    /// <returns>False when the learner is not one of this family's.</returns>
    public static async Task<bool> AddAsync(
        AppDbContext db, Guid childId, NailDesign design, DateTimeOffset now, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return false;
        var old = await db.NailLooks.Where(l => l.ChildId == childId).OrderByDescending(l => l.CreatedAt).Skip(Most - 1).ToListAsync(ct);
        db.NailLooks.RemoveRange(old);
        db.NailLooks.Add(new NailLook
        {
            Id = Guid.NewGuid(), ChildId = childId, Design = JsonSerializer.Serialize(design, Json), CreatedAt = now,
        });
        await db.SaveChangesAsync(ct);
        return true;
    }
}
