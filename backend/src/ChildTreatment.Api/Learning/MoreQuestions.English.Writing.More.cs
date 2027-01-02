namespace ChildTreatment.Api.Learning;

public static partial class MoreQuestions
{
    /// <summary>More sentences to build, in the same form as the first ones.</summary>
    private static string[] MoreSentences(int grade) => grade switch
    {
        4 =>
        [
            "הם החברים שלי. >> They are my friends. >> is friend >> אחרי They בא are, ויש כמה חברים.",
            "יש לי שתי אחיות. >> I have two sisters. >> sister has >> יש יותר מאחת, ולכן sisters.",
            "זה לא העט שלי. >> This is not my pen. >> are I >> not בא אחרי is.",
            "האם היא המורה שלכם? >> Is she your teacher? >> are you >> בשאלה Is בא לפני she.",
            "החתול על המיטה. >> The cat is on the bed. >> are under >> on הוא על, והוא בא לפני המקום.",
            "הכלב הזה גדול. >> This dog is big. >> are These >> This הוא לאחד, ולכן is.",
            "הם לא יכולים לשחות. >> They can't swim. >> swims don't >> אחרי can't הפועל בצורת הבסיס.",
            "יש ביצה בקופסה. >> There is an egg in the box. >> a are >> לפני egg בא an.",
            "הספרים האלה חדשים. >> These books are new. >> is This >> These הוא לכמה דברים, ולכן are.",
            "לא לרוץ בכיתה, בבקשה. >> Don't run in the class, please. >> runs not >> Don't בתחילת המשפט אומר לא לעשות.",
            "איפה הכיסא שלי? >> Where is my chair? >> are me >> קודם מילת השאלה, ואחריה is.",
        ],
        5 =>
        [
            "היא קוראת ספר כל ערב. >> She reads a book every evening. // Every evening she reads a book. >> read >> מדברים על אחת, ולכן reads.",
            "האם אתם אוהבים אורז? >> Do you like rice? >> Does likes >> עם you בא Do, והפועל בלי s.",
            "מתי מתחיל השיעור? >> When does the lesson start? >> do starts >> שיעור אחד, ולכן does, והפועל אחריו בלי s.",
            "התיק שלו ליד הדלת. >> His bag is next to the door. >> Her are >> His הוא שלו, ו-Her הוא שלה.",
            "אין חלב בכוס. >> There is no milk in the glass. >> are not >> אין דבר כזה: There is no.",
            "הילדים משחקים בגינה אחרי בית הספר. >> The children play in the garden after school. // After school the children play in the garden. >> plays >> ילדים הם רבים, ולכן play בלי s.",
            "יש לה שיער ארוך. >> She has long hair. >> have a >> אחרי She בא has.",
            "הם לא גרים בבית גדול. >> They don't live in a big house. >> doesn't lives >> עם They בא don't.",
            "מי גר כאן? >> Who lives here? >> live does >> כשהשאלה היא מי עושה, לא צריך does.",
            "אחותי יודעת לרכוב על סוס. >> My sister can ride a horse. >> rides cans >> אחרי can הפועל בצורת הבסיס.",
            "הציפור מאחורי הענן. >> The bird is behind the cloud. >> are under >> behind הוא מאחורי.",
        ],
        6 =>
        [
            "למה אתם בוכים? >> Why are you crying? >> is cry >> זה קורה עכשיו, ולכן are ו-ing.",
            "הם לא היו בבית. >> They weren't at home. >> wasn't didn't >> They הם רבים, ולכן weren't.",
            "הוא אכל את כל העוגה. >> He ate all the cake. >> eat eats >> ate הוא העבר של eat.",
            "האם היא התקשרה אליכם? >> Did she call you? >> called Does >> אחרי Did הפועל בצורת הבסיס.",
            "הבית שלהם גדול מאוד. >> Their house is very big. >> They are >> Their הוא שלהם, ו-They הוא הם.",
            "יש לנו קצת אורז. >> We have some rice. >> any has >> במשפט חיובי בא some.",
            "היא נשארה בבית כי היא הייתה חולה. >> She stayed home because she was ill. // Because she was ill she stayed home. >> so were >> because בא לפני הסיבה.",
            "הוא אף פעם לא מאחר. >> He is never late. >> are not >> never כבר אומר לא, והוא בא אחרי is.",
            "היא לא מקשיבה עכשיו. >> She isn't listening now. >> doesn't listen >> זה קורה עכשיו, ולכן isn't ו-ing.",
            "נולדתי באוגוסט. >> I was born in August. >> on were >> לפני חודש בא in.",
            "הם פגשו אותנו בתחנה. >> They met us at the station. >> we meet >> אחרי הפועל בא us, ולא we.",
        ],
        7 =>
        [
            "כנראה יירד שלג הלילה. >> It will probably snow tonight. // Tonight it will probably snow. // It probably will snow tonight. >> snows is >> will ואחריו הבסיס. probably בא ביניהם.",
            "אסור לגעת בזה. >> You mustn't touch this. >> to touching >> mustn't הוא אסור, ואחריו הבסיס בלי to.",
            "כמה כסף יש לכם? >> How much money do you have? >> many does >> כסף אי אפשר לספור, ולכן much.",
            "הוא לא ראה אותי אתמול. >> He didn't see me yesterday. // Yesterday he didn't see me. >> saw I >> אחרי didn't הפועל בצורת הבסיס.",
            "היא הכי מהירה בקבוצה. >> She is the fastest in the team. >> faster most >> הכי מהירה: the fastest.",
            "בדרך כלל אבא נוהג, אבל היום הוא הולך ברגל. >> Dad usually drives, but today he is walking. // Dad usually drives, but he is walking today. // Usually Dad drives, but today he is walking. // Usually Dad drives, but he is walking today. >> walks drive >> usually הוא הרגל. today הוא משהו אחר, ולכן is walking.",
            "הם שיחקו ממש טוב. >> They played really well. // They really played well. >> good play >> איך שיחקו? well, ולא good.",
            "השאלה הזאת לא מובנת לי. >> I don't understand this question. >> am understanding >> understand לא מקבל ing.",
            "קודם שוטפים את האורז. >> First, wash the rice. // Wash the rice first. >> washing to >> הוראה היא הפועל עצמו, בלי to.",
            "כדאי לנו לצאת מוקדם. >> We should leave early. >> to leaving >> אחרי should הפועל בצורת הבסיס.",
            "יש פחות אנשים היום. >> There are fewer people today. // Today there are fewer people. >> less is >> אנשים אפשר לספור, ולכן fewer.",
        ],
        8 =>
        [
            "הייתם פעם בביקור באילת? >> Have you ever visited Eilat? >> visit Has >> שאלה על ניסיון: Have you ever, והצורה השלישית.",
            "הם כבר אכלו ארוחת צוהריים. >> They have already eaten lunch. // They have eaten lunch already. >> ate has >> already בא בין have לבין הצורה השלישית.",
            "אנחנו לא היינו ישנים כשהגעת. >> We weren't sleeping when you arrived. // When you arrived we weren't sleeping. >> wasn't sleep >> We הם רבים, ולכן weren't ו-ing.",
            "הבית הזה נבנה לפני מאה שנה. >> This house was built a hundred years ago. // A hundred years ago this house was built. >> build were >> לא כתוב מי בנה, ולכן was והצורה השלישית.",
            "לשחות זה בריא. >> Swimming is good for you. >> Swim are >> פועל שהוא נושא המשפט מקבל ing.",
            "זה המקום שבו נפגשנו. >> This is the place where we met. >> who meet >> על מקום אומרים where.",
            "אנחנו חברים מאז כיתה א. >> We have been friends since first grade. // Since first grade we have been friends. >> for are >> since בא לפני הרגע שבו זה התחיל.",
            "היא מתאמנת מחר בשש. >> She is training at six tomorrow. // She is training tomorrow at six. // Tomorrow she is training at six. >> train on >> תוכנית שנקבעה: is ו-ing.",
            "לא אכפת לי לחכות. >> I don't mind waiting. >> wait to >> אחרי mind בא פועל עם ing.",
            "הספר שקראתי היה ארוך. >> The book that I read was long. // The book I read was long. >> who were >> על דבר אומרים that.",
            "הסירו את השלט הישן. >> The old sign has been removed. >> remove have >> לא כתוב מי הסיר, ולכן has been והצורה השלישית.",
        ],
        9 =>
        [
            "אם תצאו עכשיו, תגיעו בזמן. >> If you leave now, you will arrive on time. >> would left >> תנאי אפשרי: הווה בחלק הראשון, will בשני.",
            "מה היית עושה במקומי? >> What would you do in my place? >> will did >> מצב דמיוני: would, ואחריו הבסיס.",
            "פעם היה כאן עץ. >> There used to be a tree here. >> was use >> used to הוא פעם, ואחריו be.",
            "השיר הזה הושמע פעמים רבות. >> This song has been played many times. >> have play >> has been והצורה השלישית: לא כתוב מי השמיע.",
            "הוא ביקש ממני לחכות בחוץ. >> He asked me to wait outside. >> waiting I >> אחרי asked me בא to והבסיס.",
            "ככל שמתאמנים יותר, זה נעשה קל יותר. >> The more you practice, the easier it gets. >> most easy >> The more ו-the easier: שני דברים שגדלים יחד.",
            "היא לא רק חכמה אלא גם מצחיקה. >> She is not only smart but also funny. >> and are >> not only ואחריו but also.",
            "המוזיאון נסגר מחר בארבע. >> The museum closes at four tomorrow. // The museum closes tomorrow at four. // Tomorrow the museum closes at four. >> close on >> לוח זמנים נאמר בהווה.",
            "ברגע שהם יגיעו, נתחיל לאכול. >> As soon as they arrive, we will start eating. >> arrived soonest >> אחרי As soon as בא הווה, גם כשזה עתיד.",
            "כדאי לבדוק את זה שוב לפני ששולחים. >> You should check it again before sending it. // Before sending it you should check it again. >> send to >> אחרי before בא פועל עם ing.",
            "למרות שהוא צעיר, יש לו הרבה ניסיון. >> Although he is young, he has a lot of experience. >> but have >> אחרי Although לא צריך גם but.",
        ],
        _ => throw new ArgumentOutOfRangeException(nameof(grade)),
    };

