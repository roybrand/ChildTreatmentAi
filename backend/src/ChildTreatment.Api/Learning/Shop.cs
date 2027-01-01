using System.Globalization;

namespace ChildTreatment.Api.Learning;

/// <summary>A thing on the shop's shelves: its picture, and its Hebrew name when the guide gives one.</summary>
public sealed record ShopProduct(string Emoji, string Name);

/// <summary>Someone at the counter, and what they need worked out.</summary>
/// <param name="Kind">What the request is, so the app can show it: buy, order, card, basket, bags, stock,
/// average, sold, sale, unit-price, or a question of the shop told by the generator itself (shop-question).
/// The kinds of a surprise begin with its name: vip-, party-, delivery-. The last order of the day is a gift to
/// wrap: gift-squares, gift-lid, gift-box. Its question carries the numbers of the wrapping game.</param>
/// <param name="Asker">customer; helper: a question of the shop itself, asked by someone who works there; or
/// courier: whoever brings a delivery.</param>
/// <param name="Face">An emoji that says what the customer looks like. The app draws a figure that fits it.</param>
/// <param name="Says">The request, with every number of the question in it.</param>
/// <param name="Question">The question it is, checked like any practice question by its id.</param>
/// <param name="Product">The thing the request is about, lit on the shelf.</param>
/// <param name="Carry">How many of the thing go into the customer's bag, for the picture. At most eight.</param>
/// <param name="Paid">Shekels that go into the till once it is worked out, by code from the same numbers.</param>
/// <param name="Thanks">What the customer says when it fits.</param>
/// <param name="Written">How the request is written in class, shown early in a day on one topic.</param>
/// <param name="Meaning">What the letters in its mathematics stand for, when it has any.</param>
/// <param name="Story">The request as a scene to act out, when its numbers are small enough to move by hand.</param>
public sealed record ShopCustomer(
    string Kind, string Asker, string Face, string Says, string SubtopicId, PracticeQuestion Question,
    ShopProduct Product, int Carry, int Paid, string Thanks, string? Written = null, string? Meaning = null,
    ShopStory? Story = null);

/// <summary>Something that makes one day different from another.</summary>
/// <param name="Kind">vip: a special guest. party: one order in three parts, by three who come together.
/// delivery: a carton to unpack onto the shelves.</param>
/// <param name="Says">The line that opens it.</param>
/// <param name="Customers">Which of the day's customers belong to it, by their place in the day, in a row.</param>
public sealed record ShopSurprise(string Kind, string Says, IReadOnlyList<int> Customers);

/// <summary>A day in the learner's own shop: the place, what is on its shelves, the customers who come, and
/// on some days a surprise.</summary>
public sealed record ShopDay(
    string Id, string Place, IReadOnlyList<ShopProduct> Products, IReadOnlyList<ShopCustomer> Customers,
    ShopSurprise? Surprise = null);

/// <summary>
/// The learner's shop, in their world: a beauty world is a cosmetics studio, a paint world a paint shop.
/// Customers come one at a time with something to work out: what three of a thing cost, what is left on a
/// gift card, the price after a discount, how many go into each bag. Each request is a question of the
/// curriculum at the learner's grade, made by the same code as practice and checked the same way, so its
/// hints, records, and review all work. The request only tells the question's own numbers as a scene at the
/// counter. No model is called.
///
/// Every sentence is written so that no word agrees with a noun from the world or with the customer: the
/// things are "כאלה" with their picture, and the customers speak in forms that fit anyone.
/// </summary>
public static partial class Shop
{
    public const string DayId = "shop-day";
    public const int CustomersInADay = 5;
    public const int MostInABag = 8;

    private static readonly string[] Faces = ["👩", "🧑", "👨", "👧", "👦", "👵", "🧔", "👴", "👱‍♀️", "🧑‍🦱"];

    private static readonly string[] Thanks =
    [
        "תודה רבה! 💖", "מושלם, תודה!", "בדיוק! נתראה בפעם הבאה.", "איזה כיף, תודה!", "יופי של שירות! תודה.",
    ];

