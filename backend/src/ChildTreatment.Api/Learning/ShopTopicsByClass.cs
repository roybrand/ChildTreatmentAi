using System.Text.RegularExpressions;

namespace ChildTreatment.Api.Learning;

/// <summary>
/// The topic days of the classes around the seventh, which is in ShopTopics.cs. The same rules hold: a topic
/// is here only when a shop asks its questions honestly, and each request tells a question's own numbers.
///
/// Left out for that reason, and practised in the class tree: comparing fractions, angles, congruent
/// triangles, absolute value, rules of powers, and proofs. A sub-topic with no questions made by code has none.
/// </summary>
public static partial class Shop
{
    private static bool Adds(Question q) => q.Ask.Math!.Contains('+');

    // Where these kinds of question keep their numbers.
    private static (int Percent, int Whole, int Part) Percent(Question q) =>
        (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
    private static string List(Question q) => string.Join(", ", q.Game!.Numbers);
    private static (string First, string Second) TwoFractions(Question q)
    {
        var n = Numbers(q.Ask.Math);
        return ($"{n[0]}/{n[1]}", $"{n[2]}/{n[3]}");
    }
    /// <summary>f(x) = m·x + b at x. The signs of m and b are given apart; x is never negative here.</summary>
    private static (int M, bool Falls, int B, bool Below, int X) Line(Question q)
    {
        var n = Numbers(q.Ask.Math);
        return (n[0], q.Ask.Math!.Contains($"({'−'}"), n[1], q.Ask.Math.Contains("·x −"), Numbers(q.Ask.Text)[0]);
    }
    private static bool LineFits(Question q, bool falls, bool below) =>
        !q.Ask.Text.Contains('-') && Line(q) is var l && l.Falls == falls && l.Below == below && l is { B: > 0, X: > 0 };
    private static (int X1, int Y1, int X2, int Y2) TwoPoints(Question q)
    {
        var n = Numbers(q.Ask.Text);
        return (n[0], n[1], n[2], n[3]);
    }
    private static bool PointsFit(Question q, bool falls) =>
        !Regex.IsMatch(q.Ask.Text, "-[0-9]") && TwoPoints(q) is var p && p is { X1: > 0, Y1: > 0, Y2: > 0 } && p.Y2 < p.Y1 == falls;
    /// <summary>The two numbers of x² − S·x + P = 0: the sum of its solutions, and their product.</summary>
    private static (int Sum, int Product) Roots(Question q) => (Numbers(q.Ask.Math)[0], Numbers(q.Ask.Math)[1]);

    // ---- Situations that more than one class meets, each class through its own sub-topic. ----

    private static Request[] MeanDay(string subtopic) =>
    [
        Ask("mn-sales", subtopic, true, Any, (q, thing) =>
            ($"כך נמכרו {thing} בימים האחרונים: {List(q)}. כמה נמכרו ביום, בממוצע?", 0, 0)),
        Ask("mn-price", subtopic, false, Any, (q, thing) =>
            ($"בדקתי מחירים של {thing} בכמה חנויות, בשקלים: {List(q)}. מה המחיר הממוצע?", 0, 0)),
        Ask("mn-wait", subtopic, false, Any, (q, _) =>
            ($"כמה ימים חיכיתי למשלוחים האחרונים שלי: {List(q)}. כמה ימים מחכים בממוצע?", 0, 0)),
        Ask("mn-pack", subtopic, true, Any, (q, _) =>
            ($"מדדנו כמה דקות נמשכת אריזה של הזמנה: {List(q)}. כמה דקות נמשכת אריזה בממוצע?", 0, 0)),
        Ask("mn-orders", subtopic, false, Any, (q, thing) =>
            ($"אלה הכמויות של {thing} בהזמנות האחרונות שלי: {List(q)}. ההזמנה הבאה תהיה בדיוק הממוצע. כמה להזמין?", 3, 0)),
    ];

    private static Request RatioShelves(string subtopic) => Ask("rt-shelves", subtopic, true, Different, (q, thing) =>
    {
        var (a, b, total) = Ratio(q);
        return ($"בארגז {total} כאלה {thing}. מחלקים ביחס {a}:{b} בין המדף העליון למדף התחתון. כמה יהיו על המדף העליון?", 0, 0);
    });
    private static Request RatioGold(string subtopic) => Ask("rt-gold", subtopic, false, Different, (q, thing) =>
    {
        var (a, b, total) = Ratio(q);
        return ($"לאירוע שלי אפשר {total} כאלה {thing}, בעטיפת זהב ובעטיפת כסף, ביחס {a}:{b}. כמה יהיו בזהב?", MostInABag, 0);
    });
    private static Request RatioTips(string subtopic) => Ask("rt-tips", subtopic, true, Different, (q, _) =>
    {
        var (a, b, total) = Ratio(q);
        return ($"בקופסת הטיפים {total} שקלים. מחלקים לפי שעות העבודה, ביחס {a}:{b} בין משמרת הבוקר למשמרת הערב. כמה שקלים למשמרת הבוקר?", 0, 0);
    });
    private static bool Different(Question q) => q.Visual!.Numbers[0] != q.Visual.Numbers[1];

    private static Request PercentDeposit(string subtopic) => Ask("pc-deposit", subtopic, false, Any, (q, _) =>
    {
        var (p, n, part) = Percent(q);
        return ($"ההזמנה שלי עולה {n} שקלים. עכשיו משלמים {p}% מהמחיר, ואת השאר כשהיא מוכנה. כמה לשלם עכשיו?", 0, part);
    });

    private static TopicDay[] ClassesThreeToSix() =>
    [
        // ---- Grade 3. Its topics are the three sub-topics of the one topic in the file. ----
        new(3, new("g3-add-subtract", "➕", "חיבור וחיסור עד 1000", "סלים, כרטיסי מתנה ומלאי"),
        [
            Ask("as-basket", "g3-add-subtract", false, Adds, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בסל שלי כבר יש מוצרים ב-{n[0]} שקלים, ועכשיו גם {thing} ב-{n[1]} שקלים. כמה ביחד?", 1, n[0] + n[1]);
            }),
            Ask("as-card", "g3-add-subtract", false, Minus, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"יש לי כרטיס מתנה על {n[0]} שקלים, ואני קונה {thing} ב-{n[1]} שקלים. כמה יישאר על הכרטיס?", 1, n[1]);
            }),
            Ask("as-stock", "g3-add-subtract", true, Adds, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"במחסן היו {n[0]} כאלה {thing}, ועכשיו הגיעו עוד {n[1]}. כמה יש במחסן?", 0, 0);
            }),
            Ask("as-sold", "g3-add-subtract", true, Minus, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בתחילת החודש היו לנו {n[0]} כאלה {thing}. עד היום נמכרו {n[1]}. כמה נשארו?", 0, 0);
            }),
            Ask("as-fewer", "g3-add-subtract", false, Minus, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"לאירוע הראשון הזמנתי {n[0]} כאלה {thing}. לאירוע השני אפשר {n[1]} פחות? כמה יהיו באירוע השני?", MostInABag, 0);
            }),
        ]),
        new(3, new("g3-times", "✖️", "לוח הכפל", "חבילות, מדפים ומחירים"),
        [
            Ask("tm-buy", "g3-times", false, Any, (q, thing) =>
            {
                var (qty, price) = (q.Visual!.Numbers[1], q.Visual.Numbers[0]);
                return ($"אפשר {qty} כאלה {thing}? כל יחידה עולה {price} שקלים. כמה לשלם?", qty, qty * price);
            }),
            Ask("tm-shelves", "g3-times", true, Any, (q, thing) =>
                ($"מסדרים {q.Visual!.Numbers[0]} מדפים, ועל כל מדף {q.Visual.Numbers[1]} כאלה {thing}. כמה יהיו על המדפים?", 0, 0)),
            Ask("tm-packs", "g3-times", false, Any, (q, thing) =>
                ($"אפשר {q.Visual!.Numbers[0]} חבילות של {thing}? בכל חבילה יש {q.Visual.Numbers[1]}. כמה יהיו לי ביחד?", 4, 0)),
            Ask("tm-days", "g3-times", true, Any, (q, thing) =>
                ($"בכל יום נמכרים {q.Visual!.Numbers[1]} כאלה {thing}. כמה יימכרו ב-{q.Visual.Numbers[0]} ימים?", 0, 0)),
            // The same sum once more, made by hand: rows of paper squares.
            Gifts[0].Request,
        ]),
        new(3, new("g3-division", "➗", "חילוק", "אריזה שווה בשווה"),
        [
            Ask("dv-bags", "g3-division", false, Any, (q, thing) =>
            {
                var (n, bags) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
                return ($"אפשר לארוז לי {n} כאלה {thing} ב-{bags} שקיות שוות? כמה ייכנסו לכל שקית?", bags, 0);
            }),
            Ask("dv-shelves", "g3-division", true, Any, (q, thing) =>
                ($"הגיעו {q.Visual!.Numbers[0]} כאלה {thing}. מסדרים שווה בשווה על {q.Visual.Numbers[1]} מדפים. כמה על כל מדף?", 0, 0)),
            Ask("dv-price", "g3-division", false, Any, (q, thing) =>
            {
                var (paid, count) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
                return ($"שילמתי {paid} שקלים על {count} כאלה {thing}, באותו מחיר. כמה עלתה כל יחידה?", count, paid);
            }),
            // The other meaning of division: how many groups, and not how many in each.
            Ask("dv-money", "g3-division", false, Any, (q, thing) =>
            {
                var (money, price) = (q.Visual!.Numbers[0], q.Visual.Numbers[1]);
                return ($"יש לי {money} שקלים. כל יחידה של {thing} עולה {price} שקלים. כמה יחידות אפשר לקנות?", money / price, money);
            }),
            Ask("dv-boxes", "g3-division", true, Any, (q, thing) =>
                ($"אורזים {q.Visual!.Numbers[0]} כאלה {thing}. בכל קופסה נכנסים {q.Visual.Numbers[1]}. כמה קופסאות להכין?", 0, 0)),
        ]),

        // ---- Grade 4 ----
        new(4, new("g4-multiply", "✖️", "כפל מספר דו-ספרתי", "הזמנות גדולות"),
        [
            Ask("ml-order", "g4-multiply", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"אפשר {n[1]} מארזים של {thing}? כל מארז עולה {n[0]} שקלים. כמה לשלם על הכול?", n[1], n[0] * n[1]);
            }),
            Ask("ml-shelves", "g4-multiply", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"במחסן {n[1]} מדפים, ועל כל מדף {n[0]} כאלה {thing}. כמה יש במחסן?", 0, 0);
            }),
            Ask("ml-days", "g4-multiply", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בכל יום נמכרים {n[0]} כאלה {thing}. כמה יימכרו ב-{n[1]} ימים?", 0, 0);
            }),
            Ask("ml-saving", "g4-multiply", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"הקופה הקטנה שלי ריקה עכשיו, ובכל שבוע נכנסים אליה {n[0]} שקלים. כמה שקלים יהיו בה אחרי {n[1]} שבועות?", 0, 0);
            }),
            Ask("ml-buses", "g4-multiply", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"לאירוע שלי מגיעים {n[1]} אוטובוסים, ובכל אוטובוס {n[0]} אנשים. לכל אורח מכינים {thing} במתנה. כמה להכין?", MostInABag, 0);
            }),
        ]),
        new(4, new("g4-fraction-of-amount", "🍰", "שבר של כמות", "חלק מהמדף, מהמחיר ומהזמן"),
        [
            Ask("fr-shelf", "g4-fraction-of-amount", true, Any, (q, thing) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"בארגז יש {n} כאלה {thing}, ו-{taken}/{parts} מהכמות למדף העליון. כמה לשים על המדף העליון?", 0, 0);
            }),
            Ask("fr-gold", "g4-fraction-of-amount", false, Any, (q, thing) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"בהזמנה שלי {n} כאלה {thing}, ו-{taken}/{parts} מהכמות בעטיפת זהב. כמה לעטוף בזהב?", MostInABag, 0);
            }),
            Ask("fr-sold", "g4-fraction-of-amount", true, Any, (q, thing) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"על המדף היו {n} כאלה {thing}. עד הצהריים נמכרו {taken}/{parts} מהכמות. כמה נמכרו?", 0, 0);
            }),
            Ask("fr-price", "g4-fraction-of-amount", false, Any, (q, thing) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"על התג של {thing} כתוב {n} שקלים, והיום משלמים רק {taken}/{parts} מהמחיר. כמה לשלם?", 1, n / parts * taken);
            }),
            Ask("fr-time", "g4-fraction-of-amount", false, Any, (q, _) =>
            {
                var (n, parts, taken) = (q.Visual!.Numbers[0], q.Visual.Numbers[1], q.Visual.Numbers[2]);
                return ($"ההזמנה שלי מוכנה תוך {n} דקות, וכבר עברו {taken}/{parts} מהזמן. כמה דקות עברו?", 0, 0);
            }),
        ]),

        // ---- Grade 5 ----
        new(5, new("g5-natural", "🧮", "סדר פעולות החשבון", "קופה, מדף והזמנות"),
        [
            Ask("ar-till", "g5-natural-order", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בקופה היו {n[0]} שקלים. נכנסו {n[1]} הזמנות של {n[2]} שקלים, ויצאו {n[3]} שקלים על חומרים. כמה שקלים בקופה עכשיו?", 0, 0);
            }),
            Ask("ar-shelf", "g5-natural-order", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"על המדף {n[0]} כאלה {thing}. מוסיפים {n[1]} מארזים עם {n[2]} בכל מארז, ואז נמכרים {n[3]}. כמה נשארו על המדף?", 3, 0);
            }),
            Ask("or-wallet", "g5-natural-order", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בארנק שלי היו {n[0]} שקלים. קיבלתי {n[1]} כרטיסי מתנה של {n[2]} שקלים, ושילמתי {n[3]} שקלים. כמה נשאר בארנק?", 1, n[3]);
            }),
            Ask("or-workshop", "g5-natural-order", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"לסדנה בחנות נרשמו {n[0]} אנשים, ואחר כך {n[1]} קבוצות של {n[2]} אנשים. {n[3]} אנשים ביטלו. כמה יגיעו?", 0, 0);
            }),
            Ask("or-packing", "g5-natural-order", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בהזמנה שלי {n[0]} כאלה {thing}, ועוד {n[1]} מארזים עם {n[2]} בכל מארז. כבר ארזו {n[3]}. כמה נשאר לארוז?", 4, 0);
            }),
        ]),
        new(5, new("g5-fractions", "🎀", "שברים", "סרטים, צבעים וקופסאות"),
        [
            Ask("ef-box", "g5-fractions-equal", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בקופסה {n[2]} תאים שווים, ו-{n[0]}/{n[1]} מהקופסה כבר מלאים. כמה תאים מלאים?", 0, 0);
            }),
            Ask("fa-ribbon", "g5-fractions-operations", false, Adds, (q, _) =>
            {
                var (x, y) = TwoFractions(q);
                return ($"אפשר שני סרטים לעטיפה? אורך הראשון {x} מטר, ואורך השני {y} מטר. מה האורך ביחד, במטרים? אפשר לענות בשבר.", 2, 0);
            }),
            Ask("fa-roll", "g5-fractions-operations", true, Minus, (q, _) =>
            {
                var (x, y) = TwoFractions(q);
                return ($"על הגליל יש {x} מטר של סרט, וגוזרים {y} מטר. כמה מטר יישאר? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("ef-order", "g5-fractions-equal", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בהזמנה שלי {n[2]} חבילות, ו-{n[0]}/{n[1]} מהחבילות כבר הגיעו. כמה חבילות הגיעו?", 4, 0);
            }),
            Ask("fa-mix", "g5-fractions-operations", false, Adds, (q, _) =>
            {
                var (x, y) = TwoFractions(q);
                return ($"אפשר תערובת של שני צבעים? {x} ליטר מהצבע הבהיר, ועוד {y} ליטר מהצבע הכהה. כמה ליטרים ביחד? אפשר לענות בשבר.", 1, 0);
            }),
        ]),
        new(5, new("g5-data", "📊", "ממוצע", "מכירות, מחירים וזמנים"), MeanDay("g5-data-mean")),
        new(5, new("g5-geometry", "📐", "שטח מלבן ונפח תיבה", "מדבקות, שטיחים וארגזים"),
        [
            Ask("sh-sign", "g5-geometry-rectangle", true, Long, (q, _) =>
                ($"מכינים מדבקה מלבנית לקופסה. האורך {q.Visual!.Numbers[0]} ס\"מ והרוחב {q.Visual.Numbers[1]} ס\"מ. מה שטח המדבקה בסמ\"ר?", 0, 0)),
            Ask("rc-carpet", "g5-geometry-rectangle", true, Long, (q, _) =>
                ($"מכסים את רצפת החנות בשטיח. האורך {q.Visual!.Numbers[0]} מטר והרוחב {q.Visual.Numbers[1]} מטר. כמה מ\"ר של שטיח להזמין?", 0, 0)),
            Ask("bx-layers", "g5-geometry-box", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בארגז שלי {n[2]} שכבות, בכל שכבה {n[0]} שורות, ובכל שורה {n[1]} כאלה {thing}. כמה יש בארגז?", MostInABag, 0);
            }),
            Ask("sh-box", "g5-geometry-box", false, BoxLong, (q, thing) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"אפשר קופסה ל-{thing}? האורך {n[0]} ס\"מ, הרוחב {n[1]} ס\"מ והגובה {n[2]} ס\"מ. מה נפח הקופסה בסמ\"ק?", 1, 0);
            }),
            Gifts[1].Request,
        ]),

        // ---- Grade 6 ----
        new(6, new("g6-percent", "💯", "אחוזים", "הנחות, מקדמות ויעדים"),
        [
            Ask("pc-sold", "g6-percent-of", true, Any, (q, thing) =>
            {
                var (p, n, _) = Percent(q);
                return ($"במלאי היו {n} כאלה {thing}, ו-{p}% מהכמות כבר נמכרו. כמה נמכרו?", 0, 0);
            }),
            PercentDeposit("g6-percent-of"),
            Ask("pc-goal", "g6-percent-of", true, Any, (q, _) =>
            {
                var (p, n, _) = Percent(q);
                return ($"היעד של השבוע הוא {n} שקלים, והגענו ל-{p}% מהיעד. כמה שקלים נכנסו?", 0, 0);
            }),
            Ask("pc-off", "g6-percent-of", false, Any, (q, thing) =>
            {
                var (p, n, _) = Percent(q);
                return ($"על התג של {thing} כתוב {n} שקלים, והיום יש {p}% הנחה. כמה שקלים יורדים מהמחיר?", 1, 0);
            }),
            Ask("pc-coming", "g6-percent-of", false, Any, (q, thing) =>
            {
                var (p, n, _) = Percent(q);
                return ($"הזמנתי {n} אנשים לאירוע, ו-{p}% מהם יגיעו. לכל מי שמגיע מכינים {thing}. כמה להכין?", MostInABag, 0);
            }),
        ]),
        new(6, new("g6-ratio", "⚖️", "יחס", "לחלק מלאי, צבע וטיפים"),
        [
            RatioShelves("g6-ratio-share"),
            RatioGold("g6-ratio-share"),
            Ask("rt-paint", "g6-ratio-share", false, Different, (q, _) =>
            {
                var (a, b, total) = Ratio(q);
                return ($"אפשר {total} מ\"ל של צבע מעורב? מערבבים צבע ומים ביחס {a}:{b}. כמה מ\"ל של צבע לשים?", 1, 0);
            }),
            RatioTips("g6-ratio-share"),
            Ask("rt-boxes", "g6-ratio-share", false, q => q.Visual!.Numbers[0] > q.Visual.Numbers[1], (q, thing) =>
            {
                var (a, b, total) = Ratio(q);
                return ($"אפשר לארוז לי {total} כאלה {thing} בשתי קופסאות? היחס בין הקופסה הגדולה לקטנה הוא {a}:{b}. כמה ייכנסו לקופסה הגדולה?", MostInABag, 0);
            }),
        ]),
        new(6, new("g6-scale", "🗺️", "קנה מידה", "תוכנית החנות ומפת המשלוחים"),
        [
            Ask("sc-wall", "g6-scale-map", true, At(100), (q, _) =>
                ($"בתוכנית של החנות, בקנה מידה 1:100, אורך הקיר {Numbers(q.Ask.Text)[2]} ס\"מ. מה אורך הקיר במציאות, במטרים?", 0, 0)),
            Ask("sc-hall", "g6-scale-map", false, At(200), (q, _) =>
                ($"זו התוכנית של אולם האירועים שלי, בקנה מידה 1:200. אורך האולם בתוכנית {Numbers(q.Ask.Text)[2]} ס\"מ. מה האורך במציאות, במטרים?", 0, 0)),
            Ask("sc-street", "g6-scale-map", true, At(500), (q, _) =>
                ($"במפת הרחוב, בקנה מידה 1:500, המרחק מהחנות לחניה הוא {Numbers(q.Ask.Text)[2]} ס\"מ. מה המרחק במציאות, במטרים?", 0, 0)),
            Ask("sc-home", "g6-scale-map", false, At(1000), (q, _) =>
                ($"במפה שלי, בקנה מידה 1:1000, יש {Numbers(q.Ask.Text)[2]} ס\"מ בין החנות לבית שלי. כמה מטרים ייסע המשלוח?", 0, 0)),
            Ask("sc-station", "g6-scale-map", false, At(2000), (q, _) =>
                ($"במפה בקנה מידה 1:2000, המרחק מהתחנה לחנות הוא {Numbers(q.Ask.Text)[2]} ס\"מ. כמה מטרים הלכתי עד לכאן?", 0, 0)),
        ]),
        new(6, new("g6-data", "📊", "ממוצע", "מכירות, מחירים וזמנים"), MeanDay("g6-data-mean")),
        new(6, new("g6-measurement", "🔺", "שטח משולש", "דגלונים, מדבקות ונייר זהב"),
        [
            Pennant("g6-measurement-triangle"),
            Ask("tr-sticker", "g6-measurement-triangle", false, Any, (q, _) =>
                ($"אפשר מדבקה בצורת משולש? צלע המדבקה {q.Visual!.Numbers[0]} ס\"מ, והגובה לצלע הזאת {q.Visual.Numbers[1]} ס\"מ. מה שטח המדבקה בסמ\"ר?", 1, 0)),
            HalfSheet("g6-measurement-triangle"),
            Ask("tr-shelf", "g6-measurement-triangle", true, Any, (q, _) =>
                ($"מצפים מדף פינתי בצורת משולש. צלע המדף {q.Visual!.Numbers[0]} ס\"מ, והגובה לצלע הזאת {q.Visual.Numbers[1]} ס\"מ. כמה סמ\"ר של ציפוי לגזור?", 0, 0)),
            Ask("tr-pocket", "g6-measurement-triangle", false, Any, (q, _) =>
                ($"אפשר כיס בד משולש למתנה? פתח הכיס ברוחב {q.Visual!.Numbers[0]} ס\"מ, והעומק עד הקצה התחתון {q.Visual.Numbers[1]} ס\"מ. מה שטח הצד הקדמי בסמ\"ר?", 1, 0)),
        ]),
    ];

    private static Func<Question, bool> At(int scale) => q => Numbers(q.Ask.Text)[1] == scale;

    private static TopicDay[] ClassesEightAndNine() =>
    [
        // ---- Grade 8 ----
        new(8, new("g8-linear-function", "📈", "פונקציה קווית", "מחיר, מלאי וטמפרטורה"),
        [
            Ask("ln-price", "g8-linear-value", false, q => LineFits(q, falls: false, below: false), (q, _) =>
            {
                var l = Line(q);
                return ($"משלוח עולה {l.B} שקלים קבועים, ועוד {l.M} שקלים לכל קילומטר. כמה יעלה לי משלוח של {l.X} קילומטרים?", 1, l.M * l.X + l.B);
            }),
            Ask("ln-cooling", "g8-linear-value", true, q => LineFits(q, falls: true, below: false), (q, _) =>
            {
                var l = Line(q);
                return ($"בארגז הקירור {l.B} מעלות, ובכל שעה הטמפרטורה יורדת ב-{l.M} מעלות. מה תהיה הטמפרטורה אחרי {l.X} שעות? מתחת לאפס כותבים עם מינוס.", 0, 0);
            }),
            Ask("sl-stock", "g8-linear-slope", true, q => PointsFit(q, falls: false), (q, thing) =>
            {
                var p = TwoPoints(q);
                return ($"המלאי של {thing} גדל בקצב אחיד. ביום מספר {p.X1} היו {p.Y1} במלאי, וביום מספר {p.X2} היו {p.Y2}. בכמה גדל המלאי בכל יום?", 0, 0);
            }),
            Ask("ln-warming", "g8-linear-value", false, q => LineFits(q, falls: false, below: true), (q, _) =>
            {
                var l = Line(q);
                return ($"הקופסה שלי הייתה במקפיא, {l.B} מעלות מתחת לאפס. בחוץ הטמפרטורה עולה ב-{l.M} מעלות בכל שעה. מה תהיה הטמפרטורה אחרי {l.X} שעות?", 1, 0);
            }),
            Ask("sl-balance", "g8-linear-slope", false, q => PointsFit(q, falls: true), (q, _) =>
            {
                var p = TwoPoints(q);
                return ($"היתרה בכרטיס שלי משתנה בקצב אחיד. ביום מספר {p.X1} היו בו {p.Y1} שקלים, וביום מספר {p.X2} היו בו {p.Y2} שקלים. מה השינוי בכל יום? ירידה כותבים עם מינוס.", 0, 0);
            }),
        ]),
        new(8, new("g8-ratio", "⚖️", "יחס, פרופורציה וקנה מידה", "לחלק מלאי, קצב מכירה ותוכניות"),
        [
            RatioShelves("g8-ratio-share"),
            Ask("pp-rate", "g8-proportion", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"בחנות נמכרים {n[0]} כאלה {thing} ב-{n[1]} ימים. באותו קצב, כמה יימכרו ב-{n[2]} ימים?", 0, 0);
            }),
            Ask("pp-party", "g8-proportion", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"באירוע הקודם הספיקו {n[0]} כאלה {thing} לכל {n[1]} אנשים. הפעם יגיעו {n[2]} אנשים. כמה להזמין?", MostInABag, 0);
            }),
            Ask("sc-hall", "g8-scale", false, At(200), (q, _) =>
                ($"זו התוכנית של אולם האירועים שלי, בקנה מידה 1:200. אורך האולם בתוכנית {Numbers(q.Ask.Text)[2]} ס\"מ. מה האורך במציאות, במטרים?", 0, 0)),
            RatioGold("g8-ratio-share"),
        ]),
        new(8, new("g8-equations", "🧩", "משוואות עם סוגריים", "ערכות, קופסאות ושולחנות"),
        [
            Ask("br-kits", "g8-equations-brackets", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"שילמתי {n[2]} שקלים על {n[0]} ערכות שוות. בכל ערכה יש {thing}, ועוד עטיפה ב-{n[1]} שקלים. כמה עולה {thing} בלי העטיפה?", n[0], n[2]);
            }),
            Ask("br-boxes", "g8-equations-brackets", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"היו {n[0]} קופסאות עם אותה כמות של {thing}. לכל קופסה הוספנו עוד {n[1]}, ועכשיו יש בכולן ביחד {n[2]}. כמה היו בכל קופסה בהתחלה?", 0, 0);
            }),
            Ask("ex-wraps", "g8-technique", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"מוכרים {n[0]} ערכות. בכל ערכה {thing} ב-x שקלים, ועוד עטיפה ב-{n[1]} שקלים. כמה שקלים עולות כל העטיפות ביחד?", 0, 0);
            }),
            Ask("br-tables", "g8-equations-brackets", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"באירוע שלי {n[0]} שולחנות. על כל שולחן מניחים אותה כמות של {thing}, ועוד {n[1]} סוכריות. על כל השולחנות ביחד יש {n[2]} פריטים. כמה {thing} על כל שולחן?", 0, 0);
            }),
            Ask("br-shelf", "g8-equations-brackets", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"על מדף באורך {n[2]} ס\"מ עומדות {n[0]} קופסאות ברוחב שווה. אחרי כל קופסה יש רווח של {n[1]} ס\"מ, והמדף מלא. מה הרוחב של כל קופסה בס\"מ?", 0, 0);
            }),
        ]),
        new(8, new("g8-percent-stats", "💯", "אחוזים, ממוצע והסתברות", "הנחות, מכירות והפתעות"),
        [
            PercentDeposit("g8-percent-of"),
            Ask("ch-sale", "g8-percent-change", false, Any, (q, thing) =>
            {
                var (p, n, off) = Percent(q);
                return ($"על התג של {thing} כתוב {n} שקלים, והיום יש {p}% הנחה. כמה לשלם?", 1, n - off);
            }),
            Ask("mn-sales", "g8-stats-centre", true, Any, (q, thing) =>
                ($"כך נמכרו {thing} בימים האחרונים: {List(q)}. כמה נמכרו ביום, בממוצע?", 0, 0)),
            Ask("ch-supplier", "g8-percent-change", true, Any, (q, _) =>
            {
                var (p, n, _) = Percent(q);
                return ($"הזמנת מלאי עולה {n} שקלים, והספק מוריד {p}% מהמחיר להזמנות גדולות. כמה נשלם לספק?", 0, 0);
            }),
            Ask("pr-surprise", "g8-probability", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בשקית {n[0]} הפתעות בזהב ו-{n[1]} הפתעות בכסף. מוציאים הפתעה בלי להסתכל. מה ההסתברות לזהב? אפשר לענות בשבר.", 1, 0);
            }),
        ]),
        new(8, new("g8-similar", "🔍", "דמיון", "להגדיל ולשמור על הצורה"),
        [
            Ask("sm-pennant", "g8-similar-side", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"תולים שני דגלונים משולשים ודומים. בקטן יש צלעות של {n[0]} ס\"מ ו-{n[1]} ס\"מ. בגדול, הצלע שמתאימה לראשונה היא {n[2]} ס\"מ. מה אורך הצלע שמתאימה לשנייה?", 0, 0);
            }),
            Ask("sm-photo", "g8-similar-side", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"אפשר להגדיל לי תמונה? הרוחב {n[0]} ס\"מ והאורך {n[1]} ס\"מ. אחרי ההגדלה הרוחב יהיה {n[2]} ס\"מ, והצורה תישמר. מה יהיה האורך?", 1, 0);
            }),
            Ask("sm-logo", "g8-similar-side", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"הלוגו על המדבקה הקטנה הוא מלבן: גובה {n[0]} ס\"מ ורוחב {n[1]} ס\"מ. על המדבקה הגדולה הגובה יהיה {n[2]} ס\"מ, באותן פרופורציות. מה יהיה שם הרוחב?", 0, 0);
            }),
            Ask("sm-card", "g8-similar-side", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"יש לי כרטיס ברכה קטן, {n[0]} ס\"מ על {n[1]} ס\"מ. אפשר גדול בצורה דומה? הצד של ה-{n[0]} יהיה {n[2]} ס\"מ. מה יהיה הצד השני?", 1, 0);
            }),
            Ask("sm-bunting", "g8-similar-side", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"גזרתי משולש מנייר, עם צלעות של {n[0]} ס\"מ ו-{n[1]} ס\"מ. במשולש דומה וגדול יותר, הצלע הראשונה היא {n[2]} ס\"מ. מה אורך הצלע השנייה שם?", 0, 0);
            }),
        ]),
        new(8, new("g8-systems", "👯", "שתי משוואות", "שני מספרים שלא כתובים על התג"),
        [
            Ask("sy-price", "g8-systems-solve", false, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"שילמתי {n[0]} שקלים על {thing} ועל עטיפה. המחיר של {thing} גבוה ב-{n[1]} שקלים ממחיר העטיפה. כמה עולה {thing}?", 1, n[0]);
            }),
            Ask("sy-shelves", "g8-systems-solve", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"על שני מדפים יש ביחד {n[0]} כאלה {thing}. על העליון יש {n[1]} יותר מאשר על התחתון. כמה יש על העליון?", 0, 0);
            }),
            Ask("sy-ribbon", "g8-systems-solve", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"אפשר לחתוך לי סרט של {n[0]} מטרים לשני חלקים? החלק הארוך יהיה ארוך ב-{n[1]} מטרים מהקצר. מה אורך החלק הארוך?", 2, 0);
            }),
            Ask("sy-days", "g8-systems-solve", true, Any, (q, thing) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"ביומיים נמכרו {n[0]} כאלה {thing}. ביום השני נמכרו {n[1]} פחות מאשר ביום הראשון. כמה נמכרו ביום הראשון?", 0, 0);
            }),
            Ask("sy-room", "g8-systems-solve", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"חדר האירוע שלי מלבני. אם מחברים את האורך ואת הרוחב, מקבלים {n[0]} מטרים. האורך גדול מהרוחב ב-{n[1]} מטרים. מה האורך במטרים?", 0, 0);
            }),
        ]),
        new(8, new("g8-pythagoras", "📏", "משפט פיתגורס", "אלכסונים, חבלים ומשלוחים"),
        [
            Ask("py-sign", "g8-pythagoras-plane", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"מותחים סרט לאורך האלכסון של כרטיס ברכה מלבני. צלעות הכרטיס: {n[0]} ס\"מ ו-{n[1]} ס\"מ. מה אורך הסרט בס\"מ?", 0, 0);
            }),
            Ask("py-route", "g8-pythagoras-plane", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"המשלוח שלי נסע {n[0]} ק\"מ צפונה, ואז {n[1]} ק\"מ מזרחה. מה המרחק בקו ישר מהחנות אליי, בק\"מ?", 1, 0);
            }),
            Ask("py-triangle", "g8-pythagoras-plane", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"אפשר מדבקה לפינה, בצורת משולש ישר זווית? הצלעות ליד הזווית הישרה הן {n[0]} ס\"מ ו-{n[1]} ס\"מ. מה אורך הצלע השלישית בס\"מ?", 1, 0);
            }),
            Ask("py-rope", "g8-pythagoras-plane", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"מחזקים עמוד תאורה בגובה {n[0]} מטרים. מותחים חבל מראש העמוד לנקודה על הרצפה, במרחק {n[1]} מטרים מהעמוד. מה אורך החבל במטרים?", 0, 0);
            }),
            Ask("py-lights", "g8-pythagoras-plane", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"חדר האירוע שלי מלבני, {n[0]} מטרים על {n[1]} מטרים. מותחים חוט אורות בקו ישר בין שתי פינות נגדיות של התקרה. מה אורך החוט במטרים?", 0, 0);
            }),
        ]),

        // ---- Grade 9 ----
        new(9, new("g9-probability", "🎡", "הסתברות של שני מאורעות", "גלגל מזל, קופונים והפתעות"),
        [
            Ask("pb-coupon", "g9-probability-two-events", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בסלסלה {n[0]} קופונים, ומתוכם {n[1]} זוכים. מוציאים קופון, מחזירים, ומוציאים שוב. מה ההסתברות לזכות בשתי הפעמים? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("pb-wheel", "g9-probability-two-events", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בגלגל המזל {n[0]} חלקים שווים, ומתוכם {n[1]} בזהב. אפשר לסובב פעמיים? מה ההסתברות לזהב בשתי הפעמים? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("pb-ribbon", "g9-probability-two-events", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בקופסה {n[0]} סרטים, ומתוכם {n[1]} אדומים. בוחרים סרט בלי להסתכל, מחזירים, ובוחרים שוב. מה ההסתברות לאדום בשתי הפעמים? אפשר לענות בשבר.", 1, 0);
            }),
            Ask("pb-music", "g9-probability-two-events", false, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"ברשימת השירים של החנות {n[0]} שירים, ומתוכם {n[1]} אהובים עליי. כל שיר נבחר באקראי, ואותו שיר יכול לחזור. מה ההסתברות ששני השירים הבאים יהיו מהאהובים עליי? אפשר לענות בשבר.", 0, 0);
            }),
            Ask("pb-code", "g9-probability-two-events", true, Any, (q, _) =>
            {
                var n = Numbers(q.Ask.Text);
                return ($"בהגרלה יש {n[0]} מדבקות, ומתוכן {n[1]} עם כוכב. מגרילים מדבקה לכל לקוח, ומחזירים אותה לפני הלקוח הבא. מה ההסתברות לכוכב אצל שני לקוחות ברצף? אפשר לענות בשבר.", 0, 0);
            }),
        ]),
        new(9, new("g9-quadratic", "🟪", "משוואות ופונקציות ריבועיות", "שטחים, שורות ועלויות"),
        [
            Ask("qd-sign", "g9-quadratic-equations", true, Any, (q, _) =>
            {
                var (sum, product) = Roots(q);
                return ($"מכינים מדבקה מלבנית. אם מחברים את האורך ואת הרוחב, מקבלים {sum} ס\"מ. שטח המדבקה הוא {product} סמ\"ר. מה האורך של הצלע הארוכה, בס\"מ?", 0, 0);
            }),
            // More than one row.
            Ask("qd-rows", "g9-quadratic-equations", false, q => Roots(q) is var r && r.Product != r.Sum - 1, (q, thing) =>
            {
                var (sum, product) = Roots(q);
                return ($"אפשר לסדר לי {product} כאלה {thing} בשורות שוות? אם מחברים את מספר השורות ואת הכמות בכל שורה, מקבלים {sum}. הכמות בכל שורה גדולה ממספר השורות. כמה יהיו בכל שורה?", MostInABag, 0);
            }),
            Ask("vx-cost", "g9-quadratic-representations", true, q => q.Ask.Math!.Contains(")² +") && Numbers(q.Ask.Math)[1] > 0, (q, _) =>
            {
                var n = Numbers(q.Ask.Math);
                return ($"לכל גודל של קופסה יש עלות אחרת. אם הגודל הוא x, העלות בשקלים היא {Ltr($"(x − {n[0]})² + {n[1]}")}. באיזה גודל העלות הכי נמוכה?", 0, 0);
            }),
            Ask("qd-corner", "g9-quadratic-equations", false, Any, (q, _) =>
            {
                var (sum, product) = Roots(q);
                return ($"פינת התצוגה שלי היא מלבן בשטח {product} מ\"ר. הסרט שמקיף אותה מכל הצדדים הוא באורך {2 * sum} מטרים. מה אורך הצלע הארוכה, במטרים?", 0, 0);
            }),
            Ask("qd-numbers", "g9-quadratic-equations", false, Any, (q, _) =>
            {
                var (sum, product) = Roots(q);
                return ($"שכחתי את הקוד לכספת של המתנות. הקוד הוא שני מספרים. אם מחברים אותם מקבלים {sum}, ואם כופלים אותם מקבלים {product}. מה המספר הגדול מביניהם?", 1, 0);
            }),
        ]),
        // Two facts about triangles that a shop uses to measure without measuring.
        new(9, new("g9-parallelogram", "🔺", "קטע אמצעים ותיכון ליתר", "למדוד בלי למדוד"),
        [
            Ask("ms-ribbon", "g9-midsegment", true, Any, (q, _) =>
                ($"בדגלון משולש מדביקים סרט בין האמצעים של שתי צלעות. אורך הצלע השלישית {Numbers(q.Ask.Text)[0]} ס\"מ. מה אורך הסרט בס\"מ?", 0, 0)),
            Ask("md-shelf", "g9-rectangle-proofs", true, Any, (q, _) =>
                ($"מדף פינתי הוא משולש ישר זווית, ואורך הצלע הארוכה {Numbers(q.Ask.Text)[0]} ס\"מ. מחברים מוט מהפינה הישרה אל אמצע הצלע הארוכה. מה אורך המוט בס\"מ?", 0, 0)),
            Ask("ms-scarf", "g9-midsegment", false, Any, (q, _) =>
                ($"יש לי צעיף משולש. אפשר לתפור פס בין האמצעים של שתי צלעות, מקביל לצלע השלישית? אורך הצלע השלישית {Numbers(q.Ask.Text)[0]} ס\"מ. מה אורך הפס בס\"מ?", 1, 0)),
            Ask("md-card", "g9-rectangle-proofs", false, Any, (q, _) =>
                ($"גזרתי כרטיס ברכה לאורך האלכסון, וקיבלתי משולש ישר זווית. אורך האלכסון {Numbers(q.Ask.Text)[0]} ס\"מ. מה המרחק בס\"מ מהפינה הישרה לאמצע האלכסון?", 0, 0)),
            Ask("ms-tent", "g9-midsegment", false, Any, (q, _) =>
                ($"חזית האוהל לאירוע שלי היא משולש, ובסיס החזית {Numbers(q.Ask.Text)[0]} מטרים. מותחים חוט אורות בין האמצעים של שתי הצלעות האחרות. מה אורך החוט במטרים?", 0, 0)),
        ]),
    ];
}
