namespace ChildTreatment.Api.Learning;

public static partial class MoreQuestions
{
    /// <summary>A word, its meaning, and a sentence in which only it fits, among the words of its group.</summary>
    internal sealed record EnglishWord(string En, string He, string Sentence);

    private static EnglishWord[] List(params string[] lines) =>
        [.. lines.Select(l => l.Split(" = ")).Select(p => new EnglishWord(p[0], p[1], p[2]))];

    /// <summary>
    /// The words of each class by subject. Most are in the Ministry's word lists for that stage (Band I for
    /// grades 4 to 6, Band II for 7 to 9) or the one before it, and a few that a subject needs are in neither. The choice, the meanings and the sentences are ours.
    /// </summary>
    internal static readonly IReadOnlyDictionary<string, EnglishWord[]> WordGroups = new Dictionary<string, EnglishWord[]>
    {
        // ---- Grade 4 ----
        ["en4-words-family"] = List(
            "mother = אימא = My ___ is a woman. I am her child.", "father = אבא = My ___ is a man. I am his child.",
            "sister = אחות = She is my ___. We have the same mother.", "brother = אח = He is my ___. We have the same mother.",
            "friend = חבר או חברה = We are not family. He is my best ___.", "baby = תינוק או תינוקת = The ___ is one month old.",
            "teacher = מורה = The ___ teaches our class.", "boy = ילד = Tom is a ___ of nine.", "girl = ילדה = Dana is a ___ of nine."),
        ["en4-words-animals"] = List(
            "dog = כלב = My ___ runs after the ball and says woof.", "cat = חתול = The ___ drinks milk and says meow.",
            "fish = דג = A ___ lives in water and can't walk.", "bird = ציפור = The ___ has two wings and sings in the tree.",
            "horse = סוס = I can ride a ___. It runs very fast.", "cow = פרה = The ___ gives us milk.",
            "sheep = כבשה = We get wool from a ___.", "egg = ביצה = The chick came out of an ___."),
        ["en4-words-colors"] = List(
            "red = אדום = An apple can be green or ___, like blood.", "blue = כחול = The sky is ___ on a sunny day.",
            "green = ירוק = The grass is ___.", "yellow = צהוב = The sun and a lemon are ___.",
            "white = לבן = Milk is ___.", "black = שחור = At night the sky is ___.", "two = שתיים = I have ___ eyes.",
            "five = חמש = I have ___ fingers on one hand.", "ten = עשר = Nine and one is ___."),
        ["en4-words-school"] = List(
            "book = ספר = I read a story in a ___.", "pen = עט = I write with a ___.",
            "bag = תיק = I put all my books in my ___.", "desk = שולחן כתיבה = I sit at my ___ and write.",
            "door = דלת = Close the ___ when you go out.", "window = חלון = I look out of the ___ and see the street.",
            "chair = כיסא = Please sit on the ___.", "class = כיתה = There are thirty children in my ___.", "box = קופסה = The new shoes are in a ___."),

        // ---- Grade 5 ----
        ["en5-words-home"] = List(
            "kitchen = מטבח = My father cooks in the ___.", "bedroom = חדר שינה = My ___ is the room where I sleep.",
            "bathroom = חדר אמבטיה = I take a shower in the ___.", "garden = גינה = We have flowers and a tree in the ___.",
            "table = שולחן = Put the plates on the ___, please.", "bed = מיטה = I am tired. I go to ___.",
            "wall = קיר = There is a picture on the ___.", "floor = רצפה = Please clean the ___. People walk on it.",
            "stairs = מדרגות = I walk up the ___ to the second floor."),
        ["en5-words-food"] = List(
            "bread = לחם = I put cheese between two pieces of ___.", "cheese = גבינה = They make ___ from milk.",
            "rice = אורז = We eat ___ with a spoon. It is small and white.", "potato = תפוח אדמה = We make chips from a ___.",
            "salad = סלט = There are tomatoes and cucumbers in the ___.", "soup = מרק = The ___ is hot. Eat it with a spoon from the bowl.",
            "juice = מיץ = I drink orange ___.", "breakfast = ארוחת בוקר = I eat ___ in the morning.",
            "dinner = ארוחת ערב = We eat ___ in the evening."),
        ["en5-words-weather"] = List(
            "summer = קיץ = In ___ it is hot and we go to the sea.", "winter = חורף = In ___ it is cold and we wear coats.",
            "spring = אביב = ___ comes after winter.", "rain = גשם = The ___ made our clothes wet. I need an umbrella.",
            "snow = שלג = The ___ is white and very cold.", "wind = רוח = The ___ blew my hat away.",
            "cloud = ענן = The sun is behind a gray ___.", "week = שבוע = There are seven days in a ___.", "month = חודש = May is a ___."),
        ["en5-words-actions"] = List(
            "run = לרוץ = I am late. I have to ___ fast.", "swim = לשחות = We ___ in the pool.",
            "write = לכתוב = Please ___ your name with a pen.", "listen = להקשיב = I ___ to music.",
            "sleep = לישון = I ___ in my bed at night.", "drink = לשתות = Do you want to ___ some water?",
            "wear = ללבוש = I ___ a coat when it is cold.", "buy = לקנות = We ___ food at the supermarket.",
            "help = לעזור = This is hard. Can you ___ me?"),

        // ---- Grade 6 ----
        ["en6-words-town"] = List(
            "hospital = בית חולים = Doctors and nurses work in a ___.", "library = ספרייה = I take books home from the ___.",
            "station = תחנה = The train stops at the ___.", "market = שוק = We buy fresh vegetables in the open ___.",
            "restaurant = מסעדה = The waiter in the ___ gave us a menu.", "bridge = גשר = We walked over the river on a ___.",
            "museum = מוזיאון = We saw very old pictures in the ___.", "airport = נמל תעופה = Our plane leaves from the ___.",
            "street = רחוב = Look left and right before you cross the ___."),
        ["en6-words-body"] = List(
            "head = ראש = She has a hat on her ___.", "hand = יד = Hold my ___ when we cross the road.",
            "foot = כף רגל = He kicked the ball with his ___.", "eye = עין = I see with my left ___.",
            "ear = אוזן = I can't hear with this ___.", "tooth = שן = The dentist looked at my ___.",
            "nose = אף = You smell flowers with your ___.", "back = גב = I carry my school bag on my ___.",
            "sick = חולה = I am ___, so I am staying in bed today."),
        ["en6-words-opposites"] = List(
            "early = מוקדם = We came an hour before the party. We are too ___.", "late = מאוחר = Run! The bus left. We are ___!",
            "cheap = זול = It costs only one shekel. It is ___.", "expensive = יקר = It costs a lot of money. It is ___.",
            "heavy = כבד = I can't lift this box. It is too ___.", "light = קל, לא כבד = The feather is very ___.",
            "empty = ריק = There is nothing in the bottle. It is ___.", "full = מלא = There is no more room in the bag. It is ___.",
            "dirty = מלוכלך = The shirt is ___. Please wash it."),
        ["en6-words-people"] = List(
            "doctor = רופא או רופאה = When I was sick, the ___ gave me medicine.", "driver = נהג או נהגת = The bus ___ stopped at the light.",
            "cook = טבח או טבחית = The ___ makes soup in the restaurant kitchen.", "pilot = טייס או טייסת = The ___ flew the plane.",
            "artist = אמן או אמנית = The ___ painted a picture.", "singer = זמר או זמרת = The ___ has a beautiful voice.",
            "farmer = חקלאי או חקלאית = The ___ grows corn in the field.", "waiter = מלצר = The ___ brought our food to the table.",
            "winner = מנצח או מנצחת = The ___ of the race got a medal."),

        // ---- Grade 7 ----
        ["en7-words-travel"] = List(
            "passport = דרכון = Show your ___ before you fly to another country.", "luggage = מזוודות ותיקים = Put your ___ in the back of the car. It's heavy.",
            "map = מפה = We were lost, so we looked at the ___.", "journey = מסע = The ___ took nine hours by train.",
            "flight = טיסה = Our ___ lands in London at noon.", "ticket = כרטיס = You need a ___ to get on the train.",
            "abroad = בחוץ לארץ = She doesn't live in Israel. She lives ___.", "passenger = נוסע או נוסעת = One ___ sat next to the driver.",
            "distance = מרחק = The ___ between the two cities is 90 kilometers."),
        ["en7-words-character"] = List(
            "brave = אמיץ = The ___ girl jumped into the water to help the boy.", "shy = ביישן = He is ___ and doesn't talk to new people.",
            "polite = מנומס = A ___ boy says please and thank you.", "proud = גאה = I am ___ of my sister. She won a medal.",
            "lazy = עצלן = He is too ___ to get up and turn off the light.", "careless = לא זהיר = Two glasses broke because he was ___.",
            "patient = סבלני = Wait quietly. Try to be ___.", "confident = בטוח בעצמו = She knows she can do it. She is ___.",
            "honest = ישר, אומר אמת = An ___ person tells the truth."),
        ["en7-words-money"] = List(
            "discount = הנחה = It was 100 shekels, but I got a ___ and paid 80.", "customer = לקוח או לקוחה = The ___ asked the shop owner for a smaller size.",
            "save = לחסוך = I don't spend all my money. I ___ some of it.", "spend = להוציא כסף = Don't ___ all your money on sweets.",
            "borrow = לשאול, לקחת ולהחזיר = Can I ___ your pen? I'll give it back.", "earn = להרוויח = I ___ money by washing cars.",
            "price = מחיר = What is the ___ of this shirt? 50 shekels.", "pay = לשלם = You can ___ by card or in cash.",
            "choose = לבחור = There are two colors. ___ one."),
        ["en7-words-verbs"] = List(
            "remember = לזכור = I can't ___ her name. What is it?", "forget = לשכוח = Write it down, or you will ___ it.",
            "decide = להחליט = Red or blue? I can't ___.", "explain = להסביר = I don't understand. Can you ___ it again?",
            "believe = להאמין = Is that true? I don't ___ it.", "promise = להבטיח = I will be there. I ___!",
            "invite = להזמין = We want to ___ twenty friends to the party.", "repair = לתקן = My bike is broken. Can you ___ it?",
            "protect = להגן = A helmet will ___ your head."),

        // ---- Grade 8 ----
        ["en8-words-nature"] = List(
            "environment = סביבה = We recycle bottles to help the ___.", "desert = מדבר = It almost never rains in the ___.",
            "forest = יער = There are thousands of trees in the ___.", "island = אי = There is water on every side of an ___.",
            "pollution = זיהום = Smoke from cars causes air ___.", "energy = אנרגיה = We can get ___ from the sun and the wind.",
            "planet = כוכב לכת = Mars is a ___.", "insect = חרק = An ant is an ___ with six legs.",
            "temperature = טמפרטורה = The ___ today is 30 degrees."),
        ["en8-words-technology"] = List(
            "password = סיסמה = Never tell anyone your ___. It opens your account.", "screen = מסך = My phone fell and the ___ broke.",
            "machine = מכונה = A washing ___ cleans our clothes.", "message = הודעה = I sent her a ___, but she didn't read it.",
            "battery = סוללה = My phone is dead. The ___ is empty.", "invent = להמציא = Did Edison ___ the first light bulb?",
            "search = לחפש = ___ for the word on the Internet.", "button = כפתור = Press the green ___ to start.",
            "robot = רובוט = The ___ looks like a person, but it is a machine."),
        ["en8-words-feelings"] = List(
            "surprised = מופתע = I didn't know about the party. I was very ___!", "disappointed = מאוכזב = We lost the game. I was ___.",
            "excited = נרגש = Tomorrow is the trip! I am so ___ that I can't wait.", "jealous = מקנא = He was ___ of his friend's new bike.",
            "bored = משועמם = There is nothing to do here. I am ___.", "relaxed = רגוע = After a quiet day at the beach I feel ___.",
            "confused = מבולבל = The two maps were different, so we were ___.", "lonely = בודד = He has no one to talk to. He feels ___.",
            "grateful = אסיר תודה = Thank you so much! I am really ___ for your help."),
        ["en8-words-health"] = List(
            "healthy = בריא = Vegetables are ___ food.", "medicine = תרופה = Take this ___ twice a day.",
            "injury = פציעה = He can't play because of a knee ___.", "exercise = פעילות גופנית = Running is good ___ for your body.",
            "headache = כאב ראש = I have a ___. Please turn the music down.", "muscle = שריר = Your heart is a ___.",
            "disease = מחלה = The doctors looked for a cure for the ___.", "stomach = בטן = I ate too much and my ___ hurts.",
            "breathe = לנשום = Fish ___ under water."),

        // ---- Grade 9 ----
        ["en9-words-connectors"] = List(
            "although = אף על פי ש = ___ it was raining, we went out.", "however = אולם = It is a small car. ___, it is very fast.",
            "therefore = לכן = He was born in France. ___, he speaks French well.", "instead = במקום זאת = There was no tea, so we drank coffee ___.",
            "especially = במיוחד = I love fruit, ___ apples.",
            "during = במהלך = Please don't talk ___ the film.", "until = עד ש = Wait here ___ I come back.",
            "except = חוץ מ = Everyone came ___ Tom. He was ill."),
        ["en9-words-society"] = List(
            "government = ממשלה = The ___ of a country makes its big decisions.", "law = חוק = Driving without a license is against the ___.",
            "vote = להצביע = People over 18 can ___ in the election.", "freedom = חופש = The prisoner dreamed of ___.",
            "peace = שלום = After years of war, there was ___.", "citizen = אזרח או אזרחית = She was born here and is a ___ of this country.",
            "volunteer = מתנדב או מתנדבת = A ___ works without getting money.", "community = קהילה = Everyone in our ___ helps each other.",
            "equal = שווה = All people should have ___ rights."),
        ["en9-words-work"] = List(
            "interview = ריאיון = He wore a suit to his job ___.", "employee = עובד או עובדת = Every ___ in the company gets a salary.",
            "skill = מיומנות = Typing fast is a useful ___.", "experience = ניסיון = She has ten years of ___ as a teacher.",
            "career = קריירה = He had a long ___ as an actor.", "success = הצלחה = The show was a great ___. Everyone loved it.",
            "goal = מטרה = My ___ is to run ten kilometers by June.", "improve = לשפר = Practice will ___ your English.",
            "responsible = אחראי = Who is ___ for locking the door?"),
        ["en9-words-science"] = List(
            "research = מחקר = The scientists did ___ on sleep for five years.", "experiment = ניסוי = We mixed two liquids in a science ___.",
            "discover = לגלות = Did they ___ a new planet?", "evidence = ראיות = The police have no ___ that he stole it.",
            "theory = תאוריה = It is only a ___. Nobody has proved it.", "result = תוצאה = We did the test again and got the same ___.",
            "increase = לגדול, להתרבות = Prices usually ___. They almost never go down.", "compare = להשוות = ___ the two pictures. What is different?",
            "average = ממוצע = The ___ of 4 and 6 is 5."),
    };

