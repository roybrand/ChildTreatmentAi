namespace ChildTreatment.Api.Learning;

/// <summary>
/// Drawings for questions that are told as a story: in the shop, in the lab, and in the days of the studio and the
/// team. Most are bars: what is known has its number on it, and the question mark stands on what is looked for. So
/// the learner sees how the numbers belong together before choosing what to do with them.
/// </summary>
public static partial class Figures
{
    /// <summary>How long a bar is when nothing in it needs more room.</summary>
    private const double Wide = 12;

    /// <summary>A part of a bar. It is as long as its size says, and never shorter than <paramref name="Least"/>.</summary>
    private readonly record struct Piece(double Size, int Colour, string? Text = null, bool Asked = false, double Least = 0)
    {
        public double Needs => Math.Max(Least, Text is null ? 0.3 : Asked ? 1.9 : Text.Length * 0.62 + 0.45);
    }

    private static double Room(params Piece[] pieces) => Math.Max(Wide, pieces.Sum(p => p.Needs));

    /// <summary>A bar of the given length. Long parts give some of their length to parts too short for their number.</summary>
    /// <returns>Where each part begins, and at the end where the last one ends.</returns>
    private static double[] Strip(Sketch s, double y, double length, params Piece[] pieces)
    {
        double all = pieces.Sum(p => p.Size), needed = pieces.Sum(p => p.Needs);
        var wide = pieces.Select(p => Math.Max(p.Size / all * length, p.Needs)).ToArray();
        var (over, spare) = (wide.Sum() - length, wide.Sum() - needed);
        var at = new double[pieces.Length + 1];
        for (var i = 0; i < pieces.Length; i++)
        {
            if (over > 0 && spare > 0)
                wide[i] -= (wide[i] - pieces[i].Needs) * over / spare;
            s.Box(pieces[i].Colour, at[i], y, wide[i], 2);
            if (pieces[i].Text is { } text)
                s.Say(text, at[i] + wide[i] / 2, y + 1, pieces[i].Asked);
            at[i + 1] = at[i] + wide[i];
        }
        return at;
    }

    /// <summary>A line with two ends along a part of a bar, and what it measures: over the bar, or under it.</summary>
    private static void Span(Sketch s, double from, double to, double y, string text, bool asked = false, bool over = false) =>
        s.Line(Ink, (from, y), (to, y)).Line(Ink, (from, y - 0.35), (from, y + 0.35)).Line(Ink, (to, y - 0.35), (to, y + 0.35))
            .Say(text, (from + to) / 2, y + (over ? -1 : 1.25), asked);

    private static IEnumerable<Piece> Same(int count, Piece piece) => Enumerable.Repeat(piece, count);

    /// <summary>A whole, one part of it that is known, and the rest.</summary>
    public static Visual Rest(int all, int part)
    {
        var s = new Sketch();
        Piece[] pieces = [new(part, Second, $"{part}"), new(all - part, Main, "?", true)];
        var at = Strip(s, 0, Room(pieces), pieces);
        Span(s, 0, at[^1], -0.8, $"{all}", over: true);
        return s.Done("פס שלם, וחלק אחד ממנו ידוע", "החלק השני");
    }

    /// <summary>Two parts, one after the other.</summary>
    public static Visual Together(int a, int b)
    {
        var s = new Sketch();
        Piece[] pieces = [new(a, Second, $"{a}"), new(b, Main, $"{b}")];
        var at = Strip(s, 0, Room(pieces), pieces);
        Span(s, 0, at[^1], 2.8, "?", asked: true);
        return s.Done("שני חלקים, אחד אחרי השני", "שניהם ביחד");
    }

    /// <summary>Two bars, and the second is shorter by what is known.</summary>
    public static Visual Fewer(int all, int fewer)
    {
        var s = new Sketch();
        Piece[] second = [new(all - fewer, Main, "?", true), new(fewer, Edge, $"{fewer}")];
        var room = Room(second);
        Strip(s, 0, room, new Piece(all, Second, $"{all}"));
        Strip(s, 2.8, room, second);
        return s.Done("שני פסים, והשני קצר יותר. ההפרש ביניהם ידוע", "הפס הקצר");
    }

