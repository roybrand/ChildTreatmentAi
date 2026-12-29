using ChildTreatment.Api.Data;
using ChildTreatment.Api.Learning;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Tests;

public class EpisodeTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly Story World = Story.From("סטודיו יופי", "בקבוקי לק, שמפו, שפתונים");

    [Fact]
    public void Every_step_is_checked_by_code_and_its_right_answer_is_among_the_choices()
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var episode = Episodes.Make(Curriculum, World, new Random(seed));
            Assert.Equal(Episodes.BigOrder, episode.Id);
            Assert.Equal(["balance", "towers", "notebook"], episode.Steps.Select(s => s.Kind));

            foreach (var step in episode.Steps)
            {
                // The question is one the curriculum can check, and it is an easy one.
                Assert.StartsWith(step.SubtopicId + ":", step.Question.Id);
                Assert.EndsWith(":e", step.Question.Id);
                var shown = Curriculum.Check(step.Question.Id, "")!;
                Assert.True(Curriculum.Check(step.Question.Id, shown.Answer)!.Same);

                if (step.Answers is { } answers)
                {
                    Assert.Equal(3, answers.Count);
                    Assert.Equal(3, answers.Distinct().Count());
                    Assert.Contains(shown.Answer, answers);
                    Assert.All(answers, a => Assert.True(int.Parse(a) >= 1));
                    Assert.Single(answers, a => Curriculum.Check(step.Question.Id, a)!.Same);
                }
            }
        }
    }

    [Fact]
    public void The_balance_holds_the_equation_and_fits_a_phone()
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var step = Episodes.Make(Curriculum, World, new Random(seed)).Steps[0];
            var game = step.Question.Game!;
            Assert.Equal("balance", game.Kind);
            var (a, b, c) = (game.Numbers[0], game.Numbers[1], game.Numbers[2]);
            var x = int.Parse(Curriculum.Check(step.Question.Id, "")!.Answer);

            // Both pans weigh the same: a boxes of x and b single things against c single things.
            Assert.Equal(c, a * x + b);
            Assert.InRange(a, 2, 9);
            Assert.True(b >= 1);
            Assert.True(c <= Episodes.MostOnAPan);
            // What the person says names the same numbers as the pans.
            Assert.Contains($"{a} קופסאות", step.Say);
            Assert.Contains($"ועוד {Episodes.Units(b)},", step.Say);
            Assert.Contains($"מול {Episodes.Units(c)}.", step.Say);
            // One is "יחידה אחת", never "1 יחידות".
            Assert.DoesNotMatch(@"(?<!\d)1 יחידות", step.Say);
        }
    }

    [Fact]
    public void Levelling_the_towers_reaches_the_mean_and_they_are_not_level_at_the_start()
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var step = Episodes.Make(Curriculum, World, new Random(seed)).Steps[1];
            var heights = step.Question.Game!.Numbers;
            Assert.Equal("towers", step.Question.Game.Kind);
            Assert.InRange(heights.Count, 3, 5);
            Assert.All(heights, h => Assert.InRange(h, 1, Episodes.TallestTower));
            Assert.True(heights.Distinct().Count() > 1);

            // The level height, which is what the app sends when the towers are even, is the right answer,
            // and it is also among the numbers the learner can choose at any time.
            Assert.Equal(0, heights.Sum() % heights.Count);
            var level = heights.Sum() / heights.Count;
            Assert.True(Curriculum.Check(step.Question.Id, level.ToString())!.Same);
            Assert.Contains(level.ToString(), step.Answers!);
            Assert.Contains(World.Place, step.Say);
        }
    }

    [Fact]
    public void The_notebook_asks_a_new_equation_in_the_form_used_in_class()
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var episode = Episodes.Make(Curriculum, World, new Random(seed));
            var balance = Curriculum.Check(episode.Steps[0].Question.Id, "")!.Answer;
            var notebook = episode.Steps[2].Question;
            Assert.NotEqual(balance, Curriculum.Check(notebook.Id, "")!.Answer);
            Assert.Matches(@"^\d+·x \+ \d+ = \d+$", notebook.Math);
            // Written as in class, with no story.
            Assert.DoesNotContain(World.Place, notebook.Text);
        }
    }

    [Fact]
    public void The_episode_is_about_a_thing_of_the_world_and_the_towers_ask_plainly_for_the_mean()
    {
        var item = new EpisodeItem("💄", "שפתון");
        for (var seed = 0; seed < 100; seed++)
        {
            var episode = Episodes.Make(Curriculum, World, new Random(seed), item);
            Assert.Equal(item, episode.Item);
            Assert.Contains("של שפתון", episode.Intro);
            Assert.Contains("של שפתון", episode.Steps[0].Say);

            // The towers say what was counted each day, with the numbers, and ask for the mean in words.
            var towers = episode.Steps[1];
            Assert.Contains("של שפתון", towers.Say);
            Assert.Contains(string.Join(", ", towers.Question.Game!.Numbers), towers.Say);
            Assert.Contains("בממוצע", towers.Say);
        }
    }

    [Fact]
    public void The_thing_comes_from_the_heart_of_the_guide_only_when_the_guide_belongs_to_the_world()
    {
        var world = LessonWorld.Default with { Decor = "💅✨" };
        var guide = WorldGuide.Default;
        var heart = guide.Words.Where(w => w.Circle == 1).Select(w => (w.Emoji, w.He)).ToHashSet();

        for (var seed = 0; seed < 50; seed++)
        {
            var chosen = Episodes.ItemFor(guide, guideFits: true, world, new Random(seed));
            Assert.Contains((chosen.Emoji, chosen.Name), heart);
        }

        // A guide written for another world is not used: the world's own first symbol is, with no name.
        Assert.Equal(new EpisodeItem("💅", ""), Episodes.ItemFor(guide, guideFits: false, world, new Random(1)));
        Assert.Equal(new EpisodeItem("💅", ""), Episodes.ItemFor(null, guideFits: false, world, new Random(1)));

        // With no name, the sentences leave it out instead of saying "of a product".
        var nameless = Episodes.Make(Curriculum, World, new Random(1), new EpisodeItem("💅", ""));
        Assert.DoesNotContain(" של ", nameless.Intro + nameless.Steps[0].Say + nameless.Steps[1].Say);
        Assert.Contains("הגיעה הזמנה גדולה!", nameless.Intro);
    }

    [Fact]
    public void An_episode_without_a_world_is_still_told()
    {
        var episode = Episodes.Make(Curriculum, null, new Random(1));
        Assert.Contains("הסטודיו", episode.Title);
        Assert.Equal(3, episode.Steps.Count);
    }

    [Fact]
    public async Task A_family_counts_only_its_own_finished_episodes()
    {
        var database = Guid.NewGuid().ToString();
        var (familyA, familyB) = (Guid.NewGuid(), Guid.NewGuid());
        var child = Guid.NewGuid();

        foreach (var family in new[] { familyA, familyB })
        {
            await using var db = TestSupport.Db(database, family);
            db.EpisodeCompletions.Add(new EpisodeCompletion
            {
                Id = Guid.NewGuid(), ChildId = child, EpisodeId = Episodes.BigOrder, CreatedAt = DateTimeOffset.UtcNow,
            });
            await db.SaveChangesAsync();
        }

        await using var asA = TestSupport.Db(database, familyA);
        Assert.Equal(1, await asA.EpisodeCompletions.CountAsync(e => e.ChildId == child));
    }
}