    private static readonly (string Big, string Small, string[] Near)[] Letters =
    [
        ("B", "b", ["d", "p"]), ("D", "d", ["b", "q"]), ("E", "e", ["a", "c"]), ("G", "g", ["q", "j"]), ("Q", "q", ["g", "p"]),
        ("A", "a", ["e", "o"]), ("R", "r", ["n", "t"]), ("H", "h", ["n", "b"]), ("N", "n", ["m", "h"]), ("M", "m", ["n", "w"]),
        ("T", "t", ["f", "l"]), ("F", "f", ["t", "j"]), ("L", "l", ["j", "t"]), ("Y", "y", ["v", "g"]), ("P", "p", ["q", "b"]),
    ];

    private const string Alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

    private static Dictionary<string, Func<Random, Question>[]> EnglishWords()
    {
        var all = WordGroups.ToDictionary(g => g.Key, g => OfWords(g.Value));
        all["en4-letters"] =
        [
            r =>
            {
                var (big, small, near) = Letters[r.Next(Letters.Length)];
                return One(r, "איזו אות קטנה מתאימה לאות הגדולה?", big, small,
                    [.. near.Select(n => (n, $"{En(n)} היא האות הקטנה של {En(n.ToUpperInvariant())}."))],
                    St("לכל אות באנגלית יש צורה גדולה וצורה קטנה, ושתיהן נשמעות אותו דבר."), St("האות הגדולה והאות הקטנה:", $"{big} {small}"));
            },
            r =>
            {
                var (big, small, near) = Letters[r.Next(Letters.Length)];
                return One(r, "איזו אות גדולה מתאימה לאות הקטנה?", small, big,
                    [.. near.Select(n => (n.ToUpperInvariant(), $"{En(n.ToUpperInvariant())} היא האות הגדולה של {En(n)}."))],
                    St("אות גדולה באה בתחילת משפט ובתחילת שם: Dana."), St("האות הקטנה והאות הגדולה:", $"{small} {big}"));
            },
            r =>
            {
                var at = r.Next(1, Alphabet.Length - 2);
                var shown = $"{Alphabet[at - 1]} _ {Alphabet[at + 1]}";
                return One(r, "איזו אות חסרה לפי סדר הא״ב באנגלית?", shown, $"{Alphabet[at]}",
                    [.. new[] { at + 2, (at + 7) % 26 }.Where(i => i < 26 && i != at - 1 && i != at + 1).Select(i => ($"{Alphabet[i]}", $"האות {En($"{Alphabet[i]}")} באה במקום אחר בסדר. כדאי לומר את הא״ב לאט, החל מ-{En($"{Alphabet[at - 1]}")}."))],
                    St("אומרים את הא״ב לפי הסדר ועוצרים במקום הריק."), St("האותיות ברצף:", $"{Alphabet[at - 1]} {Alphabet[at]} {Alphabet[at + 1]}"));
            },
            r =>
            {
                var words = WordGroups["en4-words-animals"].Concat(WordGroups["en4-words-school"]).ToArray();
                var word = words[r.Next(words.Length)];
                var first = word.En[0];
                return One(r, $"באיזו אות מתחילה המילה {word.He}?", $"_{word.En[1..]}", $"{first}",
                    [.. Others(r, first).Select(o => ($"{o}", $"עם האות {En($"{o}")} יוצאת מילה אחרת. כדאי לומר בקול את המילה באנגלית ולהקשיב לצליל הראשון."))],
                    St("אומרים את המילה בקול ומקשיבים לצליל הראשון שלה."), St($"המילה {word.He}:", word.En));
            },
        ];
        return all;
    }