    /// <summary>Groups with the same number of things in each, one group in a row.</summary>
    public static Visual Shelves(int groups, int each)
    {
        var s = new Sketch();
        for (var row = 0; row < groups; row++)
        {
            s.Box(Light, 0, row * 1.25, each, 1.1);
            for (var i = 0; i < each; i++)
                s.Oval((i + 0.5, row * 1.25 + 0.55), 0.36, 0.36, row % 2);
        }
        var low = groups * 1.25;
        var gap = Math.Max(1, low / 9);
        return s.Say($"{each}", each / 2.0, -0.9 * gap).Say($"{groups}", -1.2 * gap, low / 2).Say("?", each + 1.6 * gap, low / 2, asked: true)
            .Done("קבוצות שוות, כל קבוצה בשורה. למעלה כתוב כמה יש בכל קבוצה, ובצד כמה קבוצות יש", "כמה יש בסך הכול");
    }

    /// <summary>The same amount again and again, when it is too much to draw one by one.</summary>
    public static Visual Equal(int count, int each)
    {
        var s = new Sketch();
        Piece[] pieces = [.. Same(count, new(each, Main, $"{each}"))];
        var at = Strip(s, 0, Room(pieces), pieces);
        Span(s, 0, at[^1], 2.8, "?", asked: true);
        return s.Done("חלקים שווים, אחד אחרי השני", "כולם ביחד");
    }

    /// <summary>How many times an amount goes into what is left after <paramref name="extra"/>.</summary>
    public static Visual Times(int each, int extra, int all)
    {
        var s = new Sketch();
        List<Piece> pieces = extra > 0 ? [new(extra, Second, $"{extra}")] : [];
        // There is always something after the first one, so the picture does not say how many there are.
        pieces.AddRange([new(each, Main, $"{each}"), new(Math.Max(all - extra - each, each), Edge, "…")]);
        var at = Strip(s, 0, Room([.. pieces]), [.. pieces]);
        Span(s, 0, at[^1], -0.8, $"{all}", over: true);
        Span(s, at[^3], at[^1], 2.8, "× ?", asked: true);
        return s.Done(extra > 0 ? "פס שלם: חלק קבוע, ואחריו אותו חלק שוב ושוב" : "פס שלם, ואותו חלק חוזר בו שוב ושוב", "כמה פעמים החלק חוזר");
    }

    /// <summary>What there was, the same amount added a few times, and what went away.</summary>
    public static Visual Till(int start, int count, int each, int away = 0)
    {
        var s = new Sketch();
        List<Piece> pieces = start > 0 ? [new(start, Second, $"{start}")] : [];
        pieces.AddRange(Same(count, new(each, Main, $"{each}")));
        var all = start + count * each;
        Piece[] after = [new(all - away, Light, "?", true), new(away, Edge, $"−{away}")];
        var room = Math.Max(Room([.. pieces]), Room(after));
        var at = Strip(s, 0, room, [.. pieces]);
        if (away > 0)
            Strip(s, 2.8, room, after);
        else
            Span(s, 0, at[^1], 2.8, "?", asked: true);
        return s.Done((start > 0 ? "חלק קבוע, ואחריו חלקים שווים" : "חלקים שווים, אחד אחרי השני") + (away > 0 ? ". בשורה השנייה מורידים חלק" : ""), away > 0 ? "מה שנשאר" : "הכול ביחד");
    }

    /// <summary>Two sales of things that cost x each, and how many of them came back.</summary>
    public static Visual Sold(int first, int second, int back)
    {
        var s = new Sketch();
        Piece[] sold = [new(first, Second, $"{first}·x"), new(second, Main, $"{second}·x")], after = [new(first + second - back, Light, "?·x", true, 2.9), new(back, Edge, $"−{back}·x")];
        var room = Math.Max(Room(sold), Room(after));
        Strip(s, 0, room, sold);
        Strip(s, 2.8, room, after);
        return s.Done("שתי מכירות, אחת אחרי השנייה. בשורה השנייה מורידים את מה שהוחזר", "מה שנשאר");
    }

    /// <summary>Equal parts of an unknown size, one part that is known, and the whole.</summary>
    public static Visual Parts(int count, int extra, int all)
    {
        var s = new Sketch();
        Piece[] pieces = [.. Same(count, new((all - extra) / (double)count, Main, Least: 1)), new(extra, Second, $"{extra}")];
        var at = Strip(s, 0, Room(pieces), pieces);
        Span(s, 0, at[^1], -0.8, $"{all}", over: true);
        Span(s, at[0], at[1], 2.8, "?", asked: true);
        return s.Done("פס שלם: חלקים שווים, ועוד חלק ידוע", "הגודל של חלק אחד");
    }