    /// <summary>One kind of request: the sub-topic it asks, its grade, and how it is told at the counter.</summary>
    private sealed record Request(
        string Kind, string SubtopicId, int Grade, bool ByHelper, bool Story, Func<Question, bool> Fits,
        Func<Question, string, string, (string Says, int Carry, int Paid)> Tell);

    private static int[] Numbers(string? math) =>
        [.. System.Text.RegularExpressions.Regex.Matches(math ?? "", "[0-9]+").Select(m => int.Parse(m.Value, CultureInfo.InvariantCulture))];

    private static int Whole(Rational r) => (int)r.Numerator;

    private static readonly Request[] Requests =
    [
        // a·b with a and b up to ten: so many of a thing, each at a price.
        new("buy", "g3-times", 3, false, false, _ => true, (q, thing, _) =>
        {
            var (qty, price) = (q.Visual!.Numbers[1], q.Visual.Numbers[0]);
            return ($"אפשר {qty} כאלה {thing}? כל יחידה עולה {price} שקלים. כמה לשלם?", qty, qty * price);
        }),
        // a ± b: what is left on a gift card, or what a basket comes to.
        new("card", "g3-add-subtract", 3, false, false, q => q.Ask.Math!.Contains('−'), (q, thing, _) =>
        {
            var n = Numbers(q.Ask.Math);
            return ($"יש לי כרטיס מתנה על {n[0]} שקלים, ואני קונה {thing} ב-{n[1]} שקלים. כמה יישאר על הכרטיס?", 1, n[1]);
        }),
        new("basket", "g3-add-subtract", 3, false, false, q => q.Ask.Math!.Contains('+'), (q, thing, _) =>
        {
            var n = Numbers(q.Ask.Math);
            return ($"בסל שלי כבר יש מוצרים ב-{n[0]} שקלים, ועכשיו גם {thing} ב-{n[1]} שקלים. כמה ביחד?", 1, n[0] + n[1]);
        }),
        // n : a: an order packed into equal bags.
        new("bags", "g3-division", 3, false, false, q => q.Visual!.Numbers[1] <= MostInABag, (q, thing, _) =>
        {
            var (n, bags) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
            return ($"אפשר לארוז לי {n} כאלה {thing} ב-{bags} שקיות שוות? כמה ייכנסו לכל שקית?", bags, 0);
        }),
        // A two-digit price times a one-digit number: an order for an event.
        new("order", "g4-multiply", 4, false, false, _ => true, (q, thing, _) =>
        {
            var n = Numbers(q.Ask.Math);
            var (price, packs) = (n[0], n[1]);
            return ($"הזמנה לאירוע: {packs} מארזים {thing}, וכל מארז עולה {price} שקלים. כמה לשלם על הכול?", packs,
                price * packs);
        }),
        // a/b of n: how much of the shelf has sold.
        new("stock", "g4-fraction-of-amount", 4, true, false, _ => true, (q, thing, _) =>
        {
            var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
            return ($"על המדף היו {n} כאלה {thing}. עד הצהריים נמכרו {taken}/{parts} מהכמות. כמה נמכרו?", 0, 0);
        }),
        // The mean of a few days' sales.
        new("average", "g5-data-mean", 5, true, false, q => q.Game!.Numbers.All(n => n <= 20), (q, thing, _) =>
            ($"כך נמכרו {thing} בימים האחרונים: {string.Join(", ", q.Game!.Numbers)}. כמה נמכרו ביום, בממוצע?", 0, 0)),
        // The till: the generator tells this one in the world already.
        new("shop-question", "g5-natural-order", 5, true, true, _ => true, (q, _, told) => (told, 0, 0)),
        // p% of n: how much of the stock has sold.
        new("sold", "g6-percent-of", 6, true, false, _ => true, (q, thing, _) =>
        {
            var (p, n) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
            return ($"במלאי היו {n} כאלה {thing}, ו-{p}% מהכמות כבר נמכרו. כמה נמכרו?", 0, 0);
        }),
        // Sharing an order out in a ratio, told by the generator in the world.
        new("shop-question", "g6-ratio-share", 6, true, true, _ => true, (q, _, told) => (told, 0, 0)),
        // a·x + b = c: the price of one, from what was paid.
        new("unit-price", "g7-equations-solve", 7, false, false, q => q.Game!.Numbers[0] <= MostInABag, (q, thing, _) =>
        {
            var (count, wrap, paid) = (q.Game!.Numbers[0], q.Game.Numbers[1], q.Game.Numbers[2]);
            return ($"שילמתי {paid} שקלים: על {count} כאלה {thing}, ועוד {wrap} שקלים על עטיפת מתנה. כמה עלתה כל יחידה?",
                count, paid);
        }),
        // A price after a discount.
        new("sale", "g8-percent-change", 8, false, false, _ => true, (q, thing, _) =>
        {
            var (p, n, off) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
            return ($"על התג של {thing} כתוב {n} שקלים, והיום יש {p}% הנחה. כמה לשלם?", 1, n - off);
        }),
        // Selling at the same rate, told by the generator in the world.
        new("shop-question", "g8-proportion", 8, true, true, _ => true, (q, _, told) => (told, 0, 0)),
    ];

