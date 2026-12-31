namespace ChildTreatment.Api.Learning;

/// <summary>
/// What the letters in a request's mathematics stand for, in the words of the request. An equation that
/// appears with no word about its x is a riddle, so every request whose mathematics has a letter is here; a
/// test holds this. It is shown over the written form, and again when the learner asks for help.
///
/// It says how the situation became the mathematics, and never the answer. Every bit of mathematics in it is
/// between marks that keep it left to right.
/// </summary>
public static partial class Shop
{
    /// <summary>Mathematics inside a Hebrew sentence, kept left to right.</summary>
    private static string Ltr(string math) => $"\u2066{math.Replace(' ', '\u00A0')}\u2069";

    private static readonly string X = Ltr("x"), Y = Ltr("y"), N = Ltr("n"), F = Ltr("f(x)");

    private static string UnitPrice(Question q) => $"{X} הוא המחיר של כל יחידה.";
    private static string InEachBox(Question q) => $"{X} הוא הכמות בכל קופסה.";
    private static string Hours(Question q) => $"{X} הוא מספר השעות. כל צד של המשוואה הוא מחיר של דוכן.";

    /// <summary>x with what is added to it, from a·(x + b).</summary>
    private static string WithAdded(Question q) => Ltr($"x + {Numbers(q.Ask.Math)[1]}");

    /// <summary>From a sum and a product to x² − S·x + P = 0.</summary>
    private static string TwoSides(Question q, string opening, string product)
    {
        var (sum, all) = Roots(q);
        return $"{opening} {Ltr($"{sum} − x")}. {product} {Ltr($"x·({sum} − x) = {all}")}. אחרי פתיחת הסוגריים וסידור מקבלים את המשוואה.";
    }

