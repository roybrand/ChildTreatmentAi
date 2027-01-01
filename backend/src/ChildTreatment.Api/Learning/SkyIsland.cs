using System.Text.Json;
using ChildTreatment.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Learning;

/// <summary>Something that stands on the learner's island: what it is, by its place in a list that the app draws, and where,
/// in thousandths of the island's width and height.</summary>
public sealed record IslandPiece(int Kind, int X, int Y);

/// <summary>
/// The island a learner builds in the sky, one piece after each flight. It holds numbers only. Nothing on it ever
/// fades or is taken away while the learner is not here. See docs/SKY_RIDERS.md.
/// </summary>
public static class SkyIsland
{
    public const int Most = 60;
    private const int Kinds = 64;
    private const int Full = 1000;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    public static bool IsFine(IReadOnlyList<IslandPiece>? pieces) =>
        pieces is { Count: <= Most } && pieces.All(p => p is { Kind: >= 0 and < Kinds, X: >= 0 and <= Full, Y: >= 0 and <= Full });

    /// <returns>Null when the learner is not one of this family's.</returns>
    public static async Task<IReadOnlyList<IslandPiece>?> GetAsync(AppDbContext db, Guid childId, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return null;
        var row = await db.Islands.FirstOrDefaultAsync(i => i.ChildId == childId, ct);
        return row is null ? [] : JsonSerializer.Deserialize<List<IslandPiece>>(row.Pieces, Json)!;
    }

    /// <returns>False when the learner is not one of this family's.</returns>
    public static async Task<bool> SetAsync(AppDbContext db, Guid childId, IReadOnlyList<IslandPiece> pieces, CancellationToken ct = default)
    {
        if (!await db.Children.AnyAsync(c => c.Id == childId, ct))
            return false;
        var row = await db.Islands.FirstOrDefaultAsync(i => i.ChildId == childId, ct);
        if (row is null)
            db.Islands.Add(row = new Island { Id = Guid.NewGuid(), ChildId = childId });
        row.Pieces = JsonSerializer.Serialize(pieces, Json);
        await db.SaveChangesAsync(ct);
        return true;
    }
}
