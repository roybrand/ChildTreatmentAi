using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class MethodTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static IEnumerable<(string Subtopic, string Generator)> MathSubtopics() =>
        Curriculum.File.Grades.SelectMany(g => g.Topics).SelectMany(t => t.Subtopics)
            .Where(s => s.Generator is not null and not MoreQuestions.Only).Select(s => (s.Id, s.Generator!));

    [Fact]
    public void Every_kind_of_question_solved_in_more_than_one_step_has_a_method_to_tick()
    {
        foreach (var (subtopic, generator) in MathSubtopics())
        {
            var (handed, made) = Curriculum.Make(subtopic, 1)!.Value;
            if (made.Steps.Count >= 2)
                Assert.True(handed.Method is { Count: >= 2 }, $"{generator} has {made.Steps.Count} steps and no method");
        }
    }

    [Fact]
    public void Every_method_belongs_to_a_generator_and_its_questions_carry_it()
    {
        Assert.All(MethodBank.Generators, g => Assert.Contains(g, QuestionBank.Generators));
        foreach (var (subtopic, generator) in MathSubtopics().Where(s => MethodBank.For(s.Generator) is not null))
            Assert.All(Curriculum.Questions(subtopic, 3, new Random(3))!, q => Assert.Equal(MethodBank.For(generator), q.Method));
    }

    [Fact]
    public void A_method_shows_the_way_without_numbers_of_the_question()
    {
        // 100 (percent, centimetres in a metre) and 180 (degrees) are part of a method, not of a question.
        foreach (var generator in MethodBank.Generators)
        {
            foreach (var line in MethodBank.For(generator)!)
                Assert.False(Regex.IsMatch(line.Replace("100", "").Replace("180", ""), "[0-9]"), $"{generator}: {line}");
        }
    }
}