    /// <summary>Two bars of the same length, with equal parts of an unknown size in both.</summary>
    public static Visual SameLength(int a, int b, int c, int d)
    {
        var s = new Sketch();
        var x = (d - b) / (double)(a - c);
        var one = Math.Max(1.05, x / (a * x + b) * Wide);
        var (first, second) = (Math.Max(1.8, b / (a * x + b) * Wide), 0.0);
        second = (a - c) * one + first;
        foreach (var (row, count, more, name) in new[] { (0, a, first, b), (1, c, second, d) })
        {
            for (var i = 0; i < count; i++)
                s.Box(Main, i * one, row * 2.8, one, 2);
            s.Box(Second, count * one, row * 2.8, more, 2).Say($"{name}", count * one + more / 2, row * 2.8 + 1);
        }
        Span(s, 0, one, 5.6, "?", asked: true);
        return s.Done("שני פסים באותו אורך. בכל אחד חלקים שווים ועוד חלק ידוע", "הגודל של חלק אחד");
    }

    /// <summary>Two amounts that grow, each from its own start and by its own step, until they are the same.</summary>
    public static Visual Meet(int a, int b, int c, int d)
    {
        double x = (d - b) / (double)(a - c), end = x * 1.6, top = a * end + b;
        (double X, double Y) At(double h, double v) => (h / end * 11, -v / top * 8);
        var s = new Sketch().Line(Dashed, (0, 0), (12, 0)).Line(Dashed, (0, 0), (0, -8.6));
        s.Line(Strong, At(0, b), At(end, a * end + b)).Line(Ink, At(0, d), At(end, c * end + d));
        var (low, high) = (At(0, b).Y, At(0, d).Y);
        var (gone, slow) = (At(end, a * end + b).Y, At(end, c * end + d).Y);
        // Names that would stand on each other move apart.
        high = Math.Min(high, low - 1.3);
        slow = Math.Max(slow, gone + 1.3);
        var meet = At(x, a * x + b);
        return s.Say($"{b}", -1.1, low).Say($"{d}", -1.1, high).Say($"+{a}", 12.2, gone).Say($"+{c}", 12.2, slow)
            .Oval(meet, 0.3, 0.3, Second).Line(Dashed, meet, (meet.X, 0)).Say("?", meet.X, 1.2, asked: true)
            .Done("שני קווים שעולים. בצד כתוב מאיפה כל אחד מתחיל, ובסוף שלו בכמה הוא עולה בכל צעד", "הצעד שבו הקווים נפגשים");
    }

    /// <summary>A number line: a start, and the same step taken a few times.</summary>
    public static Visual Steps(int start, int step, int count)
    {
        var end = start + step * count;
        var (s, at, one) = NumberLine(start, end);
        for (var i = 0; i < count; i++)
        {
            double from = at(start + step * i), to = at(start + step * (i + 1)), r = Math.Abs(to - from) / 2;
            s.Arc(((from + to) / 2, 0), 180, 360, r, Main);
            if (i == 0 || r > 0.7)
                s.Say((step > 0 ? "+" : "−") + Math.Abs(step), (from + to) / 2, -r - 0.9);
        }
        s.Oval((at(start), 0), 0.22, 0.22, Second);
        if (start != 0)
            s.Say(Signed(start), at(start), 1.1);
        // Zero moves down when something else stands where its name would be.
        var crowded = Math.Min(start == 0 ? 99 : Math.Abs(at(0) - at(start)), Math.Abs(at(0) - at(end))) < 1.9;
        return s.Say("0", at(0), crowded ? 2.7 : 1.1).Say("?", at(end), 1.2, asked: true)
            .Done("ציר מספרים, נקודת התחלה, וקשת לכל צעד", "המקום שמגיעים אליו");
    }

