namespace ChildTreatment.Api.Learning;

/// <summary>
/// What a question looks like, drawn to scale from its own numbers, with a question mark on what is looked for. A
/// figure shows what is given and never the answer. The app draws every figure the same way, from a list of simple
/// parts, so a new one needs no change in the app.
/// </summary>
/// <remarks>
/// The numbers of a <c>figure</c> are its parts, one after another. Each begins with its <see cref="Part"/>, and places
/// are in hundredths, with y going down.
/// </remarks>
public static partial class Figures
{
    /// <summary>
    /// Shape: colour, how many points, and the points. Line: style, from, to. Label: place, which label, and 1 when it is
    /// what is looked for. Arc: place, from and to in degrees, radius, colour. Corner: place of a right angle, and the
    /// two directions of its sides in degrees. Oval: centre, the two radii, colour. Ticks: a side, and how many marks it
    /// has; sides with the same marks are equal.
    /// </summary>
    public enum Part { Shape, Line, Label, Arc, Corner, Oval, Ticks }

    /// <summary>Colours of shapes: two that stand out, a light one, and only an edge. Styles of lines: an edge, one that stands out, and a dashed one.</summary>
    private const int Main = 0, Second = 1, Light = 2, Edge = 3, Ink = 0, Strong = 1, Dashed = 2;

    private sealed class Sketch
    {
        private readonly List<int> _parts = [];
        private readonly List<string> _labels = [];

        private static int H(double v) => (int)Math.Round(v * 100);

        public Sketch Shape(int colour, params (double X, double Y)[] points)
        {
            _parts.AddRange([(int)Part.Shape, colour, points.Length]);
            foreach (var (x, y) in points)
                _parts.AddRange([H(x), H(y)]);
            return this;
        }

        public Sketch Box(int colour, double x, double y, double wide, double high) =>
            Shape(colour, (x, y), (x + wide, y), (x + wide, y + high), (x, y + high));

        public Sketch Line(int style, (double X, double Y) a, (double X, double Y) b)
        {
            _parts.AddRange([(int)Part.Line, style, H(a.X), H(a.Y), H(b.X), H(b.Y)]);
            return this;
        }

        public Sketch Say(string text, double x, double y, bool asked = false)
        {
            _parts.AddRange([(int)Part.Label, H(x), H(y), _labels.Count, asked ? 1 : 0]);
            _labels.Add(text);
            return this;
        }

        /// <summary>A label beside the middle of a side, away from <paramref name="from"/>.</summary>
        public Sketch Side(string text, (double X, double Y) a, (double X, double Y) b, (double X, double Y) from, double gap, bool asked = false)
        {
            var (x, y) = ((a.X + b.X) / 2, (a.Y + b.Y) / 2);
            var (nx, ny) = (-(b.Y - a.Y), b.X - a.X);
            var far = Math.Sqrt(nx * nx + ny * ny);
            if (nx * (x - from.X) + ny * (y - from.Y) < 0)
                far = -far;
            return Say(text, x + nx / far * gap, y + ny / far * gap, asked);
        }

        public Sketch Arc((double X, double Y) at, double from, double to, double radius, int colour)
        {
            _parts.AddRange([(int)Part.Arc, H(at.X), H(at.Y), (int)Math.Round(from), (int)Math.Round(to), H(radius), colour]);
            return this;
        }

        /// <summary>The angle at <paramref name="at"/> between two other points, marked and named.</summary>
        public Sketch Angle(string text, (double X, double Y) at, (double X, double Y) a, (double X, double Y) b, double radius, int colour, bool asked = false)
        {
            double Way((double X, double Y) p) => Math.Atan2(p.Y - at.Y, p.X - at.X) * 180 / Math.PI;
            var (from, to) = (Way(a), Way(b));
            var turn = ((to - from) % 360 + 360) % 360;
            if (turn > 180)
                (from, turn) = (to, 360 - turn);
            var middle = (from + turn / 2) * Math.PI / 180;
            // In a narrow angle the name stands further out, where there is room for it.
            var far = radius * (turn < 35 ? 2.5 : turn < 60 ? 1.95 : 1.65);
            return Arc(at, from, from + turn, radius, colour).Say(text, at.X + Math.Cos(middle) * far, at.Y + Math.Sin(middle) * far, asked);
        }

        public Sketch Corner((double X, double Y) at, double one, double other)
        {
            _parts.AddRange([(int)Part.Corner, H(at.X), H(at.Y), (int)Math.Round(one), (int)Math.Round(other)]);
            return this;
        }

        public Sketch Oval((double X, double Y) at, double rx, double ry, int colour)
        {
            _parts.AddRange([(int)Part.Oval, H(at.X), H(at.Y), H(rx), H(ry), colour]);
            return this;
        }

        public Sketch Ticks((double X, double Y) a, (double X, double Y) b, int count)
        {
            _parts.AddRange([(int)Part.Ticks, H(a.X), H(a.Y), H(b.X), H(b.Y), count]);
            return this;
        }