    private static readonly Dictionary<string, Func<Question, string>> Meanings = new()
    {
        ["fd-crates"] = q => $"{X} הוא מספר הכדורים בכל ארגז.",
        ["fd-lights"] = q => $"{X} הוא מספר העמודים.",
        ["fd-packs"] = q => $"{X} הוא מספר הקלפים בכל חבילה.",
        ["fd-charge"] = q => $"{X} הוא עוצמת הטעינה.",
        ["fd-pitch"] = q => TwoSides(q, $"אם האורך הוא {X}, הרוחב הוא", "השטח הוא אורך כפול רוחב:"),
        ["st-equation"] = q => $"{X} הוא מספר המ\"ל בכל בקבוק.",
        ["st-rule"] = q => $"{X} הוא מספר הציפורניים.",
        ["st-album"] = q => $"{X} הוא מספר התמונות בכל עמוד.",
        ["st-dry"] = q => $"{X} הוא מספר הטיפות.",
        ["st-frame"] = q => TwoSides(q, $"אם האורך הוא {X}, הרוחב הוא", "השטח הוא אורך כפול רוחב:"),
        ["unit-price"] = UnitPrice, ["vip-unit"] = UnitPrice, ["party-unit"] = UnitPrice,
        ["eq-price"] = UnitPrice, ["tw-price"] = UnitPrice,
        ["party-boxes"] = InEachBox, ["delivery-boxes"] = InEachBox, ["eq-boxes"] = InEachBox,
        ["party-rate"] = q => $"{X} הוא הכמות להכין. היחס בין המוצרים לאנשים נשאר שווה.",
        ["pp-party"] = q => $"{X} הוא הכמות להזמין. היחס בין המוצרים לאנשים נשאר שווה.",
        ["pp-rate"] = q => $"{X} הוא הכמות שתימכר. היחס בין המוצרים לימים נשאר שווה.",

        ["ex-rule"] = q => $"{X} הוא מספר היחידות. כופלים אותו במחיר של כל יחידה, ומוסיפים את האריזה.",
        ["ex-coupon"] = q => $"{X} הוא מספר היחידות. כופלים אותו במחיר של כל יחידה, ומורידים את ההנחה.",
        ["ex-tower"] = q => $"{N} הוא מספר השורה.",
        ["ex-stock"] = q => $"{N} הוא מספר הימים.",
        ["ex-collect"] = q => $"{X} הוא המחיר של כל יחידה. מה שנמכר מוסיף להכנסה, ומה שהוחזר יורד ממנה.",
        ["eq-time"] = q => $"{X} הוא מספר הדקות לכל חבילה.",
        ["eq-card"] = q => $"{X} הוא המחיר של כל יחידה. מה ששולם ומה שנשאר הם ביחד כל הכסף שהיה בכרטיס.",
        ["eq-shelf"] = q => $"{X} הוא הרוחב של כל קופסה. הקופסאות והמקום הריק הם ביחד כל המדף.",
        ["fn-weeks"] = q => $"{N} הוא מספר השבוע.",
        ["fn-back"] = q => $"{X} הוא מספר השעות.",
        ["fn-same"] = Hours,
        ["tw-balance"] = q => $"{X} הוא הכמות בכל קופסה. כל צד של המשוואה הוא צד של המאזניים.",
        ["tw-suppliers"] = q => $"{X} הוא מספר היחידות. כל צד של המשוואה הוא המחיר אצל ספק אחר.",
        ["tw-savings"] = q => $"{X} הוא מספר הימים. כל צד של המשוואה הוא הסכום בקופה אחרת.",
        ["tw-shelves"] = q => $"{X} הוא הרוחב של כל קופסה. כל צד של המשוואה הוא האורך של מדף אחר, והאורכים שווים.",

        ["ef-box"] = q => $"{X} הוא מספר התאים המלאים.",
        ["ef-order"] = q => $"{X} הוא מספר החבילות שהגיעו.",

        ["ln-price"] = q => $"{X} הוא מספר הקילומטרים, ו-{F} הוא המחיר.",
        ["ln-cooling"] = q => $"{X} הוא מספר השעות, ו-{F} היא הטמפרטורה.",
        ["ln-warming"] = q => $"{X} הוא מספר השעות, ו-{F} היא הטמפרטורה.",
        ["br-kits"] = q => $"{X} הוא המחיר בלי העטיפה, ולכן {WithAdded(q)} הוא המחיר של כל ערכה.",
        ["br-boxes"] = q => $"{X} הוא הכמות שהייתה בכל קופסה בהתחלה, ולכן {WithAdded(q)} היא הכמות בכל קופסה עכשיו.",
        ["ex-wraps"] = q => $"{WithAdded(q)} הוא המחיר של כל ערכה. כשפותחים סוגריים, החלק שבלי {X} הוא המחיר של העטיפות.",
        ["br-tables"] = q => $"{X} הוא הכמות שמחפשים, ולכן {WithAdded(q)} הוא מספר הפריטים על כל שולחן.",
        ["br-shelf"] = q => $"{X} הוא הרוחב של כל קופסה, ולכן {WithAdded(q)} הוא הרוחב של קופסה עם הרווח שאחריה.",
        ["sy-price"] = q => $"{X} הוא המחיר של המוצר, ו-{Y} הוא המחיר של העטיפה.",
        ["sy-shelves"] = q => $"{X} הוא הכמות על המדף העליון, ו-{Y} היא הכמות על המדף התחתון.",
        ["sy-ribbon"] = q => $"{X} הוא האורך של החלק הארוך, ו-{Y} הוא האורך של החלק הקצר.",
        ["sy-days"] = q => $"{X} הוא מה שנמכר ביום הראשון, ו-{Y} הוא מה שנמכר ביום השני.",
        ["sy-room"] = q => $"{X} הוא האורך, ו-{Y} הוא הרוחב.",

        ["qd-sign"] = q => TwoSides(q, $"אם האורך הוא {X}, הרוחב הוא", "השטח הוא אורך כפול רוחב:"),
        ["qd-rows"] = q => TwoSides(q, $"אם בכל שורה יש {X}, מספר השורות הוא", "כופלים את השורות במה שיש בכל שורה:"),
        ["qd-corner"] = q => TwoSides(q, $"האורך והרוחב ביחד הם חצי מהסרט: {Roots(q).Sum} מטרים. אם האורך הוא {X}, הרוחב הוא", "השטח:"),
        ["qd-numbers"] = q => TwoSides(q, $"אם מספר מסוים הוא {X}, המספר השני הוא", "המכפלה:"),
        ["vx-cost"] = q => $"{X} הוא הגודל של הקופסה, ו-{F} היא העלות. ריבוע של מספר אף פעם לא קטן מ-0.",

        // With the team.
        ["te-points"] = q => $"{X} הוא מספר הניצחונות הבאים. כופלים אותו בנקודות לכל ניצחון, ומוסיפים את הנקודות שכבר יש.",
        ["te-seats"] = q => $"{N} הוא מספר השורה.",
        ["te-tickets"] = q => $"{X} הוא המחיר של כל כרטיס. מה שנמכר מוסיף להכנסה, ומה שהוחזר יורד ממנה.",
        ["te-late"] = q => $"{X} הוא מספר הניצחונות. כופלים אותו בנקודות לכל ניצחון, ומורידים את העונש.",
        ["te-drills"] = q => $"{N} הוא מספר התרגילים.",
        ["tq-wins"] = q => $"{X} הוא מספר הניצחונות. הנקודות על הניצחונות ועל המשחק ההוגן הן ביחד כל הנקודות.",
        ["tq-tickets"] = q => $"{X} הוא המחיר של כל כרטיס. הכרטיסים והחניה הם ביחד כל מה ששולם.",
        ["tq-drills"] = q => $"{X} הוא מספר הדקות של כל תרגיל. התרגילים והחימום הם ביחד כל האימון.",
        ["tq-vans"] = q => $"{X} הוא מספר האנשים בכל הסעה. מי שבהסעות ומי שברגל הם ביחד כל האוהדים.",
        ["tq-runs"] = q => $"{X} הוא האורך של כל ריצה. הריצות והמרוץ הם ביחד כל המרחק.",
        ["tb-stickers"] = q => $"{X} הוא המחיר של כל מדבקה. המדבקות והמשלוח הם ביחד כל מה ששולם.",
        ["tb-race"] = q => $"{X} הוא מספר המשחקים. כל צד של המשוואה הוא הניקוד של קבוצה אחרת.",
        ["tb-pitches"] = q => $"{X} הוא מספר השעות. כל צד של המשוואה הוא המחיר של מגרש אחר.",
        ["tb-bags"] = q => $"{X} הוא מספר הכדורים בכל תיק. כל צד של המשוואה הוא מחסן אחר.",
        ["tb-sprints"] = q => $"{X} הוא האורך של כל קטע ריצה. כל צד של המשוואה הוא המרחק ביום אחר.",
    };

    /// <summary>What the letters of a request stand for. Null when its mathematics has none. A request told by
    /// the generator can be about anything, so its x is only the number that is asked for.</summary>
    private static string? MeaningOf(string kind, Question q) =>
        q.Ask.Math is not { } math || !math.Any(char.IsAsciiLetter) ? null
        : Meanings.TryGetValue(kind, out var tell) ? tell(q)
        : kind == "shop-question" ? $"{X} הוא המספר שמחפשים."
        : throw new InvalidOperationException($"The letters of {kind} are not explained.");
}