    /// <summary>A number line, and how far one number is from another across zero.</summary>
    public static Visual Apart(int above, int below)
    {
        var (s, at, _) = NumberLine(-below, above);
        double from = at(-below), to = at(above), r = (to - from) / 2;
        s.Arc(((from + to) / 2, 0), 180, 360, r, Main).Oval((from, 0), 0.22, 0.22, Second).Oval((to, 0), 0.22, 0.22, Second);
        var crowded = Math.Min(at(0) - from, to - at(0)) < 1.6;
        return s.Say($"−{below}", from, 1.1).Say($"{above}", to, 1.1).Say("0", at(0), crowded ? 2.3 : 1.1).Say("?", (from + to) / 2, -r - 1, asked: true)
            .Done("ציר מספרים ושתי נקודות עליו, משני הצדדים של האפס", "המרחק ביניהן");
    }

    private static (Sketch, Func<double, double> At, double One) NumberLine(int a, int b)
    {
        double low = Math.Min(0, Math.Min(a, b)), high = Math.Max(0, Math.Max(a, b)), one = Wide / (high - low);
        double At(double v) => (v - low) * one;
        return (new Sketch().Line(Ink, (-0.8, 0), (Wide + 0.8, 0)).Line(Ink, (At(0), -0.45), (At(0), 0.45)), At, one);
    }

    private static string Signed(int n) => n < 0 ? $"−{-n}" : $"{n}";

    /// <summary>Columns as high as the numbers, for their mean.</summary>
    public static Visual Columns(IReadOnlyList<int> values)
    {
        var s = new Sketch();
        double most = values.Max();
        for (var i = 0; i < values.Count; i++)
        {
            var high = values[i] / most * 6;
            s.Box(i % 2, i * 2, -high, 1.6, high).Say($"{values[i]}", i * 2 + 0.8, 1);
        }
        return s.Line(Ink, (-0.3, 0), (values.Count * 2, 0)).Say("ממוצע ?", values.Count * 2 + 3.4, -3, asked: true)
            .Done("עמודות, וכל עמודה בגובה המספר שכתוב מתחתיה", "הגובה כשכל העמודות שוות");
    }

    /// <summary>The same part of two equal bars, the second cut into more pieces.</summary>
    public static Visual SameFraction(int a, int b, int cells)
    {
        var s = new Sketch();
        for (var i = 0; i < b; i++)
            s.Box(i < a ? Main : Edge, i * Wide / b, 0, Wide / b, 2);
        // When there are very many pieces their edges would cover everything.
        var shown = cells > 36 ? 1 : cells;
        for (var i = 0; i < shown; i++)
            s.Box(Edge, i * Wide / shown, 2.8, Wide / shown, 2);
        return s.Say($"{a}/{b}", -1.7, 1).Say($"?/{cells}", -2.3, 3.8, asked: true).Done("שני פסים שווים. הראשון מחולק לחלקים גדולים וחלק ממנו צבוע, והשני מחולק ליותר חלקים", "כמה חלקים צובעים בפס השני");
    }

    /// <summary>Two fractions of the same whole, to add or to take away.</summary>
    public static Visual TwoFractions(int a, int b, int c, int d, bool add)
    {
        var s = new Sketch();
        foreach (var (row, n, of) in new[] { (0, a, b), (1, c, d) })
            for (var i = 0; i < of; i++)
                s.Box(i < n ? row == 0 ? Second : Main : Edge, i * Wide / of, row * 2.8, Wide / of, 2);
        return s.Say($"{a}/{b}", -2.2, 1).Say($"{(add ? "+" : "−")} {c}/{d}", -2.2, 3.8).Say(add ? "ביחד ?" : "נשאר ?", Wide / 2, 6.3, asked: true)
            .Done("שני פסים שווים, ובכל אחד צבוע השבר שלו", add ? "שני החלקים הצבועים ביחד" : "מה שנשאר מהראשון אחרי שמורידים את השני");
    }

    /// <summary>Two lines that grow together, for a rate that stays the same.</summary>
    /// <param name="amount">How much there is for <paramref name="per"/>; it is looked for at <paramref name="asked"/>.</param>
    public static Visual Rate(int amount, int per, int asked, string perName, string amountName)
    {
        double most = Math.Max(per, asked), one = Wide * per / most, other = Wide * asked / most;
        if (Math.Abs(one - other) < 2.4)
            (one, other) = one < other ? (Wide - 2.4, Wide) : (Wide, Wide - 2.4);
        var s = new Sketch().Line(Ink, (0, 0), (Wide + 0.6, 0)).Line(Strong, (0, 3.4), (Wide + 0.6, 3.4)).Line(Ink, (0, -0.4), (0, 0.4)).Line(Ink, (0, 3), (0, 3.8));
        foreach (var x in new[] { one, other })
            s.Line(Dashed, (x, 0), (x, 3.4)).Line(Ink, (x, -0.4), (x, 0.4)).Line(Ink, (x, 3), (x, 3.8));
        double Beside(string name) => -name.Length * 0.34 - 0.9;
        return s.Say(perName, Beside(perName), 0).Say(amountName, Beside(amountName), 3.4).Say($"{per}", one, -1.1).Say($"{asked}", other, -1.1).Say($"{amount}", one, 4.6).Say("?", other, 4.8, asked: true)
            .Done($"שני קווים שגדלים יחד באותו קצב: {perName} למעלה ו{amountName} למטה", "המספר שחסר בקו התחתון");
    }