    /// <summary>More messages, in the same form as the first ones.</summary>
    private static Dictionary<string, EnglishMessage[]> MoreMessages() => new()
    {
        ["en4-write-messages"] =
        [
            new("מכירים חבר חדש מעבר לים.", "Hello!",
            [
                "קוראים לי עדי. >> My name is Adi. >> I are >> My name is: כך אומרים איך קוראים לנו.",
                "אני מישראל. >> I am from Israel. >> is at >> אחרי I בא am.",
                "יש לי אח אחד. >> I have one brother. >> has brothers >> one הוא אחד, ולכן brother בלי s.",
                "אנחנו אוהבים לשחק כדורגל. >> We like to play football. >> likes plays >> אחרי We הפועל בלי s.",
                "מה השם שלך? >> What is your name? >> are you >> your הוא שלך, והוא בא לפני name.",
            ]),
            new("מתארים את הכיתה.", "My class",
            [
                "הכיתה שלי גדולה. >> My class is big. >> are I >> כיתה היא אחת, ולכן is.",
                "יש בה שני חלונות. >> It has two windows. >> have window >> יש יותר מאחד, ולכן windows.",
                "הדלת אדומה. >> The door is red. >> are >> דלת אחת, ולכן is.",
                "הספרים שלנו בקופסה. >> Our books are in the box. >> is We >> יש כמה ספרים, ולכן are.",
                "המורה שלי נחמדה מאוד. >> My teacher is very nice. >> are me >> very בא לפני התואר.",
            ]),
        ],
        ["en5-write-messages"] =
        [
            new("גלויה מחופשה.", "Hi Yael,",
            [
                "אנחנו ליד הים. >> We are near the sea. >> is on >> אחרי We בא are.",
                "חם כאן מאוד. >> It is very hot here. >> There are >> משפט על מזג האוויר מתחיל ב-It.",
                "אחי שוחה כל בוקר. >> My brother swims every morning. // Every morning my brother swims. >> swim >> מדברים על אחד, ולכן swims.",
                "אנחנו לא שוחים, כי המים קרים. >> We don't swim because the water is cold. // Because the water is cold we don't swim. >> doesn't are >> אחרי We בא don't, ו-because בא לפני הסיבה.",
                "איפה אתם בקיץ? >> Where are you in summer? >> is on >> לפני עונה בא in.",
            ]),
            new("מתארים את הבית.", "My home",
            [
                "אנחנו גרים בבית קטן. >> We live in a small house. >> lives an >> התואר small בא לפני הדבר.",
                "יש בו שלושה חדרים. >> There are three rooms in it. >> is room >> יש כמה חדרים, ולכן There are.",
                "המטבח ליד הסלון. >> The kitchen is next to the living room. >> are under >> next to הוא ליד.",
                "יש תמונות על הקיר שלי. >> There are pictures on my wall. >> is me >> יש כמה תמונות, ולכן There are.",
                "הכלב לא ישן במיטה שלי. >> The dog doesn't sleep in my bed. >> don't sleeps >> כלב אחד, ולכן doesn't.",
            ]),
        ],
        ["en6-write-messages"] =
        [
            new("מסבירים איך מגיעים.", "Hi Sam,",
            [
                "הבית שלנו ליד הספרייה. >> Our house is near the library. >> We are >> Our הוא שלנו, ו-We הוא אנחנו.",
                "הולכים ישר עד הבנק. >> Go straight to the bank. >> Goes at >> הוראה היא הפועל עצמו.",
                "אחר כך פונים שמאלה. >> Then turn left. >> turning than >> Then הוא אחר כך, ו-than הוא מאשר.",
                "הדלת הכחולה היא שלנו. >> The blue door is ours. >> our are >> בסוף, בלי הדבר אחריו, כותבים ours.",
                "אימא שלי מכינה עכשיו עוגה. >> My mother is making a cake now. // Now my mother is making a cake. // My mother is now making a cake. >> makes are >> זה קורה עכשיו, ולכן is ו-ing.",
            ]),
            new("מספרים על אדם שמעריכים.", "My grandfather",
            [
                "סבא שלי היה נהג אוטובוס. >> My grandfather was a bus driver. >> were an >> זה היה בעבר, ולכן was.",
                "הוא תמיד קם מוקדם. >> He always got up early. >> get gets >> got הוא העבר של get, ו-always בא לפניו.",
                "הוא הכיר את כל הנוסעים. >> He knew all the passengers. >> know knows >> knew הוא העבר של know.",
                "הוא אף פעם לא כעס. >> He was never angry. >> were not >> never כבר אומר לא.",
                "עכשיו הוא מלמד אותי לבשל. >> Now he is teaching me to cook. // He is teaching me to cook now. // He is now teaching me to cook. >> teach I >> זה קורה בתקופה הזאת, ולכן is ו-ing.",
            ]),
        ],
        ["en7-write-messages"] =
        [
            new("מודעה על כלב שאבד.", "LOST DOG",
            [
                "הכלב שלנו ברח אתמול. >> Our dog ran away yesterday. // Yesterday our dog ran away. >> run us >> ran הוא העבר של run.",
                "הוא קטן יותר מחתול. >> He is smaller than a cat. >> small then >> בהשוואה בין שניים: smaller than.",
                "יש לו אוזניים ארוכות. >> He has long ears. >> have ear >> אחרי He בא has.",
                "לא לרדוף אחריו, בבקשה. >> Please don't chase him. >> he chasing >> don't ואחריו הבסיס. אחרי הפועל בא him.",
                "אפשר להתקשר אלינו בכל שעה. >> You can call us at any time. >> we to >> אחרי can הבסיס, ואחרי הפועל us.",
            ]),
            new("מציעים תוכנית לסוף השבוע.", "Hi Roni,",
            [
                "בשבת נטייל ליד האגם. >> We're going to hike near the lake on Saturday. // On Saturday we're going to hike near the lake. >> hiking is >> going to ואחריו הבסיס.",
                "בא לך לבוא איתנו? >> Would you like to come with us? >> coming we >> אחרי would you like בא to והבסיס.",
                "לא חייבים להביא אוכל. >> You don't have to bring food. >> mustn't bringing >> don't have to הוא לא חייבים.",
                "אבל כדאי ללבוש נעליים טובות. >> But you should wear good shoes. >> to wearing >> אחרי should הפועל בצורת הבסיס.",
                "נחזור לפני ארוחת הערב. >> We will be back before dinner. >> are after >> will ואחריו be.",
            ]),
        ],
        ["en8-write-messages"] =
        [
            new("מכתב תודה למדריכה.", "Dear Gali,",
            [
                "תודה שעזרת לנו עם ההצגה. >> Thank you for helping us with the play. >> help we >> אחרי for בא פועל עם ing.",
                "אף פעם לא עמדתי על במה לפני כן. >> I had never stood on a stage before. >> stand has >> זה קרה לפני משהו אחר בעבר, ולכן had.",
                "בזמן שדיברתי, הרגליים שלי רעדו. >> While I was speaking, my legs were shaking. >> shake were >> שני דברים שנמשכו יחד: was ו-were, ושניהם עם ing.",
                "מאז נהניתי לדבר מול אנשים. >> Since then I have enjoyed speaking to people. // I have enjoyed speaking to people since then. >> speak for >> אחרי enjoy בא פועל עם ing.",
                "את המדריכה שהכי עזרה לי. >> You are the guide who helped me most. >> which I >> על אדם אומרים who.",
            ]),
            new("דיווח על תקלה.", "To the city office:",
            [
                "הספסל ליד בית הספר שלנו שבור. >> The bench near our school is broken. >> break are >> ספסל אחד, ולכן is. broken הוא שבור.",
                "הוא במצב הזה כבר שבועיים. >> It has been like this for two weeks. >> since have >> for בא לפני אורך של זמן.",
                "ילד שישב עליו נפל. >> A boy who was sitting on it fell. >> which fall >> על אדם אומרים who.",
                "עוד לא תיקנו אותו. >> It hasn't been repaired yet. >> repair haven't >> has been והצורה השלישית, ו-yet בסוף.",
                "אפשר לשלוח מישהו השבוע? >> Could you send someone this week? >> sending to >> אחרי Could you הפועל בצורת הבסיס.",
            ]),
        ],
        ["en9-write-messages"] =
        [
            new("טקסט של דעה על טלפונים.", "Phones in the classroom",
            [
                "יש אנשים שחושבים שצריך לאסור על טלפונים. >> Some people think that phones should be banned. // Some people think phones should be banned. >> ban is >> should be והצורה השלישית: לא כתוב מי אוסר.",
                "הסכמתי איתם, אבל רק באופן חלקי. >> I agreed with them, but only partly. >> was they >> agree הוא פועל, ולכן בלי was.",
                "טלפונים יכולים להיות שימושיים אם יש כללים. >> Phones can be useful if there are rules. >> is will >> אחרי can בא be.",
                "לדוגמה, אפשר לחפש בהם מילים. >> For example, we can use them to look up words. >> they using >> אחרי הפועל בא them, ולא they.",
                "לסיכום, הכללים חשובים יותר מהטלפון. >> In conclusion, the rules matter more than the phone. >> most then >> בהשוואה בין שניים: more than.",
            ]),
            new("מכתב לעצמי בעתיד.", "Dear future me,",
            [
                "כשנקרא את זה, נהיה מבוגרים יותר. >> When we read this, we will be older. >> old would >> אחרי When בא הווה, וה-will בא בחלק השני.",
                "פעם פחדתי לטעות. >> I used to be afraid of making mistakes. >> make use >> אחרי of בא פועל עם ing.",
                "מאז למדתי לבקש עזרה. >> Since then I have learned to ask for help. // I have learned to ask for help since then. >> asking has >> אחרי learned בא to והבסיס.",
                "אם היינו נפגשים, היינו מדברים שעות. >> If we met, we would talk for hours. >> will meet >> מצב דמיוני: met בחלק הראשון, would בשני.",
                "בתקווה שלא הפסקת לצייר. >> I hope you haven't stopped drawing. >> draw hasn't >> אחרי stopped בא פועל עם ing.",
            ]),
        ],
    };
}