        /// <param name="what">What is drawn, and <paramref name="asked"/> is where the question mark is, for a learner who listens.</param>
        public Visual Done(string what, string asked) =>
            new("figure", _parts, _labels, $"ציור: {what}. המידות הן אלה שבשאלה. סימן השאלה נמצא על {asked}.");
    }

    private static (double X, double Y) Polar(double degrees, double far) => (Math.Cos(degrees * Math.PI / 180) * far, Math.Sin(degrees * Math.PI / 180) * far);
    private static (double X, double Y) Add((double X, double Y) a, (double X, double Y) b) => (a.X + b.X, a.Y + b.Y);
    private static (double X, double Y) Mid((double X, double Y) a, (double X, double Y) b) => ((a.X + b.X) / 2, (a.Y + b.Y) / 2);
    private static (double X, double Y) Centre(params (double X, double Y)[] p) => (p.Average(v => v.X), p.Average(v => v.Y));

    /// <summary>What is shown beside a question: what it is about, when it has to be seen, or else a drawing of what is given.</summary>
    public static Visual? For(string generator, Question question) =>
        question.Picture ?? question.Figure ?? (question.Of is { } n && Makers.TryGetValue(generator, out var make) ? make(n) : null);

    /// <summary>What is shown with the solution. One that has no picture of its own gets the picture that its help ends with.</summary>
    public static Visual? Solved(string generator, Question question)
    {
        if (question.Visual is not null)
            return question.Visual;
        return HelpBank.For(generator, question).Try is { Kind: not ("scales" or "machine") } move
            ? new Visual(move.Kind, move.Numbers, move.Labels, move.Found, move.Goal, move.Frames.Count)
            : null;
    }