    /// <summary>Equal sets, each with a part that is looked for and a part that is known.</summary>
    /// <param name="all">What all of them are together. Null when what is asked is all the known parts.</param>
    public static Visual Kits(int count, int known, int? all)
    {
        var s = new Sketch();
        double rest = all is { } a ? a / (double)count - known : known * 1.2, size = Math.Max(2.3, 12.0 / count);
        var inner = Math.Clamp(rest / (rest + known) * size, 1.1, size - 1.1);
        var across = all is null && count > 5 ? (count + 1) / 2 : count;
        for (var i = 0; i < count; i++)
        {
            double x = i % across * (size + 0.35), y = i / across * 2.8;
            s.Box(Main, x, y, inner, 2).Box(Light, x + inner, y, size - inner, 2).Say($"{known}", x + (inner + size) / 2, y + 1);
            if (all is null)
                s.Say("x", x + inner / 2, y + 1);
        }
        var end = across * (size + 0.35) - 0.35;
        if (all is null)
            return s.Say("עטיפות ?", end / 2, (count - 1) / across * 2.8 + 3.3, asked: true).Done("ערכות שוות, ובכל אחת חלק של x וחלק של העטיפה", "כל העטיפות ביחד");
        Span(s, 0, end, -0.8, $"{all}", over: true);
        Span(s, 0, inner, 2.8, "?", asked: true);
        return s.Done("קבוצות שוות, ובכל אחת חלק לא ידוע ועוד חלק ידוע", "החלק הלא ידוע בקבוצה אחת");
    }

    /// <summary>One that turns into a few, and each of those into a few again.</summary>
    public static Visual Nested(int each, int levels)
    {
        var s = new Sketch().Box(Light, 4.5, 0, 1, 1);
        var (left, right) = (4.5, 5.5);
        for (var level = 1; level <= levels; level++)
        {
            double y = level * 1.9, step = 10.0 / each, size = Math.Min(1, step * 0.8);
            s.Line(Dashed, (left, y - 0.9), ((step - size) / 2, y)).Line(Dashed, (right, y - 0.9), (10 - (step - size) / 2, y));
            for (var i = 0; i < each; i++)
                s.Box(level % 2, (i + 0.5) * step - size / 2, y, size, 1);
            // The next row opens the one in the middle.
            var middle = (each / 2 + 0.5) * step;
            (left, right) = (middle - size / 2, middle + size / 2);
            s.Say($"× {each}", 11.8, y + 0.5);
        }
        return s.Say("?", 5, levels * 1.9 + 2.3, asked: true).Done("אחד שנפתח לכמה, וכל אחד מהם נפתח שוב לאותו מספר", "כמה יש בסוף");
    }

    /// <summary>Two that are known together, and by how much the first is more.</summary>
    public static Visual SumAndGap(int together, int gap)
    {
        var s = new Sketch();
        Piece[] second = [new((together - gap) / 2.0, Second, Least: 1), new(gap, Edge, $"{gap}")];
        var room = Room(second);
        Strip(s, 0, room, new Piece(1, Main, "?", true));
        Strip(s, 2.8, room, second);
        return s.Line(Ink, (room + 0.9, 0), (room + 0.9, 4.8)).Line(Ink, (room + 0.5, 0), (room + 0.9, 0)).Line(Ink, (room + 0.5, 4.8), (room + 0.9, 4.8)).Say($"{together}", room + 2.2, 2.4)
            .Done("שני פסים, והראשון ארוך יותר. ההפרש ידוע, ובצד כתוב כמה שניהם ביחד", "הפס הארוך");
    }