    private static char[] Others(Random r, char letter)
    {
        var from = "aeiou".Contains(letter) ? "aeiou" : "bdfghklmnprst";
        return [.. from.Where(c => c != letter).OrderBy(_ => r.Next()).Take(2)];
    }

    /// <summary>The kinds of question about a group of words: what a word means, how it is said, where it fits, and how it is written.</summary>
    private static Func<Random, Question>[] OfWords(EnglishWord[] words)
    {
        (EnglishWord Word, EnglishWord[] Two) Pick(Random r)
        {
            var mixed = words.OrderBy(_ => r.Next()).Take(3).ToArray();
            return (mixed[0], mixed[1..]);
        }
        Line[] Told(EnglishWord w) => [St($"{En(w.En)} פירושו {w.He}."), St("המילה בתוך משפט:", w.Sentence.Replace("___", Place(w)))];

        return
        [
            r =>
            {
                var (word, two) = Pick(r);
                return One(r, "מה פירוש המילה?", word.En, word.He, [.. two.Select(w => (w.He, $"{w.He} הוא {En(w.En)}."))], Told(word));
            },
            r =>
            {
                var (word, two) = Pick(r);
                return One(r, $"איך אומרים באנגלית: {word.He}?", null, word.En, [.. two.Select(w => (w.En, $"{En(w.En)} פירושו {w.He}."))], Told(word));
            },
            r =>
            {
                var (word, two) = Pick(r);
                // At the head of a sentence every choice begins with a capital, so its size gives nothing away.
                var head = word.Sentence.StartsWith("___", StringComparison.Ordinal) || word.Sentence.Contains(". ___");
                string As(string en) => head ? char.ToUpperInvariant(en[0]) + en[1..] : en;
                return One(r, "איזו מילה מתאימה למשפט?", word.Sentence, As(word.En), [.. two.Select(w => (As(w.En), $"{En(w.En)} פירושו {w.He}, וזה לא מתאים כאן."))],
                    St($"{En(word.En)} פירושו {word.He}. זו המילה היחידה כאן שמתאימה לשאר המשפט."), St("המשפט המלא:", word.Sentence.Replace("___", As(word.En))));
            },
            r =>
            {
                var (word, _) = Pick(r);
                var at = r.Next(1, word.En.Length);
                return One(r, $"איזו אות חסרה במילה {word.He}?", $"{word.En[..at]}_{word.En[(at + 1)..]}", $"{word.En[at]}",
                    [.. Others(r, word.En[at]).Select(o => ($"{o}", $"עם האות {En($"{o}")} זו כבר לא המילה {word.He}. כדאי לנסות לומר את המילה באנגלית בקול."))],
                    St($"המילה {word.He} נכתבת כך:", word.En), St("המילה בתוך משפט:", word.Sentence.Replace("___", Place(word))));
            },
        ];
    }

    private static string Place(EnglishWord w) =>
        w.Sentence.StartsWith("___", StringComparison.Ordinal) || w.Sentence.Contains(". ___") ? char.ToUpperInvariant(w.En[0]) + w.En[1..] : w.En;
}
