using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class ShopStoriesTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly IReadOnlyList<ShopProduct> Products = [new("💄", "שפתון"), new("💅", "לק")];

    private static int[] In(string text) => [.. Regex.Matches(text, "[0-9]+").Select(m => int.Parse(m.Value))];

    private static int Result(ShopStory s) => s.Kind == "groups" ? s.Numbers[0] * s.Numbers[1] : s.Numbers[0] - s.Numbers[1];

    [Theory]
    [InlineData(Shop.StoryGroups, "groups")]
    [InlineData(Shop.StoryLeft, "left")]
    public void A_story_day_tells_one_story_with_small_numbers(string id, string kind)
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var day = Shop.MakeStory(Curriculum, LessonWorld.Default, Products, id, new Random(seed))!;
            Assert.Equal(Shop.CustomersInADay, day.Customers.Count);
            Assert.Null(day.Surprise);
            Assert.Equal(day.Customers.Count, day.Customers.Select(c => c.Question.Id).Distinct().Count());
            // The same words every time: only the numbers and the thing change.
            Assert.Single(day.Customers.Select(c => Regex.Replace(c.Says, "[0-9]+|💄|💅", "#")).Distinct());
            foreach (var c in day.Customers)
            {
                var story = c.Story!;
                Assert.Equal(kind, story.Kind);
                Assert.Equal(3, story.Lines.Count);
                Assert.Equal(c.Says, string.Join(' ', story.Lines));
                Assert.All(story.Lines, l => Assert.True(l.Split(' ').Length <= 6, l));
                // What is told, what is moved and what is written are the same numbers, and give the checked answer.
                Assert.Equal(story.Numbers, In(c.Says));
                Assert.Equal(story.Numbers, In(story.Math));
                Assert.Equal(c.Question.Math, story.Math);
                Assert.All(story.Numbers, n => Assert.InRange(n, 2, 12));
                Assert.InRange(Result(story), 1, 20);
                var check = Curriculum.Check(c.Question.Id, Result(story).ToString())!;
                Assert.True(check.Same, c.Says);
                Assert.Null(check.Hint);
                Assert.Contains(Result(story).ToString(), c.Question.Options!);
            }
        }
    }

    [Fact]
    public void A_scene_on_an_ordinary_request_matches_what_was_asked()
    {
        var seen = new HashSet<string>();
        for (var seed = 0; seed < 400; seed++)
        {
            var days = new[]
            {
                Shop.MakeTopic(Curriculum, LessonWorld.Default, Products, "g3-times", new Random(seed))!,
                Shop.Make(Curriculum, LessonWorld.Default, Products, 3, new Random(seed), surprises: true),
                Shop.Make(Curriculum, LessonWorld.Default, Products, 4, new Random(seed)),
            };
            foreach (var c in days.SelectMany(d => d.Customers).Where(c => c.Story is not null))
            {
                seen.Add(c.Kind);
                Assert.InRange(Result(c.Story!), 4, 24);
                Assert.Equal(In(c.Says).Order(), c.Story!.Numbers.Order());
                Assert.Equal(c.Story.Numbers, In(string.Join(' ', c.Story.Lines)));
                Assert.True(Curriculum.Check(c.Question.Id, Result(c.Story).ToString())!.Same, c.Says);
            }
        }
        Assert.Superset(new HashSet<string> { "buy", "tm-buy", "tm-shelves", "tm-packs", "party-tables" }, seen);
    }

    [Fact]
    public void A_mistake_in_a_small_question_is_answered_about_what_can_be_seen()
    {
        var day = Shop.MakeStory(Curriculum, LessonWorld.Default, Products, Shop.StoryLeft, new Random(3))!;
        var c = day.Customers.First(c => c.Story!.Numbers[0] != 2 * c.Story.Numbers[1]);
        Assert.Contains("בהתחלה", Curriculum.Check(c.Question.Id, c.Story!.Numbers[0].ToString())!.Hint);
    }

    [Fact]
    public void Stories_are_offered_in_every_class_and_only_known_small_questions_are_checked()
    {
        for (var grade = Shop.FirstGrade; grade <= Shop.LastGrade; grade++)
            Assert.Equal([Shop.StoryGroups, Shop.StoryLeft], Shop.TopicsFor(Curriculum, grade).Stories!.Select(t => t.Id));
        Assert.Null(Shop.TeamTopicsFor(Curriculum, 7).Stories);
        Assert.Null(Shop.MakeStory(Curriculum, LessonWorld.Default, Products, "g3-times", new Random(1)));
        Assert.NotNull(Curriculum.Check("g3-times:5:s", "4"));
        Assert.Null(Curriculum.Check("g3-division:5:s", "4"));
        Assert.Null(Curriculum.Check("g3-times:5:x", "4"));
    }
}
