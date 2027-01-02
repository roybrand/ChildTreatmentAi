namespace ChildTreatment.Api.Learning;

public static partial class MoreQuestions
{
    /// <summary>More texts for the same sub-topics as <see cref="Texts"/>, in the same form.</summary>
    private static Dictionary<string, EnglishText[]> MoreTexts() => new()
    {
        ["en4-read-short"] =
        [
            new("It is hot today. Tom and his sister are at the pool. Tom can swim. His sister is four. She can't swim. She plays with a red ball.",
            [
                "Where are they? >> at the pool | at school ~ כדאי לחפש את המילה שאחרי at the. | at home ~ כדאי לחפש את המילה שאחרי at the. >> Tom and his sister are at the pool. >> Where שואל על מקום, ו-pool הוא בריכה.",
                "Who can swim? >> Tom | his sister ~ כתוב עליה can't. | the ball ~ כדור הוא לא מי. >> Tom can swim. >> can swim הוא יודע לשחות.",
                "How old is the sister? >> four | ten ~ כדאי לחפש מספר בטקסט. | two ~ כדאי לחפש מספר בטקסט. >> His sister is four. >> four הוא ארבע.",
                "What is red? >> the ball | the pool ~ כדאי לחפש את המילה שאחרי red. | the bag ~ אין תיק בטקסט. >> She plays with a red ball. >> red בא לפני ball.",
                "Is it a cold day? >> No, it is hot. | Yes, it is cold. ~ כדאי לקרוא את המשפט הראשון. | It is night. ~ לילה לא כתוב בטקסט. >> It is hot today. >> hot הוא חם, וזה ההפך מ-cold.",
            ]),
            new("My father is a cook. He works at night. In the morning he sleeps. On Saturday we make pizza together. I put the cheese on it.",
            [
                "What is the father's job? >> He is a cook. | He is a teacher. ~ מורה לא כתוב בטקסט. | He is a driver. ~ נהג לא כתוב בטקסט. >> My father is a cook. >> cook הוא טבח.",
                "When does he work? >> at night | in the morning ~ בבוקר הוא ישן. | on Saturday ~ בשבת מכינים פיצה. >> He works at night. >> night הוא לילה.",
                "What does he do in the morning? >> He sleeps. | He works. ~ הוא עובד בלילה. | He makes pizza. ~ זה קורה בשבת. >> In the morning he sleeps. >> sleeps הוא ישן.",
                "What do they make? >> pizza | a cake ~ עוגה לא כתובה בטקסט. | a salad ~ סלט לא כתוב בטקסט. >> On Saturday we make pizza together. >> make הוא להכין.",
                "Who puts the cheese? >> the child | the father ~ כתוב I, מי שמספר. | the mother ~ אימא לא כתובה בטקסט. >> I put the cheese on it. >> I הוא מי שמספר את הסיפור: הילד או הילדה.",
            ]),
        ],
        ["en5-read-messages"] =
        [
            new("Dear Grandma,\nThank you for the warm gloves! They are green, and I love green. I wear them every morning because it is very cold here. Come and visit us in spring.\nLove, Adam",
            [
                "What did Adam get? >> gloves | a coat ~ כדאי לקרוא על מה אומרים תודה. | a hat ~ כדאי לקרוא על מה אומרים תודה. >> Thank you for the warm gloves! >> אחרי Thank you for כתוב על מה מודים.",
                "Why does he wear them? >> It is cold. | They are new. ~ זה לא כתוב בטקסט. | His mother asked him. ~ אימא לא כתובה בטקסט. >> I wear them every morning because it is very cold here. >> אחרי because באה הסיבה.",
                "Who is the letter for? >> his grandmother | his friend ~ המילה שאחרי Dear אומרת למי כותבים. | Adam ~ Adam חתום בסוף, והוא זה שכתב. >> Dear Grandma, >> Dear הוא לכבוד, ואחריו מי שמקבל.",
                "When should she visit? >> in spring | in winter ~ עכשיו קר, והוא מזמין לזמן אחר. | every morning ~ בכל בוקר הוא לובש את הכפפות. >> Come and visit us in spring. >> spring הוא אביב.",
                "What color does Adam love? >> green | blue ~ כחול לא כתוב בטקסט. | red ~ אדום לא כתוב בטקסט. >> They are green, and I love green. >> I love green הוא אני אוהב ירוק.",
            ]),
            new("LIBRARY\nOpen: Sunday to Thursday, 9:00 to 18:00.\nYou can take three books home for two weeks.\nPlease don't eat or drink here.\nStory time for young children: Monday at 16:00.",
            [
                "When is the library closed? >> on Friday | on Monday ~ ביום שני יש אפילו שעת סיפור. | on Tuesday ~ יום שלישי הוא בין ראשון לחמישי. >> Open: Sunday to Thursday >> הספרייה פתוחה מראשון עד חמישי, ולכן ביום שישי היא סגורה.",
                "How many books can you take? >> three | two ~ two הוא מספר השבועות. | nine ~ 9:00 היא שעת הפתיחה. >> You can take three books home for two weeks. >> three בא לפני books.",
                "What can't you do there? >> eat | read ~ בספרייה דווקא קוראים. | take books ~ כתוב שאפשר לקחת ספרים. >> Please don't eat or drink here. >> don't eat הוא לא לאכול.",
                "How long can you keep a book? >> two weeks | three weeks ~ three הוא מספר הספרים. | one day ~ כתוב על שבועות. >> You can take three books home for two weeks. >> for two weeks הוא לשבועיים.",
                "When is story time? >> Monday at four | Sunday at nine ~ זו שעת הפתיחה. | Monday at six ~ 16:00 הוא ארבע אחר הצוהריים. >> Story time for young children: Monday at 16:00. >> 16:00 הוא ארבע אחר הצוהריים.",
            ]),
        ],
        ["en5-read-stories"] =
        [
            new("Noa can't find her shoe. She looks under the bed. She looks behind the door. No shoe! Then she hears a noise in the kitchen. Her puppy is there, and he has the shoe in his mouth. \"Oh, Bibi!\" says Noa, and she laughs.",
            [
                "What is Noa looking for? >> a shoe | a puppy ~ את הגור היא לא מחפשת. היא מוצאת אותו. | a bed ~ מתחת למיטה היא מחפשת. >> Noa can't find her shoe. >> can't find הוא לא מוצאת.",
                "Where does she look first? >> under the bed | behind the door ~ שם היא מחפשת אחר כך. | in the kitchen ~ לשם היא הולכת בסוף. >> She looks under the bed. >> זה המקום הראשון שכתוב.",
                "Who has the shoe? >> the puppy | Noa's brother ~ אח לא כתוב בסיפור. | her mother ~ אימא לא כתובה בסיפור. >> he has the shoe in his mouth >> he הוא הגור, שכתוב ממש לפני זה.",
                "Who is Bibi? >> the puppy | a girl ~ כדאי לראות למי Noa מדברת. | a shoe ~ לנעל לא קוראים בשם. >> \"Oh, Bibi!\" says Noa >> Noa מדברת אל הגור, ולכן זה השם שלו.",
                "How does Noa feel at the end? >> She thinks it is funny. | She is angry. ~ היא צוחקת. | She is afraid. ~ היא צוחקת. >> and she laughs >> laughs הוא צוחקת.",
            ]),
            new("Sami and his grandfather plant a small tree in the garden. \"When will it have lemons?\" asks Sami. \"In three years,\" says Grandpa. Sami gives it water every day. Three years later he is ten, and there are five yellow lemons on the tree.",
            [
                "What kind of tree is it? >> a lemon tree | an apple tree ~ כדאי לחפש איזה פרי כתוב. | an orange tree ~ כדאי לחפש איזה פרי כתוב. >> there are five yellow lemons on the tree >> lemons הם לימונים.",
                "Who plants the tree with Sami? >> his grandfather | his father ~ grandfather הוא סבא. | his teacher ~ מורה לא כתובה בסיפור. >> Sami and his grandfather plant a small tree in the garden. >> and מחבר את שניהם.",
                "How old was Sami when they planted it? >> seven | ten ~ זה הגיל שלו אחרי שלוש שנים. | three ~ שלוש הוא מספר השנים שעברו. >> Three years later he is ten >> עברו שלוש שנים והוא בן עשר. עשר פחות שלוש הם שבע.",
                "What does Sami do every day? >> He gives the tree water. | He eats a lemon. ~ הלימונים באים רק בסוף. | He plants a tree. ~ נטעו עץ אחד, פעם אחת. >> Sami gives it water every day. >> it הוא העץ.",
                "How many lemons are there? >> five | three ~ שלוש הוא מספר השנים. | ten ~ עשר הוא הגיל של Sami. >> there are five yellow lemons on the tree >> five בא לפני lemons.",
            ]),
        ],
        ["en6-read-information"] =
        [
            new("Penguins are birds, but they can't fly. They use their wings to swim, and they are faster in the water than on land. Emperor penguins live in the coldest place on Earth. In winter they stand close together in a big group to keep warm. The birds in the middle move out, so everyone gets a turn inside.",
            [
                "What do penguins use their wings for? >> swimming | flying ~ כתוב שהם לא יכולים לעוף. | eating ~ זה לא כתוב בטקסט. >> They use their wings to swim >> to swim הוא כדי לשחות.",
                "Where are penguins faster? >> in the water | on land ~ זה המקום שבו הם איטיים יותר. | in the air ~ כתוב שהם לא יכולים לעוף. >> they are faster in the water than on land >> המקום שכתוב לפני than הוא המהיר יותר.",
                "Why do they stand together? >> to keep warm | to look for food ~ אוכל לא כתוב בטקסט. | to sleep ~ שינה לא כתובה בטקסט. >> they stand close together in a big group to keep warm >> to keep warm הוא כדי להתחמם.",
                "Why do the birds in the middle move out? >> so others can be inside | because they are hungry ~ זה לא כתוב בטקסט. | because they want to swim ~ זה לא כתוב בטקסט. >> so everyone gets a turn inside >> a turn הוא תור: כל אחד נמצא קצת בפנים.",
                "Which sentence is true? >> Penguins are birds. | Penguins can fly. ~ כתוב can't fly. | Penguins live in a hot place. ~ coldest הוא הכי קר. >> Penguins are birds, but they can't fly. >> זה כתוב בתחילת הטקסט.",
            ]),
            new("SUMMER SWIMMING CLUB\nFor children aged 8 to 12. Mondays and Wednesdays, 16:00 to 17:30. Price: 200 shekels a month. Bring a towel and swimming glasses. Long hair must be tied back. The first lesson is free, so come and try!",
            [
                "Who can join? >> a ten-year-old | a six-year-old ~ הגיל הצעיר ביותר הוא 8. | a fifteen-year-old ~ הגיל הגדול ביותר הוא 12. >> For children aged 8 to 12. >> עשר הוא בין 8 ל-12.",
                "How long is each lesson? >> an hour and a half | one hour ~ מ-16:00 עד 17:00 זו שעה, וזה נגמר אחר כך. | two hours ~ זה נגמר לפני 18:00. >> Mondays and Wednesdays, 16:00 to 17:30. >> מארבע עד חמש וחצי עוברות שעה וחצי.",
                "How much is the first lesson? >> nothing | 200 shekels ~ זה המחיר לחודש. | 100 shekels ~ המספר הזה לא כתוב. >> The first lesson is free >> free הוא כאן בחינם.",
                "What should you bring? >> a towel | a ball ~ כדור לא כתוב ברשימה. | lunch ~ אוכל לא כתוב ברשימה. >> Bring a towel and swimming glasses. >> Bring הוא להביא.",
                "How many lessons are there in a week? >> two | one ~ כתובים שני ימים. | twelve ~ 12 הוא גיל. >> Mondays and Wednesdays >> שני ימים בשבוע, שיעור בכל יום.",
            ]),
        ],
        ["en6-read-stories"] =
        [
            new("Lior always said he didn't like vegetables. One day his class planted tomatoes at school. Every week they gave them water, and the plants grew taller. In May there were small red tomatoes. \"Try one,\" said the teacher. Lior closed his eyes and took a bite. \"It's sweet!\" he said, and he took another one.",
            [
                "What did the class plant? >> tomatoes | flowers ~ כדאי לקרוא מה בא אחרי planted. | apples ~ כדאי לקרוא מה בא אחרי planted. >> One day his class planted tomatoes at school. >> planted הוא שתלו.",
                "What did Lior use to say? >> He didn't like vegetables. | He loved tomatoes. ~ זה השתנה רק בסוף. | He didn't like school. ~ זה לא כתוב בסיפור. >> Lior always said he didn't like vegetables. >> always said הוא תמיד אמר.",
                "Why did he close his eyes? >> He was not sure he would like it. | He was asleep. ~ הוא אכל באותו רגע. | The sun was strong. ~ שמש לא כתובה בסיפור. >> Lior closed his eyes and took a bite. >> זה לא כתוב במפורש. מבינים את זה כי הוא תמיד אמר שהוא לא אוהב ירקות.",
                "How did the tomato taste? >> sweet | bad ~ אם כך, הוא לא היה לוקח עוד אחת. | salty ~ המילה הזאת לא כתובה בסיפור. >> \"It's sweet!\" he said >> sweet הוא מתוק.",
                "How do we know he liked it? >> He took another one. | He gave it to the teacher. ~ זה לא כתוב בסיפור. | He watered the plant. ~ זה היה לפני שטעם. >> he took another one >> מי שלוקח עוד אחת, כנראה נהנה.",
            ]),
            new("It was dark, and the electricity was off. Dana and her two brothers sat in the living room. \"I'm bored,\" said Ben. Dana put a lamp behind her hands and made a rabbit on the wall. Ben made a bird. Soon there were dogs, snakes and a dragon. When the lights came back, all three shouted, \"Turn them off!\"",
            [
                "Why was it dark? >> The electricity was off. | They closed their eyes. ~ זה לא כתוב בסיפור. | The lamp was broken. ~ המנורה דווקא עבדה. >> It was dark, and the electricity was off. >> electricity הוא חשמל.",
                "What was the rabbit? >> a shadow | a real animal ~ היא עשתה אותו בידיים. | a toy ~ צעצוע לא כתוב בסיפור. >> Dana put a lamp behind her hands and made a rabbit on the wall. >> אור וידיים עושים צל על הקיר.",
                "How many children were there? >> three | two ~ שניים הם האחים. צריך להוסיף את Dana. | four ~ כדאי לספור: Dana ושני אחים. >> Dana and her two brothers sat in the living room. >> Dana ועוד שני אחים הם שלושה.",
                "Why did they shout \"Turn them off!\"? >> They wanted to keep playing. | The light hurt their eyes. ~ זה לא כתוב בסיפור. | They wanted to sleep. ~ זה לא כתוב בסיפור. >> Soon there were dogs, snakes and a dragon. >> המשחק עובד רק בחושך, ולכן הם רצו לכבות שוב.",
                "What is a good name for the story? >> A Dark and Happy Evening | The Lost Rabbit ~ אף אחד לא איבד ארנב. | Dana's New Dog ~ הכלב היה צל על הקיר. >> all three shouted, \"Turn them off!\" >> היה חשוך, והם נהנו.",
            ]),
        ],
        ["en7-read-messages"] =
        [
            new("Hey Tal!\nThe match was moved from Saturday to Sunday because of the rain. We're meeting at the station at 9:15, not at the field. Don't forget your green shirt. Uri can't come, so you're playing in goal! Tell me if that's a problem.\nGuy",
            [
                "Why was the match moved? >> because of the weather | because Uri can't come ~ בגלל זה Tal בשער, ולא בגלל זה דחו. | because of the train ~ תחנה היא רק מקום המפגש. >> The match was moved from Saturday to Sunday because of the rain. >> because of בא לפני הסיבה: הגשם.",
                "When is the match now? >> on Sunday | on Saturday ~ זה היום הקודם, שממנו הזיזו. | on Friday ~ יום שישי לא כתוב בהודעה. >> moved from Saturday to Sunday >> from הוא מ, ו-to הוא אל.",
                "Where are they meeting? >> at the station | at the field ~ לפני זה כתוב not. | at Guy's house ~ בית לא כתוב בהודעה. >> We're meeting at the station at 9:15, not at the field. >> not at the field אומר לא במגרש.",
                "What is new for Tal? >> He is the goalkeeper. | He has a new shirt. ~ את החולצה רק צריך לזכור להביא. | He is not playing. ~ כתוב you're playing. >> Uri can't come, so you're playing in goal! >> in goal הוא בשער.",
                "What should Tal do if he doesn't want to play in goal? >> tell Guy | call Uri ~ ההודעה מבקשת לספר למי שכתב. | stay at home ~ זה לא כתוב בהודעה. >> Tell me if that's a problem. >> me הוא מי שכתב: Guy.",
            ]),
            new("FOR SALE\nBlue bike, two years old, in good condition. New brakes, but the bell doesn't work. Good for someone between 140 and 160 cm tall. I'm selling it because I've grown! Price: 350 shekels, helmet included. Call Shira after 16:00.",
            [
                "What is wrong with the bike? >> The bell doesn't work. | The brakes are old. ~ כתוב New לפני brakes. | It is too heavy. ~ משקל לא כתוב במודעה. >> New brakes, but the bell doesn't work. >> but מביא את הדבר הפחות טוב.",
                "Why is Shira selling it? >> It is too small for her. | She needs money. ~ זה לא כתוב במודעה. | She doesn't like blue. ~ זה לא כתוב במודעה. >> I'm selling it because I've grown! >> I've grown הוא גבהתי, ולכן האופניים קטנים עליה.",
                "What do you get for 350 shekels? >> a bike and a helmet | only a bike ~ כדאי לקרוא מה כתוב אחרי המחיר. | a bike and a new bell ~ הפעמון לא עובד. >> Price: 350 shekels, helmet included. >> included הוא כלול במחיר.",
                "Who is the bike good for? >> someone 150 cm tall | someone 170 cm tall ~ הגובה הגדול ביותר הוא 160. | someone 120 cm tall ~ הגובה הקטן ביותר הוא 140. >> Good for someone between 140 and 160 cm tall. >> 150 הוא בין 140 ל-160.",
                "When can you call? >> at five in the afternoon | at noon ~ זה לפני ארבע. | at ten in the morning ~ זה לפני ארבע. >> Call Shira after 16:00. >> after 16:00 הוא אחרי ארבע אחר הצוהריים.",
            ]),
        ],
        ["en7-read-stories"] =
        [
            new("Rami's job was to close the gate, and he forgot. In the morning all the goats were gone. He wanted to hide. Instead, he told his uncle the truth. His uncle looked at the empty field, took two sticks and gave him one. \"Let's go and find them,\" he said. They walked for three hours, and they talked more than they had in a year.",
            [
                "What did Rami forget? >> to close the gate | to feed the goats ~ האכלה לא כתובה בסיפור. | to tell his uncle ~ הוא דווקא סיפר. >> Rami's job was to close the gate, and he forgot. >> and he forgot חוזר אל מה שכתוב לפניו.",
                "What did Rami do in the morning? >> He told the truth. | He hid. ~ הוא רק רצה להתחבא. | He bought new goats. ~ זה לא כתוב בסיפור. >> Instead, he told his uncle the truth. >> Instead הוא במקום זאת: במקום להתחבא.",
                "What did the uncle do? >> He helped him look. | He shouted at him. ~ זה לא כתוב בסיפור. | He looked for them alone. ~ הוא נתן לו מקל ואמר Let's go. >> \"Let's go and find them,\" he said. >> Let's הוא בואו: הם יוצאים יחד.",
                "What was good about the walk? >> They talked a lot. | It was short. ~ היא נמשכה שלוש שעות. | They found a new field. ~ זה לא כתוב בסיפור. >> they talked more than they had in a year >> more than הוא יותר מאשר.",
                "What does the story show? >> The truth can bring people closer. | It is good to hide. ~ הוא בחר שלא להתחבא. | Goats are hard to sell. ~ מכירה לא כתובה בסיפור. >> Instead, he told his uncle the truth. >> בגלל האמת הם יצאו יחד ודיברו.",
            ]),
            new("The bus was full, and Ella was late for her piano exam. An old woman got on with two heavy bags. Ella stood up and gave her the seat. At the exam she was out of breath. The door opened, and the examiner walked in with two heavy bags. \"Well,\" the woman smiled, \"I already know something good about you. Now let's hear you play.\"",
            [
                "Who was the examiner? >> the woman from the bus | Ella's teacher ~ זה לא כתוב בסיפור. | the bus driver ~ נהג לא כתוב בסיפור. >> the examiner walked in with two heavy bags >> two heavy bags מופיעים גם באוטובוס: זו אותה אישה.",
                "What did Ella do on the bus? >> She gave up her seat. | She carried the bags. ~ היא עזרה בדרך אחרת. | She played music. ~ היא ניגנה רק במבחן. >> Ella stood up and gave her the seat. >> gave her the seat הוא נתנה לה את המקום.",
                "What does \"out of breath\" mean? >> breathing fast after running | very happy ~ היא איחרה ומיהרה. | not ready to play ~ המילה breath קשורה לנשימה. >> Ella was late for her piano exam >> היא איחרה ומיהרה, ולכן התנשמה.",
                "What \"something good\" did the woman know? >> Ella is kind. | Ella plays well. ~ היא עוד לא שמעה אותה מנגנת. | Ella is never late. ~ Ella דווקא איחרה. >> Ella stood up and gave her the seat. >> האישה ראתה את זה באוטובוס, לפני המבחן.",
                "When does the woman hear Ella play? >> after the story ends | on the bus ~ באוטובוס אין פסנתר. | before the bus ride ~ הן עוד לא נפגשו. >> Now let's hear you play. >> let's hear אומר שזה עומד לקרות.",
            ]),
        ],
        ["en8-read-information"] =
        [
            new("Why do we yawn? For a long time people believed that yawning brings more oxygen to the body, but experiments have not supported this. Another idea is that a yawn cools the brain. What we do know is that yawning is catching: when we see someone yawn, we often yawn too. Even reading about it can be enough. Have you yawned yet?",
            [
                "What did people believe in the past? >> Yawning brings oxygen. | Yawning is bad for you. ~ זה לא כתוב בטקסט. | Only tired people yawn. ~ זה לא כתוב בטקסט. >> people believed that yawning brings more oxygen to the body >> believed הוא האמינו, בעבר.",
                "What did experiments show about the oxygen idea? >> They didn't support it. | They proved it. ~ כתוב have not. | They were never done. ~ כתוב שהיו ניסויים. >> but experiments have not supported this >> not supported הוא לא תמכו.",
                "What does \"catching\" mean here? >> passing from person to person | holding a ball ~ כאן לא תופסים דבר ביד. | very loud ~ קול לא כתוב כאן. >> when we see someone yawn, we often yawn too >> ההסבר בא אחרי הנקודתיים: זה עובר מאחד לשני.",
                "What can make you yawn, according to the text? >> reading about it | drinking water ~ זה לא כתוב בטקסט. | running ~ זה לא כתוב בטקסט. >> Even reading about it can be enough. >> can be enough הוא יכול להספיק.",
                "Do we know for sure why we yawn? >> No, there are only ideas. | Yes, to get oxygen. ~ הניסויים לא תמכו בזה. | Yes, because we are bored. ~ זה לא כתוב בטקסט. >> Another idea is that a yawn cools the brain. >> המילה idea אומרת שזו השערה, ולא דבר שהוכח.",
            ]),
            new("In many cities, people share cars instead of buying them. You open an app, find a car nearby, drive it, and leave it for the next person. One shared car can replace several private ones, so there is less traffic and more room for trees and bikes. It doesn't suit everybody, though. Families with babies need a special seat, and in small towns the nearest car may be far away.",
            [
                "What does the app help you do? >> find a car nearby | buy a car ~ כתוב instead of buying. | plant trees ~ העצים הם רק תוצאה. >> You open an app, find a car nearby, drive it, and leave it for the next person. >> הפעולות כתובות לפי הסדר.",
                "Why is there less traffic? >> Fewer cars are needed. | The roads are wider. ~ זה לא כתוב בטקסט. | People drive faster. ~ זה לא כתוב בטקסט. >> One shared car can replace several private ones >> מכונית אחת באה במקום כמה.",
                "What does \"It doesn't suit everybody\" mean? >> It isn't right for some people. | Nobody uses it. ~ not everybody הוא לא כולם, ולא אף אחד. | Everybody must use it. ~ כתוב doesn't. >> It doesn't suit everybody, though. >> suit הוא כאן מתאים. אחריו באות דוגמאות למי שזה קשה לו.",
                "Who may find it difficult? >> people in small towns | people with bikes ~ להם דווקא יש יותר מקום. | people in big cities ~ שם יש מכוניות קרובות. >> in small towns the nearest car may be far away >> far away הוא רחוק.",
                "How is the text built? >> first the good side, then the problems | only problems ~ כדאי לקרוא שוב את תחילת הטקסט. | a story about one family ~ אין כאן משפחה אחת. >> It doesn't suit everybody, though. >> though מסמן את המעבר מהיתרונות לקשיים.",
            ]),
        ],
        ["en8-read-stories"] =
        [
            new("\"Who ate the last piece?\" asked Mom. The plate was empty. Yael pointed at the dog. The dog looked at Yael. \"He can't reach the top shelf,\" said Mom. Yael looked at the floor. There was chocolate on her sleeve. \"I was going to save you half,\" she said quietly, \"but then there was no half.\" Mom tried to look serious, but she couldn't.",
            [
                "Who ate the last piece? >> Yael | the dog ~ הוא לא מגיע למדף. | Mom ~ היא זו ששואלת. >> There was chocolate on her sleeve. >> sleeve הוא שרוול. הכתם מגלה את האמת.",
                "How does Mom know it wasn't the dog? >> The shelf is too high. | The dog was outside. ~ הכלב עמד שם. | The dog was asleep. ~ הכלב הסתכל על Yael. >> \"He can't reach the top shelf,\" >> reach הוא להגיע.",
                "Why did Yael look at the floor? >> She felt caught. | She lost something. ~ זה לא כתוב בסיפור. | She saw the dog there. ~ הכלב הסתכל עליה קודם. >> Yael looked at the floor. >> זה לא כתוב במפורש. מבינים את זה כי אימא בדיוק גילתה שזה לא הכלב.",
                "What did Yael plan to do? >> leave half for Mom | give it to the dog ~ היא רק האשימה אותו. | buy a new cake ~ זה לא כתוב בסיפור. >> \"I was going to save you half,\" >> was going to הוא התכוונתי.",
                "How did Mom feel at the end? >> She wanted to laugh. | She was very angry. ~ היא לא הצליחה להיראות רצינית. | She was bored. ~ זה לא כתוב בסיפור. >> Mom tried to look serious, but she couldn't. >> couldn't look serious: היא כמעט צחקה.",
            ]),
            new("Every day after school, Nadav passed the same closed shop. A piano stood in the window, covered with dust. One afternoon the door was open. \"Does it still work?\" he asked. \"Nobody has asked me that for years,\" said the owner. He wiped the keys with his sleeve. Two notes were broken, but Nadav found a tune that didn't need them.",
            [
                "What was in the window? >> a piano | a guitar ~ כדאי לחפש מה stood in the window. | old books ~ ספרים לא כתובים בסיפור. >> A piano stood in the window, covered with dust. >> stood in the window הוא עמד בחלון.",
                "How do we know nobody used it? >> It was covered with dust. | It was very big. ~ גודל לא כתוב בסיפור. | It was for sale. ~ זה לא כתוב בסיפור. >> covered with dust >> dust הוא אבק. הוא מצטבר על מה שלא נוגעים בו.",
                "What was different one afternoon? >> The door was open. | The piano was gone. ~ הפסנתר עדיין שם. | The shop was full of people. ~ זה לא כתוב בסיפור. >> One afternoon the door was open. >> עד אז החנות הייתה closed.",
                "What was wrong with the piano? >> Two notes were broken. | It had no keys. ~ בעל החנות ניגב את הקלידים. | It was too quiet. ~ זה לא כתוב בסיפור. >> Two notes were broken >> notes הם כאן צלילים.",
                "What did Nadav do about the problem? >> He played without those notes. | He fixed them. ~ זה לא כתוב בסיפור. | He went home. ~ הוא נשאר וניגן. >> Nadav found a tune that didn't need them >> them הם שני הצלילים השבורים.",
            ]),
        ],
        ["en9-read-opinions"] =
        [
            new("My grandfather says handwriting is dying, and that it's a shame. I type faster than I write, and nobody has to guess what my letters are. Still, when he sent me a letter for my birthday, I kept it. I have thousands of messages on my phone, and I couldn't tell you what most of them say. Perhaps we don't need handwriting every day. We need it for the days that matter.",
            [
                "What does the grandfather think? >> It is sad that handwriting is disappearing. | Typing is better. ~ זה מה שהכותב אומר על עצמו. | Letters are too slow. ~ זה לא כתוב בטקסט. >> My grandfather says handwriting is dying, and that it's a shame. >> it's a shame הוא חבל.",
                "What is good about typing, for the writer? >> It is fast and clear. | It is more personal. ~ הטקסט נותן את זה דווקא למכתב. | It costs less. ~ מחיר לא כתוב בטקסט. >> I type faster than I write, and nobody has to guess what my letters are. >> שתי הסיבות: מהיר יותר, וקל לקריאה.",
                "What did the writer do with the letter? >> kept it | threw it away ~ כתוב kept. | typed it ~ זה לא כתוב בטקסט. >> when he sent me a letter for my birthday, I kept it >> kept הוא העבר של keep: לשמור.",
                "Why does the writer mention thousands of messages? >> to show they are easy to forget | to show he has many friends ~ הטקסט לא מדבר על חברים. | to show the phone is full ~ זו לא הנקודה. >> I couldn't tell you what most of them say >> את המכתב האחד זוכרים, ואת אלפי ההודעות לא.",
                "What is the writer's conclusion? >> Handwriting is for special days. | We must write by hand every day. ~ כתוב we don't need it every day. | Handwriting is useless. ~ כתוב We need it. >> We need it for the days that matter. >> that matter הוא שחשובים.",
            ]),
            new("Our town wants to close Main Street to cars on Fridays. Shop owners are worried: fewer cars, they say, means fewer customers. But in the next town, which did this three years ago, sales went up. People who walk slowly look in windows. I understand the fear of change. I would simply ask for one thing: let's try it for three months, count, and then decide.",
            [
                "What does the town want to do? >> stop cars on one street on Fridays | close all the shops ~ סוגרים את הרחוב למכוניות, ולא את החנויות. | build a new street ~ זה לא כתוב בטקסט. >> Our town wants to close Main Street to cars on Fridays. >> close to cars הוא לסגור למכוניות.",
                "What are the shop owners afraid of? >> losing customers | too many people ~ הם חוששים מההפך. | noise ~ רעש לא כתוב בטקסט. >> fewer cars, they say, means fewer customers >> fewer customers הוא פחות לקוחות.",
                "What happened in the next town? >> Shops sold more. | Shops closed. ~ sales went up הוא המכירות עלו. | Nothing changed. ~ כתוב went up. >> sales went up >> went up הוא עלו.",
                "How does the writer explain this? >> People who walk look at the shops. | Prices were lower. ~ מחירים לא כתובים בטקסט. | More people came by car. ~ הרחוב נסגר למכוניות. >> People who walk slowly look in windows. >> מי שהולך לאט רואה את החלונות, ואולי נכנס.",
                "What does the writer suggest? >> a test before deciding | closing it forever ~ כתוב for three months. | doing nothing ~ כתוב let's try it. >> let's try it for three months, count, and then decide >> try הוא לנסות, ורק אחר כך decide, להחליט.",
            ]),
        ],
        ["en9-read-information"] =
        [
            new("Your brain uses about a fifth of your body's energy, although it is only about two percent of your weight. Even while you sleep it is busy: it sorts what happened during the day and strengthens some memories. That is one reason why studying all night before a test often doesn't work. If you learn something in the evening and then sleep, you are likely to remember it better.",
            [
                "What is surprising about the brain? >> It is small but uses a lot of energy. | It is the heaviest part of the body. ~ two percent הוא מעט. | It uses no energy at night. ~ גם בשינה הוא עובד. >> Your brain uses about a fifth of your body's energy, although it is only about two percent of your weight. >> although הוא אף על פי: שתי עובדות שמפתיע לראות יחד.",
                "What does the brain do while you sleep? >> It strengthens memories. | It rests completely. ~ כתוב it is busy. | It grows bigger. ~ זה לא כתוב בטקסט. >> it sorts what happened during the day and strengthens some memories >> strengthens הוא מחזק.",
                "Why is studying all night a problem? >> The brain needs sleep to remember. | It is too quiet at night. ~ זה לא כתוב בטקסט. | Tests are in the morning. ~ זה לא כתוב בטקסט. >> studying all night before a test often doesn't work >> בלי שינה המוח לא מחזק את מה שנלמד.",
                "What does the text suggest? >> learn, and then sleep | sleep less ~ הטקסט אומר שהשינה עוזרת. | study only in the morning ~ הטקסט מדבר על הערב. >> If you learn something in the evening and then sleep, you are likely to remember it better. >> and then sleep: קודם לומדים ואז ישנים.",
                "What does \"likely\" tell us? >> It usually happens. | It always happens. ~ likely הוא סביר, ולא בטוח. | It never happens. ~ likely הוא סביר שכן. >> you are likely to remember it better >> likely הוא סביר שיקרה.",
            ]),
            new("The Dead Sea is the lowest place on land on Earth, and its water is almost ten times saltier than the ocean. That is why people float in it so easily. But the sea is shrinking: its level drops by about a meter every year, mostly because the water of the Jordan River is used for homes and farms. As the water goes down, large holes open in the ground near the shore.",
            [
                "Why is it easy to float there? >> The water is very salty. | The water is very deep. ~ עומק לא כתוב בטקסט. | The water is warm. ~ חום לא כתוב בטקסט. >> its water is almost ten times saltier than the ocean. That is why people float in it so easily >> That is why אומר שהסיבה כתובה ממש לפניו.",
                "What does \"shrinking\" mean? >> getting smaller | getting saltier ~ אחרי הנקודתיים כתוב על הגובה של המים. | getting colder ~ זה לא כתוב בטקסט. >> its level drops by about a meter every year >> ההסבר בא אחרי הנקודתיים: המים יורדים.",
                "Why is the level going down? >> People use the river's water. | It rains too much. ~ גשם היה מעלה את המים. | Tourists take the salt. ~ זה לא כתוב בטקסט. >> mostly because the water of the Jordan River is used for homes and farms >> המים של הנהר לא מגיעים אל הים.",
                "What happens near the shore? >> Holes open in the ground. | New farms are built. ~ החקלאות היא הסיבה, ולא מה שקורה בחוף. | The river gets wider. ~ זה לא כתוב בטקסט. >> large holes open in the ground near the shore >> shore הוא החוף.",
                "By about how much does the level drop in five years? >> five meters | one meter ~ זה בשנה אחת. | ten meters ~ ten כתוב ליד המליחות. >> its level drops by about a meter every year >> מטר בכל שנה, ולכן בחמש שנים כחמישה מטרים.",
            ]),
        ],
    };
}
