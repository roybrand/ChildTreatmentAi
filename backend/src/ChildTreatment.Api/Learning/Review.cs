using ChildTreatment.Api.Data;

namespace ChildTreatment.Api.Learning;

/// <summary>A sub-topic that is due to come back, a question or two at a time.</summary>
/// <param name="Stage">On how many different days the learner got a question of it on their own, up to the last stage.</param>
/// <param name="DueOn">The day it came due, in Israel.</param>
public sealed record ReviewDue(string SubtopicId, int Stage, DateOnly DueOn);

/// <summary>
/// Spaced review. A sub-topic the learner got on their own comes back a day later, then three days, then a
/// week, then two weeks, then a month. Each stage needs a question got on its own on a new day: ten right
/// answers in one sitting are one day, because retrieval helps memory when it is spread out. A review that did
/// not go well does not move the stage, and the sub-topic comes back after the same wait. Nothing here is a
/// score; it only decides what to offer.
/// </summary>
public static class Review
{
    /// <summary>Days to wait after the last practice, by stage. Past the last stage the wait stays a month.</summary>
    public static readonly int[] WaitDays = [1, 3, 7, 14, 30];

    /// <summary>At most this many come back at once, so review never becomes a list of chores.</summary>
    public const int MaxDue = 3;

    /// <summary>Questions in one review of a sub-topic.</summary>
    public const int Questions = 2;

    private static readonly TimeZoneInfo Israel = FindIsrael();

    /// <summary>
    /// The sub-topics due today, most overdue first. Only sub-topics in <paramref name="known"/> are returned,
    /// so a sub-topic removed from the curriculum, or a circle of words, never comes back.
    /// </summary>
    public static List<ReviewDue> Due(IEnumerable<PracticeRecord> records, DateTimeOffset now, Func<string, bool> known)
    {
        var today = Day(now);
        return records
            .Where(r => known(r.SubtopicId))
            .GroupBy(r => r.SubtopicId)
            .Select(group =>
            {
                var stage = Math.Min(group.Where(r => r.GotIt).Select(r => Day(r.CreatedAt)).Distinct().Count(), WaitDays.Length);
                if (stage == 0)
                    return null;
                // Counted from the last time it was practised at all: a review that did not go well waits again.
                var last = group.Max(r => Day(r.CreatedAt));
                var dueOn = last.AddDays(WaitDays[stage - 1]);
                return dueOn <= today ? new ReviewDue(group.Key, stage, dueOn) : null;
            })
            .OfType<ReviewDue>()
            .OrderBy(d => d.DueOn)
            .ThenBy(d => d.SubtopicId, StringComparer.Ordinal)
            .Take(MaxDue)
            .ToList();
    }

    /// <summary>The calendar day in Israel, where the learners live, so a day ends at their midnight.</summary>
    public static DateOnly Day(DateTimeOffset at) => DateOnly.FromDateTime(TimeZoneInfo.ConvertTime(at, Israel).DateTime);

    private static TimeZoneInfo FindIsrael()
    {
        foreach (var id in new[] { "Asia/Jerusalem", "Israel Standard Time" })
        {
            try
            {
                return TimeZoneInfo.FindSystemTimeZoneById(id);
            }
            catch (TimeZoneNotFoundException)
            {
            }
            catch (InvalidTimeZoneException)
            {
            }
        }
        // Without time-zone data, Israel standard time; a day then ends an hour off in summer.
        return TimeZoneInfo.CreateCustomTimeZone("Israel", TimeSpan.FromHours(2), "Israel", "Israel");
    }
}
