using System.Text.RegularExpressions;
using ChildTreatment.Api.Learning;

namespace ChildTreatment.Api.Tests;

public class MoreQuestionsTests
{
    private static readonly Curriculum Curriculum =
        new(Path.Combine(Path.GetDirectoryName(TestSupport.PromptsRoot)!, "curriculum"));

    private static IEnumerable<Subtopic> Subtopics => Curriculum.Files.SelectMany(f => f.Grades).SelectMany(g => g.Topics).SelectMany(t => t.Subtopics);

    public static IEnumerable<object[]> Kinds() =>
        MoreQuestions.Subtopics.SelectMany(s => Enumerable.Range(0, MoreQuestions.Count(s)).Select(k => new object[] { s, k }));

    [Fact]
    public void Every_subtopic_has_several_kinds_of_question_and_every_kind_has_a_place()
    {
        Assert.Empty(MoreQuestions.Subtopics.Except(Subtopics.Select(s => s.Id)));
        Assert.All(Subtopics, s => Assert.True(MoreQuestions.Count(s.Id) + (s.Generator == MoreQuestions.Only ? 0 : 1) >= 2, s.Id));
    }

    [Theory]
    [MemberData(nameof(Kinds))]
    public void A_question_is_explained_step_by_step_and_its_sums_are_right(string subtopic, int kind)
    {
        for (var seed = 0; seed < 160; seed++)
        {
            var q = MoreQuestions.Make(subtopic, kind, seed, easy: seed % 2 == 1);
            var where = $"{subtopic} {kind} {seed}: {q.Ask.Text} {q.Ask.Math}";
            Assert.False(string.IsNullOrWhiteSpace(q.Ask.Text), where);
            Assert.True(q.Steps.Count >= 2, where);
            Assert.All(q.Steps, s => Assert.False(string.IsNullOrWhiteSpace(s.Text), where));
            Assert.True(Rational.TryParse(q.Answer.ToString(), out var parsed) && parsed.Equals(q.Answer), where);
            Assert.All(q.Steps.Append(q.Ask), s => Assert.DoesNotMatch(@"\{|\}|NaN|--|−−|  \+", s.Text + s.Math));

            // A hint is for a wrong answer, and it says something.
            Assert.All(q.Slips ?? [], s => Assert.False(s.Wrong.Equals(q.Answer) || string.IsNullOrWhiteSpace(s.Hint), where));
            if (q.Choices is { } choices)
            {
                Assert.InRange(choices.Count, 2, 3);
                Assert.Equal(choices.Count, choices.Distinct().Count());
                Assert.InRange((int)(q.Answer.Numerator / q.Answer.Denominator), 0, choices.Count - 1);
                Assert.Equal(choices.Count - 1, q.Slips!.Count);
            }
            else if (q.Writing is not null)
                Assert.NotEmpty(q.Writing.Fits);
            else if (q.Steps.Any(s => s.Math is not null))
            {
                // The last sum arrives at the answer.
                var answer = q.Answer.ToString().Replace("-", "−");
                var decimals = q.Answer.Denominator == 1 ? answer : ((decimal)q.Answer.Numerator / (decimal)q.Answer.Denominator).ToString("0.###", System.Globalization.CultureInfo.InvariantCulture).Replace("-", "−");
                var told = string.Join("\n", q.Steps.Select(s => s.Text + " " + s.Math));
                Assert.True(new[] { answer, decimals }.Any(a => Regex.IsMatch(told, $@"(?<![\d.]){Regex.Escape(a)}(?![\d])")), $"{where} => {answer}");
            }

            foreach (var line in q.Steps.Select(s => s.Math).OfType<string>().SelectMany(m => m.Split('\n')))
                HelpTests.Right(line.Replace('/', ':'));
        }
    }

