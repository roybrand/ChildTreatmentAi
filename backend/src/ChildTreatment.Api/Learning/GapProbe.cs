namespace ChildTreatment.Api.Learning;

/// <summary>How one probe question went. A question the learner was not sure about counts as a miss.</summary>
public sealed record ProbeAnswer(string SubtopicId, bool GotIt);

/// <summary>
/// Where the probe stands. While it is not done, <see cref="Ask"/> is the sub-topic to ask the next question on.
/// When it is done, <see cref="Path"/> is where to start and <see cref="Held"/> is what the learner already has.
/// </summary>
/// <param name="Path">Sub-topics that did not hold, earliest first, so the first one is where to start.
/// The target itself is not in it: the path leads up to it.</param>
/// <param name="Held">Sub-topics the learner showed they have, or has practised steadily before.</param>
/// <param name="Asked">How many probe questions were answered so far.</param>
public sealed record ProbeStep(string? Ask, IReadOnlyList<string> Path, IReadOnlyList<string> Held, int Asked)
{
    public bool Done => Ask is null;
}

/// <summary>
/// Finds where a learner's understanding stopped. Starting from a sub-topic they find hard, it asks a
/// couple of questions on each sub-topic that one builds on, and goes deeper only where the answers did not hold.
/// It remembers nothing: the answers so far are all it needs, so the same answers always give the same next step.
/// </summary>
/// <remarks>
/// The learner is never shown a verdict on a single question. What comes out is a path, and what they already have.
/// </remarks>
public static class GapProbe
{
    /// <summary>Questions asked on each sub-topic. Both must be got on their own for it to hold. A sub-topic that
    /// does not hold says nothing about the learner: it is only the place where practice will start.</summary>
    public const int QuestionsPerSkill = 2;

    /// <summary>The most questions in one probe. A longer one is a test, which is the opposite of what it is for.</summary>
    public const int MaxQuestions = 12;

    /// <param name="steady">Sub-topics the learner has already practised steadily, which are not asked again.</param>
    public static ProbeStep Next(
        Curriculum curriculum, string target, IReadOnlySet<string> steady, IReadOnlyList<ProbeAnswer> answers)
    {
        var visited = new HashSet<string>();
        var failed = new List<string>();
        var held = new List<string>();

        string? Visit(string id)
        {
            if (!visited.Add(id))
                return null;

            var got = answers.Count(a => a.SubtopicId == id && a.GotIt);
            var missed = answers.Count(a => a.SubtopicId == id && !a.GotIt);
            var asked = got + missed;

            if (asked == 0 && steady.Contains(id))
            {
                held.Add(id);
                return null;
            }
            if (asked >= QuestionsPerSkill)
            {
                if (missed == 0)
                {
                    held.Add(id);
                    return null;
                }
                // It did not hold. Go one step further back to see where it stops.
                failed.Add(id);
                foreach (var earlier in Effective(curriculum, id))
                    if (Visit(earlier) is { } next)
                        return next;
                return null;
            }

            // The skill still needs a question, unless the probe is already as long as it may be.
            if (answers.Count >= MaxQuestions)
            {
                (missed > 0 ? failed : held).Add(id);
                return null;
            }
            return id;
        }

        foreach (var first in Effective(curriculum, target))
            if (Visit(first) is { } ask)
                return new ProbeStep(ask, [], [], answers.Count);

        return new ProbeStep(null, EarliestFirst(curriculum, failed), held, answers.Count);
    }

    /// <summary>
    /// The sub-topics a sub-topic builds on that have questions. One without questions is replaced by what
    /// it builds on, so the walk back is not cut where the curriculum has no generator yet.
    /// </summary>
    public static IReadOnlyList<string> Effective(Curriculum curriculum, string subtopicId)
    {
        var result = new List<string>();
        void Add(string id, HashSet<string> seen)
        {
            if (!seen.Add(id))
                return;
            if (curriculum.HasQuestions(id))
            {
                if (!result.Contains(id))
                    result.Add(id);
                return;
            }
            foreach (var earlier in curriculum.Requires(id))
                Add(earlier, seen);
        }

        var seen = new HashSet<string>();
        foreach (var required in curriculum.Requires(subtopicId))
            Add(required, seen);
        return result;
    }

    /// <summary>Puts the sub-topics that did not hold in the order to learn them: what others build on comes first.</summary>
    private static List<string> EarliestFirst(Curriculum curriculum, List<string> failed)
    {
        var order = new List<string>();
        var placed = new HashSet<string>();

        void Place(string id)
        {
            if (!placed.Add(id))
                return;
            foreach (var earlier in Effective(curriculum, id).Where(failed.Contains))
                Place(earlier);
            order.Add(id);
        }

        foreach (var id in failed.OrderBy(id => curriculum.GradeOf(id) ?? 0))
            Place(id);
        return order;
    }
}