    private static readonly Dictionary<string, Func<IReadOnlyList<int>, Visual>> Makers = new()
    {
        // ---- Shapes ----
        ["rectangle-area"] = n => Rectangle(n[0], n[1]),
        ["box-volume"] = n => Box(n[0], n[1], n[2], "הנפח", "נפח ?"),
        ["box-surface"] = n => Box(n[0], n[1], n[2], "שטח הפנים, כל הפאות יחד", "פאות ?"),
        ["triangle-area"] = n =>
        {
            double b = n[0], h = n[1], u = Math.Max(b, h) / 10;
            (double, double) a = (0, 0), c = (b, 0), top = (b * 0.36, -h), foot = (b * 0.36, 0);
            return new Sketch().Shape(Second, a, c, top).Line(Dashed, top, foot).Corner(foot, 0, -90)
                .Say($"{n[0]}", b / 2, u).Say($"{n[1]}", b * 0.36 + u, -h * 0.5).Say("שטח ?", b * 0.6, -h * 0.16, asked: true)
                .Done("משולש וגובה לצלע", "השטח");
        },
        ["adjacent-angle"] = n =>
        {
            var tip = Polar(-n[0], 9);
            return new Sketch().Line(Ink, (-10, 0), (10, 0)).Line(Strong, (0, 0), tip)
                .Angle($"{n[0]}°", (0, 0), (10, 0), tip, 2.6, Second).Angle("?°", (0, 0), tip, (-10, 0), 2.1, Main, asked: true)
                .Done("קו ישר, וקרן שיוצאת ממנו", "הזווית הצמודה");
        },
        ["triangle-angle"] = n => Triangle(n[0], n[1], "משולש ושלוש הזוויות שלו", "הזווית השלישית"),
        ["isosceles-angle"] = n =>
        {
            var half = n[0] * Math.PI / 360;
            var (wide, high) = (10 * Math.Sin(half), 10 * Math.Cos(half));
            (double, double) a = (0, -high), b = (-wide, 0), c = (wide, 0);
            return new Sketch().Shape(Second, a, b, c).Ticks(a, b, 1).Ticks(a, c, 1)
                .Angle($"{n[0]}°", a, b, c, 1.7, Ink).Angle("?°", b, a, c, 1.5, Main, asked: true)
                .Done("משולש שווה שוקיים, ושתי השוקיים מסומנות", "זווית בסיס");
        },
        ["pythagoras"] = n =>
        {
            double a = n[0], b = n[1], u = Math.Max(a, b) / 10;
            return new Sketch().Shape(Second, (0, 0), (b, 0), (0, -a)).Corner((0, 0), 0, -90)
                .Say($"{n[0]}", -u, -a / 2).Say($"{n[1]}", b / 2, u).Side("?", (b, 0), (0, -a), (0, 0), u * 1.2, asked: true)
                .Done("משולש ישר זווית", "היתר");
        },
        ["similar-side"] = n =>
        {
            double a = n[0], b = n[1], k = n[2], u = Math.Max(b * k, a + a * k) / 10, second = a + u * 2.5;
            (double, double)[] One(double x, double by) => [(x, 0), (x + a * by, 0), Add((x, 0), Polar(-62, b * by))];
            var (small, big) = (One(0, 1), One(second, k));
            return new Sketch().Shape(Main, small).Shape(Second, big)
                .Say($"{n[0]}", a / 2, u).Side($"{n[1]}", small[0], small[2], Centre(small), u * 0.9)
                .Say($"{n[0] * n[2]}", second + a * k / 2, u).Side("?", big[0], big[2], Centre(big), u * 0.9, asked: true)
                .Done("שני משולשים דומים, קטן וגדול", "הצלע המתאימה בגדול");
        },
        ["parallelogram-angle"] = n =>
        {
            var side = Polar(-n[0], 6);
            (double, double) a = (0, 0), b = (10, 0), c = Add(b, side), d = side;
            return new Sketch().Shape(Second, a, b, c, d).Angle($"{n[0]}°", a, b, d, 1.5, Ink).Angle("?°", b, c, a, 1.5, Main, asked: true)
                .Done("מקבילית", "הזווית הסמוכה");
        },
        ["midsegment"] = n =>
        {
            (double, double) a = (3.5, -8), b = (0, 0), c = (12, 0), p = Mid(a, b), q = Mid(a, c);
            return new Sketch().Shape(Second, a, b, c).Line(Strong, p, q).Ticks(a, p, 1).Ticks(p, b, 1).Ticks(a, q, 2).Ticks(q, c, 2)
                .Say($"{n[0]}", 6, 1.1).Say("?", (p.Item1 + q.Item1) / 2, p.Item2 + 1.3, asked: true)
                .Done("משולש, וקטע שמחבר את האמצעים של שתי צלעות", "קטע האמצעים");
        },
        ["median-to-hypotenuse"] = n =>
        {
            (double, double) right = (0, 0), b = (10, 0), c = (0, -7), m = Mid(b, c);
            return new Sketch().Shape(Second, right, b, c).Corner(right, 0, -90).Line(Strong, right, m).Ticks(b, m, 1).Ticks(m, c, 1)
                .Say($"{n[0]}", m.Item1 + 1.1, m.Item2 - 0.8).Say("?", m.Item1 * 0.5 + 0.6, m.Item2 * 0.5 + 0.9, asked: true)
                .Done("משולש ישר זווית, וקו מהזווית הישרה לאמצע היתר", "התיכון");
        },

        // ---- Numbers ----
        ["times-table"] = n =>
        {
            var s = new Sketch();
            for (var row = 0; row < n[1]; row++)
                for (var i = 0; i < n[0]; i++)
                    s.Oval((i + 0.5, row + 0.5), 0.36, 0.36, row % 2);
            return s.Say($"{n[0]}", n[0] / 2.0, -0.9).Say($"{n[1]}", -0.9, n[1] / 2.0).Say("?", n[0] + 1.1, n[1] / 2.0, asked: true)
                .Done("שורות של כדורים", "כמה כדורים יש בסך הכול");
        },
        ["division-facts"] = n => Groups(n[0] * n[1], n[0], 1, "חלוקה לקבוצות שוות", "כמה יש בכל קבוצה"),
        ["fraction-of-amount"] = n => Groups(n[0], n[1], n[2], "קבוצות שוות, והקבוצות ששואלים עליהן צבועות", "כמה יש יחד בקבוצות הצבועות"),
        ["percent-of"] = n => Percent(n[0], n[1], of: true),
        ["percent-change"] = n => Percent(n[0], n[1], of: false),
        ["ratio-share"] = n =>
        {
            var s = new Sketch();
            var one = Math.Min(2.0, 11.0 / Math.Max(n[0], n[1]));
            for (var (row, i) = (0, 0); row < 2; row++)
                for (i = 0; i < n[row]; i++)
                    s.Box(row, i * one, row * 2.6, one * 0.9, 1.8);
            var end = Math.Max(n[0], n[1]) * one;
            return s.Say("?", n[0] * one + 0.9, 0.9, asked: true).Line(Ink, (end + 2.2, 0), (end + 2.2, 4.4)).Say($"{(n[0] + n[1]) * n[2]}", end + 3.6, 2.2)
                .Done("חלקים שווים בשתי שורות, לפי היחס", "השורה הראשונה");
        },
        ["scale"] = n => new Sketch().Line(Strong, (0, 0), (5, 0)).Ticks((-5, 0), (5, 0), 1).Ticks((0, 0), (10, 0), 1).Say($"{n[1]}", 2.5, -1)
            .Line(Ink, (0, 4), (12, 4)).Ticks((-5, 4), (5, 4), 1).Ticks((7, 4), (17, 4), 1).Say("?", 6, 3, asked: true)
            .Line(Dashed, (0, 0.5), (0, 3.5)).Line(Dashed, (5, 0.5), (12, 3.5)).Say($"1:{n[0]}", 9.6, 1)
            .Done("קו קצר במפה וקו ארוך במציאות", "המרחק במציאות"),
        ["simple-probability"] = n => Bag([(n[0], Main, 0.5), (n[1], Second, 0.5)], "שקית עם כדורים אדומים וכחולים", "הסיכוי להוציא אדום"),
        ["two-events"] = n => Bag([(n[0], Main, 0.5), (n[1] - n[0], Second, 0.5)], "שקית עם כדורים, וחלקם אדומים", "הסיכוי לשני אדומים"),
        ["square-root"] = n => new Sketch().Box(Second, 0, 0, 10, 10).Say($"{n[0] * n[0]}", 5, 5).Say("?", 5, 11.3, asked: true).Say("?", -1.2, 5, asked: true)
            .Done("ריבוע, והשטח שלו כתוב בתוכו", "הצלע"),
        ["expand-brackets"] = n => new Sketch().Box(Second, 0, 0, 7, 6).Box(Main, 7, 0, 5, 6)
            .Say($"{n[0]}", -1, 3).Say("x", 3.5, -1).Say($"{n[1]}", 9.5, -1).Say($"{n[0]}·x", 3.5, 3).Say("?", 9.5, 3, asked: true)
            .Done("מלבן שמחולק לשני חלקים", "השטח של החלק שבלי x"),
        ["square-of-sum"] = n => new Sketch().Box(Light, 0, 0, 7, 7).Box(Main, 7, 0, 4, 7).Box(Main, 0, 7, 7, 4).Box(Light, 7, 7, 4, 4)
            .Say("x", 3.5, -1).Say($"{n[0]}", 9, -1).Say("x", -1, 3.5).Say($"{n[0]}", -1.2, 9).Say("x²", 3.5, 3.5).Say("?·x", 7, 7, asked: true)
            .Done("ריבוע שמחולק לארבעה חלקים", "שני המלבנים הצבועים יחד"),
        ["linear-equation"] = n => Scales(n[0], n[1], 0, n[0] * n[2] + n[1]),
        ["linear-equation-both-sides"] = n => Scales(n[0], n[1], n[2], n[3]),
        ["slope"] = n =>
        {
            int m = n[0], x1 = n[1], y1 = n[2], x2 = x1 + n[3], y2 = y1 + m * n[3];
            int low = Math.Min(0, Math.Min(y1, y2)) - 1, high = Math.Max(0, Math.Max(y1, y2)) + 1;
            // A tall line is drawn on a shorter scale, the same on the whole axis.
            var up = Math.Min(1, 9.0 / (high - low));
            (double X, double Y) At(double x, double y) => (x, -y * up);
            var s = new Sketch().Line(Dashed, At(-1, 0), At(9, 0)).Line(Dashed, At(0, low), At(0, high));
            var run = 0.35;
            return s.Line(Strong, At(x1 - run, y1 - run * m), At(x2 + run, y2 + run * m)).Oval(At(x1, y1), 0.16, 0.16, Second).Oval(At(x2, y2), 0.16, 0.16, Second)
                .Say($"({x1}, {y1})".Replace('-', '−'), x1 + 1.4, -y1 * up + (m > 0 ? 0.5 : -0.5)).Say($"({x2}, {y2})".Replace('-', '−'), x2 + 1.5, -y2 * up + (m > 0 ? 0.3 : -0.3))
                .Say("?", 8, -(high + low) * up / 2, asked: true).Done("ישר שעובר דרך שתי נקודות", "השיפוע, כמה הישר עולה או יורד בכל צעד ימינה");
        },
    };

