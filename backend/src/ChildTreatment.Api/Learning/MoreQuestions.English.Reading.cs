namespace ChildTreatment.Api.Learning;

public static partial class MoreQuestions
{
    /// <summary>A short text and its questions: "question >> right | wrong ~ hint | wrong ~ hint >> where it says so >> why".</summary>
    internal sealed record EnglishText(string Text, string[] Questions);

    /// <summary>How many questions each text has. A set for practice asks them one after another, so a text is read once.</summary>
    internal const int QuestionsPerText = 5;

    /// <summary>Whether the questions come five to a text, one that is read, heard or written.</summary>
    internal static bool IsReading(string subtopicId) => Texts.ContainsKey(subtopicId) || Talks.ContainsKey(subtopicId) || Messages.ContainsKey(subtopicId);

    private static Dictionary<string, Func<Random, Question>[]> EnglishReading() => Texts.ToDictionary(
        t => t.Key,
        t => t.Value.SelectMany(text => text.Questions.Select(q => (Func<Random, Question>)(r => About(r, text.Text, q)))).ToArray());

    private static Question About(Random r, string text, string line)
    {
        var parts = line.Split(" >> ");
        var choices = parts[1].Split(" | ");
        return One(r, "קוראים את הטקסט ועונים על השאלה שבסופו.", $"{text}\n\n{parts[0]}", choices[0],
            [.. choices.Skip(1).Select(c => c.Split(" ~ ")).Select(c => (c[0], c[1]))],
            St("בטקסט כתוב:", parts[2]), St(parts[3]));
    }

    /// <summary>The texts are our own. They use the structures and the words of their class.</summary>
    internal static readonly IReadOnlyDictionary<string, EnglishText[]> Texts =
        FirstTexts().Concat(MoreTexts()).GroupBy(t => t.Key).ToDictionary(g => g.Key, g => g.SelectMany(t => t.Value).ToArray());