    // ---- Surprises. Each is told from a question's own numbers, like every request. ----

    private const string VipSays = "ביקור מיוחד בחנות! פורסים את השטיח האדום.";

    /// <summary>A special guest, whose request takes two steps. The first grade with such a question is the fourth.</summary>
    private static readonly Request[] Vip =
    [
        new("vip-part", "g4-fraction-of-amount", 4, false, false, _ => true, (q, thing, _) =>
        {
            var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
            return ($"זו הזמנה מיוחדת: {n} כאלה {thing}, ו-{taken}/{parts} מהכמות בעטיפת זהב. כמה לעטוף בזהב?", MostInABag, 0);
        }),
        new("vip-ratio", "g6-ratio-share", 6, false, false, q => q.Visual!.Numbers[0] != q.Visual.Numbers[1], (q, thing, _) =>
        {
            var (a, b, total) = Ratio(q);
            return ($"לאירוע שלי אפשר {total} כאלה {thing}, בזהב ובכסף: על כל {a} בזהב, {b} בכסף. כמה יהיו בזהב?", MostInABag, 0);
        }),
        new("vip-unit", "g7-equations-solve", 7, false, false, q => q.Game!.Numbers[0] <= MostInABag, (q, thing, _) =>
        {
            var (count, box, paid) = (q.Game!.Numbers[0], q.Game.Numbers[1], q.Game.Numbers[2]);
            return ($"שילמתי {paid} שקלים: על {count} כאלה {thing}, ועוד {box} שקלים על קופסת זהב. כמה עלתה כל יחידה?", count, paid);
        }),
        new("vip-sale", "g8-percent-change", 8, false, false, _ => true, (q, thing, _) =>
        {
            var (p, n, off) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
            return ($"על התג של {thing} כתוב {n} שקלים, ולכבוד הביקור יש {p}% הנחה. כמה לשלם?", 1, n - off);
        }),
    ];

