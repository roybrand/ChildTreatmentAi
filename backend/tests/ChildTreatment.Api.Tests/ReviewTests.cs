using ChildTreatment.Api.Data;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class ReviewTests
{
    // Noon in Israel on 2026-12-01, which is 10:00 UTC in winter.
    private static readonly DateTimeOffset Start = new(2026, 12, 1, 10, 0, 0, TimeSpan.Zero);

    private static PracticeRecord At(string subtopic, int day, bool gotIt, int hour = 0) => new()
    {
        Id = Guid.NewGuid(),
        SubtopicId = subtopic,
        GotIt = gotIt,
        CreatedAt = Start.AddDays(day).AddHours(hour),
    };

    private static List<string> DueOn(IEnumerable<PracticeRecord> records, int day) =>
        Review.Due(records, Start.AddDays(day), _ => true).Select(d => d.SubtopicId).ToList();

    [Fact]
    public void A_sub_topic_got_on_one_day_comes_back_the_next_day_and_not_before()
    {
        PracticeRecord[] records = [At("a", 0, true), At("a", 0, true, 1), At("a", 0, false, 2)];
        Assert.Empty(DueOn(records, 0));
        Assert.Equal(["a"], DueOn(records, 1));
        Assert.Equal(1, Review.Due(records, Start.AddDays(1), _ => true)[0].Stage);
    }

    [Fact]
    public void Each_new_day_it_is_got_waits_longer_one_three_seven_fourteen_then_thirty_days()
    {
        // Got on days 0, 1, 4, 11, 25 and 55: each the first day it was due.
        var days = new List<int>();
        var records = new List<PracticeRecord>();
        var day = 0;
        foreach (var wait in Review.WaitDays.Append(30))
        {
            records.Add(At("a", day, true));
            days.Add(day);
            Assert.Empty(DueOn(records, day + wait - 1));
            Assert.Equal(["a"], DueOn(records, day + wait));
            day += wait;
        }
        Assert.Equal([0, 1, 4, 11, 25, 55], days);
    }

    [Fact]
    public void Many_right_answers_in_one_sitting_count_as_one_day()
    {
        var records = Enumerable.Range(0, 10).Select(i => At("a", 0, true, i % 5)).ToList();
        Assert.Equal(1, Review.Due(records, Start.AddDays(1), _ => true).Single().Stage);
    }

    [Fact]
    public void A_review_that_did_not_go_well_keeps_the_stage_and_waits_the_same_again()
    {
        PracticeRecord[] records = [At("a", 0, true), At("a", 1, true), At("a", 4, false)];
        // Stage two waits three days, counted from the review on day 4.
        Assert.Empty(DueOn(records, 6));
        var due = Review.Due(records, Start.AddDays(7), _ => true).Single();
        Assert.Equal(2, due.Stage);
    }

    [Fact]
    public void Never_got_on_their_own_is_not_review_and_at_most_three_come_back_most_overdue_first()
    {
        PracticeRecord[] records =
        [
            At("never", 0, false),
            At("d", 3, true), At("c", 2, true), At("b", 1, true), At("a", 0, true),
        ];
        Assert.Equal(["a", "b", "c"], DueOn(records, 10));
    }

    [Fact]
    public void Unknown_sub_topics_never_come_back()
    {
        PracticeRecord[] records = [At("gone", 0, true), At("en-words-1", 0, true), At("kept", 0, true)];
        var due = Review.Due(records, Start.AddDays(5), id => id == "kept");
        Assert.Equal(["kept"], due.Select(d => d.SubtopicId));
    }

    [Fact]
    public void A_day_ends_at_midnight_in_israel()
    {
        // 23:30 UTC on 2026-12-01 is already 01:30 on 2026-12-02 in Israel.
        Assert.Equal(new DateOnly(2026, 12, 2), Review.Day(new DateTimeOffset(2026, 12, 1, 23, 30, 0, TimeSpan.Zero)));
        Assert.Equal(new DateOnly(2026, 12, 1), Review.Day(new DateTimeOffset(2026, 12, 1, 21, 30, 0, TimeSpan.Zero)));
    }
}