    [Theory]
    [MemberData(nameof(Kinds))]
    public void A_question_is_made_again_from_its_id_checked_and_explained(string subtopic, int kind)
    {
        var all = Curriculum.Find(subtopic)!.Generator == MoreQuestions.Only;
        for (var turn = 0; turn < 12; turn++)
        {
            var easy = turn % 2 == 1;
            var (handed, made) = all
                ? Curriculum.Make(subtopic, MoreQuestions.SeedFor(subtopic, 1000 + 37 * turn, kind), easy: easy)!.Value
                : Curriculum.Make(subtopic, 1000 + 37 * turn, easy: easy, kind: kind)!.Value;
            Assert.True(Curriculum.Check(handed.Id, made.Writing?.Fits[0] ?? made.Answer.ToString())!.Same, handed.Id);
            Assert.False(Curriculum.Check(handed.Id, made.Answer.Equals(new Rational(0, 1)) ? "1" : "0")!.Same, handed.Id);
            var help = Curriculum.Help(handed.Id, new Random(turn))!;
            Assert.Equal(made.Ask, help.Ask);
            Assert.NotNull(Curriculum.Check(help.Similar.Id, "0"));
            // Another example, solved step by step, and it is the same kind.
            Assert.True(help.More!.Count >= 3, handed.Id);
        }
    }

    [Fact]
    public void A_set_for_practice_has_different_kinds_and_opens_with_the_plain_one()
    {
        foreach (var subtopic in Subtopics)
        {
            var set = Curriculum.Questions(subtopic.Id, 5, new Random(3), mixed: true)!;
            Assert.Equal(5, set.Count);
            var kinds = MoreQuestions.Count(subtopic.Id) + (subtopic.Generator == MoreQuestions.Only ? 0 : 1);
            if (subtopic.Generator == MoreQuestions.Only)
                continue;
            Assert.Equal(2, set[0].Id.TrimEnd('e').Split(':').Length);
            Assert.True(set.Select(q => q.Id.Split(':') is [_, _, var k] ? k : "").Distinct().Count() >= Math.Min(5, kinds) - 1, subtopic.Id);
        }
    }

    [Theory]
    [InlineData("g5-data-mean:12:k99")]
    [InlineData("g5-data-mean:12:k-1")]
    [InlineData("g5-data-mean:12:k")]
    [InlineData("nowhere:12:k0")]
    public void An_id_that_was_not_handed_out_is_refused(string id)
    {
        Assert.Null(Curriculum.Check(id, "1"));
        Assert.Null(Curriculum.Help(id, new Random(1)));
    }

    [Fact]
    public void Each_word_stands_in_its_own_sentence_and_once_in_its_group()
    {
        foreach (var (group, words) in MoreQuestions.WordGroups)
        {
            Assert.InRange(words.Length, 8, 12);
            Assert.Equal(words.Length, words.Select(w => w.En).Distinct().Count());
            Assert.Equal(words.Length, words.Select(w => w.He).Distinct().Count());
            Assert.All(words, w => Assert.Equal(2, w.Sentence.Split("___").Length));
            // The sentence does not give its word away.
            Assert.All(words, w => Assert.DoesNotMatch($@"(?i)\b{w.En}\b", w.Sentence));
            Assert.NotNull(Curriculum.Find(group));
        }
    }

    [Fact]
    public void A_text_holds_what_its_answers_quote_and_its_questions_come_together()
    {
        foreach (var (id, texts) in MoreQuestions.Texts)
        {
            foreach (var text in texts)
            {
                Assert.Equal(MoreQuestions.QuestionsPerText, text.Questions.Length);
                foreach (var question in text.Questions)
                {
                    var parts = question.Split(" >> ");
                    Assert.True(parts.Length == 4, question);
                    Assert.True(text.Text.Contains(parts[2]), question);
                }
            }
            for (var seed = 0; seed < 10; seed++)
            {
                var set = Curriculum.Questions(id, 5, new Random(seed), mixed: true)!;
                Assert.Single(set.Select(q => q.Math!.Split("\n\n")[0]).Distinct());
                Assert.Equal(5, set.Select(q => q.Math).Distinct().Count());
                // Help is another question on the same text.
                var help = Curriculum.Help(set[0].Id, new Random(seed))!;
                Assert.Equal(set[0].Math!.Split("\n\n")[0], help.Similar.Math!.Split("\n\n")[0]);
                Assert.NotEqual(set[0].Math, help.Similar.Math);
            }
        }
    }

