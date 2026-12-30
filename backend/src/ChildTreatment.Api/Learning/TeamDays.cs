namespace ChildTreatment.Api.Learning;

/// <summary>
/// A day with the learner's own team: the second place a learner can run, beside the shop. It uses the same
/// people who come one at a time, the same questions, and the same checking; the situations are its own.
///
/// Built for grade 7 mathematics only, to see whether a second world helps before there are more. A team
/// asks some questions a shop cannot: angles, which a shop has no honest use for, belong on a pitch.
///
/// The words fit any ball game and any learner: no sport is named, points are points, and nobody is a boy or
/// a girl.
/// </summary>
public static partial class Shop
{
    public const string TeamDayId = "team-day";

    /// <summary>The game of a team day: the learner turns the kick to the angle that was asked for.</summary>
    public const string ShotKind = "ta-shot";

    private static (int A, int B) Angles(Question q)
    {
        var n = Numbers(q.Ask.Text);
        return (n[0], n[1]);
    }

    private static readonly Request Shot = Ask(ShotKind, "g7-angles-adjacent", false, q => Numbers(q.Ask.Text)[0] != 90, (q, _) =>
        ($"הבעיטה המסכמת! הכדור מונח על קו ישר. הזווית בין מסלול הבעיטה לצד הימני של הקו היא {Numbers(q.Ask.Text)[0]}°. בת כמה מעלות הזווית בין המסלול לצד השמאלי?", 0, 0));