    // ---- Shapes that more than one question needs ----

    private static Visual Rectangle(int a, int b)
    {
        var u = Math.Max(a, b) / 10.0;
        return new Sketch().Box(Second, 0, 0, a, b).Say($"{a}", a / 2.0, b + u).Say($"{b}", -u, b / 2.0).Say("שטח ?", a / 2.0, b / 2.0, asked: true).Done("מלבן", "השטח");
    }

    private static Visual Box(int a, int b, int c, string asked, string label)
    {
        // a along the front, b going back, and c up.
        double u = Math.Max(a + b * 0.5, c + b * 0.4) / 10, bx = b * 0.5, by = -b * 0.4;
        return new Sketch().Box(Second, 0, -c, a, c).Shape(Light, (0, -c), (a, -c), (a + bx, by - c), (bx, by - c)).Shape(Main, (a, 0), (a + bx, by), (a + bx, by - c), (a, -c))
            .Say($"{a}", a / 2.0, u).Say($"{c}", -u, -c / 2.0).Say($"{b}", a + bx / 2 + u, by / 2 + u * 0.7).Say(label, a / 2.0, -c / 2.0, asked: true)
            .Done("תיבה", asked);
    }

    private static Visual Triangle(int a, int b, string what, string asked)
    {
        var third = 180 - a - b;
        var side = 10 * Math.Sin(b * Math.PI / 180) / Math.Sin(third * Math.PI / 180);
        (double, double) p = (0, 0), q = (10, 0), top = Polar(-a, side);
        var open = Math.Max(10, -top.Item2) * 0.13;
        return new Sketch().Shape(Second, p, q, top).Angle($"{a}°", p, q, top, open, Ink).Angle($"{b}°", q, top, p, open, Ink).Angle("?°", top, p, q, open, Main, asked: true)
            .Done(what, asked);
    }

