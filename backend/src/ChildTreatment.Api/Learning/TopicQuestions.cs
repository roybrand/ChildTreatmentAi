using System.Globalization;
using static ChildTreatment.Api.Learning.HelpBank;
using static ChildTreatment.Api.Learning.QuestionBank;

namespace ChildTreatment.Api.Learning;

/// <summary>
/// The questions of the sub-topics that are more than one sum: word problems, graphs, circles, solids, and the
/// reasoning in a proof. Each question is made together with everything that teaches it: the steps, the common
/// mistakes, the picture that is moved until the idea shows, and a smaller question. All of it comes from the same
/// numbers, and no model is involved. A mathematics teacher should read it before release.
/// </summary>
public static partial class TopicQuestions
{
    private const string M = "−";

    public static IReadOnlyDictionary<string, Func<Random, Question>> Makers { get; } =
        new Dictionary<string, Func<Random, Question>>(Grades5To8().Concat(Grade9()));

    // ---- Putting a question together ----

    private static string Hours(int n) => n switch { 1 => "שעה אחת", 2 => "שעתיים", _ => $"{n} שעות" };

    /// <param name="move">The picture of the help. It also plays by itself beside the solution, except for scales, which are moved by hand.</param>
    private static Question Ask(string text, string? math, Rational answer, HelpTry move, HelpSmall small, params Line[] steps) =>
        Helped(new Question(new Line(text, math), answer, steps), move, small);

    /// <summary>A question whose answer is chosen. Each wrong choice has its own explanation.</summary>
    private static Question Choose(
        Random r, string text, string? math, string right, (string Text, string Hint)[] wrong, HelpTry move, HelpSmall small, params Line[] steps)
    {
        List<(string Text, string? Hint)> all =
            [(right, null), .. wrong.Where(w => w.Text != right).DistinctBy(w => w.Text).Take(2).Select(w => (w.Text, (string?)w.Hint))];
        all = [.. all.OrderBy(_ => r.Next())];
        var question = new Question(new Line(text, math), all.FindIndex(c => c.Hint is null), steps, Choices: [.. all.Select(c => c.Text)],
            Slips: [.. all.Select((c, i) => (c.Hint, i)).Where(c => c.Hint is not null).Select(c => new Slip(c.i, c.Hint!))]);
        return Helped(question, move, small);
    }

    private static Question Helped(Question question, HelpTry move, HelpSmall small) => question with
    {
        Try = move,
        Small = small,
        Visual = move.Kind == "scales" ? null : new Visual(move.Kind, move.Numbers, move.Labels, move.Found, move.Goal, move.Frames.Count),
    };

    /// <summary>The picture of a question: the first frame of a picture that moves, standing still.</summary>
    private static Visual Seen(string kind, int[] numbers, string caption, string[]? labels = null) => new(kind, numbers, labels, caption);

    /// <summary>With a drawing of what is given.</summary>
    private static Question Drawn(this Question question, Visual figure) => question with { Figure = figure };

    private static Question Wrong(this Question question, params (Rational? Wrong, string Hint)[] slips) =>
        question with { Slips = Slips(question.Answer, slips) };

    /// <summary>A number of hundredths, written as a decimal.</summary>
    private static string D(int hundredths) => (hundredths / 100m).ToString("0.##", CultureInfo.InvariantCulture);

    private static int Sign(Random r) => IsEasy(r) || r.Next(2) == 0 ? 1 : -1;

    private static T[] Mixed<T>(Random r, params T[] items) => [.. items.OrderBy(_ => r.Next())];

    // The sides of right triangles whose three sides are whole numbers.
    private static (int A, int B, int C) Right(Random r) =>
        IsEasy(r) ? Pick(r, (3, 4, 5), (6, 8, 10)) : Pick(r, (3, 4, 5), (6, 8, 10), (5, 12, 13), (9, 12, 15));

