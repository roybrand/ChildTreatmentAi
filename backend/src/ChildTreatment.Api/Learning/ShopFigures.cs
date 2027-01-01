namespace ChildTreatment.Api.Learning;

/// <summary>
/// The drawing beside each request of the shop, the studio and the team. Where the story is about a shape, or about
/// something the class draws the same way, the drawing is the one of the question itself. Where the story gives the
/// numbers another meaning, such as hours, coins or boxes, it gets a drawing of its own.
/// </summary>
public static partial class Shop
{
    /// <param name="own">The drawing of the question itself, when it has one.</param>
    /// <returns>Null when the request is played with a picture of its own, or when a drawing would say more than the request does.</returns>
    private static Visual? DrawingOf(Request request, Question q, Visual? own)
    {
        int[] math = Numbers(q.Ask.Math), text = Numbers(q.Ask.Text);
        IReadOnlyList<int> seen = q.Visual?.Numbers ?? [];

        switch (request.Kind)
        {
            // A day of stories is acted out, and the gift and the kick are games. A code of two numbers has no shape.
            case StoryGroups or StoryLeft or ShotKind or "gift-squares" or "gift-lid" or "gift-box" or "qd-numbers":
                return null;

            // So many of a thing, each at a price: a row of coins for each.
            case "buy" or "tm-buy":
                return Figures.Shelves(seen[1], seen[0]);
            case "as-fewer":
                return Figures.Fewer(math[0], math[1]);
            // How many groups, and not how many in each.
            case "dv-money" or "dv-boxes":
                return Figures.Times(seen[1], 0, seen[0]);

            // A rectangle cut along its diagonal, and a pocket that hangs from its opening.
            case "sh-half" or "tr-zones":
                return Figures.Cut(seen[0], seen[1], length: false);
            case "tr-pocket":
                return Figures.Pocket(seen[0], seen[1]);
            case "py-sign" or "py-lights":
                return Figures.Cut(text[0], text[1], length: true);
            case "sm-photo" or "st-enlarge" or "sm-card":
                return Figures.Enlarged(text[0], text[1], text[2], flat: true);
            case "sm-logo":
                return Figures.Enlarged(text[0], text[1], text[2], flat: false);

            case "ar-crate":
                return Figures.Cube(math[0]);
            case "ar-boxes":
                return Figures.Nested(math[0], 4);
            // What came in, in the morning and after, and what went back.
            case "ex-collect" or "te-tickets":
                return Figures.Sold(math[0], math[1], math[2]);

            // Here x counts hours, wins or steps, and is not the size of something.
            case "fn-back" or "tq-wins":
                return Figures.Times(Equation(q).A, Equation(q).B, Equation(q).C);
            case "fn-same" or "tw-suppliers" or "tw-savings" or "tb-race" or "tb-pitches":
                return BothSides(q) is var (a, b, c, d) ? Figures.Meet(a, b, c, d) : null;
            case "tw-shelves" or "tb-bags" or "tb-sprints":
                return BothSides(q) is var (a2, b2, c2, d2) ? Figures.SameLength(a2, b2, c2, d2) : null;

            case "sg-gap" or "ts-gap":
                return Figures.Apart(math[0], math[1]);
            case "ln-price":
                return Line(q) is var price ? Figures.Till(price.B, price.X, price.M) : null;
            case "ln-cooling":
                return Line(q) is var cools ? Figures.Steps(cools.B, -cools.M, cools.X) : null;
            case "ln-warming":
                return Line(q) is var warms ? Figures.Steps(-warms.B, warms.M, warms.X) : null;

            case "pr-surprise":
                return Figures.Draw(text[0], text[1], twice: false);
            case "pb-wheel":
                return Figures.Wheel(text[0], text[1]);
            case "qd-corner":
                return Roots(q) is var around ? Box(around, $"מסביב: {2 * around.Sum}") : null;
            case "qd-rows":
                return Roots(q) is var rows ? Box(rows, $"שורות + בכל שורה = {rows.Sum}") : null;
            case "pp-party" or "party-rate":
                return Figures.Rate(math[0], math[1], math[2], "אנשים", "כמות");
        }

        return request.SubtopicId switch
        {
            "g3-add-subtract" => Minus(q) ? Figures.Rest(math[0], math[1]) : Figures.Together(math[0], math[1]),
            "g3-times" => Figures.Shelves(seen[0], seen[1]),
            "g4-multiply" => Figures.Equal(math[1], math[0]),
            "g5-data-mean" or "g6-data-mean" or "g8-stats-centre" => Figures.Columns(q.Game!.Numbers),
            "g5-natural-order" or "g7-arithmetic-laws" => Figures.Till(math[0], math[1], math[2], math[3]),
            "g5-fractions-equal" => Figures.SameFraction(math[0], math[1], math[2]),
            "g5-fractions-operations" => Figures.TwoFractions(math[0], math[1], math[2], math[3], Adds(q)),
            "g7-expressions-substitute" => Substituted(q) is var s ? Minus(q) ? Figures.Till(0, s.X, s.A, s.B) : Figures.Till(s.B, s.X, s.A) : null,
            "g7-expressions-variables" => Figures.Till(math[1], text[0], math[0]),
            "g7-functions-representations" => Figures.Till(text[1], text[2], text[0]),
            "g7-equations-solve" => Equation(q) is var e ? Figures.Parts(e.A, e.B, e.C) : null,
            "g7-signed-add" => Figures.Steps(q.Ask.Math!.Contains('+') ? -math[0] : math[0], math[1], 1),
            "g7-signed-multiply" => Figures.Steps(0, -math[0], math[1]),
            "g8-proportion" => Figures.Rate(math[0], math[1], math[2], "ימים", "כמות"),
            "g8-equations-brackets" => Figures.Kits(math[0], math[1], math[2]),
            "g8-technique" => Figures.Kits(math[0], math[1], null),
            "g8-systems-solve" => Figures.SumAndGap(math[0], math[1]),
            "g9-probability-two-events" => Figures.Draw(text[1], text[0] - text[1], twice: true),
            "g9-quadratic-representations" => Figures.Valley(math[0], math[1]),
            "g9-quadratic-equations" => Roots(q) is var r ? Box(r, $"אורך + רוחב = {r.Sum}") : null,
            _ => own,
        };
    }

    private static Visual Box((int Sum, int Product) sides, string told)
    {
        var apart = (int)Math.Round(Math.Sqrt(sides.Sum * sides.Sum - 4 * sides.Product));
        return Figures.Area((sides.Sum - apart) / 2, (sides.Sum + apart) / 2, told);
    }
}