    /// <summary>A parallelogram on its base, its height, and its other side.</summary>
    public static Visual Parallelogram(int b, int h, int side)
    {
        double lean = Math.Sqrt(side * side - h * h), u = Math.Max(b + lean, h) / 10;
        (double, double) p = (0, 0), q = (b, 0), r = (b + lean, -h), s = (lean, -h);
        return new Sketch().Shape(Second, p, q, r, s).Line(Dashed, s, (lean, 0)).Corner((lean, 0), 180, -90)
            .Say($"{b}", b / 2.0, u).Say($"{h}", lean + u * 0.9, -h * 0.62).Side($"{side}", q, r, (0, 0), u)
            // One that leans a lot has no room inside, and has room beside it.
            .Say("שטח ?", lean > b * 0.5 ? lean * 0.15 : (b + lean) / 2 + u * 1.2, lean > b * 0.5 ? -h * 0.9 : -h * 0.25, asked: true)
            .Done("מקבילית, והגובה שלה בקו מקווקו", "השטח");
    }

    public static Visual Trapezoid(int low, int top, int? high, string what, string asked)
    {
        double h = high ?? Math.Max(4, low * 0.55), u = Math.Max(low, h) / 10, left = (low - top) * 0.4;
        (double, double) p = (0, 0), q = (low, 0), r = (left + top, -h), s = (left, -h), m = Mid(p, s), n = Mid(q, r);
        var sketch = new Sketch().Shape(Second, p, q, r, s).Say($"{low}", low / 2.0, u).Say($"{top}", left + top / 2.0, -h - u);
        if (high is null)
            return sketch.Line(Strong, m, n).Ticks(p, m, 1).Ticks(m, s, 1).Ticks(q, n, 2).Ticks(n, r, 2).Say("?", (m.Item1 + n.Item1) / 2, m.Item2 + u * 1.3, asked: true).Done(what, asked);
        return sketch.Line(Dashed, s, (left, 0)).Corner((left, 0), 0, -90).Say($"{high}", left + u * 0.9, -h * 0.68).Say("שטח ?", left + (low - left) / 2, -h * 0.28, asked: true).Done(what, asked);
    }

    public static Visual TrapezoidAngle(int a)
    {
        var side = Polar(-a, 6);
        (double, double) p = (0, 0), q = (13, 0), r = (10.5, side.Y), s = side;
        return new Sketch().Shape(Second, p, q, r, s).Angle($"{a}°", p, q, s, 1.5, Ink).Angle("?°", s, p, r, 1.3, Main, asked: true).Done("טרפז", "הזווית השנייה ליד אותה שוק");
    }

    public static Visual Circle(int radius, bool area) => area
        ? new Sketch().Oval((0, 0), 5, 5, Second).Line(Strong, (0, 0), (5, 0)).Say($"{radius}", 2.5, -0.9).Say("שטח ?·π", 0, 2.2, asked: true).Done("עיגול, והרדיוס שלו", "השטח")
        : new Sketch().Oval((0, 0), 5, 5, Edge).Line(Strong, (0, 0), (5, 0)).Say($"{radius}", 2.5, -0.9).Say("היקף ?·π", 0, 6.1, asked: true).Done("מעגל, והרדיוס שלו", "ההיקף");

    public static Visual Cylinder(int q, int h, bool volume)
    {
        double u = Math.Max(2 * q, h) / 10.0, flat = q * 0.3;
        return new Sketch().Box(volume ? Second : Main, -q, -h, 2 * q, h).Oval((0, 0), q, flat, volume ? Second : Main).Oval((0, -h), q, flat, Light)
            .Line(Strong, (0, -h), (q, -h)).Say($"{q}", q / 2.0, -h - u * 0.9).Say($"{h}", -q - u, -h / 2.0)
            .Say(volume ? "נפח ?·π" : "מעטפת ?·π", h > 1.5 * q ? q + u * 3.6 : 0, -h * 0.42, asked: true).Done("גליל", volume ? "הנפח" : "שטח המעטפת");
    }

    public static Visual Prism(int a, int b, int? c, int high)
    {
        // The base lies flat: one leg along the front, and the other going back.
        double bx = b * 0.5, by = -b * 0.45, u = Math.Max(a + bx, high - by) / 10.0;
        (double X, double Y) p = (0, 0), q = (a, 0), r = (bx, by);
        (double X, double Y) Up((double X, double Y) v) => (v.X, v.Y - high);
        var sketch = new Sketch().Shape(Second, p, q, Up(q), Up(p)).Shape(Light, Up(p), Up(q), Up(r)).Line(Dashed, p, r).Line(Dashed, r, q).Line(Dashed, r, Up(r))
            .Say($"{a}", a / 2.0, u).Say($"{high}", -u, -high / 2.0).Say($"{b}", bx / 2 - u * 0.9, by / 2 - high - u * 0.4);
        if (c is { } longest)
            sketch.Say($"{longest}", (a + bx) / 2 + u, by / 2 - high - u * 0.4);
        return sketch.Say(c is null ? "נפח ?" : "פאות ?", Math.Max(a, bx) + u * 3, -high * 0.45, asked: true)
            .Done("מנסרה שהבסיס שלה הוא משולש ישר זווית", c is null ? "הנפח" : "שטח הפנים, כל הפאות יחד");
    }