    private static Dictionary<string, Func<Random, Question>> Grades5To8() => new()
    {
        // ---- Grades 5 and 6 ----
        ["decimals"] = r =>
        {
            if (r.Next(2) == 0)
            {
                // Tenths against hundredths, with more digits on the smaller one.
                int t = R(r, 2, 9), h = 10 * R(r, 1, t - 1) + R(r, 1, 9);
                string big = D(10 * t), small = D(h);
                return Choose(r, "איזה מספר גדול יותר?", null, big,
                    [(small, $"יש בו יותר ספרות, אבל הוא קטן יותר: {h} מאיות הן פחות מ-{10 * t} מאיות.")],
                    Stages("hundred", [10 * t, h, 0], "כל ריבוע גדול הוא 1 שלם. צבעו בכל אחד את המספר שלו.",
                        $"ב-{big} צבועות {10 * t} משבצות, וב-{small} רק {h}. לכן {big} גדול יותר.",
                    [
                        new(null, "כל ריבוע חתוך ל-100 משבצות. עמודה שלמה היא עשירית."),
                        new($"{big} = {t}0/100", $"צבענו {t} עמודות שלמות."),
                        new($"{big} > {small}", $"ובריבוע השני צבענו {h} משבצות."),
                    ]),
                    S($"כמה משבצות מתוך 100 צובעים בשביל {big}?", null, 10 * t, $"{t} עשיריות הן {t} עמודות של 10.", $"{t}·10 = {10 * t}"),
                    new Line("כדי להשוות, כותבים לשני המספרים אותה כמות של ספרות אחרי הנקודה. אפס בסוף לא משנה את המספר.", $"{big} = {big}0"),
                    new Line($"עכשיו משווים מאיות: {10 * t} מאיות מול {h} מאיות.", $"{big}0 > {small}"));
            }
            int x = R(r, 1, 5), y = 10 * R(r, 1, 4) + R(r, 1, 9), sum = 10 * x + y;
            return Choose(r, "חשבו.", $"{D(10 * x)} + {D(y)}", D(sum),
                [
                    (D(x + y), $"ה-{x} הוא עשיריות, ולכן הוא {10 * x} מאיות. מחברים עשיריות עם עשיריות."),
                    ($"0.{x}{y}", "כאן הספרות נכתבו זו אחרי זו. בחיבור שמים נקודה מתחת לנקודה, ומחברים כל מקום לחוד."),
                ],
                Stages("hundred", [10 * x, y, 1], "הריבוע הגדול הוא 1 שלם. צבעו בו את שני המספרים.",
                    $"יחד צבועות {sum} משבצות מתוך 100. זה {D(sum)}.",
                [
                    new(null, "הריבוע חתוך ל-100 משבצות. עמודה שלמה היא עשירית."),
                    new($"{D(10 * x)} = {10 * x}/100", $"צבענו {10 * x} משבצות: {D(10 * x)}."),
                    new($"{D(10 * x)} + {D(y)} = {D(sum)}", $"והוספנו עוד {y} משבצות."),
                ]),
                S($"כמה מאיות יש ב-{D(10 * x)}?", $"{x}/10 = □/100", 10 * x, "בכל עשירית יש 10 מאיות.", $"{x}·10 = {10 * x}"),
                new Line("כותבים לשני המספרים אותה כמות של ספרות אחרי הנקודה.", $"{D(10 * x)} = {D(10 * x)}0"),
                new Line("מחברים מאיות עם מאיות.", $"{10 * x} + {y} = {sum}"),
                new Line($"{sum} מאיות הן:", $"{D(10 * x)}0 + {D(y)} = {D(sum)}"));
        },
        ["fraction-multiply"] = r =>
        {
            if (r.Next(5) < 3)
            {
                int b = R(r, 2, 5), d = R(r, 2, 5), a = R(r, 1, b - 1), c = R(r, 1, d - 1);
                var answer = new Rational(a * c, b * d);
                List<Line> steps =
                [
                    new($"כפל של שברים הוא חלק מתוך חלק: לוקחים {c}/{d} מתוך {a}/{b}."),
                    new("כופלים מונה במונה, ומכנה במכנה.", $"{a}/{b} · {c}/{d} = {a * c}/{b * d}"),
                ];
                if (answer.Denominator != b * d)
                    steps.Add(new Line("מצמצמים.", $"{a * c}/{b * d} = {answer}"));
                return Ask("חשבו. אפשר לכתוב את התשובה כשבר.", $"{a}/{b} · {c}/{d}", answer,
                    Stages("fraction-area", [a, b, c, d], $"הריבוע הוא 1 שלם. צבעו {a}/{b} ממנו, ואז קחו {c}/{d} מהצבוע.",
                        $"הריבוע נחתך ל-{b * d} חלקים שווים, ולקחנו {a * c} מהם: {a * c}/{b * d}.",
                    [
                        new(null, "זה שלם אחד."),
                        new($"{a}/{b}", $"חתכנו ל-{b} עמודות, וצבענו {a}."),
                        new($"{a}/{b} · {c}/{d} = {a * c}/{b * d}", $"חתכנו גם ל-{d} שורות, ולקחנו {c} מהן."),
                    ]),
                    S($"חותכים ריבוע ל-{b} עמודות ול-{d} שורות. כמה חלקים יש?", null, b * d, "עמודות כפול שורות.", $"{b}·{d} = {b * d}"),
                    [.. steps]).Wrong(
                    (Frac(a * c, b + d), "המונה נכון. גם את המכנים כופלים, ולא מחברים: חותכים לאורך וגם לרוחב."),
                    (Frac(a + c, b + d), "כאן חוברו המונים וחוברו המכנים. בכפל של שברים כופלים: מונה במונה, ומכנה במכנה."));
            }
            int k = R(r, 2, 8), part = R(r, 2, 6);
            return Ask("חשבו.", $"{k} : 1/{part}", k * part,
                T("groups", [k, part], $"בכל קבוצה שלם אחד, חתוך ל-{part} חלקים. סמנו את כל השלמים: {k}.",
                    $"ב-{k} שלמים יש {k * part} חלקים של 1/{part}.", k,
                    To(0, k).Select(i => new HelpFrame($"{i}·{part} = {i * part}", $"שלמים מסומנים: {i}. חלקים: {i * part}."))),
                S($"חותכים פיצה אחת לחלקים של 1/{part}. כמה חלקים יוצאים?", null, part, $"בכל שלם יש {part} חלקים כאלה.", $"{part}·1/{part} = 1"),
                new Line($"חילוק שואל: כמה פעמים נכנס 1/{part} בתוך {k}?"),
                new Line($"בשלם אחד הוא נכנס {part} פעמים, ויש {k} שלמים.", $"{k}·{part} = {k * part}")).Wrong(
                (Frac(k, part), $"כאן כפלנו ב-1/{part}. השאלה היא כמה חלקים קטנים נכנסים, ולכן התוצאה גדולה."),
                (part, $"זה מה שנכנס בשלם אחד. כאן יש {k} שלמים."));
        },

        // ---- Grade 7: signed numbers and axes ----
        ["signed-order"] = r =>
        {
            if (r.Next(2) == 0)
            {
                var a = R(r, 2, 15);
                var v = r.Next(3) == 0 ? a : -a;
                var side = v < 0 ? "ימינה" : "שמאלה";
                return Ask($"מהו המספר הנגדי ל-{L(Bare(v))}?", null, -v,
                    Stages("walk", [v, 0, -v], $"התחילו ב-{L(Bare(v))}, עברו דרך 0, והמשיכו בדיוק אותו מרחק.",
                        $"המספר הנגדי נמצא באותו מרחק מ-0, מהצד השני: {L(Bare(-v))}.",
                    [
                        new(Bare(v), "כאן מתחילים."),
                        new("0", $"הלכנו {a} צעדים {side}, והגענו ל-0."),
                        new(Bare(-v), $"ועוד {a} צעדים {side}."),
                    ]),
                    S($"כמה צעדים יש מ-{L(Bare(v))} עד 0?", null, a, "סופרים את הצעדים על ציר המספרים.", $"|{Bare(v)}| = {a}"),
                    new Line("שני מספרים נגדיים נמצאים באותו מרחק מ-0, אחד מכל צד."),
                    new Line($"המרחק של {L(Bare(v))} מ-0 הוא {a}. מהצד השני, באותו מרחק, נמצא:", Bare(-v))).Wrong(
                    (v, "זה המספר עצמו. המספר הנגדי נמצא מהצד השני של 0."),
                    (0, "0 נמצא בדיוק באמצע, בין המספר לבין המספר הנגדי לו."));
            }
            int near = R(r, 1, 12), far = near + R(r, 1, 8);
            return Choose(r, "איזה מספר גדול יותר?", null, Bare(-near),
                [(Bare(-far), $"{far} גדול מ-{near}, אבל מתחת ל-0 זה מתהפך: {L(Bare(-far))} רחוק יותר משמאל, ולכן הוא קטן יותר.")],
                T("walk", [-far, -near, 0], $"התחילו ב-{L(Bare(-far))}, וצעדו אל {L(Bare(-near))}. לאיזה צד הולכים?",
                    $"הלכנו ימינה, וימינה המספרים גדלים. לכן {L(Bare(-near))} גדול יותר.", 1,
                [
                    new(Bare(-far), "כאן מתחילים."),
                    new($"{Bare(-far)} < {Bare(-near)}", $"הלכנו {far - near} צעדים ימינה."),
                    new($"{Bare(-near)} < 0", "ואם ממשיכים ימינה, מגיעים ל-0."),
                ]),
                S($"אתמול היו {L(Bare(-far))} מעלות, והיום {L(Bare(-near))}. מתי חם יותר?", null, "היום", ["אתמול", "היום"], "ככל שקרובים יותר ל-0, פחות קר.", $"{Bare(-far)} < {Bare(-near)}"),
                new Line("על ציר המספרים, מי שנמצא מימין גדול יותר."),
                new Line($"{L(Bare(-near))} קרוב יותר ל-0, ולכן הוא מימין.", $"{Bare(-far)} < {Bare(-near)}"));
        },
        ["point-on-axes"] = r =>
        {
            int x = R(r, 1, 5) * Sign(r), y = R(r, 1, 5) * Sign(r);
            if (Math.Abs(x) == Math.Abs(y))
                y = y > 0 ? y % 5 + 1 : -(-y % 5 + 1);
            string P(int a, int b) => $"({Bare(a)}, {Bare(b)})";
            var across = $"{Math.Abs(x)} צעדים {(x > 0 ? "ימינה" : "שמאלה")}";
            var up = $"{Math.Abs(y)} צעדים {(y > 0 ? "למעלה" : "למטה")}";
            return Choose(r, "מהם השיעורים של הנקודה?", null, P(x, y),
                [
                    (P(y, x), "המספרים נכונים, והסדר הפוך: קודם כותבים כמה הולכים לצדדים, ורק אחר כך כמה למעלה או למטה."),
                    (r.Next(2) == 0 ? P(-x, y) : P(x, -y), "הגודל נכון, והסימן לא. ימינה ולמעלה זה פלוס. שמאלה ולמטה זה מינוס."),
                ],
                Stages("plane", [x, y], "התחילו ב-0, וצעדו עד הנקודה: קודם לצדדים, ואחר כך למעלה או למטה.",
                    $"הלכנו {across}, ואחר כך {up}. לכן כותבים {L(P(x, y))}.",
                [
                    new(P(0, 0), "כאן נפגשים שני הצירים."),
                    new(P(x, 0), $"הלכנו {across}. זה שיעור ה-x."),
                    new(P(x, y), $"ועכשיו {up}. זה שיעור ה-y."),
                ]),
                S($"הולכים מ-0 {across}. מהו x?", null, x, "ימינה זה פלוס, ושמאלה זה מינוס.", $"x = {Bare(x)}"),
                new Line($"מתחילים ב-0 והולכים לצדדים: {across}.", $"x = {Bare(x)}"),
                new Line($"אחר כך הולכים {up}.", $"y = {Bare(y)}"),
                new Line("כותבים בסוגריים, קודם את x ואחר כך את y.", P(x, y))) with
            {
                Picture = Seen("plane", [x, y], $"הנקודה נמצאת {across} מ-0, ו-{up}."),
            };
        },

        // ---- Grade 7: shapes ----
        ["quadrilateral-area"] = r =>
        {
            if (r.Next(2) == 0)
            {
                int b = R(r, 4, 12), h = R(r, 3, 8), side = h + R(r, 1, 3);
                return Ask($"במקבילית, אורך צלע אחת הוא {b} ס\"מ, והגובה אליה הוא {h} ס\"מ. אורך הצלע השנייה הוא {side} ס\"מ. מהו שטח המקבילית בסמ\"ר?", null, b * h,
                    Stages("to-rectangle", [b, h], "גזרו משולש מצד אחד של המקבילית, והעבירו אותו לצד השני.",
                        $"התקבל מלבן של {b} על {h}, באותו שטח: {b * h}.",
                    [
                        new(null, "זו המקבילית. הקו המקווקו הוא הגובה."),
                        new(null, "גזרנו משולש לאורך הגובה."),
                        new($"{b}·{h} = {b * h}", "המשולש עבר לצד השני, ושום דבר לא נוסף ולא נעלם."),
                    ]),
                    S($"מהו השטח של מלבן של {b} על {h} ס\"מ, בסמ\"ר?", null, b * h, "אורך כפול רוחב.", $"{b}·{h} = {b * h}"),
                    new Line("אם גוזרים משולש מצד אחד של המקבילית ומעבירים לצד השני, מקבלים מלבן. הגובה הוא הרוחב שלו."),
                    new Line("לכן השטח הוא הצלע כפול הגובה אליה. הצלע השנייה משופעת, ולא צריך אותה.", $"{b}·{h} = {b * h}")).Wrong(
                    (b * side, "כאן כפלנו בצלע המשופעת. השטח הוא הצלע כפול הגובה, הקו שעומד ישר."),
                    (Whole(b * h, 2), "חצי לוקחים במשולש. מקבילית שווה למלבן שלם."),
                    (b + h, "זה חיבור. בשטח כופלים.")).Drawn(Figures.Parallelogram(b, h, side));
            }
            int top = R(r, 2, 6), bottom = top + 2 * R(r, 1, 4), high = R(r, 3, 8), area = (top + bottom) * high / 2;
            return Ask($"בטרפז, אורכי שני הבסיסים הם {bottom} ס\"מ ו-{top} ס\"מ, והגובה הוא {high} ס\"מ. מהו שטח הטרפז בסמ\"ר?", null, area,
                Stages("two-trapezoids", [bottom, top, high], "הצמידו לטרפז עוד אחד בדיוק כמוהו, הפוך.",
                    $"שניהם יחד הם מקבילית של {bottom + top} על {high}. הטרפז הוא חצי ממנה: {area}.",
                [
                    new(null, $"זה הטרפז. הבסיסים: {bottom} ו-{top}."),
                    new($"{bottom} + {top} = {bottom + top}", "עם טרפז הפוך לידו מקבלים מקבילית."),
                    new($"{bottom + top}·{high} : 2 = {area}", "הטרפז שלנו הוא בדיוק חצי."),
                ]),
                S($"מקבילית שטחה {2 * area} סמ\"ר. חותכים אותה לשני חלקים שווים. מהו שטח כל חלק?", null, area, "מחלקים לשתיים.", $"{2 * area} : 2 = {area}"),
                new Line("שני טרפזים שווים, אחד מהם הפוך, יוצרים יחד מקבילית. אורך הצלע שלה הוא שני הבסיסים יחד.", $"{bottom} + {top} = {bottom + top}"),
                new Line("השטח של המקבילית:", $"{bottom + top}·{high} = {2 * area}"),
                new Line("הטרפז הוא חצי ממנה.", $"{2 * area} : 2 = {area}")).Wrong(
                (2 * area, "זה השטח של שני טרפזים יחד. נשאר לחלק ב-2."),
                (bottom * high, "כאן כפלנו רק בבסיס הגדול. מחברים את שני הבסיסים, ואז כופלים בגובה ומחלקים ב-2.")).Drawn(Figures.Trapezoid(bottom, top, high, "טרפז, והגובה שלו בקו מקווקו", "השטח"));
        },
        ["circle"] = r =>
        {
            if (r.Next(2) == 0)
            {
                int q = R(r, 2, 12), d = 2 * q;
                return Ask($"רדיוס המעגל הוא {q} ס\"מ. ההיקף שלו, בס\"מ, הוא מספר כפול π. מהו המספר?", "□·π", d,
                    Stages("roll", [q], "גלגלו את הגלגל סיבוב שלם, וראו כמה קטרים נכנסים בדרך.",
                        $"בסיבוב אחד עוברים קצת יותר מ-3 קטרים. למספר הזה קוראים π. לכן ההיקף הוא {d}·π.",
                    [
                        new($"{q} + {q} = {d}", $"הקטר, מצד לצד, הוא {d} ס\"מ."),
                        new($"{d}·1 = {d}", "הגלגל עבר קוטר אחד."),
                        new($"{d}·2 = {2 * d}", "שני קטרים."),
                        new($"{d}·3 = {3 * d}", "שלושה קטרים. הסיבוב עוד לא נגמר."),
                        new($"{d}·π", "ועוד קצת. עכשיו הסיבוב שלם."),
                    ]),
                    S($"הרדיוס הוא המרחק מהמרכז עד הקצה, וכאן הוא {q} ס\"מ. מהו הקוטר, המרחק מצד לצד?", null, d, "הקוטר הוא שני רדיוסים.", $"{q} + {q} = {d}"),
                    new Line("ההיקף הוא הדרך מסביב. הוא תמיד הקוטר כפול π, והמספר π הוא קצת יותר מ-3."),
                    new Line("הקוטר הוא המרחק מצד לצד דרך המרכז: שני רדיוסים.", $"2·{q} = {d}"),
                    new Line("וההיקף הוא:", $"{d}·π")).Wrong(
                    (q, "זה הרדיוס, מהמרכז עד הקצה. ההיקף נמדד לפי הקוטר, שהוא שני רדיוסים."),
                    (q * q, "רדיוס כפול רדיוס שייך לשטח. ההיקף הוא הדרך מסביב: קוטר כפול π.")).Drawn(Figures.Circle(q, area: false));
            }
            var c = R(r, 2, 10);
            return Ask($"רדיוס העיגול הוא {c} ס\"מ. השטח שלו, בסמ\"ר, הוא מספר כפול π. מהו המספר?", "□·π", c * c,
                Stages("circle-slices", [c], "חתכו את העיגול לפרוסות, וסדרו אותן בשורה.",
                    $"יוצא כמעט מלבן: הרוחב הוא הרדיוס, {c}, והאורך הוא {c}·π. השטח הוא {c * c}·π.",
                [
                    new(null, $"זה העיגול. הרדיוס שלו {c}."),
                    new(null, "חתכנו אותו לפרוסות דקות."),
                    new($"{c}·{c} = {c * c}", "הפרוסות מסודרות, אחת למעלה ואחת למטה."),
                ]),
                S($"מהו השטח של ריבוע שהצלע שלו היא {c} ס\"מ, בסמ\"ר?", null, c * c, "צלע כפול צלע.", $"{c}·{c} = {c * c}"),
                new Line("שטח עיגול הוא רדיוס כפול רדיוס, כפול π. המספר π הוא קצת יותר מ-3."),
                new Line("לכן כופלים את הרדיוס בעצמו.", $"{c}·{c} = {c * c}"),
                new Line("והשטח הוא:", $"{c * c}·π")).Wrong(
                (2 * c, "זה הקוטר, והוא שייך להיקף. בשטח כופלים את הרדיוס בעצמו."),
                (c, "זה הרדיוס. בשטח כופלים אותו בעצמו.")).Drawn(Figures.Circle(c, area: true));
        },
        ["compare-angles"] = r =>
        {
            if (r.Next(2) == 0)
            {
                var a = r.Next(5) == 0 ? 90 : Pick(r, R(r, 15, 80), R(r, 100, 170));
                string Name(int angle) => angle < 90 ? "חדה" : angle == 90 ? "ישרה" : "קהה";
                string About(string name) => name switch
                {
                    "חדה" => "זווית חדה קטנה מ-90°, כמו קצה של פרוסת פיצה.",
                    "ישרה" => "זווית ישרה היא בדיוק 90°, כמו פינה של דף.",
                    _ => "זווית קהה גדולה מ-90°, כמו דלת שנפתחה מאוד.",
                };
                return Choose(r, $"איזו זווית היא זווית של {a}°?", null, Name(a),
                    [.. new[] { "חדה", "ישרה", "קהה" }.Select(n => (n, About(n)))],
                    Stages("two-angles", [a, 100, 90, 70], "הניחו על הזווית פינה של דף, שהיא 90°.",
                        $"{a}° {(a < 90 ? "קטנה מהפינה של הדף, ולכן הזווית חדה" : a == 90 ? "בדיוק כמו הפינה של הדף, ולכן הזווית ישרה" : "גדולה מהפינה של הדף, ולכן הזווית קהה")}.",
                    [
                        new($"{a}", "א היא הזווית שבשאלה, וב היא פינה של דף."),
                        new(a < 90 ? $"{a} < 90" : a == 90 ? "90 = 90" : $"{a} > 90", "הנחנו אותן זו על זו."),
                    ], ["א", "ב"]),
                    S("כמה מעלות יש בפינה של דף?", null, "90", ["45", "90", "180"], "פינה של דף היא זווית ישרה.", "90 + 90 = 180"),
                    new Line("משווים לזווית ישרה, שהיא 90°, כמו פינה של דף.", a < 90 ? $"{a} < 90" : a == 90 ? "90 = 90" : $"{a} > 90"),
                    new Line($"{About(Name(a))} לכן הזווית הזו {Name(a)}.")).Drawn(Figures.Kind(a));
            }
            int big = R(r, 50, 130), less = big - R(r, 15, 30);
            var first = r.Next(2) == 0;
            // The smaller angle has the longer lines: it is the opening that counts.
            int[] both = first ? [big, 62, less, 100] : [less, 100, big, 62];
            var (right, other) = first ? ("זווית א", "זווית ב") : ("זווית ב", "זווית א");
            return Choose(r, "איזו זווית גדולה יותר?", null, right,
                [(other, "הקווים שלה ארוכים יותר, אבל הזווית היא הפתח שביניהם, והוא קטן יותר.")],
                Stages("two-angles", both, "הזיזו את זווית ב והניחו אותה על זווית א.",
                    $"ל{right} יש פתח גדול יותר. אורך הקווים לא משנה.",
                [
                    new(null, "לאחת הזוויות יש קווים ארוכים יותר."),
                    new($"{big} > {less}", $"הפתחים: {both[0]}° ו-{both[2]}°."),
                ], ["א", "ב"]),
                S("מאריכים את שני הקווים של זווית, בלי לפתוח ובלי לסגור. מה קורה לזווית?", null, "לא משתנה", ["גדלה", "לא משתנה", "קטנה"], "הזווית היא הפתח, והוא נשאר כמו שהיה.", null),
                new Line("זווית היא הפתח בין שני קווים. אורך הקווים לא משנה את הפתח."),
                new Line($"מניחים אותן זו על זו. הפתחים הם {both[0]}° ו-{both[2]}°.", $"{big} > {less}")) with
            {
                Picture = Seen("two-angles", both, $"שתי זוויות. הפתח של זווית א הוא {both[0]}°, והפתח של זווית ב הוא {both[2]}°.", ["א", "ב"]),
            };
        },
        ["parallel-angles"] = r =>
        {
            int a = R(r, 30, 150), kind = r.Next(3);
            if (a is > 84 and < 96)
                a += 15;
            var (name, answer) = kind switch
            {
                0 => ("הזווית המתאימה לה", a),
                1 => ("הזווית המתחלפת איתה", a),
                _ => ("הזווית שצמודה לזווית המתאימה לה", 180 - a),
            };
            var why = kind switch
            {
                0 => "זוויות מתאימות נמצאות באותו מקום בשתי הפינות, ולכן הן שוות.",
                1 => "זוויות מתחלפות נמצאות משני צדי הקו החותך. מסובבים חצי סיבוב ומגיעים מאחת לשנייה, ולכן הן שוות.",
                _ => "הזווית המתאימה שווה לזו שבשאלה, והצמודה לה משלימה אותה לקו ישר, 180°.",
            };
            List<HelpFrame> frames =
            [
                new($"{a}", "קו אחד חותך שני ישרים מקבילים."),
                new($"{a} = {a}", "הורדנו את הזווית אל הישר השני, בלי לסובב. זו הזווית המתאימה."),
            ];
            if (kind > 0)
                frames.Add(kind == 1 ? new($"{a} = {a}", "סובבנו אותה חצי סיבוב. זו הזווית המתחלפת.") : new($"180 {M} {a} = {180 - a}", "וזו הזווית שצמודה אליה."));
            List<Line> steps = [new("כשהישרים מקבילים, הקו החותך פוגש את שניהם באותה זווית. אפשר להוריד את הזווית מהישר הראשון אל השני.")];
            steps.Add(kind == 2 ? new("הזווית המתאימה שווה לזו שבשאלה, והצמודה לה משלימה אותה ל-180°:", $"180 {M} {a} = {180 - a}") : new($"{why} לכן גם היא:", $"{a}"));
            return Ask($"שני הישרים מקבילים. אחת הזוויות היא {a}°. בת כמה מעלות {name}, זו שמסומנת בסימן שאלה?", null, answer,
                Stages("parallel", [a, kind], "הזיזו את הזווית הצבועה אל הישר השני.", $"{why} היא בת {answer}°.", [.. frames]),
                kind == 2
                    ? S("שתי זוויות צמודות יחד הן קו ישר. אחת מהן היא 100°. כמה מעלות בשנייה?", null, 80, "מה שחסר עד 180.", $"180 {M} 100 = 80")
                    : S("מזיזים זווית למקום אחר, בלי לפתוח אותה ובלי לסגור. מה קורה לגודל שלה?", null, "לא משתנה", ["גדל", "לא משתנה", "קטן"], "הפתח נשאר אותו פתח.", null),
                [.. steps]).Wrong(
                (180 - a, "זו זווית שצמודה אליה, שמשלימה אותה לקו ישר. כאן מחפשים זווית ששווה לה."),
                (kind == 2 ? a : null, "זו הזווית המתאימה. סימן השאלה נמצא לידה, בזווית הצמודה."),
                (a < 90 ? 90 - a : null, "90° היא זווית ישרה, והיא לא מופיעה כאן.")) with
            {
                Picture = Seen("parallel", [a, kind], $"שני ישרים מקבילים וקו שחותך אותם. זווית אחת היא {a}°, וסימן השאלה נמצא על {name}."),
            };
        },
        ["prism"] = r =>
        {
            var (a, b, c) = Right(r);
            var high = R(r, 2, 10);
            var bottom = a * b / 2;
            if (r.Next(2) == 0)
                return Ask($"בסיס המנסרה הוא משולש ישר זווית שניצביו {a} ס\"מ ו-{b} ס\"מ. גובה המנסרה הוא {high} ס\"מ. מהו הנפח בסמ\"ק?", null, bottom * high,
                    Stages("prism", [a, b, high], "התחילו מהבסיס, והרימו אותו עד הגובה.", $"הבסיס הוא {bottom}, והוא עולה לגובה {high}. הנפח הוא {bottom * high}.",
                    [
                        new($"{a}·{b} : 2 = {bottom}", "זה הבסיס: משולש, חצי ממלבן."),
                        new($"{bottom}·1 = {bottom}", "שכבה אחת, בגובה 1."),
                        new($"{bottom}·{high} = {bottom * high}", $"כל השכבות, עד גובה {high}."),
                    ]),
                    S($"מהו שטח המשולש? הניצבים הם {a} ו-{b}.", $"{a}·{b} : 2", bottom, "חצי ממלבן באותן צלעות.", $"{a}·{b} : 2 = {bottom}"),
                    new Line("קודם השטח של הבסיס. משולש ישר זווית הוא חצי ממלבן.", $"{a}·{b} : 2 = {bottom}"),
                    new Line("הנפח הוא שטח הבסיס כפול הגובה.", $"{bottom}·{high} = {bottom * high}")).Wrong(
                    (a * b * high, "זה הנפח של תיבה שלמה. הבסיס כאן הוא משולש, ולכן לוקחים חצי."),
                    (bottom, "זה השטח של הבסיס. נשאר לכפול בגובה.")).Drawn(Figures.Prism(a, b, null, high));
            int around = (a + b + c) * high, all = around + 2 * bottom;
            return Ask($"בסיס המנסרה הוא משולש ישר זווית שצלעותיו {a}, {b} ו-{c} ס\"מ. גובה המנסרה הוא {high} ס\"מ. מהו שטח הפנים בסמ\"ר?", null, all,
                Stages("net", [a, b, c, high], "פתחנו את המנסרה כמו קופסה. הניחו את הפאות אחת אחרי השנייה.",
                    $"שלושה מלבנים ושני משולשים, ויחד {all}.",
                [
                    new(null, "למנסרה יש 5 פאות: 3 מלבנים ו-2 משולשים."),
                    new($"{a}·{high} = {a * high}", "מלבן ראשון."),
                    new($"{a * high} + {b * high} = {(a + b) * high}", "מלבן שני."),
                    new($"{(a + b) * high} + {c * high} = {around}", "מלבן שלישי. זו המעטפת."),
                    new($"{around} + {bottom} + {bottom} = {all}", "ושני המשולשים, למעלה ולמטה."),
                ]),
                S($"שלושת המלבנים יחד הם מלבן ארוך: האורך הוא כל הדרך מסביב למשולש, {a} + {b} + {c}. מהו האורך?", null, a + b + c, "מחברים את שלוש הצלעות.", $"{a} + {b} + {c} = {a + b + c}"),
                new Line("מחברים את כל הפאות. שלושת המלבנים יחד הם מלבן אחד: ההיקף של המשולש כפול הגובה.", $"({a} + {b} + {c})·{high} = {around}"),
                new Line("שני המשולשים, למעלה ולמטה, הם יחד מלבן שלם.", $"{a}·{b} = {a * b}"),
                new Line("מחברים הכול.", $"{around} + {a * b} = {all}")).Wrong(
                (around, "אלה שלושת המלבנים. יש עוד שני משולשים, למעלה ולמטה."),
                (around + bottom, "ספרתם משולש אחד. יש שניים, אחד למעלה ואחד למטה."),
                (bottom * high, "זה הנפח, כמה נכנס בפנים. שטח הפנים הוא כל הפאות מבחוץ.")).Drawn(Figures.Prism(a, b, c, high));
        },

        // ---- Grade 7: graphs ----
        ["read-graph"] = r =>
        {
            // A ride on a bicycle, hour after hour, sometimes resting.
            var ys = new int[7];
            for (var i = 1; i < 7; i++)
                ys[i] = ys[i - 1] + (i > 1 && ys[i - 1] != ys[i - 2] && r.Next(4) == 0 ? 0 : R(r, 2, 6));
            string[] names = ["שעות", "ק\"מ"];
            HelpTry Walk(int goal, string task, string found) => T("story-graph", ys, task, found, goal,
                ys.Select((y, i) => new HelpFrame($"({i}, {y})", i == 0 ? "כאן מתחילים: 0 שעות, 0 ק\"מ." : ys[i] == ys[i - 1] ? $"אחרי {Hours(i)}: {y} ק\"מ. הקו שטוח: הייתה מנוחה." : $"אחרי {Hours(i)}: {y} ק\"מ.")), names);
            var picture = Seen("story-graph", ys, string.Join(", ", ys.Select((y, i) => $"אחרי {Hours(i)}: {y} ק\"מ")) + ".", names);
            if (r.Next(2) == 0)
            {
                var k = r.Next(2, 7);
                return Ask($"הגרף מראה רכיבה על אופניים. כמה ק\"מ עברו אחרי {Hours(k)}?", null, ys[k],
                    Walk(k, $"הזיזו את הנקודה על הגרף עד {Hours(k)}.", $"אחרי {Hours(k)} הנקודה נמצאת בגובה {ys[k]}. זה מספר הקילומטרים."),
                    S("השעות כתובות למטה, לרוחב. איפה קוראים את הקילומטרים?", null, "לגובה", ["לרוחב", "לגובה"], "לרוחב קוראים את הזמן, ולגובה את הדרך.", null),
                    new Line($"מוצאים את {k} על הציר שלמטה, ציר השעות."),
                    new Line("עולים ישר למעלה עד הקו, ומשם הולכים לצד אל ציר הקילומטרים.", $"{ys[k]}")).Wrong(
                    (k, "זה מספר השעות, על הציר שלמטה. את הקילומטרים קוראים על הציר שלגובה."),
                    (ys[k - 1], $"זה הגובה אחרי {Hours(k - 1)}. צריך עוד צעד אחד ימינה.")) with { Picture = picture };
            }
            int from = r.Next(1, 4), to = from + r.Next(1, 3);
            if (ys[to] == ys[from])
                to++;
            return Ask($"הגרף מראה רכיבה על אופניים. כמה ק\"מ עברו בין שעה {from} לשעה {to}?", null, ys[to] - ys[from],
                Walk(to, $"עצרו בשעה {from} וזכרו את הגובה. משם המשיכו עד שעה {to}.", $"הגובה עלה מ-{ys[from]} ל-{ys[to]}. בין השעות עברו {ys[to] - ys[from]} ק\"מ."),
                S($"היו {ys[from]} ק\"מ, ועכשיו יש {ys[to]}. בכמה זה גדל?", null, ys[to] - ys[from], "מה שיש עכשיו, פחות מה שהיה.", $"{ys[to]} {M} {ys[from]} = {ys[to] - ys[from]}"),
                new Line($"קוראים מהגרף את הגובה בשעה {from} ואת הגובה בשעה {to}.", $"{ys[from]} ,  {ys[to]}"),
                new Line("מה שעברו ביניהן הוא ההפרש.", $"{ys[to]} {M} {ys[from]} = {ys[to] - ys[from]}")).Wrong(
                (ys[to], $"זו כל הדרך מההתחלה. מורידים את מה שכבר עברו עד שעה {from}."),
                (ys[from], $"זו הדרך עד שעה {from}. השאלה היא כמה נוסף אחריה."),
                (to - from, "אלה השעות שעברו. השאלה היא על הקילומטרים.")) with { Picture = picture };
        },
        ["change-rate"] = r =>
        {
            if (r.Next(2) == 0)
            {
                // Three parts of two hours each: up fast, up slowly, level, or down.
                var parts = Mixed(r, 4, r.Next(2) == 0 ? 1 : 0, -2);
                var ys = new int[7];
                ys[0] = r.Next(5, 10);
                for (var i = 1; i < 7; i++)
                    ys[i] = ys[i - 1] + parts[(i - 1) / 2];
                string[] names = ["שעות", "ס\"מ"];
                var target = Pick(r, parts);
                var what = target switch { 4 => "עלו הכי מהר", 1 => "עלו לאט", 0 => "לא עלו ולא ירדו", _ => "ירדו" };
                string Where(int part) => $"בין שעה {2 * part} ל-{2 * part + 2}";
                string Looks(int change) => change switch
                {
                    4 => "כאן הקו עולה תלול: 4 ס\"מ בכל שעה.",
                    1 => "כאן הקו עולה בעדינות: ס\"מ אחד בכל שעה.",
                    0 => "כאן הקו שטוח: הגובה לא משתנה.",
                    _ => "כאן הקו יורד: 2 ס\"מ בכל שעה.",
                };
                var at = Array.IndexOf(parts, target);
                var move = T("story-graph", ys, "הזיזו את הנקודה לאורך הגרף, ושימו לב לקו: עולה, שטוח או יורד.",
                    $"{Where(at)}: {Looks(target)[4..]} לכן כאן המים {what}.", 2 * at + 2,
                    ys.Select((y, i) => new HelpFrame($"({i}, {y})", i == 0 ? $"בהתחלה גובה המים {y} ס\"מ." : Looks(parts[(i - 1) / 2]))), names);
                return Choose(r, $"הגרף מראה את גובה המים בבריכה, בס\"מ. באיזה חלק המים {what}?", null, Where(at),
                    [.. Enumerable.Range(0, 3).Where(i => i != at).Select(i => (Where(i), Looks(parts[i])))], move,
                    S("הקו בגרף שטוח, בלי לעלות ובלי לרדת. מה קורה למים?", null, "לא משתנים", ["עולים", "לא משתנים", "יורדים"], "הגובה נשאר אותו גובה.", null),
                    new Line("קוראים את הגרף משמאל לימין. קו עולה: המים עולים. קו שטוח: לא משתנים. קו יורד: יורדים. קו תלול יותר: מהר יותר."),
                    new Line($"{Where(at)}: {Looks(target)[4..]}")) with
                {
                    Picture = Seen("story-graph", ys, string.Join(", ", ys.Select((y, i) => $"שעה {i}: {y} ס\"מ")) + ".", names),
                };
            }
            // A table: does it grow by the same amount every time?
            int start = R(r, 2, 9), step = R(r, 2, 6);
            var even = r.Next(2) == 0;
            int[] v = [start, start + step, start + 2 * step, start + 3 * step, start + 4 * step];
            if (!even)
            {
                var broken = r.Next(2, 5);
                var extra = r.Next(1, 3);
                for (var i = broken; i < 5; i++)
                    v[i] += extra;
            }
            var gaps = v.Zip(v.Skip(1), (x, y) => y - x).ToList();
            return Choose(r, $"מדדו צמח בכל שבוע, בס\"מ: {string.Join(", ", v)}. האם הוא גדל בקצב אחיד?", null, even ? "קצב אחיד" : "קצב לא אחיד",
                [(even ? "קצב לא אחיד" : "קצב אחיד", even ? "בודקים בכמה הוא גדל מכל שבוע לשבוע הבא. כאן זה תמיד אותו מספר." : "בודקים בכמה הוא גדל מכל שבוע לשבוע הבא. אחד מהם שונה מהאחרים.")],
                T("story-graph", v, "עברו משבוע לשבוע, ובדקו בכמה עלה הגובה.", even ? $"בכל שבוע נוספו {step}. הקצב אחיד, והקו ישר." : "לא בכל שבוע נוסף אותו מספר. הקצב לא אחיד, והקו נשבר.", 4,
                    v.Select((y, i) => new HelpFrame(i == 0 ? $"{y}" : $"{y} {M} {v[i - 1]} = {gaps[i - 1]}", i == 0 ? "כאן מתחילים." : $"בשבוע הזה נוספו {gaps[i - 1]}.")), ["שבועות", "ס\"מ"]),
                S("בכמה גדל הצמח בשבוע הראשון?", $"{v[1]} {M} {v[0]}", step, "מה שיש עכשיו, פחות מה שהיה.", $"{v[1]} {M} {v[0]} = {step}"),
                new Line("קצב אחיד אומר: בכל פעם נוסף אותו מספר. לכן בודקים את ההפרשים.", string.Join(" ,  ", gaps.Select((g, i) => $"{v[i + 1]} {M} {v[i]} = {g}"))),
                new Line(even ? "כל ההפרשים שווים, ולכן הקצב אחיד." : "ההפרשים לא כולם שווים, ולכן הקצב לא אחיד."));
        },

        // ---- Word problems ----
        ["word-equation"] = r =>
        {
            int a = R(r, 2, 9), x = R(r, 2, 12), b = R(r, 2, 20), c = a * x + b;
            var (story, named) = r.Next(4) switch
            {
                0 => ($"חושבים על מספר. מכפילים אותו ב-{a}, מוסיפים {b}, ומקבלים {c}. מהו המספר?", "המספר שחשבו עליו"),
                1 => ($"קונים {a} מחברות באותו מחיר, ועוד עט ב-{b} שקלים. משלמים {c} שקלים. כמה עולה מחברת אחת?", "המחיר של מחברת אחת"),
                2 => ($"במגרש היו {b} ילדים. הגיעו עוד {a} קבוצות שוות, ועכשיו יש {c} ילדים. כמה ילדים בכל קבוצה?", "מספר הילדים בכל קבוצה"),
                _ => ($"בקופה היו {b} שקלים. {a} שבועות הוסיפו לה כל שבוע אותו סכום, ועכשיו יש בה {c} שקלים. כמה הוסיפו בכל שבוע?", "הסכום של כל שבוע"),
            };
            return Ask(story, null, x,
                T("scales", [], $"בצד ימין {c}, כמו בסוף הסיפור. שנו את x עד ששני הצדדים מאוזנים.", $"המאזניים מאוזנים כש-x הוא {x}. זה {named}.", x,
                    Scales(12, i => a * i + b, _ => c, i => $"{a}·{i} + {b} = {a * i + b}")),
                S($"מורידים מ-{c} את ה-{b}. כמה נשאר בשביל כל ה-{a} יחד?", $"{c} {M} {b}", a * x, $"זה {L($"{a}·x")}. נשאר לחלק ב-{a}.", $"{c} {M} {b} = {a * x}"),
                new Line($"נותנים שם למה שלא יודעים: x הוא {named}."),
                new Line("כותבים את הסיפור כמשוואה.", $"{a}·x + {b} = {c}"),
                new Line($"מחסרים {b} משני האגפים.", $"{a}·x = {a * x}"),
                new Line($"מחלקים ב-{a}.", $"x = {x}")).Wrong(
                (a * x, $"חצי מהדרך: זה כל ה-{a} יחד. נשאר לחלק ב-{a}."),
                (Whole(c, a), $"קודם מורידים את ה-{b}, שלא שייך לקבוצות השוות, ורק אז מחלקים."),
                (c - b - a, $"אחרי שמורידים {b}, מחלקים ב-{a} ולא מחסרים."));
        },
        ["word-both-sides"] = r =>
        {
            int c = R(r, 1, 5), a = c + R(r, 1, 5), x = R(r, 2, 10), b = R(r, 2, 15), d = (a - c) * x + b;
            var park = r.Next(2) == 0;
            return Ask(park
                    ? $"בפארק אחד משלמים {b} שקלים בכניסה ועוד {a} שקלים לכל מתקן. בפארק שני משלמים {d} שקלים בכניסה ועוד {c} שקלים לכל מתקן. בכמה מתקנים המחיר שווה?"
                    : $"בקופה אחת יש {b} שקלים, ובכל שבוע מוסיפים {a}. בקופה שנייה יש {d} שקלים, ובכל שבוע מוסיפים {c}. אחרי כמה שבועות יהיה בהן אותו סכום?", null, x,
                T("scales", [], $"כל צד הוא {(park ? "פארק אחד. הוסיפו מתקנים" : "קופה אחת. הוסיפו שבועות")} עד ששני הצדדים שווים.", $"שני הצדדים שווים כש-x הוא {x}.", x,
                    Scales(12, i => a * i + b, i => c * i + d, i => $"{a}·{i} + {b} = {a * i + b} ,  {c}·{i} + {d} = {c * i + d}")),
                S($"בהתחלה ההפרש הוא {d - b}. בכל {(park ? "מתקן" : "שבוע")} הוא קטן ב-{a - c}. כמה פעמים צריך?", $"{d - b} : {a - c}", x, "ככה מגיעים להפרש 0, כלומר לשוויון.", $"{d - b} : {a - c} = {x}"),
                new Line($"x הוא מספר {(park ? "המתקנים" : "השבועות")}. כותבים כל צד לחוד.", $"{a}·x + {b}   ,   {c}·x + {d}"),
                new Line("מחפשים מתי הם שווים.", $"{a}·x + {b} = {c}·x + {d}"),
                new Line($"מחסרים {c}·x ו-{b} משני האגפים.", a - c == 1 ? $"x = {d - b}" : $"{a - c}·x = {d - b}"),
                new Line(a - c == 1 ? "וזו כבר התשובה." : $"מחלקים ב-{a - c}.", $"x = {x}")).Wrong(
                (d - b, $"זה ההפרש בהתחלה. בכל {(park ? "מתקן" : "שבוע")} הוא קטן ב-{a - c}, אז מחלקים."),
                (a - c, $"זה כמה ההפרש קטן בכל פעם. בודקים כמה פעמים צריך עד שנגמר ההפרש של {d - b}."));
        },
        ["word-brackets"] = r =>
        {
            int a = R(r, 2, 6), b = R(r, 2, 9), x = R(r, 3, 12), total = a * (x + b);
            var (story, one) = r.Next(3) switch
            {
                0 => ($"{a} חברים הלכו ללונה פארק. כל אחד קנה כרטיס, ועוד גלידה ב-{b} שקלים. יחד שילמו {total} שקלים. כמה עולה כרטיס?", "המחיר של כרטיס אחד"),
                1 => ($"ב-{a} קופסאות היה אותו מספר של עפרונות. הוסיפו לכל קופסה {b} עפרונות, ועכשיו יש יחד {total}. כמה עפרונות היו בכל קופסה בהתחלה?", "המספר שהיה בכל קופסה"),
                _ => ($"רוחב של מלבן הוא {a} ס\"מ. האורך ארוך ב-{b} ס\"מ מקו שאורכו x. שטח המלבן הוא {total} סמ\"ר. מהו x?", "אורך הקו"),
            };
            return Ask(story, null, x,
                T("scales", [], $"בצד ימין {total}, כמו בסיפור. שנו את x עד ששני הצדדים מאוזנים.", $"המאזניים מאוזנים כש-x הוא {x}. זה {one}.", x,
                    Scales(12, i => a * (i + b), _ => total, i => $"{a}·({i} + {b}) = {a * (i + b)}")),
                S($"מחלקים {total} ל-{a} חלקים שווים. כמה יש בכל חלק?", $"{total} : {a}", x + b, $"זה {L($"x + {b}")}. ממנו מורידים {b}.", $"{total} : {a} = {x + b}"),
                new Line($"x הוא {one}. בכל אחד מה-{a} יש x ועוד {b}."),
                new Line("כותבים את הסיפור כמשוואה.", $"{a}·(x + {b}) = {total}"),
                new Line($"מחלקים את שני האגפים ב-{a}.", $"x + {b} = {x + b}"),
                new Line($"מחסרים {b}.", $"x = {x}")).Wrong(
                (x + b, $"זה כולל את ה-{b} הנוספים. מורידים אותם."),
                (Whole(total - b, a), $"ה-{b} נוספו בכל אחד מה-{a}, ולא רק פעם אחת."));
        },
        ["word-system"] = r =>
        {
            if (r.Next(2) == 0)
            {
                int y = R(r, 2, 15), gap = R(r, 2, 10), x = y + gap, sum = x + y;
                return Ask($"בשני מדפים יש יחד {sum} ספרים. במדף העליון יש {gap} ספרים יותר מאשר במדף התחתון. כמה ספרים במדף העליון?", null, x,
                    T("scales", [], $"בשני המדפים יחד תמיד {sum}. העבירו ספרים עד שההפרש ביניהם יהיה {gap}.", $"במדף העליון {x}, ובתחתון {y}. יחד {sum}, וההפרש {gap}.", x,
                        To(0, sum).Select(i => new HelpFrame($"{i} + {sum - i} = {sum} ,  {i} {M} {sum - i} = {Bare(2 * i - sum)}",
                            2 * i - sum == gap ? $"ההפרש הוא {gap}." : 2 * i - sum < gap ? "ההפרש עוד קטן מדי." : "ההפרש כבר גדול מדי.", 2 * i - sum, gap)), start: sum / 2),
                    S($"מורידים מהמדף העליון את ה-{gap} הנוספים, ואז המדפים שווים. כמה ספרים נשארו בשניהם יחד?", $"{sum} {M} {gap}", 2 * y, "עכשיו כל מדף הוא חצי מזה.", $"{sum} {M} {gap} = {2 * y}"),
                    new Line("x הוא מספר הספרים במדף העליון, ו-y במדף התחתון. כותבים כל משפט בסיפור כמשוואה.", $"x + y = {sum}   ,   x {M} y = {gap}"),
                    new Line("מחברים את שתי המשוואות, צד עם צד. פעם מוסיפים y ופעם מחסרים y, ולכן הוא נעלם:", $"2·x = {sum + gap}"),
                    new Line("מחלקים ב-2.", $"x = {x}")).Wrong(
                    (y, "זה המדף התחתון. השאלה היא על העליון."),
                    (sum - gap, $"הורדנו את ה-{gap}, ונשארו שני מדפים שווים. נשאר לחלק ב-2 ולהחזיר את ה-{gap}."),
                    (Whole(sum, 2), $"ככה שני המדפים שווים. בעליון יש {gap} יותר."));
            }
            int sheep = R(r, 2, 9), hens = R(r, 2, 9), heads = sheep + hens, legs = 4 * sheep + 2 * hens;
            return Ask($"בחווה יש כבשים ותרנגולות. סופרים {heads} ראשים ו-{legs} רגליים. כמה כבשים יש?", null, sheep,
                T("scales", [], $"יש תמיד {heads} חיות. החליפו תרנגולות בכבשים עד שיש {legs} רגליים.", $"עם {sheep} כבשים ו-{hens} תרנגולות יש בדיוק {legs} רגליים.", sheep,
                    To(0, heads).Select(i => new HelpFrame($"{i}·4 + {heads - i}·2 = {2 * i + 2 * heads}",
                        $"כבשים: {i}. תרנגולות: {heads - i}. {(i == sheep ? "מספר הרגליים מתאים." : i < sheep ? "חסרות רגליים." : "יש יותר מדי רגליים.")}", 2 * i + 2 * heads, legs))),
                S($"נניח שכל {heads} החיות הן תרנגולות. כמה רגליים היו?", $"{heads}·2", 2 * heads, "לכל תרנגולת 2 רגליים. כל כבשה מוסיפה עוד 2.", $"{heads}·2 = {2 * heads}"),
                new Line("x הוא מספר הכבשים, ו-y מספר התרנגולות. הראשים נותנים משוואה אחת, והרגליים נותנות עוד אחת.", $"x + y = {heads}   ,   4·x + 2·y = {legs}"),
                new Line("מכפילים את המשוואה הראשונה ב-2.", $"2·x + 2·y = {2 * heads}"),
                new Line($"מחסרים אותה מהשנייה. בשתיהן יש {L("2·y")}, ולכן הוא נעלם:", $"2·x = {legs - 2 * heads}"),
                new Line("מחלקים ב-2.", $"x = {sheep}")).Wrong(
                (hens, "זה מספר התרנגולות. השאלה היא על הכבשים."),
                (legs - 2 * heads, "אלה הרגליים שנוספות בגלל הכבשים. כל כבשה מוסיפה 2, אז מחלקים ב-2."));
        },

        // ---- Grade 8 ----
        ["linear-situation"] = r =>
        {
            int m = R(r, 2, 6), b = R(r, 8, 20);
            var (story, falls) = r.Next(4) switch
            {
                0 => ($"במונית משלמים {b} שקלים בתחילת הנסיעה, ועוד {m} שקלים לכל ק\"מ. איזו פונקציה נותנת את המחיר אחרי x ק\"מ?", false),
                1 => ($"בבריכה יש {b} ס\"מ מים, ובכל שעה המים עולים ב-{m} ס\"מ. איזו פונקציה נותנת את גובה המים אחרי x שעות?", false),
                2 => ($"נר באורך {b = 6 * m + R(r, 2, 8)} ס\"מ מתקצר ב-{m} ס\"מ בכל שעה. איזו פונקציה נותנת את אורך הנר אחרי x שעות?", true),
                _ => ($"בסוללה יש {b = 6 * m + R(r, 10, 40)} אחוזים, ובכל שעה יורדים {m} אחוזים. איזו פונקציה נותנת את מה שנשאר אחרי x שעות?", true),
            };
            string F(int free, int by, bool down) => $"f(x) = {free} {(down ? M : "+")} {by}·x";
            int At(int x) => falls ? b - m * x : b + m * x;
            return Choose(r, story, null, F(b, m, falls),
                [
                    (F(m, b, false), $"כאן המספרים התחלפו. {b} הוא מה שיש בהתחלה, פעם אחת. {m} הוא מה שקורה בכל פעם מחדש, ולכן הוא זה שכופלים ב-x."),
                    (F(b, m, !falls), falls ? "כאן הכמות קטנה בכל שעה, ולכן מחסרים." : "כאן הכמות גדלה בכל פעם, ולכן מחברים."),
                ],
                T("graph", [0, .. To(0, 6).Select(At)], "התחילו ב-x = 0, וצעדו ימינה. שימו לב מה היה בהתחלה, ומה קורה בכל צעד.",
                    $"בהתחלה {b}, ובכל צעד {(falls ? "יורדים" : "עולים")} {m}. לכן {L(F(b, m, falls))}.", 6,
                    To(0, 6).Select(i => new HelpFrame($"{b} {(falls ? M : "+")} {m}·{i} = {At(i)}", i == 0 ? $"בהתחלה יש {b}." : $"אחרי {i}: {At(i)}."))),
                S("כמה יהיה אחרי פעם אחת?", $"{b} {(falls ? M : "+")} {m}", At(1), "אחרי פעמיים עושים את זה שוב. זה הכפל ב-x.", $"{b} {(falls ? M : "+")} {m} = {At(1)}"),
                new Line($"שואלים קודם: מה יש בהתחלה, כש-x הוא 0? כאן זה {b}. זה המספר שבלי x.", $"f(0) = {b}"),
                new Line($"ומה קורה בכל פעם ש-x גדל ב-1? כאן {(falls ? "יורדים" : "נוספים")} {m}. זה המספר שכופל את x."),
                new Line("מחברים את שני החלקים.", F(b, m, falls)));
        },
        ["inequality"] = r =>
        {
            int k = R(r, 2, 9), a = R(r, 2, 6);
            // With a minus before x the sign turns over. That comes after the plain kind.
            var minus = !IsEasy(r) && r.Next(3) == 0;
            var more = r.Next(2) == 0;
            var b = minus ? a * k + R(r, 1, 9) : R(r, 1, 12);
            int Left(int x) => minus ? b - a * x : a * x + b;
            var c = Left(k);
            var sign = more ? ">" : "<";
            var right = more != minus ? ">" : "<";
            var turned = right == ">" ? "<" : ">";
            bool Fits(int x) => more ? Left(x) > c : Left(x) < c;
            var from = Math.Max(0, k - 4);
            var left = minus ? $"{b} {M} {a}·x" : $"{a}·x + {b}";
            List<Line> steps = [new(minus ? $"מחסרים {b} משני האגפים. הסימן לא משתנה." : $"מחסרים {b} משני האגפים, כמו במשוואה. הסימן לא משתנה.", minus ? $"{M}{a}·x {sign} {Bare(c - b)}" : $"{a}·x {sign} {a * k}")];
            steps.Add(minus
                ? new($"מחלקים ב-{L($"{M}{a}")}. כשמחלקים במספר שלילי, הסימן מתהפך.", $"x {right} {k}")
                : new($"מחלקים ב-{a}. המספר חיובי, ולכן הסימן נשאר.", $"x {right} {k}"));
            steps.Add(new($"בודקים מספר אחד שמתאים, {(right == ">" ? k + 1 : k - 1)}:", $"{left.Replace("x", $"{(right == ">" ? k + 1 : k - 1)}")} = {Bare(Left(right == ">" ? k + 1 : k - 1))}"));
            return Choose(r, "פתרו את אי-השוויון.", $"{left} {sign} {c}", $"x {right} {k}",
                [
                    ($"x {turned} {k}", minus ? "המספר נכון. כשמחלקים במספר שלילי, הסימן מתהפך." : $"המספר נכון, והכיוון הפוך. כדאי לבדוק: מציבים {(right == ">" ? k + 1 : k - 1)} במקום x."),
                    ($"x {right} {a * k}", $"חצי מהדרך: נשאר לחלק ב-{a}."),
                ],
                Stages("try-line", [from, .. To(from, k + 4).Select(x => Fits(x) ? 1 : 0)], "עברו ממספר למספר, ובדקו מי מתאים.",
                    $"מתאימים כל המספרים {(right == ">" ? "שגדולים" : "שקטנים")} מ-{k}: {L($"x {right} {k}")}.",
                    [.. To(from, k + 4).Select(x => new HelpFrame($"{left.Replace("x", $"{x}")} = {Bare(Left(x))}",
                        Fits(x) ? $"{L($"{Bare(Left(x))} {sign} {c}")}: המספר {x} מתאים." : $"המספר {x} לא מתאים."))]),
                S("איזה מספר מתאים כאן?", $"x {right} {k}", $"{(right == ">" ? k + 2 : k - 2)}", [$"{k - 2}", $"{k}", $"{k + 2}"], $"גם {k} עצמו לא מתאים: הוא שווה, ולא {(right == ">" ? "גדול" : "קטן")}.", $"{(right == ">" ? k + 2 : k - 2)} {right} {k}"),
                [.. steps]);
        },
        ["congruent"] = r =>
        {
            const string Sss = "צלע, צלע, צלע", Sas = "צלע, זווית, צלע", Asa = "זווית, צלע, זווית";
            const string HintS = "במשפט הזה צריך לדעת את שלוש הצלעות. כאן נתונות גם זוויות.";
            const string HintSas = "במשפט הזה צריך לדעת שתי צלעות, ואת הזווית שביניהן.";
            const string HintAsa = "במשפט הזה צריך לדעת צלע, ואת שתי הזוויות שלידה.";
            int a = R(r, 4, 10), b = R(r, 4, 10), c = R(r, Math.Abs(a - b) + 2, a + b - 2), w = R(r, 30, 80), v = R(r, 35, 75);
            var kind = r.Next(4);
            HelpTry Slide(int shown, string found, string[]? labels = null) => Stages("congruent", [shown], "הזיזו את המשולש השני והניחו אותו על הראשון.", found,
            [
                new(null, "החלקים השווים מסומנים באותו סימן."),
                new(null, "המשולש בדרך."),
                new(null, "הוא מכסה אותו בדיוק: כל הצלעות וכל הזוויות."),
            ], labels);
            var small = S("מה זה משולשים חופפים?", null, "אותה צורה ואותו גודל", ["אותה צורה ואותו גודל", "אותה צורה בגודל אחר", "אותו צבע"], "אם מניחים אחד על השני, הם מכסים זה את זה בדיוק.", null);
            if (kind == 3)
            {
                while (b == a || b == c)
                    b++;
                return Ask($"המשולשים ABC ו-DEF חופפים, לפי סדר האותיות. AB = {a} ס\"מ, BC = {b} ס\"מ, AC = {c} ס\"מ. מהו אורך EF בס\"מ?", null, b,
                    Slide(3, $"E נמצאת במקום של B, ו-F במקום של C. לכן EF שווה ל-BC: {b} ס\"מ.", ["A", "B", "C", "D", "E", "F"]), small,
                    new Line("סדר האותיות אומר מי מתאים למי: A מתאימה ל-D, B מתאימה ל-E, ו-C מתאימה ל-F."),
                    new Line("לכן הצלע EF מתאימה לצלע BC, ובמשולשים חופפים צלעות מתאימות שוות.", $"EF = BC = {b}")).Wrong(
                    (a, "זה האורך של AB, והוא מתאים ל-DE. בודקים לפי סדר האותיות."),
                    (c, "זה האורך של AC, והוא מתאים ל-DF. בודקים לפי סדר האותיות.")).Drawn(Figures.Twins(a, b, c));
            }
            var (text, right, why) = kind switch
            {
                0 => ($"בשני משולשים אותן צלעות: {a}, {b} ו-{c} ס\"מ. לפי איזה משפט הם חופפים?", Sss, "ידועות שלוש צלעות. אין דרך אחרת לחבר אותן, ולכן יוצא תמיד אותו משולש."),
                1 => ($"בשני משולשים יש צלע של {a} ס\"מ, צלע של {b} ס\"מ, וביניהן זווית של {w}°. לפי איזה משפט הם חופפים?", Sas, "ידועות שתי צלעות והזווית שביניהן. הקצוות שלהן כבר במקום, ונשאר רק קו אחד לסגור."),
                _ => ($"בשני משולשים יש צלע של {a} ס\"מ, ולידה, משני הצדדים, זוויות של {w}° ו-{v}°. לפי איזה משפט הם חופפים?", Asa, "ידועות צלע ושתי הזוויות שלידה. שני הקווים יוצאים מהקצוות ונפגשים בנקודה אחת."),
            };
            return Choose(r, text, null, right,
                [.. Mixed(r, (Sss, HintS), (Sas, HintSas), (Asa, HintAsa)).Where(o => o.Item1 != right)],
                Slide(kind, why), small,
                new Line("בודקים מה ידוע, לפי הסדר מסביב למשולש."),
                new Line($"{why} זה המשפט: {right}.")).Drawn(Figures.Theorem(kind, a, b, c, w, v));
        },
        ["data-chart"] = r =>
        {
            string[] names = Mixed(r, "כדורגל", "ריקוד", "ציור", "מוזיקה", "בישול", "שחייה")[..4];
            var h = new int[4];
            for (var i = 0; i < 4; i++)
                do
                    h[i] = R(r, 2, 12) + (IsEasy(r) ? i : 0);
                while (h.Take(i).Contains(h[i]));
            var picture = Seen("bars", h, string.Join(", ", names.Select((n, i) => $"{n}: {h[i]}")) + ".", names);
            const string Lead = "הדיאגרמה מראה איזה חוג בחרו ילדים.";
            switch (r.Next(3))
            {
                case 0:
                    int x = Array.IndexOf(h, h.Max()), y = Enumerable.Range(0, 4).Where(i => i != x).ElementAt(r.Next(3));
                    return Ask($"{Lead} בכמה גדול מספר הבוחרים ב{names[x]} ממספר הבוחרים ב{names[y]}?", null, h[x] - h[y],
                        Stages("bars", [.. h, x, y], "קראו את הגובה של שני העמודים.", $"{h[x]} פחות {h[y]} הם {h[x] - h[y]}.",
                        [
                            new(null, "כל עמוד הוא חוג. הגובה שלו הוא מספר הילדים."),
                            new($"{h[x]}", $"{names[x]}: {h[x]} ילדים."),
                            new($"{h[x]} {M} {h[y]} = {h[x] - h[y]}", $"{names[y]}: {h[y]} ילדים."),
                        ], names),
                        S("מה אומר הגובה של עמוד בדיאגרמה?", null, "כמה ילדים בחרו", ["כמה ילדים בחרו", "מי בחר ראשון"], "עמוד גבוה יותר: יותר ילדים.", null),
                        new Line("קוראים את הגובה של כל אחד מהעמודים.", $"{h[x]} ,  {h[y]}"),
                        new Line("ההבדל ביניהם הוא חיסור.", $"{h[x]} {M} {h[y]} = {h[x] - h[y]}")).Wrong(
                        (h[x], $"זה הגובה של העמוד {names[x]}. מורידים ממנו את העמוד השני."),
                        (h[x] + h[y], "זה שני העמודים יחד. השאלה היא על ההבדל ביניהם.")) with { Picture = picture };
                case 1:
                    return Ask($"{Lead} כמה ילדים בחרו בסך הכול?", null, h.Sum(),
                        Stages("bars", [.. h, 0, 1, 2, 3], "עברו מעמוד לעמוד, וחברו.", $"כל העמודים יחד הם {h.Sum()} ילדים.",
                            [new(null, "מתחילים מהעמוד הראשון."), .. To(0, 3).Select(i => new HelpFrame($"{string.Join(" + ", h.Take(i + 1))} = {h.Take(i + 1).Sum()}", $"{names[i]}: {h[i]} ילדים."))], names),
                        S("מתחילים משני העמודים הראשונים. כמה הם יחד?", $"{h[0]} + {h[1]}", h[0] + h[1], "אחר כך מוסיפים את השאר, אחד אחד.", $"{h[0]} + {h[1]} = {h[0] + h[1]}"),
                        new Line("כל ילד נמצא בעמוד אחד. לכן מחברים את הגבהים של כל העמודים."),
                        new Line("מחברים.", $"{string.Join(" + ", h)} = {h.Sum()}")).Wrong(
                        (h.Max(), "זה העמוד הגבוה ביותר. השאלה היא על כל הילדים יחד."),
                        (4, "זה מספר העמודים. סופרים את הילדים, לפי הגבהים."),
                        (h.Sum() - h[3], "חסר עוד עמוד אחד.")) with { Picture = picture };
                default:
                    var best = Array.IndexOf(h, h.Max());
                    return Choose(r, $"{Lead} מהו השכיח, כלומר החוג שנבחר הכי הרבה פעמים?", null, names[best],
                        [.. Enumerable.Range(0, 4).Where(i => i != best).OrderByDescending(i => h[i]).Select(i => (names[i], $"כאן הגובה הוא {h[i]}. יש עמוד גבוה יותר."))],
                        Stages("bars", [.. h, best], "מצאו את העמוד הגבוה ביותר.", $"העמוד הגבוה ביותר הוא {names[best]}, עם {h[best]} ילדים. זה השכיח.",
                            [new(null, "משווים את הגבהים."), new($"{h[best]}", $"{names[best]} הוא הגבוה ביותר.")], names),
                        S("מהו השכיח ברשימה?", "3, 5, 5, 8", "5", ["3", "5", "8"], "הוא מופיע פעמיים, יותר מכל האחרים.", null),
                        new Line("השכיח הוא מה שמופיע הכי הרבה. בדיאגרמה זה העמוד הגבוה ביותר."),
                        new Line($"הגבוה ביותר הוא {names[best]}, עם {h[best]}.", $"{string.Join(" ,  ", h)}")) with { Picture = picture };
            }
        },
        ["irrational-root"] = r =>
        {
            int k = R(r, 2, 9), n = k * k + R(r, 1, 2 * k);
            var move = T("square", [n], $"הגדילו את הריבוע, ומצאו את הצלע האחרונה שעוד לא עוברת {n} משבצות.",
                $"צלע {k} נותנת {k * k}, וזה עוד פחות מ-{n}. צלע {k + 1} נותנת {(k + 1) * (k + 1)}, וזה כבר יותר. לכן {L($"√{n}")} נמצא בין {k} ל-{k + 1}.", k - 1,
                To(1, k + 2).Select(i => new HelpFrame($"{i}·{i} = {i * i}", i * i < n ? $"פחות מ-{n}." : $"כבר יותר מ-{n}.")));
            var small = S("כמה זה?", $"{k}{Sup(2)}", k * k, "מספר בריבוע הוא המספר כפול עצמו.", $"{k}·{k} = {k * k}");
            if (r.Next(3) > 0)
                return Choose(r, "בין אילו שני מספרים שלמים נמצא השורש?", $"√{n}", $"בין {k} ל-{k + 1}",
                    [
                        ($"בין {n / 2} ל-{n / 2 + 1}", $"כאן חילקנו את {n} לשניים. שורש הוא מספר שכופלים אותו בעצמו."),
                        ($"בין {k + 1} ל-{k + 2}", $"{k + 1} כפול {k + 1} הוא {(k + 1) * (k + 1)}, וזה כבר יותר מ-{n}."),
                        ($"בין {k - 1} ל-{k}", $"{k} כפול {k} הוא {k * k}, וזה עוד פחות מ-{n}."),
                    ], move, small,
                    new Line($"מחפשים מספר שכפול עצמו נותן {n}. בודקים מספרים שלמים.", $"{k}·{k} = {k * k} ,  {k + 1}·{k + 1} = {(k + 1) * (k + 1)}"),
                    new Line($"{n} נמצא בין שתי התוצאות, ולכן השורש נמצא בין {k} ל-{k + 1}.", $"{k} < √{n} < {k + 1}"));
            int whole = R(r, 2, 9), part = R(r, 3, 9);
            return Choose(r, "איזה מהמספרים הוא אי-רציונאלי, כלומר לא שלם ולא שבר?", null, $"√{n}",
                [
                    ($"√{whole * whole}", $"השורש הזה יוצא בדיוק {whole}, כי {whole} כפול {whole} הוא {whole * whole}. הוא מספר שלם."),
                    ($"{part - 1}/{part}", "זה שבר רגיל, ולכן הוא רציונאלי."),
                ], move, small,
                new Line("מספר רציונאלי הוא מספר שלם או שבר. שורש של מספר כמו 9 או 16 יוצא שלם, ולכן הוא רציונאלי."),
                new Line($"{n} הוא לא מספר שלם כפול עצמו: הוא נמצא בין {k * k} ל-{(k + 1) * (k + 1)}. לכן השורש שלו אי-רציונאלי.", $"{k * k} < {n} < {(k + 1) * (k + 1)}"));
        },
        ["cylinder"] = r =>
        {
            int q = R(r, 2, 6), h = R(r, 3, 10);
            if (r.Next(2) == 0)
                return Ask($"רדיוס הבסיס של גליל הוא {q} ס\"מ, והגובה הוא {h} ס\"מ. הנפח, בסמ\"ק, הוא מספר כפול π. מהו המספר?", "□·π", q * q * h,
                    Stages("cylinder", [q, h], "התחילו מהבסיס, ומלאו את הגליל עד למעלה.", $"הבסיס הוא {q * q}·π, והוא עולה לגובה {h}. לכן הנפח הוא {q * q * h}·π.",
                    [
                        new($"{q}·{q} = {q * q}", $"הבסיס הוא עיגול, והשטח שלו {q * q}·π."),
                        new($"{q * q}·1 = {q * q}", "שכבה אחת, בגובה 1."),
                        new($"{q * q}·{h} = {q * q * h}", $"מלאנו עד גובה {h}."),
                    ]),
                    S($"שטח הבסיס הוא {L($"{q}·{q}·π")}. איזה מספר כופל את π?", null, q * q, "רדיוס כפול רדיוס.", $"{q}·{q} = {q * q}"),
                    new Line("קודם השטח של הבסיס: רדיוס כפול רדיוס, כפול π.", $"{q}·{q} = {q * q}"),
                    new Line("הנפח הוא שטח הבסיס כפול הגובה.", $"{q * q}·{h} = {q * q * h}"),
                    new Line("לכן הנפח הוא:", $"{q * q * h}·π")).Wrong(
                    (q * h, "כאן כפלנו את הרדיוס רק פעם אחת. בשטח הבסיס כופלים אותו בעצמו."),
                    (2 * q * h, "זו המעטפת, הצד שמסביב. הנפח הוא שטח הבסיס כפול הגובה."),
                    (q * q, "זה הבסיס. נשאר לכפול בגובה.")).Drawn(Figures.Cylinder(q, h, volume: true));
            return Ask($"רדיוס הבסיס של גליל הוא {q} ס\"מ, והגובה הוא {h} ס\"מ. שטח המעטפת, בסמ\"ר, הוא מספר כפול π. מהו המספר?", "□·π", 2 * q * h,
                Stages("unroll", [q, h], "גזרו את הצד של הגליל, כמו תווית של קופסת שימורים, ופתחו אותו.",
                    $"נפתח מלבן: הגובה {h}, והאורך הוא ההיקף של הבסיס, {2 * q}·π. השטח הוא {2 * q * h}·π.",
                [
                    new(null, "זה הגליל. המעטפת היא הצד שמסביב."),
                    new($"2·{q} = {2 * q}", $"פותחים. האורך הוא ההיקף של הבסיס: {2 * q}·π."),
                    new($"{2 * q}·{h} = {2 * q * h}", "ועכשיו זה מלבן."),
                ]),
                S($"ההיקף של הבסיס הוא הקוטר כפול π. הרדיוס הוא {q}. מהו הקוטר?", null, 2 * q, "הקוטר הוא שני רדיוסים.", $"2·{q} = {2 * q}"),
                new Line("אם גוזרים את המעטפת ופותחים אותה, מקבלים מלבן. אורך המלבן הוא ההיקף של הבסיס: קוטר כפול π.", $"2·{q} = {2 * q}"),
                new Line("כופלים בגובה.", $"{2 * q}·{h} = {2 * q * h}"),
                new Line("לכן שטח המעטפת הוא:", $"{2 * q * h}·π")).Wrong(
                (q * h, "האורך של המלבן הוא לפי הקוטר, שהוא שני רדיוסים."),
                (q * q * h, "זה הנפח, כמה נכנס בפנים. המעטפת היא רק הצד שמסביב.")).Drawn(Figures.Cylinder(q, h, volume: false));
        },
    };
}
