using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class SupportsTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    [Fact]
    public void Supports_are_kept_by_name_in_a_fixed_order_and_unknown_names_are_refused()
    {
        Assert.Equal("read-aloud,calm", Supports.Join(["calm", "read-aloud"]));
        Assert.Equal([Supports.ReadAloud, Supports.Calm], Supports.Parse("calm,read-aloud"));
        Assert.Equal("", Supports.Join([]));
        Assert.Null(Supports.Join(["dyslexia"]));
        // A name a later version removed is dropped when read, never shown.
        Assert.Equal([Supports.Calm], Supports.Parse("calm,old-thing"));
        Assert.Empty(Supports.Parse(null));
    }

    [Fact]
    public void No_support_is_named_for_a_condition()
    {
        string[] labels = ["dyslexia", "dyscalculia", "adhd", "autism", "dysgraphia", "anxiety"];
        Assert.All(Supports.All, s => Assert.DoesNotContain(labels, l => s.Contains(l)));
    }

    [Fact]
    public void Every_numeric_question_offers_three_different_answers_and_exactly_one_is_right()
    {
        var subtopics = Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics)
            .Where(s => s.Generator is not null).Select(s => s.Id).Distinct();
        foreach (var subtopic in subtopics)
        {
            foreach (var question in Curriculum.Questions(subtopic, 10, new Random(7), easy: false)!
                         .Concat(Curriculum.Questions(subtopic, 10, new Random(8), easy: true)!))
            {
                // What is chosen from sentences, or written, has no numbers to offer.
                if (question.Choices is not null || question.Write is not null)
                {
                    Assert.Null(question.Options);
                    continue;
                }
                var options = question.Options!;
                Assert.Equal(AnswerOptions.Count, options.Count);
                Assert.Equal(options.Count, options.Distinct().Count());
                Assert.Single(options, o => Curriculum.Check(question.Id, o)!.Same);
            }
        }
    }

    [Fact]
    public void A_positive_answer_is_never_offered_beside_zero_or_a_negative()
    {
        Assert.All(AnswerOptions.Around(1, 3), o => Assert.True(int.Parse(o) >= 1));
        Assert.All(AnswerOptions.Around(new Rational(1, 4), 3), o => Assert.DoesNotContain("-", o));
        Assert.Contains("-3", AnswerOptions.Around(-3, 1));
    }
}