    public static Visual KiteSides(int top, int low)
    {
        var (a, b, c, d) = Kite(top, low);
        var gap = Math.Max(1.2, (c.Y - a.Y) * 0.1);
        return new Sketch().Shape(Second, a, b, c, d).Ticks(a, b, 1).Ticks(a, d, 1).Ticks(c, b, 2).Ticks(c, d, 2)
            .Say($"{top}°", a.X, a.Y - gap).Say($"{low}°", c.X, c.Y + gap).Say("?°", b.X + 1.5, b.Y, asked: true).Done("דלתון", "זווית צד");
    }

    public static Visual KiteHalf(int half)
    {
        var (a, b, c, d) = Kite(2 * half, Math.Max(36, (int)(half * 1.1)));
        return new Sketch().Shape(Second, a, b, c, d).Ticks(a, b, 1).Ticks(a, d, 1).Line(Strong, a, c).Angle("?°", a, c, b, 2, Main, asked: true)
            .Say($"{2 * half}°", a.X, a.Y - 1.1).Done("דלתון והאלכסון הראשי שלו, וזווית הראש כתובה מעליו", "הזווית בין האלכסון לצלע");
    }

    public static Visual KiteCongruent(int ab, int cb)
    {
        // The half of the width fits both pairs of sides.
        double half = ab * 0.8, up = Math.Sqrt(ab * ab - half * half), down = Math.Sqrt(cb * cb - half * half), u = Math.Max(2 * half, up + down) / 10;
        (double, double) a = (0, -up), b = (half, 0), c = (0, down), d = (-half, 0);
        return new Sketch().Shape(Main, a, d, c).Shape(Second, a, b, c).Line(Dashed, a, c).Side($"{ab}", a, b, (0, 0), u).Side($"{ab}", a, d, (0, 0), u).Side($"{cb}", c, b, (0, 0), u).Side($"{cb}", c, d, (0, 0), u)
            .Say("A", 0, -up - u * 0.9).Say("B", half + u * 0.8, 0).Say("C", 0, down + u * 0.9).Say("D", -half - u * 0.8, 0).Say("?", 0, down * 0.3, asked: true).Done("דלתון שהאלכסון שלו מחלק אותו לשני משולשים", "הסיבה ששני המשולשים חופפים");
    }

    private static ((double X, double Y) A, (double X, double Y) B, (double X, double Y) C, (double X, double Y) D) Kite(int top, int low)
    {
        const double wide = 4.4;
        double up = wide / Math.Tan(top * Math.PI / 360), down = wide / Math.Tan(low * Math.PI / 360);
        return ((0, -up), (wide, 0), (0, down), (-wide, 0));
    }

    public static Visual RhombusDiagonals(int a, int b, bool side)
    {
        double x = a / 2.0, y = b / 2.0, u = Math.Max(a, b) / 10.0;
        (double, double) top = (0, -y), right = (x, 0), low = (0, y), left = (-x, 0);
        var sketch = new Sketch().Shape(Second, top, right, low, left).Line(Dashed, left, right).Line(Dashed, top, low).Corner((0, 0), 0, -90)
            .Say($"{a}", -x * 0.5, u * 0.8).Say($"{b}", u * 0.9, y * 0.42);
        return side
            ? sketch.Ticks(top, right, 1).Ticks(right, low, 1).Ticks(low, left, 1).Ticks(left, top, 1).Side("?", top, right, (0, 0), u * 1.3, asked: true).Done("מעוין ושני האלכסונים שלו, שלמים מקצה לקצה", "הצלע")
            : sketch.Say("שטח ?", x * 0.62 + u * 1.6, -y - u * 0.2, asked: true).Done("מעוין ושני האלכסונים שלו, שלמים מקצה לקצה", "השטח");
    }

    public static Visual RhombusAngle(int half)
    {
        var t = half * Math.PI / 180;
        (double, double) top = (0, -7 * Math.Cos(t)), right = (7 * Math.Sin(t), 0), low = (0, 7 * Math.Cos(t)), left = (-7 * Math.Sin(t), 0);
        return new Sketch().Shape(Second, top, right, low, left).Ticks(top, right, 1).Ticks(right, low, 1).Ticks(low, left, 1).Ticks(left, top, 1).Line(Strong, top, low)
            .Angle("?°", top, low, right, 1.9, Main, asked: true).Say($"{2 * half}°", 0, -7 * Math.Cos(t) - 1.1).Done("מעוין ואלכסון שלו, והזווית השלמה כתובה מעליו", "הזווית בין האלכסון לצלע");
    }

