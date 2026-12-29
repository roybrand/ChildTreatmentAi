using System.Globalization;

namespace ChildTreatment.Api.Learning;

/// <summary>A thing on the shop's shelves: its picture, and its Hebrew name when the guide gives one.</summary>
public sealed record ShopProduct(string Emoji, string Name);

/// <summary>Someone at the counter, and what they need worked out.</summary>
/// <param name="Kind">What the request is, so the app can show it: buy, order, card, basket, bags, stock,
/// average, sold, sale, unit-price, or a question of the shop told by the generator itself (shop-question).</param>
/// <param name="Asker">customer, or helper: a question of the shop itself, asked by someone who works there.</param>
/// <param name="Face">An emoji that says what the customer looks like. The app draws a figure that fits it.</param>
/// <param name="Says">The request, with every number of the question in it.</param>
/// <param name="Question">The question it is, checked like any practice question by its id.</param>
/// <param name="Product">The thing the request is about, lit on the shelf.</param>
/// <param name="Carry">How many of the thing go into the customer's bag, for the picture. At most eight.</param>
/// <param name="Paid">Shekels that go into the till once it is worked out, by code from the same numbers.</param>
/// <param name="Thanks">What the customer says when it fits.</param>
public sealed record ShopCustomer(
    string Kind, string Asker, string Face, string Says, string SubtopicId, PracticeQuestion Question,
    ShopProduct Product, int Carry, int Paid, string Thanks);

/// <summary>A day in the learner's own shop: the place, what is on its shelves, and the customers who come.</summary>
public sealed record ShopDay(string Id, string Place, IReadOnlyList<ShopProduct> Products, IReadOnlyList<ShopCustomer> Customers);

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
public static class Shop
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

    /// <summary>The grade a learner of this age is in: a child starts the first grade at about six.</summary>
    public static int GradeFor(int age) => Math.Clamp(age - 6, 3, 9);

    /// <param name="products">The shop's things; at least one.</param>
    /// <param name="grade">The learner's grade. No request is above it.</param>
    public static ShopDay Make(Curriculum curriculum, LessonWorld world, IReadOnlyList<ShopProduct> products, int grade, Random random)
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

        var faces = Faces.OrderBy(_ => random.Next()).ToList();
        var customers = new List<ShopCustomer>();
        var seen = new HashSet<string>();
        for (var i = 0; i < chosen.Count; i++)
        {
            var request = chosen[i];
            var (handed, made) = Pick(curriculum, request, request.Story ? story : null, easy: i == 0, random, seen);
            var product = products[random.Next(products.Count)];
            var (says, carry, paid) = request.Tell(made, product.Emoji, handed.Text);
            customers.Add(new ShopCustomer(
                request.Kind,
                request.ByHelper ? "helper" : "customer",
                faces[i % faces.Count],
                says,
                request.SubtopicId,
                handed,
                product,
                Math.Clamp(carry, 0, MostInABag),
                Math.Max(paid, 0),
                Thanks[random.Next(Thanks.Length)]));
        }
        return new ShopDay(DayId, world.World, products, customers);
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
        Curriculum curriculum, Request request, Story? story, bool easy, Random random, HashSet<string> seen)
    {
        for (var attempt = 0; attempt < 2000; attempt++)
        {
            var made = curriculum.Make(request.SubtopicId, random.Next(), story, easy)
                       ?? throw new InvalidOperationException($"The sub-topic {request.SubtopicId} has no questions.");
            if (request.Fits(made.Made) && seen.Add(made.Made.Ask.Text + made.Made.Ask.Math))
                return made;
        }
        throw new InvalidOperationException($"No question of {request.SubtopicId} fits the shop.");
    }
}
