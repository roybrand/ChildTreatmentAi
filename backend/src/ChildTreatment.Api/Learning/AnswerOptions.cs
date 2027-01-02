namespace ChildTreatment.Api.Learning;

/// <summary>
/// Numbers to choose an answer from, for a learner who finds typing hard. The right answer and two near it,
/// in an order fixed by the question's seed, so the same question always offers the same choices.
/// </summary>
public static class AnswerOptions
{
    public const int Count = 3;

    public static IReadOnlyList<string> Around(Rational answer, int seed, bool asDecimal = false)
    {
        var near = new List<Rational>();
        if (answer.Denominator.IsOne)
        {
            var n = (int)answer.Numerator;
            // Near numbers on both sides; a positive answer is not offered a negative or zero next to it.
            foreach (var d in new[] { 1, -1, 2, -2, 3 })
                if (n <= 0 || n + d >= 1)
                    near.Add(n + d);
        }
        else if (asDecimal)
        {
            // One more and one less in the last place, and then one whole more.
            var text = answer.ToDecimalText();
            var unit = System.Numerics.BigInteger.Pow(10, text.Length - text.IndexOf('.') - 1);
            var n = answer.Numerator * unit / answer.Denominator;
            foreach (var d in new[] { 1, -1, unit })
                near.Add(new Rational(n + d, unit));
        }
        else
        {
            // A fraction: the numerator one more and one less, then the denominator one more.
            var (p, q) = (answer.Numerator, answer.Denominator);
            foreach (var (top, bottom) in new[] { (p + 1, q), (p - 1, q), (p, q + 1), (p + 2, q) })
                if (!top.IsZero && !bottom.IsZero && top.Sign == p.Sign)
                    near.Add(new Rational(top, bottom));
        }

        var options = near.Where(r => r != answer).Distinct().Take(Count - 1).Append(answer).ToList();
        var random = new Random(seed);
        return [.. options.OrderBy(_ => random.Next()).Select(r => asDecimal ? r.ToDecimalText() : r.ToString())];
    }
}