    public static Visual Bisector(int whole)
    {
        (double, double) one = Polar(0, 10), other = Polar(-whole, 10), middle = Polar(-whole / 2.0, 11);
        return new Sketch().Line(Ink, (0, 0), one).Line(Ink, (0, 0), other).Line(Dashed, (0, 0), middle)
            .Angle("?°", (0, 0), one, middle, 3.4, Main, asked: true).Arc((0, 0), -whole, 0, 5.6, Second).Say($"{whole}°", Polar(-whole * 0.8, 7.2).X, Polar(-whole * 0.8, 7.2).Y)
            .Done("זווית, וחוצה הזווית שלה בקו מקווקו", "אחת משתי הזוויות שנוצרו");
    }

    public static Visual Perpendicular(int whole, int? far)
    {
        double half = whole / 2.0, up = far is { } p ? Math.Sqrt(p * p - half * half) : half * 0.9, u = Math.Max(whole, up) / 10;
        (double, double) a = (-half, 0), b = (half, 0), top = (0, -up);
        var sketch = new Sketch().Line(Ink, a, b).Line(Dashed, (0, -up - u), (0, far is null ? up : u * 1.5)).Corner((0, 0), 0, -90)
            .Say("A", -half - u * 0.7, 0).Say("B", half + u * 0.7, 0);
        return far is null
            ? sketch.Arc(a, -48, 48, half * 1.35, Main).Arc(b, 132, 228, half * 1.35, Second).Say($"{whole}", half * 0.55, u * 1.1).Say("?", -half * 0.5, u * 1.1, asked: true).Done("קטע AB, קשתות מהקצוות, והקו שעובר במפגשים שלהן", "המרחק מ-A אל הקו")
            : sketch.Line(Strong, a, top).Line(Strong, top, b).Say("P", u * 0.9, -up - u * 0.5).Say($"{whole}", half * 0.5, u * 1.1).Side($"{far}", a, top, (0, 0), u).Side("?", top, b, (0, 0), u * 1.1, asked: true).Done("קטע AB, האנך האמצעי שלו, והנקודה P עליו", "המרחק מ-P אל B");
    }

    /// <summary>Two triangles that are the same, each named in its own order.</summary>
    public static Visual Twins(int ab, int bc, int ac)
    {
        double x = (ab * ab + ac * ac - bc * bc) / (2.0 * ab), y = -Math.Sqrt(ac * ac - x * x), u = Math.Max(ab, -y) / 8, left = Math.Min(0, x), by = Math.Max(ab, x) - left + u * 4;
        var sketch = new Sketch();
        foreach (var (at, names, colour) in new[] { (0.0, "ABC", Second), (by, "DEF", Main) })
        {
            (double X, double Y) a = (at, 0), b = (at + ab, 0), c = (at + x, y), middle = Centre(a, b, c);
            sketch.Shape(colour, a, b, c).Say($"{names[0]}", a.X - u * 0.7, a.Y + u * 0.3).Say($"{names[1]}", b.X + u * 0.7, b.Y + u * 0.3).Say($"{names[2]}", c.X, c.Y - u * 0.8);
            if (at == 0)
                sketch.Say($"{ab}", ab / 2.0, u).Side($"{bc}", b, c, middle, u).Side($"{ac}", a, c, middle, u);
            else
                sketch.Side("?", b, c, middle, u * 1.1, asked: true);
        }
        return sketch.Done("שני משולשים חופפים, ABC ו-DEF", "הצלע EF");
    }

    /// <summary>Two triangles that are the same, with only what is known written on them.</summary>
    /// <param name="kind">What is known: 0 three sides, 1 two sides and the angle between them, 2 a side and the angles beside it.</param>
    public static Visual Theorem(int kind, int a, int b, int c, int w, int v)
    {
        // The corner p is at the left end of the base a, and q at its right end.
        var far = kind switch { 0 => c, 1 => b, _ => a * Math.Sin(v * Math.PI / 180) / Math.Sin((180 - w - v) * Math.PI / 180) };
        var turn = kind == 0 ? Math.Acos((a * a + c * c - b * b) / (2.0 * a * c)) * 180 / Math.PI : w;
        var top = Polar(-turn, far);
        double left = Math.Min(0, top.X), right = Math.Max(a, top.X), u = Math.Max(right - left, -top.Y) / 7, gap = right - left + u * 4;
        var sketch = new Sketch();
        foreach (var (at, colour) in new[] { (0.0, Second), (gap, Main) })
        {
            (double X, double Y) p = (at, 0), q = (at + a, 0), r = (at + top.X, top.Y), middle = Centre(p, q, r);
            sketch.Shape(colour, p, q, r).Say($"{a}", at + a / 2.0, u);
            if (kind == 0)
                sketch.Side($"{b}", q, r, middle, u).Side($"{c}", p, r, middle, u);
            if (kind == 1)
                sketch.Side($"{b}", p, r, middle, u);
            if (kind > 0)
                sketch.Angle($"{w}°", p, q, r, u * 1.1, Ink);
            if (kind == 2)
                sketch.Angle($"{v}°", q, p, r, u * 1.1, Ink);
        }
        return sketch.Say("?", (right + gap + left) / 2, top.Y - u * 1.4, asked: true).Done("שני משולשים, ועליהם רק מה שידוע", "המשפט שלפיו הם חופפים");
    }