    private static readonly Lazy<TopicDay[]> TeamDays = new(() =>
    [
        new(7, new("g7-angles", "📐", "זוויות", "בעיטות, מסירות ועמודים"),
        [
            Ask("ta-gate", "g7-angles-adjacent", true, Any, (q, _) =>
                ($"שער הכניסה למגרש פתוח, והגדר ישרה. הזווית בין השער לגדר מצד ימין היא {Numbers(q.Ask.Text)[0]}°. בת כמה מעלות הזווית בין השער לגדר מצד שמאל?", 0, 0)),
            Ask("ta-pass", "g7-triangle-angle-sum", false, Any, (q, _) =>
            {
                var (a, b) = Angles(q);
                return ($"מוסרים את הכדור בין שלוש נקודות, והמסלול הוא משולש. הזווית בנקודה הראשונה היא {a}°, ובנקודה השנייה {b}°. בת כמה מעלות הזווית בנקודה השלישית?", 0, 0);
            }),
            Ask("ta-pole", "g7-angles-adjacent", false, Any, (q, _) =>
                ($"עמוד הדגל של האוהדים נטוי. הזווית בין העמוד לקרקע מצד ימין היא {Numbers(q.Ask.Text)[0]}°. בת כמה מעלות הזווית מצד שמאל?", 0, 0)),
            Ask("ta-roof", "g7-triangle-angle-sum", true, Any, (q, _) =>
            {
                var (a, b) = Angles(q);
                return ($"גג היציע נראה מהצד כמו משולש. שתי הזוויות למטה הן {a}° ו-{b}°. בת כמה מעלות הזווית למעלה?", 0, 0);
            }),
            Shot,
        ]),
        new(7, new("g7-signed", "🌡️", "מספרים שליליים", "פיגור, עונשים וקור"),
        [
            Ask("ts-behind", "g7-signed-add", false, q => q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"במחצית הקבוצה בפיגור של {n[0]} נקודות. אחר כך ההפרש השתפר ב-{n[1]} נקודות. מה ההפרש עכשיו? פיגור כותבים עם מינוס.", 0, 0);
            }),
            Ask("ts-fouls", "g7-signed-multiply", true, q => Whole(q.Answer) < 0, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"על כל עבירה יורדות {n[0]} נקודות. היו {n[1]} עבירות. מה השינוי בניקוד? ירידה כותבים עם מינוס.", 0, 0);
            }),
            Ask("ts-cold", "g7-signed-add", true, q => q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בתחילת האימון היו {n[0]} מעלות מתחת לאפס. עד הסוף הטמפרטורה עלתה ב-{n[1]} מעלות. מה הטמפרטורה בסוף? מתחת לאפס כותבים עם מינוס.", 0, 0);
            }),
            Ask("ts-gap", "g7-signed-add", false, q => !q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בטבלה, הניקוד של הקבוצה שלנו הוא {n[0]} מעל אפס, והניקוד של הקבוצה השנייה הוא {n[1]} מתחת לאפס. בכמה נקודות אנחנו מעליהם?", 0, 0);
            }),
            Ask("ts-cancel", "g7-signed-add", false, q => !q.Ask.Math!.Contains('+'), (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בגלל עונש בטעות, נשארו לקבוצה {n[0]} נקודות. מבטלים את העונש, שהוריד {n[1]} נקודות. כמה נקודות יש עכשיו?", 0, 0);
            }),
        ]),
        new(7, new("g7-expressions", "🏆", "ביטויים עם x", "ניצחונות, מושבים וכרטיסים"),
        [
            Ask("te-points", "g7-expressions-substitute", false, q => !Minus(q) && Substituted(q).B > 0, (q, _) =>
            {
                var (a, b, x) = Substituted(q);
                return ($"על כל ניצחון מקבלים {a} נקודות, ולקבוצה כבר יש {b} נקודות. מספר הניצחונות הבאים הוא x. כמה נקודות יהיו אחרי עוד {x} ניצחונות?", 0, 0);
            }),
            Ask("te-seats", "g7-expressions-variables", true, Any, (q, _) =>
            {
                var (n, row) = (Numbers(q.Ask.Math), Numbers(q.Ask.Text)[0]);
                return ($"ביציע, בשורה מספר {N} יש {Ltr($"{n[0]}·n + {n[1]}")} מושבים. כמה מושבים יש בשורה מספר {row}?", 0, 0);
            }),
            Ask("te-tickets", "g7-expressions-like-terms", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"כל כרטיס למשחק עולה x שקלים. בבוקר נמכרו {n[0]}, אחר הצהריים נמכרו {n[1]}, ו-{n[2]} הוחזרו. ההכנסה בשקלים היא {Ltr("__·x")}. איזה מספר חסר?", 0, 0);
            }),
            Ask("te-late", "g7-expressions-substitute", false, q => Minus(q) && Whole(q.Answer) > 0, (q, _) =>
            {
                var (a, b, x) = Substituted(q);
                return ($"על כל ניצחון מקבלים {a} נקודות. היו {x} ניצחונות, ואז ירדו {b} נקודות על איחור למשחק. כמה נקודות יש לקבוצה?", 0, 0);
            }),
            Ask("te-drills", "g7-expressions-variables", false, Any, (q, _) =>
            {
                var (n, count) = (Numbers(q.Ask.Math), Numbers(q.Ask.Text)[0]);
                return ($"באימון יש {n[1]} דקות חימום, ואחר כך תרגילים של {n[0]} דקות. כמה דקות נמשך אימון עם {count} תרגילים?", 0, 0);
            }),
        ]),
        new(7, new("g7-equations", "⚖️", "משוואות", "לגלות מה היה במשחק"),
        [
            Ask("tq-wins", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"לקבוצה {c} נקודות. {b} מהן התקבלו על משחק הוגן, וכל השאר על ניצחונות: {a} נקודות לכל ניצחון. כמה ניצחונות היו?", 0, 0);
            }),
            Ask("tq-tickets", "g7-equations-solve", false, q => Whole(q.Answer) >= 5, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"שילמתי {c} שקלים: על {a} כרטיסים למשחק, ועוד {b} שקלים על חניה. כמה עלה כל כרטיס?", 0, 0);
            }),
            Ask("tq-drills", "g7-equations-solve", true, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"האימון נמשך {c} דקות: {b} דקות חימום, ואחר כך {a} תרגילים בזמן שווה. כמה דקות נמשך כל תרגיל?", 0, 0);
            }),
            Ask("tq-vans", "g7-equations-solve", false, q => Whole(q.Answer) >= 4, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"הזמנתי למשחק {c} אוהדים. {b} באים ברגל, והשאר ב-{a} הסעות עם אותו מספר אנשים. כמה אנשים בכל הסעה?", 0, 0);
            }),
            Ask("tq-runs", "g7-equations-solve", false, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"החודש רצתי {c} ק\"מ: {a} ריצות באורך שווה, ועוד מרוץ של {b} ק\"מ. כמה ק\"מ היו בכל ריצה?", 0, 0);
            }),
        ]),
        new(7, new("g7-equations-2", "🤝", "משוואות עם x בשני הצדדים", "מתי הניקוד משתווה"),
        [
            Ask("tb-stickers", "g7-equations-solve", false, Any, (q, _) =>
            {
                var (a, b, c) = Equation(q);
                return ($"שילמתי {c} שקלים: על {a} מדבקות של הקבוצה, ועוד {b} שקלים על משלוח. כמה עלתה כל מדבקה?", 0, 0);
            }),
            Ask("tb-race", "g7-equations-both-sides", true, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"לקבוצה הכחולה {b} נקודות, ובכל משחק היא מוסיפה {a}. לקבוצה הצהובה {d} נקודות, ובכל משחק היא מוסיפה {c}. אחרי כמה משחקים יהיה לשתיהן אותו ניקוד?", 0, 0);
            }),
            Ask("tb-pitches", "g7-equations-both-sides", true, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"שוכרים מגרש. במגרש הקטן משלמים {b} שקלים על ההזמנה ועוד {a} לכל שעה. במגרש הגדול משלמים {d} שקלים על ההזמנה ועוד {c} לכל שעה. לכמה שעות המחיר של שניהם שווה?", 0, 0);
            }),
            Ask("tb-bags", "g7-equations-both-sides", false, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"בכל תיק יש אותה כמות של כדורים. במחסן הראשון {a} תיקים ועוד {b} כדורים. במחסן השני {c} תיקים ועוד {d} כדורים. בשני המחסנים יש אותו מספר של כדורים. כמה כדורים בכל תיק?", 0, 0);
            }),
            Ask("tb-sprints", "g7-equations-both-sides", false, q => BothSides(q).C > 1, (q, _) =>
            {
                var (a, b, c, d) = BothSides(q);
                return ($"בשני ימי אימון רצתי אותו מרחק, בקטעי ריצה באורך שווה. ביום הראשון {a} קטעים ועוד {b} מטרים. ביום השני {c} קטעים ועוד {d} מטרים. מה האורך של כל קטע במטרים?", 0, 0);
            }),
        ]),
        new(7, new("g7-rectangle-box", "📏", "שטח, נפח וציפוי", "מגרשים, דגלונים ומדליות"),
        [
            Ask("tr-field", "g7-rectangle-perimeter-area", true, Long, (q, _) =>
            {
                var n = q.Visual!.Numbers;
                return ($"מסמנים מגרש אימונים קטן. האורך {n[0]} מטרים והרוחב {n[1]} מטרים. מה שטח המגרש במ\"ר?", 0, 0);
            }),
            Ask("tr-pennant", "g7-areas-triangle", false, Any, (q, _) =>
            {
                var n = q.Visual!.Numbers;
                return ($"אפשר דגלון משולש של הקבוצה? צלע הדגלון {n[0]} ס\"מ, והגובה לצלע הזאת {n[1]} ס\"מ. מה שטח הדגלון בסמ\"ר?", 0, 0);
            }),
            Ask("tr-case", "g7-box-volume", false, BoxLong, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"אפשר קופסה למדליה שלי? האורך {n[0]} ס\"מ, הרוחב {n[1]} ס\"מ והגובה {n[2]} ס\"מ. מה נפח הקופסה בסמ\"ק?", 0, 0);
            }),
            Ask("tr-zones", "g7-areas-triangle", true, Long, (q, _) =>
            {
                var n = q.Visual!.Numbers;
                return ($"מותחים חבל באלכסון של מגרש מלבני, ומקבלים שני אזורי אימון שווים. אורך המגרש {n[0]} מטרים והרוחב {n[1]} מטרים. מה השטח של כל אזור במ\"ר?", 0, 0);
            }),
            Ask("tr-cover", "g7-box-surface", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"אפשר לצפות בד מכל הצדדים את הקופסה של המדליה? המידות: {n[0]} ס\"מ, {n[1]} ס\"מ ו-{n[2]} ס\"מ. כמה סמ\"ר של בד לגזור, בלי חפיפות?", 0, 0);
            }),
        ]),
    ]);

    private static readonly string[] TeamThanks =
    [
        "תודה! יאללה, למגרש!", "בדיוק! איזו עבודת צוות.", "מעולה, זה מה שהיה חסר.", "איזה כיף, תודה!", "יש! ממשיכים.",
    ];

    /// <summary>The topics a day with the team can be about. Empty for a class that has none.</summary>
    public static ShopTopics TeamTopicsFor(Curriculum curriculum, int grade) => new(
        grade,
        curriculum.File.Grades.FirstOrDefault(g => g.Grade == grade)?.Name ?? "",
        [.. TeamDays.Value.Where(d => d.Grade == grade).Select(d => d.Topic)]);

    /// <summary>A day with the team, about one topic or a mix that ends with the kick.</summary>
    /// <param name="topicId">The topic, or null for a mixed day.</param>
    /// <returns>Null when the class has no team days or no such topic.</returns>
    public static ShopDay? MakeTeam(
        Curriculum curriculum, LessonWorld world, int grade, string? topicId, Random random, IReadOnlySet<string>? easier = null)
    {
        var days = TeamDays.Value.Where(d => d.Grade == grade).ToList();
        if (days.Count == 0)
            return null;

        List<Request> requests;
        if (string.IsNullOrEmpty(topicId))
        {
            // One request from each of four topics, the first from the start of its topic, then the kick.
            var order = days.Where(d => !d.Requests.Contains(Shot)).OrderBy(_ => random.Next()).Take(CustomersInADay - 1).ToList();
            requests = [];
            foreach (var day in order)
            {
                var open = day.Requests.Where(r => !r.ByHelper || requests.Count(c => c.ByHelper) < 2).ToList();
                requests.Add(requests.Count == 0 ? open[0] : open[random.Next(open.Count)]);
            }
            requests.Add(Shot);
        }
        else if (days.FirstOrDefault(d => d.Topic.Id == topicId) is { } chosen)
            requests = [.. chosen.Requests];
        else
            return null;

        var customers = Serve(curriculum, [new ShopProduct(BallOf(world), "")], requests, null, null, random,
            easy: (request, i) => i == 0 || (easier?.Contains(request.SubtopicId) ?? false), TeamThanks);
        return new ShopDay(TeamDayId, world.World, [new ShopProduct(BallOf(world), "")],
            string.IsNullOrEmpty(topicId) ? customers : WithWritten(customers));
    }

    /// <summary>The ball of the learner's own sport, when their world shows one.</summary>
    private static string BallOf(LessonWorld world) =>
        new[] { "⚽", "🏀", "🏐", "🎾", "🏈", "⚾", "🏉", "🏓" }
            .FirstOrDefault(b => (world.Emoji + world.Decor).Contains(b, StringComparison.Ordinal)) ?? "⚽";
}