    /// <summary>A party, in three parts: how many are needed, what it costs, and how to pack it. The parts are
    /// separate questions, so each speaks of its own numbers and none leans on the answer before it.</summary>
    private static readonly Request[][] Party =
    [
        [
            new("party-tables", "g3-times", 3, false, false, _ => true, (q, thing, _) =>
            {
                var (tables, each) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
                return ($"במסיבה יהיו {tables} שולחנות, ועל כל שולחן {each} כאלה {thing}. כמה להכין?", MostInABag, 0);
            }),
            new("party-coming", "g6-percent-of", 6, false, false, _ => true, (q, thing, _) =>
            {
                var (p, n) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
                return ($"הזמנו {n} אנשים למסיבה, ו-{p}% מהם יגיעו. לכל מי שמגיע מכינים {thing}. כמה להכין?", MostInABag, 0);
            }),
            new("party-rate", "g8-proportion", 8, false, false, q => Numbers(q.Ask.Math)[0] > 1, (q, thing, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"במסיבה הקודמת הספיקו {n[0]} כאלה {thing} לכל {n[1]} אנשים. הפעם יגיעו {n[2]} אנשים. כמה להכין?", MostInABag, 0);
            }),
        ],
        [
            new("party-basket", "g3-add-subtract", 3, false, false, q => q.Ask.Math!.Contains('+'), (q, thing, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"למסיבה: {thing} ב-{n[0]} שקלים, וקישוטים ב-{n[1]} שקלים. כמה לשלם על הכול?", 3, n[0] + n[1]);
            }),
            new("party-order", "g4-multiply", 4, false, false, _ => true, (q, thing, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"למסיבה אפשר {n[1]} מארזים {thing}? כל מארז עולה {n[0]} שקלים. כמה לשלם על הכול?", n[1], n[0] * n[1]);
            }),
            new("party-unit", "g7-equations-solve", 7, false, false, q => q.Game!.Numbers[0] <= MostInABag, (q, thing, _) =>
            {
                var (count, balloons, paid) = (q.Game!.Numbers[0], q.Game.Numbers[1], q.Game.Numbers[2]);
                return ($"למסיבה שילמתי {paid} שקלים: על {count} כאלה {thing}, ועוד {balloons} שקלים על בלונים. כמה עלתה כל יחידה?", count, paid);
            }),
            new("party-sale", "g8-percent-change", 8, false, false, _ => true, (q, thing, _) =>
            {
                var (p, n, off) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"ההזמנה של {thing} למסיבה עולה {n} שקלים, ויש {p}% הנחה להזמנות גדולות. כמה לשלם?", 4, n - off);
            }),
        ],
        [
            new("party-pack", "g3-division", 3, false, false, _ => true, (q, thing, _) =>
            {
                var (n, boxes) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
                return ($"עכשיו אורזים למסיבה {n} כאלה {thing} ב-{boxes} קופסאות שוות. כמה ייכנסו לכל קופסה?", MostInABag, 0);
            }),
            new("party-ratio", "g6-ratio-share", 6, false, false, q => q.Visual!.Numbers[0] > q.Visual.Numbers[1], (q, thing, _) =>
            {
                var (a, b, total) = Ratio(q);
                return ($"עכשיו אורזים למסיבה {total} כאלה {thing}: על כל {a} בקופסה הגדולה, {b} בקופסה הקטנה. כמה ייכנסו לקופסה הגדולה?", MostInABag, 0);
            }),
            new("party-boxes", "g7-equations-solve", 7, false, false, _ => true, (q, thing, _) =>
            {
                var (boxes, outside, total) = (q.Game!.Numbers[0], q.Game.Numbers[1], q.Game.Numbers[2]);
                return ($"עכשיו אורזים למסיבה {total} כאלה {thing}: {boxes} קופסאות מלאות ושוות, ועוד {outside} מחוץ לקופסאות. כמה בכל קופסה?", MostInABag, 0);
            }),
        ],
    ];

    /// <summary>A carton to unpack onto the shelves.</summary>
    private static readonly Request[] Delivery =
    [
        new("delivery-shelves", "g3-division", 3, false, false, _ => true, (q, thing, _) =>
        {
            var (n, shelves) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
            return ($"בארגז יש {n} כאלה {thing}. מסדרים שווה בשווה על {shelves} מדפים. כמה על כל מדף?", MostInABag, 0);
        }),
        new("delivery-part", "g4-fraction-of-amount", 4, false, false, _ => true, (q, thing, _) =>
        {
            var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
            return ($"בארגז יש {n} כאלה {thing}, ו-{taken}/{parts} מהכמות למדף העליון. כמה לשים על המדף העליון?", MostInABag, 0);
        }),
        new("delivery-ratio", "g6-ratio-share", 6, false, false, q => q.Visual!.Numbers[0] != q.Visual.Numbers[1], (q, thing, _) =>
        {
            var (a, b, total) = Ratio(q);
            return ($"בארגז יש {total} כאלה {thing}: על כל {a} למדף העליון, {b} למדף התחתון. כמה לשים על המדף העליון?", MostInABag, 0);
        }),
        new("delivery-boxes", "g7-equations-solve", 7, false, false, _ => true, (q, thing, _) =>
        {
            var (boxes, outside, total) = (q.Game!.Numbers[0], q.Game.Numbers[1], q.Game.Numbers[2]);
            return ($"במשלוח יש {total} כאלה {thing}: {boxes} קופסאות מלאות ושוות, ועוד {outside} מחוץ לקופסאות. כמה בכל קופסה?", MostInABag, 0);
        }),
    ];

    /// <summary>The last order of every day: a gift to wrap, played with the hands. Covering a lid with rows of
    /// squares, then the area of a lid, then all six sides of a box. The game draws the question's own numbers.</summary>
    private static readonly (Request Request, Func<Question, IReadOnlyList<int>> Sizes)[] Gifts =
    [
        (new("gift-squares", "g3-times", 3, false, false, _ => true, (q, thing, _) =>
        {
            var (rows, each) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
            return ($"אפשר לעטוף {thing} במתנה? על המכסה מדביקים ריבועים של נייר: {rows} שורות, ובכל שורה {each}. כמה ריבועים להכין?", 1, 0);
        }), q => [q.Visual!.Numbers[1], q.Visual.Numbers[0]]),
        (new("gift-lid", "g5-geometry-rectangle", 5, false, false, _ => true, (q, thing, _) =>
        {
            var (length, width) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
            return ($"אפשר לעטוף {thing} במתנה? אורך המכסה {length} ס\"מ ורוחב המכסה {width} ס\"מ. כמה סמ\"ר של נייר לגזור למכסה?", 1, 0);
        }), q => q.Visual!.Numbers),
        (new("gift-box", "g7-box-surface", 7, false, false, _ => true, (q, thing, _) =>
        {
            var n = Numbers(q.Ask.Text);
            return ($"אפשר לעטוף {thing} במתנה? מידות הקופסה: {n[0]} ס\"מ, {n[1]} ס\"מ ו-{n[2]} ס\"מ. כמה סמ\"ר של נייר מכסים את כל הקופסה, בלי חפיפות?", 1, 0);
        }), q => Numbers(q.Ask.Text)),
    ];

    /// <summary>The two sides of a ratio, and how much is shared out in it.</summary>
    private static (int A, int B, int Total) Ratio(Question q)
    {
        var (a, b, rounds) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
        return (a, b, (a + b) * rounds);
    }

    /// <summary>One surprise that fits the grade: its kind, its opening line, and its requests in order.</summary>
    private static (string Kind, string Says, List<Request> Requests) SurpriseFor(int grade, Random random)
    {
        // Like the other customers of the day: at the learner's grade or up to two below it.
        List<Request> Near(Request[] all) => [.. all.Where(r => r.Grade <= grade && r.Grade >= grade - 2)];

        var vip = Near(Vip);
        var open = new List<(string, string, List<Request>)>();
        if (vip.Count > 0)
            open.Add(("vip", VipSays, [vip[random.Next(vip.Count)]]));

        // Each part of the party asks something else, as near the learner's grade as there is.
        var party = new List<Request>();
        foreach (var part in Party)
            party.Add(Near(part).Where(r => party.All(p => p.SubtopicId != r.SubtopicId)).MaxBy(r => r.Grade)!);
        open.Add(("party", "מתכננים מסיבה גדולה! ההזמנה באה ב-3 חלקים.", party));

        var delivery = Near(Delivery);
        open.Add(("delivery", "הגיע משלוח! פותחים את הארגז וממלאים את המדפים.", [delivery[random.Next(delivery.Count)]]));
        return open[random.Next(open.Count)];
    }

    /// <summary>The classes the shop has questions for.</summary>
    public const int FirstGrade = 3;
    public const int LastGrade = 9;

    /// <summary>
    /// The class of a learner by birth year alone. School years start in September, and a child starts the
    /// first grade in the September of the year they turn six. Not limited to the classes the shop has.
    /// </summary>
    public static int GradeByAge(int birthYear, DateTimeOffset now) =>
        (now.Month >= 9 ? now.Year : now.Year - 1) - birthYear - 5;

    /// <summary>The class a learner is in: by birth year, moved by what the family corrected. The correction is a
    /// distance and not a class, so it stays right when a new school year begins.</summary>
    public static int GradeOf(Data.ChildProfile child, DateTimeOffset now) =>
        Math.Clamp(GradeByAge(child.BirthYear, now) + child.GradeShift, FirstGrade, LastGrade);

    /// <param name="products">The shop's things; at least one.</param>
    /// <param name="grade">The learner's grade. No request is above it.</param>
    /// <param name="surprises">Whether the day may bring a surprise; about half of such days do. A learner's
    /// first day has none, so the shop itself is learned first.</param>
    public static ShopDay Make(
        Curriculum curriculum, LessonWorld world, IReadOnlyList<ShopProduct> products, int grade, Random random,
        bool surprises = false)
    {
        var story = Story.From(world.World, world.Items);
        var open = Requests.Where(r => r.Grade <= grade).ToList();
        // The first customer is a warm-up from the foundations, with small numbers.
        var warmUp = open.Where(r => !r.ByHelper && r.Grade == open.Min(o => o.Grade)).OrderBy(_ => random.Next()).First();
        // The rest come from near the learner's grade, the shop's own questions no more than two, and mostly
        // different kinds. When there are fewer kinds than customers, a kind comes back with other numbers.
        var near = open.Where(r => r.Grade >= grade - 2).ToList();
        var pool = (near.Count >= 3 ? near : open).OrderBy(_ => random.Next()).ToList();
        var chosen = new List<Request> { warmUp };
        for (var turn = 0; chosen.Count < CustomersInADay && turn < 50; turn++)
        {
            var next = pool[turn % pool.Count];
            var helpers = chosen.Count(c => c.ByHelper);
            if (next.ByHelper && helpers >= 2)
                continue;
            if (turn < pool.Count && chosen.Any(c => c.Kind == next.Kind && c.SubtopicId == next.SubtopicId))
                continue;
            chosen.Add(next);
        }

        // The day ends with a gift to wrap, as near the learner's grade as there is.
        var gift = Gifts.Where(g => g.Request.Grade <= grade).MaxBy(g => g.Request.Grade);
        chosen[^1] = gift.Request;

        // A surprise takes the place of customers between the warm-up and the gift, so the day stays as short
        // as any other.
        ShopSurprise? surprise = null;
        if (surprises && random.Next(2) == 0)
        {
            var (kind, opening, requests) = SurpriseFor(grade, random);
            var at = random.Next(1, CustomersInADay - requests.Count);
            for (var i = 0; i < requests.Count; i++)
                chosen[at + i] = requests[i];
            surprise = new ShopSurprise(kind, opening, [.. Enumerable.Range(at, requests.Count)]);
        }

        var customers = Serve(curriculum, products, chosen, story, surprise, random, easy: (_, i) => i == 0);
        return new ShopDay(DayId, world.World, products, customers, surprise);
    }

    /// <summary>The people of a day: each request with its question, a face, and a thing from the shelves.</summary>
    private static List<ShopCustomer> Serve(
        Curriculum curriculum, IReadOnlyList<ShopProduct> products, IReadOnlyList<Request> chosen, Story? story,
        ShopSurprise? surprise, Random random, Func<Request, int, bool> easy, string[]? thanks = null, bool small = false)
    {
        thanks ??= Thanks;
        var faces = Faces.OrderBy(_ => random.Next()).ToList();
        var customers = new List<ShopCustomer>();
        var seen = new HashSet<string>();
        for (var i = 0; i < chosen.Count; i++)
        {
            var request = chosen[i];
            var (handed, made) = Pick(curriculum, request, request.Story ? story : null, easy(request, i), random, seen, small);
            handed = handed with { Picture = DrawingOf(request, made, handed.Picture) };
            // A gift carries the numbers of the wrapping game.
            if (Gifts.FirstOrDefault(g => g.Request == request) is { Sizes: { } sizes })
                handed = handed with { Game = new Visual("wrap", sizes(made)) };
            // The kick of a team day is aimed at the angle of the question.
            if (request.Kind == ShotKind)
                handed = handed with { Game = new Visual("aim", [Numbers(made.Ask.Text)[0]]) };
            // The parts of a party are about different things, as far as the shelves have them.
            var product = surprise is { Kind: "party" } && surprise.Customers.Contains(i)
                ? products[(i - surprise.Customers[0]) % products.Count]
                : products[random.Next(products.Count)];
            var (says, carry, paid) = request.Tell(made, product.Emoji, handed.Text);
            customers.Add(new ShopCustomer(
                request.Kind,
                request.ByHelper ? "helper" : surprise is { Kind: "delivery" } && surprise.Customers.Contains(i) ? "courier" : "customer",
                faces[i % faces.Count],
                says,
                request.SubtopicId,
                handed,
                product,
                Math.Clamp(carry, 0, MostInABag),
                Math.Max(paid, 0),
                thanks[random.Next(thanks.Length)],
                Meaning: MeaningOf(request.Kind, made),
                Story: StoryOf(request.Kind, made, product.Emoji)));
        }
        return customers;
    }

    /// <summary>
    /// What is on the shelves: the words from the heart of the learner's world, with their pictures, when the
    /// guide belongs to this world; otherwise the world's own symbols, with no names.
    /// </summary>
    public static IReadOnlyList<ShopProduct> ProductsFor(WorldGuide? guide, bool guideFits, LessonWorld world)
    {
        if (guide is not null && guideFits)
        {
            var heart = guide.Words
                .Where(w => w.Circle == 1 && !string.IsNullOrWhiteSpace(w.Emoji) && !string.IsNullOrWhiteSpace(w.He))
                .Select(w => new ShopProduct(w.Emoji.Trim(), w.He.Trim()))
                .DistinctBy(p => p.Emoji)
                .ToList();
            if (heart.Count > 0)
                return heart;
        }
        var symbols = new List<ShopProduct>();
        var each = StringInfo.GetTextElementEnumerator(world.Decor ?? "");
        while (each.MoveNext())
        {
            var symbol = (string)each.Current;
            if (!string.IsNullOrWhiteSpace(symbol) && symbols.All(s => s.Emoji != symbol))
                symbols.Add(new ShopProduct(symbol, ""));
        }
        return symbols.Count > 0 ? symbols : [new ShopProduct("⭐", "")];
    }

    /// <summary>A question of the request's sub-topic whose numbers fit it, not already asked today.</summary>
    private static (PracticeQuestion Handed, Question Made) Pick(
        Curriculum curriculum, Request request, Story? story, bool easy, Random random, HashSet<string> seen, bool small = false)
    {
        for (var attempt = 0; attempt < 2000; attempt++)
        {
            // Some requests have no small numbers that fit; after a while they are asked with ordinary ones.
            var made = curriculum.Make(request.SubtopicId, random.Next(), story, easy && attempt < 1000, small)
                       ?? throw new InvalidOperationException($"The sub-topic {request.SubtopicId} has no questions.");
            if (request.Fits(made.Made) && seen.Add(made.Made.Ask.Text + made.Made.Ask.Math))
                return made;
        }
        throw new InvalidOperationException($"No question of {request.SubtopicId} fits the shop.");
    }
}