    /// <summary>One angle, as it is.</summary>
    public static Visual Kind(int a)
    {
        var tip = Polar(-a, 9);
        return new Sketch().Line(Strong, (0, 0), (9, 0)).Line(Strong, (0, 0), tip).Angle($"{a}°", (0, 0), (9, 0), tip, 2.4, Second).Say("?", 0, 1.3, asked: true)
            .Done("זווית", "סוג הזווית");
    }

    // ---- Numbers ----

    /// <summary>Boxes with the same number of balls in each.</summary>
    public static Visual Boxes(int boxes, int each)
    {
        var s = new Sketch();
        for (var i = 0; i < boxes; i++)
        {
            s.Box(Light, i * 2.6, 0, 2.3, 2.3);
            for (var j = 0; j < each; j++)
                s.Oval((i * 2.6 + 0.65 + j % 2 * 1.0, 1.7 - j / 2 * 1.05), 0.42, 0.42, Main);
        }
        return s.Say("?", boxes * 1.3 - 0.15, 3.4, asked: true).Done("קופסאות, ובכל אחת מספר הכדורים שלפי ההנחה", "כמה כדורים יש יחד");
    }

    private static Visual Groups(int all, int groups, int asked, string what, string where)
    {
        var s = new Sketch();
        var wide = Math.Min(3, 14.0 / groups);
        for (var i = 0; i < groups; i++)
            s.Box(i < asked ? Main : Light, i * wide, 0, wide * 0.88, 3);
        var end = groups * wide;
        return s.Line(Ink, (0, -0.7), (end - wide * 0.12, -0.7)).Say($"{all}", end / 2, -1.7).Say("?", asked * wide / 2, 1.5, asked: true).Done(what, where);
    }

    private static Visual Percent(int p, int all, bool of)
    {
        var at = p / 10.0;
        var s = new Sketch().Box(Light, 0, 0, 10, 2).Box(Main, 0, 0, at, 2).Say($"{p}%", at / 2, -0.8).Line(Ink, (0, 2.6), (10, 2.6)).Say($"{all}", 5, 3.4);
        return of
            ? s.Say("?", at / 2, 1, asked: true).Done("פס שלם, והחלק באחוזים צבוע", "החלק הצבוע")
            : s.Say("?", (at + 10) / 2, 1, asked: true).Done("פס שלם, וההנחה צבועה", "מה שנשאר בלי ההנחה");
    }

    private static Visual Bag((int Count, int Colour, double Size)[] balls, string what, string asked)
    {
        var s = new Sketch().Box(Light, 0, 0, 6, 4.4).Line(Ink, (0.6, 0), (5.4, 0));
        var all = balls.SelectMany(b => Enumerable.Repeat((b.Colour, b.Size), b.Count)).ToList();
        for (var i = 0; i < all.Count; i++)
            s.Oval((0.75 + i % 5 * 1.12, 3.75 - i / 5 * 1.15), all[i].Size, all[i].Size, all[i].Colour);
        return s.Say("?", 7.2, 2.2, asked: true).Done(what, asked);
    }

    /// <summary>A bag of big and small balls.</summary>
    public static Visual Sizes(int a, int b, int c, int d) =>
        Bag([(a, Main, 0.52), (b, Second, 0.52), (c, Main, 0.27), (d, Second, 0.27)], "שקית עם כדורים גדולים וקטנים, אדומים וכחולים", "הסיכוי שכדור גדול הוא אדום");

    /// <summary>An equation as scales that are in balance: boxes of x, and a weight.</summary>
    private static Visual Scales(int a, int b, int c, int d)
    {
        var s = new Sketch().Line(Ink, (-7, 0), (7, 0)).Shape(Edge, (-0.9, 2.2), (0.9, 2.2), (0, 0));
        foreach (var (middle, boxes, weight) in new[] { (-4.0, a, b), (4.0, c, d) })
        {
            s.Line(Strong, (middle - 2.9, 0), (middle + 2.9, 0));
            var across = boxes > 0 ? 3 : 0;
            for (var i = 0; i < boxes; i++)
            {
                var (x, y) = (middle - 2.8 + i % 3 * 1.15, -1.1 - i / 3 * 1.15);
                s.Box(Main, x, y, 1.05, 1.05).Say("x", x + 0.52, y + 0.5);
            }
            var left = across > 0 ? middle + 0.9 : middle - 1;
            s.Box(Second, left, -2, 2, 2).Say($"{weight}", left + 1, -1);
        }
        return s.Say("x = ?", 0, 3.1, asked: true).Done("מאזניים מאוזנים. קופסאות של x בצבע אחד ומשקולת בצבע אחר", "כמה שוקלת קופסה אחת");
    }
}