    [Fact]
    public void A_talk_holds_what_its_answers_quote_and_its_words_are_sent_to_be_heard()
    {
        foreach (var (id, talks) in MoreQuestions.Talks)
        {
            foreach (var talk in talks)
            {
                Assert.Equal(MoreQuestions.QuestionsPerText, talk.Questions.Length);
                Assert.DoesNotMatch(@"\d", talk.Text);
                // Two who speak, and one of them is a woman the app knows, so that their voices differ.
                var people = Regex.Matches(talk.Text, "^([A-Z][a-z]+): ", RegexOptions.Multiline).Select(m => m.Groups[1].Value).Distinct().ToList();
                Assert.True(people.Count is 0 or 2, talk.Text);
                if (people.Count == 2)
                    Assert.Single(people.Intersect(["Anna", "Ruth", "Emma", "Lily", "Maya"]));
                Assert.All(talk.Questions, q => Assert.True(q.Split(" >> ") is [_, _, var quote, _] && talk.Text.Contains(quote), q));
            }
            for (var seed = 0; seed < 10; seed++)
            {
                var set = Curriculum.Questions(id, 5, new Random(seed), mixed: true)!;
                Assert.Single(set.Select(q => q.Heard).Distinct());
                Assert.Equal(5, set.Select(q => q.Math).Distinct().Count());
                // What is said is not written in the question, and help brings another question on the same talk.
                Assert.All(set, q => Assert.DoesNotContain(q.Heard!.Split('\n')[0], q.Text + q.Math));
                var help = Curriculum.Help(set[0].Id, new Random(seed))!;
                Assert.Equal(set[0].Heard, help.Heard);
                Assert.Equal(set[0].Heard, help.Similar.Heard);
                Assert.NotEqual(set[0].Math, help.Similar.Math);
            }
        }
    }

    [Fact]
    public void A_sentence_that_is_heard_fits_one_answer_and_is_not_written_before_it()
    {
        var all = MoreQuestions.Subtopics.Where(s => s.EndsWith("-listen-sentences", StringComparison.Ordinal)).ToList();
        Assert.Equal(6, all.Count);
        foreach (var id in all)
        {
            for (var seed = 0; seed < 400; seed++)
            {
                var q = MoreQuestions.Make(id, null, seed, easy: false);
                Assert.NotNull(q.Heard);
                Assert.DoesNotMatch(@"\d", q.Heard);
                Assert.DoesNotContain(q.Heard!, q.Ask.Text + q.Ask.Math);
                Assert.Equal(q.Heard, q.Steps[0].Math);
                // A word that is missing from the sentence is the one that is said.
                if (q.Ask.Math is { } gap)
                    Assert.Equal(q.Heard, gap.Replace("___", q.Choices![(int)q.Answer.Numerator]));
                // No hint says the answer.
                Assert.All(q.Slips!, s => Assert.DoesNotContain($"\u2066{q.Choices![(int)q.Answer.Numerator]}\u2069", s.Hint));
            }
            Assert.True(Enumerable.Range(0, 400).Select(s => MoreQuestions.Make(id, null, s, false).Heard).Distinct().Count() >= 50, id);
        }
    }

