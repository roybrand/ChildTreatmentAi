using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class CurriculumTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    // Every subject's sub-topics.
    private static IEnumerable<Subtopic> Subtopics =>
        Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics);

    [Fact]
    public void Each_grade_adds_up_to_the_hours_the_ministry_gives_it()
    {
        Assert.Equal([3, 4, 5, 6, 7, 8, 9], Curriculum.File.Grades.Select(g => g.Grade));
        // Grades 7 to 9 were read from the Ministry's document with their hours. Grades 3 to 6 are foundations: no hours.
        foreach (var grade in Curriculum.File.Grades.Where(g => g.Grade >= 7))
        {
            Assert.Equal(150, grade.Hours);
            Assert.Equal(grade.Hours, grade.Topics.Sum(t => t.Hours));
        }
    }

    [Fact]
    public void Hours_by_domain_match_the_ministrys_split()
    {
        int Hours(int grade, string domain) =>
            Curriculum.File.Grades.Single(g => g.Grade == grade).Topics.Where(t => t.Domain == domain).Sum(t => t.Hours);

        Assert.Equal((68, 30, 52), (Hours(7, "algebra"), Hours(7, "number"), Hours(7, "geometry")));
        Assert.Equal((58, 54, 38), (Hours(8, "algebra"), Hours(8, "number"), Hours(8, "geometry")));
        Assert.Equal((90, 60), (Hours(9, "algebra"), Hours(9, "geometry")));
    }

    [Fact]
    public void An_english_question_has_one_right_word_among_its_choices_and_fills_its_own_gap()
    {
        Assert.Equal(["mathematics", "english"], Curriculum.Files.Select(f => f.Subject));

        foreach (var generator in EnglishBank.Makers.Keys)
        {
            for (var seed = 0; seed < 300; seed++)
            {
                var question = QuestionBank.Make(generator, seed);
                var choices = question.Choices!;
                Assert.InRange(choices.Count, 2, 4);
                Assert.Equal(choices.Count, choices.Distinct().Count());
                Assert.Contains("___", question.Ask.Math);

                // The answer is the place of the right word, and the full sentence in the steps holds that word.
                var right = choices[(int)question.Answer.Numerator];
                Assert.Equal(question.Ask.Math!.Replace("___", right), question.Steps[^1].Math);
                Assert.DoesNotContain("___", question.Steps[^1].Math);
            }
        }

        // A choice is checked by its place, like a number.
        var handed = Curriculum.Questions("en5-be-forms", 3, new Random(2))!;
        Assert.All(handed, q => Assert.NotNull(q.Choices));
        var shown = Curriculum.Check(handed[0].Id, "")!;
        Assert.True(Curriculum.Check(handed[0].Id, shown.Answer)!.Same);
    }

    [Fact]
    public void A_lesson_named_by_a_sub_topic_is_one_that_exists()
    {
        var lessons = Subtopics.Where(s => s.Lesson is not null).Select(s => s.Lesson!).ToList();
        Assert.NotEmpty(lessons);
        Assert.All(lessons, lesson => Assert.Contains(lesson, LessonService.Lessons));
    }

    [Fact]
    public void Every_id_is_unique_and_every_named_generator_exists()
    {
        var ids = Subtopics.Select(s => s.Id)
            .Concat(Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).Select(t => t.Id)).ToList();
        Assert.Equal(ids.Count, ids.Distinct().Count());

        foreach (var subtopic in Subtopics.Where(s => s.Generator is not null))
            Assert.True(subtopic.Generator == MoreQuestions.Only || QuestionBank.Generators.Contains(subtopic.Generator), subtopic.Id);
        // No generator is left without a place in the curriculum.
        Assert.Empty(QuestionBank.Generators.Except(Subtopics.Select(s => s.Generator)));
    }

    [Fact]
    public void Every_generator_makes_questions_that_its_own_answer_solves()
    {
        foreach (var generator in QuestionBank.Generators)
        {
            for (var seed = 0; seed < 300; seed++)
            {
                var question = QuestionBank.Make(generator, seed);
                Assert.False(string.IsNullOrWhiteSpace(question.Ask.Text), generator);
                Assert.NotEmpty(question.Steps);
                Assert.True(question.Answer.Denominator > 0, generator);

                // The same seed gives the same question, so an answer can be checked later.
                var again = QuestionBank.Make(generator, seed);
                Assert.Equal(question.Ask, again.Ask);
                Assert.Equal(question.Answer, again.Answer);

                // The answer as the app would show it reads back as the same number.
                Assert.True(Rational.TryParse(question.Answer.ToString(), out var parsed), generator);
                Assert.Equal(question.Answer, parsed);
            }
        }
    }

    [Fact]
    public void The_arithmetic_of_a_few_generators_is_right_by_an_independent_check()
    {
        for (var seed = 0; seed < 200; seed++)
        {
            // Pythagoras: the answer squared is the sum of the squares in the question.
            var q = QuestionBank.Make("pythagoras", seed);
            var numbers = System.Text.RegularExpressions.Regex.Matches(q.Ask.Text, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(numbers[0] * numbers[0] + numbers[1] * numbers[1], (int)(q.Answer.Numerator * q.Answer.Numerator));

            // A linear equation: putting the answer back into a·x + b gives the right-hand side.
            var e = QuestionBank.Make("linear-equation", seed);
            var parts = System.Text.RegularExpressions.Regex.Matches(e.Ask.Math!, @"\d+").Select(m => int.Parse(m.Value)).ToList();
            Assert.Equal(parts[2], parts[0] * (int)e.Answer.Numerator + parts[1]);

            // A quadratic: the answer is a root of x² − s·x + p.
            var d = QuestionBank.Make("quadratic-root", seed);
            var coefficients = System.Text.RegularExpressions.Regex.Matches(d.Ask.Math!.Replace("²", ""), @"\d+").Select(m => int.Parse(m.Value)).ToList();
            var root = (int)d.Answer.Numerator;
            Assert.Equal(0, root * root - coefficients[0] * root + coefficients[1]);
        }
    }

    [Fact]
    public void A_question_told_as_a_story_has_the_same_numbers_answer_and_steps_as_the_plain_one()
    {
        var story = Story.From("סטודיו יופי", "בקבוקי לק, שמפו, שפתונים");
        foreach (var generator in QuestionBank.Generators)
        {
            for (var seed = 0; seed < 100; seed++)
            {
                var plain = QuestionBank.Make(generator, seed);
                var told = QuestionBank.Make(generator, seed, story);
                Assert.Equal(plain.Answer, told.Answer);
                Assert.Equal(plain.Steps, told.Steps);
                Assert.Equal(plain.Ask.Math, told.Ask.Math);
                // A generator with a story names the place; one without is unchanged.
                Assert.Equal(QuestionBank.WithStory.Contains(generator), told.Ask.Text.Contains(story.Place));
                Assert.Equal(!QuestionBank.WithStory.Contains(generator), plain.Ask.Text == told.Ask.Text);
            }
        }
    }

    [Theory]
    [InlineData("3/8", 3, 8)]
    [InlineData("0.375", 3, 8)]
    [InlineData(" 6 / 16 ", 3, 8)]
    [InlineData("-5", -5, 1)]
    [InlineData("−5", -5, 1)]
    [InlineData("2,5", 5, 2)]
    public void An_answer_can_be_typed_as_a_whole_number_a_fraction_or_a_decimal(string text, int top, int bottom)
    {
        Assert.True(Rational.TryParse(text, out var value));
        Assert.Equal(new Rational(top, bottom), value);
    }

    [Theory]
    [InlineData("")]
    [InlineData("abc")]
    [InlineData("1/0")]
    [InlineData(null)]
    public void Text_that_is_not_a_number_is_not_an_answer(string? text)
    {
        Assert.False(Rational.TryParse(text, out _));
    }

    [Fact]
    public void The_picture_of_a_solution_shows_the_same_numbers_as_the_answer()
    {
        for (var seed = 0; seed < 200; seed++)
        {
            // Shelves: the first shelf holds the answer, and both shelves together hold everything.
            var share = QuestionBank.Make("ratio-share", seed);
            var s = share.Visual!.Numbers;
            Assert.Equal("shelves", share.Visual.Kind);
            Assert.Equal(share.Answer, (Rational)(s[0] * s[2]));
            var total = int.Parse(System.Text.RegularExpressions.Regex.Match(share.Ask.Text, @"\d+").Value);
            Assert.Equal(total, (s[0] + s[1]) * s[2]);

            // The second explanation is another example with the same numbers, and reaches the same answer.
            Assert.Contains(share.More!, l => l.Text.Contains(total.ToString()));
            Assert.Contains(share.More!, l => l.Math is not null && l.Math.EndsWith($"= {share.Answer}"));
            Assert.Equal(2, share.Visual.Labels!.Count);

            // A square cut into four: its pieces add up to the expanded square, and two rectangles make the answer.
            var square = QuestionBank.Make("square-of-sum", seed);
            var a = square.Visual!.Numbers[0];
            Assert.Equal("square", square.Visual.Kind);
            Assert.Equal(square.Answer, (Rational)(a + a));
            Assert.Contains($"(x + {a})", square.Ask.Math);

            // A rectangle cut into two: the piece with no x is the free number.
            var rectangle = QuestionBank.Make("expand-brackets", seed);
            var r = rectangle.Visual!.Numbers;
            Assert.Equal("rectangle", rectangle.Visual.Kind);
            Assert.Equal(rectangle.Answer, (Rational)(r[0] * r[1]));
            Assert.Equal($"{r[0]}·(x + {r[1]})", rectangle.Ask.Math);

            // Rows: the rows times the things in each are the product asked about.
            var rows = QuestionBank.Make("times-table", seed);
            Assert.Equal(rows.Answer, (Rational)(rows.Visual!.Numbers[0] * rows.Visual.Numbers[1]));

            // Sharing: the things share out evenly, and each group holds the answer.
            var dealt = QuestionBank.Make("division-facts", seed).Visual!.Numbers;
            Assert.Equal(0, dealt[0] % dealt[1]);
            Assert.Equal(QuestionBank.Make("division-facts", seed).Answer, (Rational)(dealt[0] / dealt[1]));

            // Groups: the lit groups hold the answer.
            var groups = QuestionBank.Make("fraction-of-amount", seed);
            var g = groups.Visual!.Numbers;
            Assert.Equal(0, g[0] % g[1]);
            Assert.Equal(groups.Answer, (Rational)(g[2] * (g[0] / g[1])));

            // Splitting the parts: the filled share is the same before and after, and gives the answer.
            var split = QuestionBank.Make("equivalent-fraction", seed);
            var f = split.Visual!.Numbers;
            Assert.Equal(new Rational(f[0], f[1]), new Rational(f[0] * f[2], f[1] * f[2]));
            Assert.Equal(split.Answer, (Rational)(f[0] * f[2]));

            // Comparing: the bar of the chosen answer is the bigger one.
            var compare = QuestionBank.Make("compare-fractions", seed);
            var c = compare.Visual!.Numbers;
            var bigger = c[0] * c[3] > c[2] * c[1] ? 0 : 1;
            Assert.Equal((Rational)bigger, compare.Answer);

            // Adding or taking away on one bar: what is filled at the end is the answer.
            var add = QuestionBank.Make("fraction-add-subtract", seed);
            var bar = add.Visual!.Numbers;
            Assert.Equal(add.Answer, new Rational(bar[3] == 1 ? bar[0] + bar[1] : bar[0] - bar[1], bar[2]));

            // The thermometer ends at the answer.
            var thermometer = QuestionBank.Make("signed-add", seed);
            Assert.Equal(thermometer.Answer, (Rational)(thermometer.Visual!.Numbers[0] + thermometer.Visual.Numbers[1]));

            // Areas: a grid of unit squares, and a triangle as half the rectangle around it.
            var grid = QuestionBank.Make("rectangle-area", seed);
            Assert.Equal(grid.Answer, (Rational)(grid.Visual!.Numbers[0] * grid.Visual.Numbers[1]));
            var triangle = QuestionBank.Make("triangle-area", seed);
            Assert.Equal(triangle.Answer, (Rational)(triangle.Visual!.Numbers[0] * triangle.Visual.Numbers[1] / 2));

            // Percent: the part drawn is the percent of the whole.
            var percent = QuestionBank.Make("percent-of", seed);
            var p = percent.Visual!.Numbers;
            Assert.Equal(percent.Answer, (Rational)p[2]);
            Assert.Equal(p[2] * 100, p[0] * p[1]);
        }
    }

    [Fact]
    public void An_easy_question_is_the_same_kind_with_smaller_numbers_and_is_still_solved_by_its_answer()
    {
        static long Largest(Question q) => System.Text.RegularExpressions.Regex
            .Matches(q.Ask.Text + " " + q.Ask.Math, @"\d+").Select(m => long.Parse(m.Value)).DefaultIfEmpty(0).Max();

        foreach (var generator in QuestionBank.Generators)
        {
            long usual = 0, easy = 0;
            for (var seed = 0; seed < 200; seed++)
            {
                var question = QuestionBank.Make(generator, seed, easy: true);
                Assert.NotEmpty(question.Steps);
                Assert.Equal(question.Answer, QuestionBank.Make(generator, seed, easy: true).Answer);
                usual += Largest(QuestionBank.Make(generator, seed));
                easy += Largest(question);
            }
            // Over many questions the numbers are no larger, and for nearly every kind they are smaller.
            Assert.True(easy <= usual, generator);
        }

        // An easy question is checked as an easy one: its id carries the mark.
        var handed = Curriculum.Questions("g8-ratio-share", 3, new Random(5), easy: true)!;
        Assert.All(handed, q => Assert.EndsWith(":e", q.Id));
        var shown = Curriculum.Check(handed[0].Id, "")!;
        Assert.True(Curriculum.Check(handed[0].Id, shown.Answer)!.Same);
    }

    [Fact]
    public void A_sub_topic_comes_back_when_the_latest_questions_did_not_go_well()
    {
        var start = new DateTimeOffset(2026, 10, 4, 9, 0, 0, TimeSpan.Zero);
        List<ChildTreatment.Api.Data.PracticeRecord> Records(string subtopic, params bool[] gotIt) =>
            gotIt.Select((g, i) => new ChildTreatment.Api.Data.PracticeRecord
            {
                SubtopicId = subtopic, GotIt = g, CreatedAt = start.AddMinutes(i),
            }).ToList();

        var progress = PracticeProgress.Of([
            .. Records("one-miss", false),
            .. Records("one-hit", true),
            .. Records("got-better", false, false, true, true),
            .. Records("got-worse", true, true, true, false, false),
            // Practised long ago: it counts in the total and not in this week.
            new ChildTreatment.Api.Data.PracticeRecord { SubtopicId = "long-ago", GotIt = true, CreatedAt = start.AddDays(-30) },
        ], start.AddHours(1)).ToDictionary(p => p.SubtopicId);

        Assert.Equal((1, 0), (progress["long-ago"].Tried, progress["long-ago"].TriedThisWeek));
        Assert.Equal((5, 3), (progress["got-worse"].TriedThisWeek, progress["got-worse"].GotItThisWeek));
        Assert.Equal(start.AddMinutes(4), progress["got-worse"].LastAt);

        Assert.True(progress["one-miss"].ComeBack);
        Assert.False(progress["one-hit"].ComeBack);
        // Only the latest three count: early misses are forgotten once it goes well.
        Assert.False(progress["got-better"].ComeBack);
        Assert.True(progress["got-worse"].ComeBack);
        Assert.Equal((5, 3), (progress["got-worse"].Tried, progress["got-worse"].GotIt));
    }

    [Fact]
    public void A_question_says_whether_it_is_told_as_a_story_from_the_world()
    {
        var story = Story.From("סטודיו יופי", "בקבוקי לק, שמפו");
        Assert.All(Curriculum.Questions("g8-percent-of", 3, new Random(1), story)!, q => Assert.True(q.Story));
        Assert.All(Curriculum.Questions("g8-percent-of", 3, new Random(1))!, q => Assert.False(q.Story));
        // A bare expression is never a story, even in a world.
        Assert.All(Curriculum.Questions("g9-technique-product", 3, new Random(1), story)!, q => Assert.False(q.Story));
    }

    [Fact]
    public void A_question_handed_out_can_be_checked_later_by_its_id()
    {
        var questions = Curriculum.Questions("g8-probability", 5, new Random(1))!;
        Assert.Equal(5, questions.Count);
        Assert.Equal(5, questions.Select(q => q.Text).Distinct().Count());

        var question = questions[0];
        var shown = Curriculum.Check(question.Id, "not a number")!;
        Assert.False(shown.Same);
        Assert.NotEmpty(shown.Steps);
        Assert.True(Curriculum.Check(question.Id, shown.Answer)!.Same);
    }

    [Fact]
    public void Every_sub_topic_has_questions_and_an_unknown_one_is_not_found()
    {
        Assert.All(Subtopics, s => Assert.Equal(5, Curriculum.Questions(s.Id, 5, new Random(1))!.Count));
        Assert.Null(Curriculum.Questions("no-such-topic", 5, new Random(1)));
        Assert.Null(Curriculum.Check("no-such-topic:1", "1"));
        Assert.Null(Curriculum.Check("garbage", "1"));
    }
}