    /// <summary>A rectangle and the same one enlarged.</summary>
    /// <param name="flat">Whether the side that is known in both lies along the bottom.</param>
    public static Visual Enlarged(int a, int b, int big, bool flat)
    {
        var k = big / (double)a;
        var (wide, high) = flat ? (a, b) : (b, a);
        double u = Math.Max((wide * (1 + k)) * 0.7, high * k) / 9, x = wide + u * 3.4, low = high * k;
        var s = new Sketch().Box(Main, 0, low - high, wide, high).Box(Second, x, 0, wide * k, low);
        (double X, double Y) under(double left, double w) => (left + w / 2, low + u);
        (double X, double Y) beside(double left, double h) => (left - u, low - h / 2);
        var (s1, s2) = flat ? (under(0, wide), beside(0, high)) : (beside(0, high), under(0, wide));
        var (b1, b2) = flat ? (under(x, wide * k), beside(x, low)) : (beside(x, low), under(x, wide * k));
        return s.Say($"{a}", s1.X, s1.Y).Say($"{b}", s2.X, s2.Y).Say($"{big}", b1.X, b1.Y).Say("?", b2.X - (flat ? u * 0.5 : 0), b2.Y + (flat ? 0 : u * 0.4), asked: true)
            .Done("מלבן קטן, ואותו מלבן בגדול", "הצלע השנייה של המלבן הגדול");
    }

    /// <summary>A rectangle cut from corner to corner.</summary>
    /// <param name="length">Whether the cut itself is looked for, and not the area of one half.</param>
    public static Visual Cut(int a, int b, bool length)
    {
        // The longer side lies along the bottom.
        var (wide, high) = (Math.Max(a, b), Math.Min(a, b));
        var u = Math.Max(wide, high * 1.4) / 10.0;
        (double, double) low = (0, high), corner = (wide, high), top = (wide, 0);
        var s = new Sketch().Box(length ? Second : Light, 0, 0, wide, high);
        if (!length)
            s.Shape(Main, low, corner, top);
        s.Line(Strong, low, top).Say($"{wide}", wide / 2.0, high + u).Say($"{high}", wide + u, high / 2.0);
        return length
            ? s.Say("?", wide * 0.42, high * 0.4, asked: true).Done("מלבן, וקו מפינה לפינה", "אורך הקו")
            : s.Say("שטח ?", wide * 0.68, high * 0.74, asked: true).Done("מלבן שחתוך מפינה לפינה לשני משולשים", "השטח של משולש אחד");
    }

    /// <summary>A triangle that hangs from its side.</summary>
    public static Visual Pocket(int wide, int deep)
    {
        var u = Math.Max(wide, deep) / 10.0;
        return new Sketch().Shape(Second, (0, 0), (wide, 0), (wide / 2.0, deep)).Line(Dashed, (wide / 2.0, 0), (wide / 2.0, deep)).Corner((wide / 2.0, 0), 0, 90)
            .Say($"{wide}", wide / 2.0, -u).Say($"{deep}", wide / 2.0 - u * 1.1, deep * 0.36).Say("שטח ?", wide * 0.5 + u * 3.4, deep * 0.72, asked: true)
            .Done("משולש שהצלע שלו למעלה, והעומק שלו בקו מקווקו", "השטח");
    }

    /// <summary>A rectangle whose area is known, and something about its sides.</summary>
    public static Visual Area(int small, int large, string sides)
    {
        var u = large / 10.0;
        var high = Math.Max(small, large * 0.16);
        return new Sketch().Box(Second, 0, 0, large, high).Line(Strong, (0, high), (large, high)).Say($"{small * large}", large / 2.0, high / 2).Say(sides, large / 2.0, -u)
            .Say("?", large / 2.0, high + u * 1.1, asked: true).Done("מלבן, והשטח שלו כתוב בתוכו", "הצלע הארוכה");
    }

    /// <summary>A square of an unknown side and a bar that is known, with the area of both.</summary>
    public static Visual SquareAndMore(int more, int all)
    {
        var s = new Sketch().Box(Main, 0, 0, 5, 5).Box(Second, 5.6, 0, 2.4, 5).Say("x·x", 2.5, 2.5).Say($"{more}", 6.8, 2.5);
        Span(s, 0, 8, -0.8, $"{all}", over: true);
        Span(s, 0, 5, 5.8, "x = ?", asked: true);
        return s.Done("ריבוע שהצלע שלו היא x, ולידו חלק ידוע. למעלה כתוב כמה שניהם ביחד", "הצלע של הריבוע");
    }

