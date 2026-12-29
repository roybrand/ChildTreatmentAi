using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class GapProbeTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static readonly IReadOnlySet<string> Nothing = new HashSet<string>();

    private static IEnumerable<Subtopic> Subtopics =>
        Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics);

    /// <summary>A learner who has exactly the skills they are not missing. Runs a probe to its end.</summary>
    private static ProbeStep Run(string target, ISet<string> missing, IReadOnlySet<string>? steady = null)
    {
        var answers = new List<ProbeAnswer>();
        for (var guard = 0; guard < 100; guard++)
        {
            var step = GapProbe.Next(Curriculum, target, steady ?? Nothing, answers);
            if (step.Done)
                return step;
            answers.Add(new ProbeAnswer(step.Ask!, !missing.Contains(step.Ask!)));
        }
        throw new Exception("The probe did not end.");
    }

    [Fact]
    public void Every_requirement_exists_and_builds_on_the_same_grade_or_an_earlier_one()
    {
        foreach (var subtopic in Subtopics)
        {
            Assert.DoesNotContain(subtopic.Id, subtopic.Requires ?? []);
            foreach (var required in subtopic.Requires ?? [])
            {
                Assert.NotNull(Curriculum.Find(required));
                Assert.True(Curriculum.GradeOf(required) <= Curriculum.GradeOf(subtopic.Id), $"{subtopic.Id} requires {required}");
            }
        }
    }

    [Fact]
    public void The_requirements_have_no_cycle()
    {
        bool Reaches(string from, string to, HashSet<string> seen)
        {
            foreach (var next in Curriculum.Requires(from))
                if (next == to || (seen.Add(next) && Reaches(next, to, seen)))
                    return true;
            return false;
        }

        foreach (var subtopic in Subtopics.Where(s => s.Requires is { Count: > 0 }))
            Assert.False(Reaches(subtopic.Id, subtopic.Id, []), subtopic.Id);
    }

    [Fact]
    public void Every_chain_of_requirements_ends_in_a_skill_that_has_questions()
    {
        // A learner can always be taken back to something they can be asked about.
        foreach (var subtopic in Subtopics.Where(s => s.Requires is { Count: > 0 } && s.Generator is not null))
            Assert.NotEmpty(GapProbe.Effective(Curriculum, subtopic.Id));
    }

    [Fact]
    public void A_learner_who_has_everything_is_asked_twice_on_each_requirement_and_gets_an_empty_path()
    {
        var step = Run("g6-ratio-share", new HashSet<string>());

        Assert.Empty(step.Path);
        var direct = GapProbe.Effective(Curriculum, "g6-ratio-share");
        Assert.Equal(direct.Count * GapProbe.QuestionsPerSkill, step.Asked);
        Assert.Equal(direct.OrderBy(x => x), step.Held.OrderBy(x => x));
    }

    [Fact]
    public void The_probe_goes_back_only_where_an_answer_did_not_hold_and_names_the_earliest_skill_first()
    {
        var missing = new HashSet<string> { "g3-times", "g3-division", "g5-fractions-equal" };
        var step = Run("g6-ratio-share", missing);

        // Comparing fractions held, so it is not on the path; the rest is in the order to learn it.
        Assert.Equal(["g3-times", "g3-division", "g5-fractions-equal"], step.Path);
        Assert.Contains("g4-fraction-compare", step.Held);
        Assert.True(step.Asked <= GapProbe.MaxQuestions);
    }

    [Fact]
    public void A_skill_that_holds_is_not_probed_beneath_it()
    {
        // Equal fractions holds, so nothing under it is asked, even though the learner is missing times tables.
        var step = Run("g6-fractions-equal", new HashSet<string> { "g3-times" });

        Assert.Empty(step.Path);
        Assert.Equal(["g5-fractions-equal"], step.Held);
        Assert.Equal(GapProbe.QuestionsPerSkill, step.Asked);
    }

    [Fact]
    public void A_skill_the_learner_practised_steadily_is_not_asked_again()
    {
        var step = Run("g6-ratio-share", new HashSet<string>(), steady: new HashSet<string> { "g5-fractions-equal", "g3-division" });

        Assert.Equal(0, step.Asked);
        Assert.Empty(step.Path);
        Assert.Equal(2, step.Held.Count);
    }

    [Fact]
    public void A_requirement_with_no_questions_is_walked_through_to_what_it_builds_on()
    {
        // B has no questions yet, so a skill that builds on B is walked back to what B builds on.
        var folder = Path.Combine(Path.GetTempPath(), "gap-probe-" + Guid.NewGuid());
        Directory.CreateDirectory(folder);
        try
        {
            File.WriteAllText(Path.Combine(folder, "test.json"), """
                { "subject": "mathematics", "country": "IL",
                  "source": { "title": "t", "publisher": "p", "url": "u", "read_on": "d" },
                  "grades": [ { "grade": 5, "name": "ה", "hours": 0, "topics": [ { "id": "t", "domain": "number", "round": 1, "hours": 0,
                    "title": "t", "title_en": "t", "subtopics": [
                      { "id": "a", "title": "a", "title_en": "a", "generator": "times-table" },
                      { "id": "b", "title": "b", "title_en": "b", "generator": null, "requires": ["a"] },
                      { "id": "c", "title": "c", "title_en": "c", "generator": "times-table", "requires": ["b"] } ] } ] } ] }
                """);
            var small = new Curriculum(folder);

            Assert.Equal(["a"], GapProbe.Effective(small, "c"));
            Assert.Equal("a", GapProbe.Next(small, "c", Nothing, []).Ask);
        }
        finally
        {
            Directory.Delete(folder, true);
        }
    }

    [Fact]
    public void A_probe_is_never_longer_than_its_limit_even_for_a_learner_missing_everything()
    {
        var everything = Subtopics.Select(s => s.Id).ToHashSet();
        foreach (var target in Subtopics.Where(s => s.Generator is not null).Select(s => s.Id))
        {
            var step = Run(target, everything);
            Assert.True(step.Asked <= GapProbe.MaxQuestions, target);
            Assert.Equal(step.Path.Count, step.Path.Distinct().Count());
            // The path never includes the sub-topic being learned: it leads up to it.
            Assert.DoesNotContain(target, step.Path);
        }
    }

    [Fact]
    public void A_path_lists_what_a_skill_builds_on_before_the_skill()
    {
        var everything = Subtopics.Select(s => s.Id).ToHashSet();
        foreach (var target in Subtopics.Where(s => s.Generator is not null).Select(s => s.Id))
        {
            var path = Run(target, everything).Path;
            for (var i = 0; i < path.Count; i++)
                foreach (var later in path.Skip(i + 1))
                    Assert.DoesNotContain(later, Curriculum.Requires(path[i]));
        }
    }

    [Fact]
    public void The_same_answers_always_give_the_same_next_step()
    {
        var answers = new List<ProbeAnswer> { new("g5-fractions-equal", false), new("g5-fractions-equal", true) };
        Assert.Equal(GapProbe.Next(Curriculum, "g6-ratio-share", Nothing, answers),
            GapProbe.Next(Curriculum, "g6-ratio-share", Nothing, answers));
    }

    [Fact]
    public void A_miss_gets_a_second_question_before_the_skill_is_called_not_held()
    {
        var step = GapProbe.Next(Curriculum, "g6-ratio-share", Nothing, [new ProbeAnswer("g5-fractions-equal", false)]);

        Assert.Equal("g5-fractions-equal", step.Ask);
    }

    [Fact]
    public void The_foundation_questions_are_exact_by_an_independent_check()
    {
        for (var seed = 0; seed < 300; seed++)
        {
            var q = QuestionBank.Make("add-subtract", seed);
            var n = System.Text.RegularExpressions.Regex.Matches(q.Ask.Math!, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(q.Ask.Math!.Contains('+') ? n[0] + n[1] : n[0] - n[1], (int)q.Answer.Numerator);

            q = QuestionBank.Make("times-table", seed);
            n = System.Text.RegularExpressions.Regex.Matches(q.Ask.Math!, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(n[0] * n[1], (int)q.Answer.Numerator);

            q = QuestionBank.Make("division-facts", seed);
            n = System.Text.RegularExpressions.Regex.Matches(q.Ask.Math!, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(0, n[0] % n[1]);
            Assert.Equal(n[0] / n[1], (int)q.Answer.Numerator);

            q = QuestionBank.Make("multiply-digits", seed);
            n = System.Text.RegularExpressions.Regex.Matches(q.Ask.Math!, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(n[0] * n[1], (int)q.Answer.Numerator);

            // The bigger fraction is the one the answer points at, checked by cross multiplication.
            q = QuestionBank.Make("compare-fractions", seed);
            var parts = q.Choices!.Select(c => c.Split('/').Select(int.Parse).ToArray()).ToList();
            var first = parts[0][0] * parts[1][1] > parts[1][0] * parts[0][1];
            Assert.Equal(first ? 0 : 1, (int)q.Answer.Numerator);
            Assert.NotEqual(parts[0][0] * parts[1][1], parts[1][0] * parts[0][1]);

            // Adding or subtracting fractions: the answer is the exact result, never below zero.
            q = QuestionBank.Make("fraction-add-subtract", seed);
            var f = System.Text.RegularExpressions.Regex.Matches(q.Ask.Math!, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            var expected = q.Ask.Math!.Contains('+')
                ? new Rational(f[0] * f[3] + f[2] * f[1], f[1] * f[3])
                : new Rational(f[0] * f[3] - f[2] * f[1], f[1] * f[3]);
            Assert.Equal(expected, q.Answer);
            Assert.True(q.Answer.Numerator.Sign > 0);

            // A fraction of an amount: the groups are equal, and the answer is the groups that went.
            q = QuestionBank.Make("fraction-of-amount", seed);
            var g = System.Text.RegularExpressions.Regex.Matches(q.Ask.Text, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(0, g[0] % g[1]);
            Assert.Equal(g[2] * (g[0] / g[1]), (int)q.Answer.Numerator);
        }
    }
}