    private static Dictionary<string, EnglishText[]> FirstTexts() => new()
    {
        ["en4-read-short"] =
        [
            new("My name is Maya. I am nine. I have a small dog. His name is Max. Max is black and white. He likes to run in the park.",
            [
                "How old is Maya? >> nine | ten ~ כדאי לחפש בטקסט מספר. | five ~ כדאי לחפש בטקסט מספר. >> I am nine. >> How old שואל על גיל, ו-nine הוא תשע.",
                "What is Max? >> a dog | a cat ~ cat הוא חתול. | a boy ~ יש לו שם, אבל הוא לא ילד. >> I have a small dog. His name is Max. >> Max הוא השם של הכלב.",
                "What color is Max? >> black and white | black and red ~ red לא כתוב בטקסט. | brown ~ brown לא כתוב בטקסט. >> Max is black and white. >> What color שואל על צבע.",
                "Is Max big? >> No, he is small. | Yes, he is big. ~ כדאי לחפש את המילה שלפני dog. | He is white. ~ זה צבע, ולא גודל. >> I have a small dog. >> small הוא קטן.",
                "Where does Max like to run? >> in the park | in the house ~ המקום כתוב בסוף הטקסט. | at school ~ המקום כתוב בסוף הטקסט. >> He likes to run in the park. >> Where שואל על מקום.",
            ]),
            new("This is my room. There is a bed and a desk. My books are on the desk. My ball is under the bed. I like my room.",
            [
                "What is on the desk? >> books | a ball ~ הכדור במקום אחר. | a cat ~ אין חתול בטקסט. >> My books are on the desk. >> on הוא על.",
                "Where is the ball? >> under the bed | on the desk ~ שם נמצאים הספרים. | in the bag ~ אין תיק בטקסט. >> My ball is under the bed. >> under הוא מתחת.",
                "What is the text about? >> a room | a school ~ desk יש גם בבית. | a game ~ הכדור הוא רק דבר אחד בחדר. >> This is my room. >> המשפט הראשון אומר על מה מספרים.",
                "How many beds are there? >> one | two ~ a bed הוא מיטה אחת. | three ~ a bed הוא מיטה אחת. >> There is a bed and a desk. >> המילה a אומרת אחד.",
                "Does the child like the room? >> Yes | No ~ כדאי לקרוא את המשפט האחרון. | It is not in the text. ~ כדאי לקרוא את המשפט האחרון. >> I like my room. >> like הוא אוהב.",
            ]),
        ],
        ["en5-read-messages"] =
        [
            new("Hi Noa,\nI can't come to your house today. I am sick and I have to stay in bed. Can we meet on Sunday? Please bring my blue book. I need it for the test.\nDana",
            [
                "Who wrote the message? >> Dana | Noa ~ השם שאחרי Hi הוא מי שמקבלת. | the teacher ~ אין מורה בטקסט. >> Dana >> מי שכותב חותם בסוף ההודעה.",
                "Why can't Dana come? >> She is sick. | She has a test. ~ המבחן הוא הסיבה שצריך את הספר. | She is at school. ~ היא נשארת במיטה. >> I am sick and I have to stay in bed. >> sick הוא חולה.",
                "When does Dana want to meet? >> on Sunday | today ~ today היא לא יכולה. | tomorrow ~ המילה tomorrow לא כתובה בטקסט. >> Can we meet on Sunday? >> When שואל על זמן.",
                "What should Noa bring? >> a book | a test ~ את המבחן עושים בבית הספר. | some food ~ אוכל לא כתוב בטקסט. >> Please bring my blue book. >> bring הוא להביא.",
                "Whose book is it? >> Dana's | Noa's ~ מי שכותבת אומרת my book. | the teacher's ~ אין מורה בטקסט. >> Please bring my blue book. >> Dana כותבת my, ולכן הספר שלה.",
            ]),
            new("SCHOOL TRIP\nOn Tuesday we are going to the zoo. The bus leaves at 8:00. Bring water, a hat and a sandwich. Don't bring a ball. We come back at two o'clock.",
            [
                "Where are they going? >> to the zoo | to the sea ~ כדאי לקרוא את המשפט הראשון. | to the park ~ כדאי לקרוא את המשפט הראשון. >> On Tuesday we are going to the zoo. >> zoo הוא גן חיות.",
                "When does the bus leave? >> at eight | at two ~ בשעה שתיים חוזרים. | on Monday ~ הטיול ביום אחר. >> The bus leaves at 8:00. >> leaves הוא יוצא.",
                "What must stay at home? >> a ball | a hat ~ hat כתוב ברשימה של מה שמביאים. | water ~ water כתוב ברשימה של מה שמביאים. >> Don't bring a ball. >> Don't bring הוא לא להביא.",
                "How long is the trip? >> six hours | two hours ~ שתיים היא שעת החזרה. | eight hours ~ שמונה היא שעת היציאה. >> We come back at two o'clock. >> יוצאים בשמונה וחוזרים בשתיים. משמונה עד שתיים יש שש שעות.",
                "Why do they need a sandwich? >> to eat on the trip | to give to the animals ~ זה לא כתוב בטקסט. | to eat at home ~ מביאים אותו לטיול. >> Bring water, a hat and a sandwich. >> כל מה שברשימה הוא לטיול עצמו.",
            ]),
        ],
        ["en5-read-stories"] =
        [
            new("Tom has a new kite. It is red and yellow. He goes to the beach with his father. The wind is strong. The kite flies up, up, up! Then it falls into the sea. Tom is sad, but his father smiles. \"We can make a new one,\" he says.",
            [
                "Who goes with Tom? >> his father | his friend ~ אין חבר בסיפור. | his mother ~ אימא לא כתובה בסיפור. >> He goes to the beach with his father. >> with הוא עם.",
                "Where does the kite fall? >> into the sea | on the beach ~ הם עומדים על החוף, אבל העפיפון נפל במקום אחר. | in a tree ~ אין עץ בסיפור. >> Then it falls into the sea. >> sea הוא ים.",
                "What is a kite? >> something that flies | something to eat ~ בסיפור הוא עולה למעלה. | an animal ~ אי אפשר להכין חיה חדשה. >> The kite flies up, up, up! >> המילים flies up מגלות מה זה, גם בלי להכיר את המילה kite.",
                "How does Tom feel at the end? >> sad | happy ~ מי שמחייך הוא האב. | tired ~ tired לא כתוב בסיפור. >> Tom is sad, but his father smiles. >> sad הוא עצוב.",
                "What will they do? >> make a new kite | swim in the sea ~ הם לא מדברים על שחייה. | buy a ball ~ אין כדור בסיפור. >> \"We can make a new one,\" he says. >> a new one הוא עוד עפיפון.",
            ]),
            new("Every morning Mrs. Levi gives bread to a small bird. One day the bird does not come. Mrs. Levi waits at the window. In the evening she hears a song. The bird is back, and there are three little birds with it!",
            [
                "What does Mrs. Levi give the bird? >> bread | water ~ water לא כתוב בסיפור. | milk ~ milk לא כתוב בסיפור. >> Every morning Mrs. Levi gives bread to a small bird. >> gives bread הוא נותנת לחם.",
                "When does she give it? >> every morning | every evening ~ בערב היא שומעת שיר. | once a week ~ Every אומר בכל יום. >> Every morning Mrs. Levi gives bread to a small bird. >> Every morning הוא בכל בוקר.",
                "Where does she wait? >> at the window | in the garden ~ גינה לא כתובה בסיפור. | in the street ~ רחוב לא כתוב בסיפור. >> Mrs. Levi waits at the window. >> waits הוא מחכה.",
                "How many birds are there at the end? >> four | three ~ שלוש הן הקטנות. צריך להוסיף את הציפור עצמה. | one ~ היא לא חזרה לבד. >> The bird is back, and there are three little birds with it! >> הציפור ועוד שלוש קטנות הן ארבע.",
                "Why didn't the bird come in the morning? >> It was with its babies. | It didn't like bread. ~ היא חוזרת, ולכן זו לא הסיבה. | It was too big. ~ כתוב small. >> there are three little birds with it! >> זה לא כתוב במפורש. מבינים את זה מהגוזלים שבאו איתה.",
            ]),
        ],
        ["en6-read-information"] =
        [
            new("The elephant is the biggest animal on land. It eats about 150 kilos of food every day: grass, leaves and fruit. It drinks with its trunk. Elephants live in families, and the oldest mother is the leader. They don't forget a place with water.",
            [
                "What do elephants eat? >> plants | meat ~ כדאי לקרוא את הרשימה אחרי הנקודתיים. | fish ~ כדאי לקרוא את הרשימה אחרי הנקודתיים. >> grass, leaves and fruit >> עשב, עלים ופרות הם כולם צמחים.",
                "What is a trunk? >> a long nose | a leg ~ לא שותים עם רגל. | a tail ~ לא שותים עם זנב. >> It drinks with its trunk. >> הפיל שותה בעזרת ה-trunk, ולכן זה החדק שלו.",
                "Who is the leader? >> the oldest mother | the biggest father ~ father לא כתוב בטקסט. | the youngest ~ youngest הוא הכי צעיר. >> the oldest mother is the leader >> leader הוא מי שמוביל.",
                "What do elephants remember? >> places with water | songs ~ שירים לא כתובים בטקסט. | people ~ אנשים לא כתובים בטקסט. >> They don't forget a place with water. >> don't forget הוא לא שוכחים, כלומר זוכרים.",
                "Which sentence is true? >> Elephants live together. | Elephants live alone. ~ alone הוא לבד. כדאי לחפש את המילה families. | Elephants are small. ~ המשפט הראשון אומר את ההפך. >> Elephants live in families >> families הוא משפחות, ולכן הם חיים יחד.",
            ]),
            new("How to make fruit juice\nWash two oranges and one apple. Cut the fruit. Put it in the blender with a cup of cold water. Mix for one minute. Pour the juice into a glass and drink it right away. Ask an adult to help you cut.",
            [
                "What do you do first? >> wash the fruit | cut the fruit ~ זה השלב השני. | add water ~ זה בא אחרי החיתוך. >> Wash two oranges and one apple. >> ההוראה הראשונה היא מה שעושים קודם.",
                "How many oranges do you need? >> two | one ~ אחד הוא מספר התפוחים. | three ~ שלושה הם כל הפרות יחד. >> Wash two oranges and one apple. >> two עומד לפני oranges.",
                "How long do you mix? >> one minute | one hour ~ hour הוא שעה. | two minutes ~ two כתוב ליד oranges. >> Mix for one minute. >> How long שואל כמה זמן.",
                "What does an adult help with? >> cutting | drinking ~ לזה לא צריך עזרה. | washing ~ בטקסט כתובה פעולה אחרת. >> Ask an adult to help you cut. >> cut הוא לחתוך.",
                "What does \"pour\" mean here? >> move it into a glass | eat it ~ מיץ לא אוכלים. | make it hot ~ המים קרים, ואין כאן חימום. >> Pour the juice into a glass >> into a glass אומר לאן: מוזגים לכוס.",
            ]),
        ],
        ["en6-read-stories"] =
        [
            new("Last Friday Adam found a phone on the bus. He didn't know whose it was. He waited, and after ten minutes it rang. \"That's my phone!\" said a woman. \"I'm at the next stop,\" said Adam. The woman came and thanked him. She wanted to give him money, but he said no.",
            [
                "Where did Adam find the phone? >> on the bus | at the stop ~ שם הוא פגש את האישה. | at school ~ בית ספר לא כתוב בסיפור. >> Last Friday Adam found a phone on the bus. >> found on the bus הוא מצא באוטובוס.",
                "How did he find the owner? >> She called the phone. | He asked the driver. ~ נהג לא כתוב בסיפור. | He saw her name. ~ כתוב שהוא לא ידע של מי הטלפון. >> after ten minutes it rang >> rang הוא צלצל: האישה התקשרה לטלפון שלה.",
                "What did the woman want to give him? >> money | the phone ~ הטלפון היה שלה. | a ticket ~ כרטיס לא כתוב בסיפור. >> She wanted to give him money, but he said no. >> money הוא כסף.",
                "Did Adam take the money? >> No, he didn't. | Yes, he did. ~ כדאי לקרוא את המילים האחרונות. | It is not in the text. ~ זה כתוב במילים האחרונות. >> but he said no >> he said no הוא הוא סירב.",
                "What kind of boy is Adam? >> honest | lazy ~ הוא חיכה ועזר. | rude ~ הוא החזיר את הטלפון ולא לקח כסף. >> He waited, and after ten minutes it rang. >> זה לא כתוב במילה אחת. מבינים את זה ממה שהוא עשה.",
            ]),
            new("Maya was afraid of swimming. Her cousin Lia said, \"Let's start with our feet.\" On the first day they only sat by the pool. On the second day Maya stood in the water. After two weeks she swam to the other side. \"You did it!\" shouted Lia. \"We did it,\" said Maya.",
            [
                "What did they do on the first day? >> They sat by the pool. | They swam. ~ זה קרה רק אחרי שבועיים. | They stood in the water. ~ זה היה ביום השני. >> On the first day they only sat by the pool. >> first day הוא היום הראשון.",
                "Who is Lia? >> Maya's cousin | Maya's teacher ~ מורה לא כתובה בסיפור. | Maya's mother ~ אימא לא כתובה בסיפור. >> Her cousin Lia said >> cousin הוא בת דודה.",
                "How long did it take Maya to swim? >> two weeks | two days ~ two כתוב לפני weeks. | one hour ~ כתוב על כמה ימים. >> After two weeks she swam to the other side. >> two weeks הוא שבועיים.",
                "Why did Maya say \"We did it\"? >> because Lia helped her | because Lia can't swim ~ זה לא כתוב בסיפור. | because they won a race ~ אין תחרות בסיפור. >> \"Let's start with our feet.\" >> Lia הייתה איתה בכל שלב, ולכן Maya אומרת we.",
                "What does the story teach? >> Small steps help. | Water is dangerous. ~ בסוף הסיפור Maya שוחה. | You have to be fast. ~ זה לקח זמן, וזה היה בסדר. >> On the first day they only sat by the pool. >> כל יום היה עוד צעד קטן, עד שזה הצליח.",
            ]),
        ],
        ["en7-read-messages"] =
        [
            new("LOST CAT\nOur cat Simba has been missing since Monday evening. He is orange, with a white tail, and he is wearing a green collar. He is shy, so please don't run after him. If you see him, call Ron at any time. He was last seen near the library. We miss him!",
            [
                "What should you do if you see Simba? >> call Ron | run after him ~ כתוב במפורש לא לעשות את זה. | take him to the library ~ ליד הספרייה ראו אותו. >> If you see him, call Ron at any time. >> החלק שאחרי הפסיק הוא מה שצריך לעשות.",
                "Why shouldn't you run after him? >> He is shy. | He is fast. ~ זה לא כתוב בטקסט. | He is dangerous. ~ זה לא כתוב בטקסט. >> He is shy, so please don't run after him. >> so בא אחרי הסיבה.",
                "What color is his tail? >> white | orange ~ זה הצבע של שאר הגוף. | green ~ זה הצבע של הקולר. >> He is orange, with a white tail >> white בא מיד לפני tail.",
                "When did he disappear? >> on Monday | on Sunday ~ כדאי לחפש יום בשבוע. | this morning ~ כתוב evening. >> Our cat Simba has been missing since Monday evening. >> missing since הוא נעדר מאז.",
                "Why was this text written? >> to ask for help | to sell a cat ~ הם מחכים שיחזור. | to tell a funny story ~ זו מודעה. >> If you see him, call Ron at any time. >> המודעה מבקשת ממי שרואה את החתול להתקשר.",
            ]),
            new("Hi everyone,\nThe science fair is next Thursday in the gym. If you want to show a project, write your name on the list by Monday. Each project gets one table. You may work alone or with a friend, but not in big groups. Parents are welcome after 17:00.\nMs. Cohen",
            [
                "By when do you have to sign up? >> Monday | Thursday ~ זה היום של היריד עצמו. | 17:00 ~ זו השעה של ההורים. >> write your name on the list by Monday >> by Monday הוא עד יום שני.",
                "How many students can work together? >> two at most | four ~ זו כבר קבוצה גדולה. | as many as they want ~ כתוב not in big groups. >> You may work alone or with a friend, but not in big groups. >> לבד או עם חבר אחד: לכל היותר שניים.",
                "When can parents come? >> after five in the afternoon | in the morning ~ 17:00 הוא אחר הצוהריים. | only on Monday ~ יום שני הוא לרישום. >> Parents are welcome after 17:00. >> 17:00 הוא חמש אחר הצוהריים.",
                "What does \"may\" mean here? >> it is allowed | it is a month ~ החודש May נכתב באות גדולה. | you must ~ חייבים הוא must. >> You may work alone or with a friend >> may הוא כאן מותר.",
                "Who wrote this? >> a teacher | a parent ~ היא מזמינה את ההורים. | a student ~ היא נותנת הוראות לתלמידים. >> Ms. Cohen >> החתימה היא Ms. Cohen, והיא זו שמארגנת את היריד לתלמידים.",
            ]),
        ],
        ["en7-read-stories"] =
        [
            new("When Yoni moved to a new town, he didn't know anyone. At lunch he sat alone and drew in his notebook. One day a boy called Amir looked at the drawing. \"That's the best dragon I've ever seen,\" he said. \"Could you draw one for our team shirts?\" A week later eleven boys were wearing Yoni's dragon.",
            [
                "Why did Yoni sit alone? >> He was new in town. | He was angry. ~ זה לא כתוב בסיפור. | He was late for lunch. ~ זה לא כתוב בסיפור. >> When Yoni moved to a new town, he didn't know anyone. >> הוא עוד לא הכיר אף אחד.",
                "What did Amir ask for? >> a drawing | a notebook ~ המחברת היא של Yoni. | a new shirt ~ הוא ביקש את מה שיהיה על החולצה. >> \"Could you draw one for our team shirts?\" >> Could you draw הוא בקשה לצייר.",
                "How many boys are in the team? >> eleven | seven ~ week הוא שבוע, אבל זה לא מספר הבנים. | two ~ two לא כתוב בסיפור. >> A week later eleven boys were wearing Yoni's dragon. >> eleven הוא אחד עשר.",
                "What does \"wearing Yoni's dragon\" mean? >> The dragon was on their shirts. | They had a real dragon. ~ מדובר בציור. | They took his notebook. ~ הם לבשו משהו. >> \"Could you draw one for our team shirts?\" >> הציור הודפס על החולצות, ואת החולצות לובשים.",
                "What helped Yoni make friends? >> something he loves to do | a lucky game ~ הוא לא שיחק. | a new phone ~ טלפון לא כתוב בסיפור. >> At lunch he sat alone and drew in his notebook. >> הציור שלו הוא מה שפתח את השיחה.",
            ]),
            new("My grandmother keeps an old key in a small box. It doesn't open any door in her house. \"What is it for?\" I asked. \"It's the key to the house where I was born,\" she said. \"The house isn't there anymore. But when I hold the key, I can still smell my mother's bread.\"",
            [
                "What does the key open today? >> nothing | the front door ~ כתוב שהוא לא פותח אף דלת. | the small box ~ הוא רק נמצא בקופסה. >> It doesn't open any door in her house. >> הבית שהמפתח היה שלו כבר לא קיים.",
                "Where was the grandmother born? >> in a house that is gone | in her house today ~ המפתח לא פותח שם אף דלת. | in a bakery ~ הלחם הוא של אימא שלה. >> The house isn't there anymore. >> not anymore הוא כבר לא.",
                "Why does she keep the key? >> It helps her remember. | She wants to sell it. ~ זה לא כתוב בסיפור. | She lost the other one. ~ זה לא כתוב בסיפור. >> when I hold the key, I can still smell my mother's bread >> המפתח מזכיר לה את הבית ואת אימא שלה.",
                "Who is telling the story? >> a grandchild | the grandmother ~ היא נקראת My grandmother. | the mother ~ היא נזכרת רק בסוף. >> My grandmother keeps an old key in a small box. >> מי שאומר my grandmother הוא הנכד או הנכדה.",
                "Can she really smell the bread? >> No, it is a memory. | Yes, she is baking. ~ היא מדברת על הלחם של אימא שלה. | Yes, it is in the box. ~ בקופסה יש מפתח. >> I can still smell my mother's bread >> זו דרך לומר שהזיכרון חזק מאוד.",
            ]),
        ],
        ["en8-read-information"] =
        [
            new("Bees do much more than make honey. When a bee visits a flower, yellow dust called pollen sticks to its body. At the next flower some of it falls off, and the plant can make fruit. About a third of our food depends on animals like bees. In some places there are fewer bees than before, so people plant flowers on roofs to feed them.",
            [
                "What is pollen? >> yellow dust from flowers | a kind of honey ~ honey הוא דבש. | a small bee ~ זה נדבק לגוף של הדבורה. >> yellow dust called pollen sticks to its body >> called אומר איך קוראים לדבר שתואר לפניו.",
                "How do bees help plants? >> They carry pollen between flowers. | They give them water. ~ מים לא כתובים בטקסט. | They eat the fruit. ~ זה לא כתוב בטקסט. >> At the next flower some of it falls off, and the plant can make fruit. >> הדבורה מעבירה את האבקה מפרח לפרח.",
                "Why do people plant flowers on roofs? >> to give bees food | to make the roof strong ~ זה לא כתוב בטקסט. | to sell them ~ זה לא כתוב בטקסט. >> people plant flowers on roofs to feed them >> to feed הוא כדי להאכיל.",
                "What would happen without bees? >> We would have less food. | We would have more fruit. ~ צמחים צריכים את הדבורים כדי לתת פרי. | Nothing would change. ~ שליש מהאוכל תלוי בהן. >> About a third of our food depends on animals like bees. >> depends on הוא תלוי ב.",
                "What is the best title? >> Small Animals, Big Job | How to Make Honey ~ דבש נזכר רק במשפט הראשון. | Flowers on My Roof ~ זה רק פרט אחד בסוף. >> Bees do much more than make honey. >> כל הטקסט מספר כמה הדבורים חשובות.",
            ]),
            new("In 1928 a Scottish doctor, Alexander Fleming, came back from a holiday and found a dirty dish in his laboratory. Something green was growing on it. Around the green spot, all the bacteria were dead. Most people would have thrown the dish away. Fleming looked closer. That is how penicillin was discovered, a medicine that has saved millions of lives.",
            [
                "What did Fleming find after his holiday? >> a dirty dish | a letter ~ מכתב לא כתוב בטקסט. | a new medicine in a box ~ התרופה באה רק אחר כך. >> came back from a holiday and found a dirty dish >> found הוא מצא.",
                "What was special about the green spot? >> It killed bacteria. | It smelled good. ~ ריח לא כתוב בטקסט. | It was very old. ~ זה לא כתוב בטקסט. >> Around the green spot, all the bacteria were dead. >> החיידקים סביב הכתם מתו.",
                "What is penicillin? >> a medicine | a dish ~ הצלחת היא המקום שבו זה גדל. | a doctor ~ הרופא הוא Fleming. >> penicillin was discovered, a medicine that has saved millions of lives >> החלק שאחרי הפסיק מסביר מה זה.",
                "What would most people have done? >> thrown it away | looked closer ~ זה מה ש-Fleming עשה. | taken a photo ~ זה לא כתוב בטקסט. >> Most people would have thrown the dish away. >> would have אומר מה היה קורה אצל אחרים.",
                "What does the text show about Fleming? >> He was curious. | He was careless and lazy. ~ הוא זה שעצר ובדק. | He was always lucky. ~ לא כתוב שזה קרה לו תמיד. >> Fleming looked closer. >> looked closer הוא הסתכל מקרוב: הוא רצה להבין.",
            ]),
        ],
        ["en8-read-stories"] =
        [
            new("Tamar had practiced her song for months. But when she walked onto the stage, she forgot the first line. The hall was silent. Then someone in the third row began to sing softly. It was her little brother, who had heard the song through the wall every night. Tamar smiled, took a breath, and sang it to the end.",
            [
                "What was the problem? >> Tamar forgot the words. | Tamar was ill. ~ זה לא כתוב בסיפור. | The music stopped. ~ זה לא כתוב בסיפור. >> she forgot the first line >> forgot הוא שכחה.",
                "How did her brother know the song? >> He heard her practice. | He wrote it. ~ זה לא כתוב בסיפור. | He learned it at school. ~ זה לא כתוב בסיפור. >> who had heard the song through the wall every night >> הוא שמע אותה מתאמנת מעבר לקיר.",
                "What does \"silent\" mean? >> with no sound | full of people ~ אחרי זה קל לשמוע מישהו ששר בשקט. | very dark ~ המילה מתארת קול, ולא אור. >> The hall was silent. Then someone in the third row began to sing softly. >> שמעו אפילו מי ששר softly, ולכן היה שקט.",
                "What happened right after her brother sang? >> Tamar smiled. | Tamar left the stage. ~ היא שרה עד הסוף. | Everybody laughed. ~ זה לא כתוב בסיפור. >> Tamar smiled, took a breath, and sang it to the end. >> הפעולות כתובות לפי הסדר שבו קרו.",
                "What is the best title? >> Help from the Third Row | The Worst Concert ~ הסוף טוב. | A Noisy Brother ~ הוא שר בשקט, וזה עזר. >> Then someone in the third row began to sing softly. >> הרגע החשוב בסיפור הוא העזרה של האח.",
            ]),
            new("The old man on the second floor never said hello. One winter evening the lights went out in the whole building. Omer knocked on his door with two candles. The man looked at him for a moment. \"I used to be a sailor,\" he said. \"Come in. I'll tell you about real darkness.\" They talked until the lights came back, and then for another hour.",
            [
                "Why did Omer go to the man's door? >> to bring him candles | to hear a story ~ את הסיפור הוא קיבל אחר כך. | to ask for help ~ הוא בא לתת, ולא לבקש. >> Omer knocked on his door with two candles. >> החשמל נפל, והוא הביא נרות.",
                "What was the man's job in the past? >> a sailor | a teacher ~ מורה לא כתוב בסיפור. | a builder ~ בניין הוא המקום שבו הם גרים. >> \"I used to be a sailor,\" he said. >> used to אומר שכך היה פעם.",
                "What is \"real darkness\" here? >> the sea at night | a broken lamp ~ הוא מדבר על מה שראה כמלח. | winter ~ החורף הוא הזמן שבו זה קורה. >> \"I used to be a sailor,\" >> מלח מכיר את החושך של לב הים.",
                "What happened when the lights came back? >> They kept talking. | Omer went home. ~ הם דיברו עוד שעה. | The man fell asleep. ~ זה לא כתוב בסיפור. >> They talked until the lights came back, and then for another hour. >> another hour הוא עוד שעה.",
                "What changed in the story? >> Two neighbors became closer. | Omer moved to another floor. ~ זה לא כתוב בסיפור. | The man became a sailor. ~ זה היה בעברו. >> The old man on the second floor never said hello. >> בהתחלה הוא לא אמר שלום, ובסוף הם מדברים שעה.",
            ]),
        ],
        ["en9-read-opinions"] =
        [
            new("Should schools start at nine? Many teenagers think so. Scientists have found that the body clock changes at this age, so teenagers fall asleep later and need to wake up later. Schools that tried a later start reported fewer late students. However, some parents leave for work at seven and worry about younger children. A later start may be healthier, but it isn't easy for every family.",
            [
                "Why do teenagers fall asleep later? >> Their body clock changes. | They have too much homework. ~ שיעורי בית לא כתובים בטקסט. | They don't like school. ~ זה לא כתוב בטקסט. >> the body clock changes at this age, so teenagers fall asleep later >> so בא אחרי הסיבה.",
                "What happened in schools that started later? >> Fewer students were late. | Students got more homework. ~ זה לא כתוב בטקסט. | Parents were angry. ~ ההורים דואגים, אבל לא זה מה שדווח. >> Schools that tried a later start reported fewer late students. >> fewer הוא פחות.",
                "What does \"However\" show? >> The other side is coming. | An example is coming. ~ דוגמה פותחים ב-For example. | The text is ending. ~ אחריו יש עוד טענה. >> However, some parents leave for work at seven >> However הוא אולם: אחריו בא הצד השני.",
                "Who finds a later start difficult? >> parents who go to work early | all scientists ~ המדענים מסבירים למה זה טוב. | all teenagers ~ רבים מהם דווקא בעד. >> some parents leave for work at seven and worry about younger children >> הם יוצאים לפני שהילדים הולכים לבית הספר.",
                "What does the writer think? >> There are two sides. | It is a terrible idea. ~ הכותב אומר שזה אולי בריא יותר. | Every school must do it now. ~ הכותב אומר שזה לא קל לכולם. >> A later start may be healthier, but it isn't easy for every family. >> המשפט האחרון מסכם את שני הצדדים.",
            ]),
            new("Last year our class stopped using phones during breaks. At first everyone complained. By the third week, something had changed: there was a line for the basketball court, and I learned the names of two people I had sat near for a year. I still love my phone. I just don't think it should decide who I talk to.",
            [
                "What did the class stop doing? >> using phones in breaks | playing basketball ~ דווקא שיחקו יותר. | talking in breaks ~ דווקא דיברו יותר. >> Last year our class stopped using phones during breaks. >> during breaks הוא בזמן ההפסקות.",
                "How did people feel at first? >> unhappy | excited ~ complained הוא התלוננו. | bored of basketball ~ הכדורסל בא רק אחר כך. >> At first everyone complained. >> complained הוא התלוננו.",
                "What does the line for the court show? >> More people wanted to play. | The court was closed. ~ לא מחכים בתור למקום סגור. | The ball was lost. ~ זה לא כתוב בטקסט. >> there was a line for the basketball court >> line הוא כאן תור.",
                "What surprised the writer? >> not knowing people who sat nearby | the price of the phone ~ מחיר לא כתוב בטקסט. | the length of the break ~ זה לא כתוב בטקסט. >> I learned the names of two people I had sat near for a year >> שנה שלמה ישבו קרוב, בלי להכיר.",
                "What is the writer's opinion? >> Phones are fine, with limits. | Phones should be thrown away. ~ כתוב I still love my phone. | Breaks should be shorter. ~ זה לא כתוב בטקסט. >> I still love my phone. I just don't think it should decide who I talk to. >> שני המשפטים יחד: אוהבים את הטלפון, אבל שמים לו גבול.",
            ]),
        ],
        ["en9-read-information"] =
        [
            new("Every year millions of tons of plastic end up in the sea. Sunlight breaks it into tiny pieces, which fish mistake for food. Cleaning the whole ocean is almost impossible, so many groups work where the problem starts: in rivers. In one project, a floating barrier catches bottles before they reach the sea. Unless we use less plastic, though, the barriers will never be enough.",
            [
                "Why do fish eat plastic? >> They think it is food. | They like its color. ~ צבע לא כתוב בטקסט. | There is no other food. ~ זה לא כתוב בטקסט. >> tiny pieces, which fish mistake for food >> mistake for הוא לחשוב בטעות שזה משהו אחר.",
                "What breaks the plastic into pieces? >> sunlight | fish ~ הדגים אוכלים את החלקים. | rivers ~ הנהרות מביאים אותו לים. >> Sunlight breaks it into tiny pieces >> מי שכתוב לפני הפועל breaks הוא מי ששובר.",
                "Why do groups work in rivers? >> Plastic comes to the sea from there. | Rivers have more fish. ~ זה לא כתוב בטקסט. | Rivers are warmer. ~ זה לא כתוב בטקסט. >> many groups work where the problem starts: in rivers >> where the problem starts הוא במקום שבו הבעיה מתחילה.",
                "What does a barrier do? >> stops bottles | makes plastic ~ זה ההפך. | feeds fish ~ זה לא כתוב בטקסט. >> a floating barrier catches bottles before they reach the sea >> catches הוא תופס, ולכן barrier הוא מחסום.",
                "What is the writer's main point? >> We need to use less plastic. | Barriers solve everything. ~ כתוב שהם לא יספיקו. | The sea can't be helped. ~ כתוב מה כן אפשר לעשות. >> Unless we use less plastic, though, the barriers will never be enough. >> Unless הוא אלא אם: בלי פחות פלסטיק, זה לא יספיק.",
            ]),
            new("Hedy Lamarr was known around the world as a film star. Few people knew that she was also an inventor. During the Second World War she and a composer designed a way to send radio signals that jump from one frequency to another, so that nobody could block them. The navy didn't use the idea at the time. Decades later, similar ideas became part of the wireless technology in our phones.",
            [
                "What was Hedy Lamarr famous for? >> acting in films | writing music ~ המלחין היה השותף שלה. | being in the navy ~ הצי לא השתמש ברעיון. >> Hedy Lamarr was known around the world as a film star. >> was known as הוא הייתה ידועה בתור.",
                "Why did the signals jump? >> so nobody could block them | to make music ~ מוזיקה היא העבודה של השותף. | to save money ~ כסף לא כתוב בטקסט. >> so that nobody could block them >> so that הוא כדי ש.",
                "Who helped her? >> a composer | a pilot ~ טייס לא כתוב בטקסט. | the navy ~ הצי לא השתמש ברעיון. >> she and a composer designed a way to send radio signals >> composer הוא מלחין.",
                "What does \"Decades later\" mean? >> many years after | the next day ~ decade הוא עשר שנים. | before the war ~ later הוא אחר כך. >> Decades later, similar ideas became part of the wireless technology >> decade הוא עשור, ו-decades הם עשורים.",
                "What is the best title? >> The Star Who Invented | How Films Are Made ~ הטקסט לא מסביר איך עושים סרטים. | A Navy Story ~ הצי הוא רק פרט אחד. >> Few people knew that she was also an inventor. >> הטקסט מחבר בין שני הצדדים שלה: כוכבת וממציאה.",
            ]),
        ],
    };
}