    [Fact]
    public void What_is_written_can_be_put_together_from_its_pieces_and_every_way_that_fits_is_taken()
    {
        foreach (var id in MoreQuestions.Subtopics.Where(s => s.Contains("-write-")))
        {
            for (var seed = 0; seed < 300; seed++)
            {
                var (handed, made) = Curriculum.Make(id, seed)!.Value;
                if (made.Writing is not { } writing)
                    continue;
                Assert.Null(handed.Options);
                Assert.Null(handed.Choices);
                var words = writing.Task.Kind == "words";
                string[] Parts(string text) => words ? text.ToLowerInvariant().Replace(".", "").Replace(",", "").Replace("?", "").Split(' ') : [.. text.Select(c => $"{c}")];
                var pieces = writing.Task.Pieces.SelectMany(Parts).ToList();
                foreach (var fit in writing.Fits)
                {
                    Assert.True(Curriculum.Check(handed.Id, fit)!.Same, fit);
                    Assert.True(Curriculum.Check(handed.Id, $" {fit.ToUpperInvariant()} ")!.Same, fit);
                    var left = pieces.ToList();
                    Assert.All(Parts(fit), p => Assert.True(left.Remove(p), $"{fit}: {p}"));
                }
                // The pieces are not handed out in order, the question does not hold the answer, and a part of it is met with how far it fits.
                Assert.NotEqual(writing.Fits[0], string.Join(words ? " " : "", writing.Task.Pieces));
                Assert.DoesNotMatch($@"(?<!\w){Regex.Escape(writing.Fits[0])}(?!\w)", $"{handed.Text} {handed.Math} {handed.Write!.Before}");
                if (words)
                    Assert.True(writing.Task.Pieces.Count > writing.Fits[0].Split(' ').Length, writing.Fits[0]);
                var part = words ? writing.Fits[0].Split(' ')[0] : writing.Fits[0][..2];
                var check = Curriculum.Check(handed.Id, part)!;
                Assert.False(check.Same);
                Assert.Contains("עד כאן מתאים", check.Hint);
                Assert.Null(Curriculum.Check(handed.Id, "")!.Hint);
            }
        }
    }

    [Theory]
    [InlineData("I have big a dog.", "I have")]
    [InlineData("I have a dog big.", "I have a")]
    [InlineData("Have I a big dog.", "אות גדולה")]
    [InlineData("I have a big dog has", "מיותרות")]
    public void A_sentence_that_does_not_fit_yet_is_met_with_how_far_it_fits(string given, string said)
    {
        var writing = new Writing(new WriteTask("words", []), ["I have a big dog."]);
        Assert.False(writing.Same(given));
        Assert.Contains(said, writing.Hint(given));
        Assert.DoesNotContain("big dog", writing.Hint(given)!.Replace(given, ""));
    }

    [Theory]
    [InlineData("it rained while we were cooking")]
    [InlineData("we will stay home if it rains")]
    [InlineData("please open the window")]
    [InlineData("she stayed home because she was ill")]
    [InlineData("because she was ill she stayed home")]
    public void The_other_order_of_a_sentence_fits_too(string other)
    {
        var all = Enumerable.Range(4, 6).SelectMany(g => Enumerable.Range(0, 800).Select(s => MoreQuestions.Make($"en{g}-write-sentences", 0, s, false)));
        Assert.Contains(all, q => q.Writing!.Same(other));
    }

    [Fact]
    public void A_message_is_written_in_order_and_ends_whole()
    {
        foreach (var (id, messages) in MoreQuestions.Messages)
        {
            Assert.All(messages, m => Assert.Equal(MoreQuestions.QuestionsPerText, m.Lines.Length));
            for (var seed = 0; seed < 10; seed++)
            {
                var set = Curriculum.Questions(id, 5, new Random(seed), mixed: true)!;
                Assert.Equal(Enumerable.Range(1, 5), set.Select(q => q.Write!.Before!.Split('\n').Length));
                for (var i = 1; i < 5; i++)
                    Assert.Equal(set[i - 1].Write!.Before + "\n" + Curriculum.Check(set[i - 1].Id, "")!.Answer, set[i].Write!.Before);
            }
        }
    }

    [Theory]
    [InlineData(7, "seven")]
    [InlineData(13, "thirteen")]
    [InlineData(30, "thirty")]
    [InlineData(47, "forty-seven")]
    [InlineData(350, "three hundred and fifty")]
    public void A_number_is_said_in_words(int number, string said) => Assert.Equal(said, MoreQuestions.InWords(number));
}