    /// <summary>A curve that goes down and up again. Its lowest place is at <paramref name="at"/>.</summary>
    public static Visual Valley(int at, int lowest)
    {
        _ = at;
        var up = 1.6 + Math.Min(lowest, 9) * 0.3;
        (double X, double Y) On(double x) => (4.5 + x * 1.4, -up - x * x * 0.65);
        var s = new Sketch().Line(Dashed, (0, 0), (9.4, 0)).Line(Dashed, (0, 0), (0, -up - 6));
        for (var x = -3.0; x < 2.99; x += 0.5)
            s.Line(Strong, On(x), On(x + 0.5));
        return s.Oval(On(0), 0.28, 0.28, Second).Line(Dashed, On(0), (4.5, 0)).Line(Dashed, On(0), (0, -up)).Say($"{lowest}", -0.9, -up).Say("?", 4.5, 1.2, asked: true)
            .Done("קו שיורד ואז עולה, והמקום הכי נמוך שלו מסומן", "המספר שמתחת למקום הכי נמוך");
    }

    /// <summary>A wheel in equal parts, some of them gold.</summary>
    public static Visual Wheel(int all, int gold)
    {
        var s = new Sketch();
        for (var i = 0; i < all; i++)
        {
            double from = -90 + i * 360.0 / all, turn = 360.0 / all;
            var bends = (int)Math.Ceiling(turn / 15);
            s.Shape(i < gold ? Light : Second, [(0, 0), .. Enumerable.Range(0, bends + 1).Select(k => Polar(from + turn * k / bends, 4))]);
        }
        return s.Say("?", 5.8, 0, asked: true).Done("גלגל בחלקים שווים, וחלק מהם בזהב", "הסיכוי לזהב בשתי הפעמים");
    }

    /// <summary>Things to draw from without looking: first those that are looked for, in gold.</summary>
    public static Visual Draw(int wanted, int others, bool twice) =>
        Bag([(wanted, Light, 0.5), (others, Second, 0.5)], "קופסה. מה שמחפשים צבוע בזהב, וכל השאר בצבע אחר", twice ? "הסיכוי שזה יקרה בשתי הפעמים" : "הסיכוי לזהב");

    /// <summary>The same number multiplied a few times, and then a few more.</summary>
    public static Visual Factors(int factor, int first, int second)
    {
        var s = new Sketch();
        Piece One(int colour) => new(1, colour, first + second > 12 ? null : $"{factor}", Least: 0.9);
        Piece[] pieces = [.. Same(first, One(Main)), .. Same(second, One(Second))];
        var at = Strip(s, 0, Room(pieces), pieces);
        Span(s, 0, at[first] - 0.1, -0.8, $"{first}", over: true);
        Span(s, at[first] + 0.1, at[^1], -0.8, $"{second}", over: true);
        Span(s, 0, at[^1], 2.8, "?", asked: true);
        return s.Done("שורה של גורמים: קודם הראשונים, ואחריהם עוד", "כמה גורמים יש ביחד");
    }

    /// <summary>A whole that grew by a part of itself.</summary>
    public static Visual PercentMore(int percent, int all)
    {
        var s = new Sketch();
        Piece[] pieces = [new(100, Second, $"{all}"), new(percent, Main, $"{percent}%")];
        var at = Strip(s, 0, Room(pieces), pieces);
        Span(s, 0, at[^1], 2.8, "?", asked: true);
        return s.Done("פס שלם, ואחריו התוספת באחוזים", "השלם עם התוספת");
    }

    // ---- The makers of questions with no story that fit a story as they are. ----

    public static Visual GroupsOf(int all, int groups, int asked = 1) => Groups(all, groups, asked, "קבוצות שוות, והקבוצות ששואלים עליהן צבועות", "כמה יש בקבוצות הצבועות");
    public static Visual PercentOf(int percent, int all) => Percent(percent, all, of: true);
    public static Visual PercentLess(int percent, int all) => Percent(percent, all, of: false);
    public static Visual Share(int a, int b, int rounds) => Makers["ratio-share"]([a, b, rounds]);
    public static Visual Cube(int side) => Box(side, side, side, "כמה יש בפנים", "?");
}
