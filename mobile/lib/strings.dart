import 'home/look.dart' show LookKind;

/// User-facing text. Hebrew is the first language; every string the user sees lives here.
class Strings {
  // A working name. The product name is not decided.
  static const appTitle = 'ללמוד בדרך שלי';

  // General
  static const save = 'שמירה';
  static const cancel = 'ביטול';
  static const add = 'הוספה';
  static const continueLabel = 'המשך';
  static const requiredField = 'שדה חובה';
  static const errorNetwork = 'אין חיבור לשרת. בדקו את החיבור ונסו שוב.';
  static const errorGeneric = 'משהו השתבש. נסו שוב.';

  // Sign in
  static const authTitleLogin = 'כניסה';
  static const authTitleRegister = 'הרשמה';
  static const email = 'אימייל';
  static const password = 'סיסמה';
  static const passwordHint = 'לפחות 10 תווים';
  static const emailInvalid = 'כתובת אימייל לא תקינה';
  static const passwordTooShort = 'הסיסמה צריכה להיות באורך 10 תווים לפחות';
  static const login = 'כניסה';
  static const register = 'יצירת חשבון';
  static const switchToRegister = 'אין לך חשבון? הרשמה';
  static const switchToLogin = 'יש לך חשבון? כניסה';
  static const errorLogin = 'האימייל או הסיסמה שגויים.';
  static const errorRegister = 'לא הצלחנו ליצור חשבון. ייתכן שהאימייל כבר רשום.';
  static const idleSignedOut = 'יצאתם מהחשבון אוטומטית אחרי זמן ללא פעילות, כדי לשמור על הפרטיות שלכם.';
  static const notTherapy ='האפליקציה אינה טיפול ואינה מחליפה איש מקצוע.';

  // Consent
  static const consentTitle = 'לפני שמתחילים';
  static const consentIntro =
      'האפליקציה מלמדת ילדים ובני נוער דרך משחקים, בעולם שהם אוהבים ובקצב שלהם. חשוב שתדעו:';
  static const consentPoints = [
    'זו אפליקציית לימוד. היא אינה טיפול, אינה מאבחנת ואינה מחליפה מורה או איש מקצוע.',
    'את הסיפור שסביב כל שיעור כותבת בינה מלאכותית, והוא עובר בדיקה לפני שהוא מוצג. את החשבון עצמו בודק קוד, לא בינה מלאכותית.',
    'בפרופיל נשמר רק מה שעוזר להתאים שיעור: מה הילד/ה אוהב/ת, מה קשה בלמידה ומה עוזר. לא אבחנות ולא מידע רפואי.',
    'במצב חירום האפליקציה תפנה אתכם לגורמי עזרה ולא תנסה לטפל בעצמה.',
    'המידע נשמר מוצפן, אינו נמכר ואינו משותף.',
    'לפני שטקסט נשלח למודל הבינה המלאכותית, שם הילד/ה מוחלף בכינוי.',
    'אפשר לייצא או למחוק את כל המידע בכל רגע דרך התפריט.',
  ];
  static const consentCheckbox = 'קראתי ואני מסכים/ה, כהורה או כאפוטרופוס של הילד/ה';
  static const consentDraftNote = 'נוסח זמני. הנוסח הסופי ייכתב עם עורך דין.';

  // Add child
  static const addChildTitle = 'על מי מדובר?';
  static const addChildIntro = 'מספיק כינוי או שם פרטי. לא צריך שם מלא, כתובת או שם בית ספר.';
  static const nickname = 'שם או כינוי';
  static const birthYear = 'שנת לידה';
  static const birthYearInvalid = 'האפליקציה מיועדת לגילאי בית ספר, 6 עד 18';

  // Home
  static const tabCoach = 'מאמן';
  static const tabLog = 'יומן';
  static const tabMap = 'מפה';
  static const tabProfile = 'פרופיל';
  static const tabSummary = 'סיכום';
  static const tabLessons = 'שיעורים';
  static const tabHome = 'בית';
  static const tabParent = 'להורים';

  // The parent's view. Facts, no grades.
  static String parentTitle(String name) => 'איך הולך ל$name בתרגול';
  static const parentWhatIsKept = 'נשמר רק באיזה נושא תרגלו, והאם ההצלחה הייתה בלי לראות את הפתרון. השאלות והתשובות עצמן לא נשמרות.';
  static const parentEmpty = 'עדיין אין תרגול. מה שיתורגל יופיע כאן.';
  static const parentThisWeek = 'בשבעת הימים האחרונים';
  static const parentTried = 'שאלות שנוסו';
  static const parentGotIt = 'נפתרו בלי לראות את הפתרון';
  static const parentSubtopics = 'נושאים שתורגלו';
  static const parentComeBackWhy = 'בשלוש השאלות האחרונות בנושאים האלה, פחות משתיים נפתרו בלי עזרה. זה לא ציון: זה סימן שכדאי לחזור.';
  static const parentAll = 'כל מה שתורגל';
  static const parentRefresh = 'רענון';
  static String parentLine(int tried, int gotIt, String date) =>
      'נוסו $tried, מהן $gotIt בלי לראות את הפתרון. לאחרונה: $date';
  static const tabTopics = 'נושאים';
  static const welcomePreparing = 'מכינים את העולם שלך. זה יכול לקחת עד חצי דקה.';
  static const lessonsIntro = 'כל שיעור הוא משחק קצר. אין ציונים, אין שעון, ואפשר לעצור ולחזור מתי שרוצים.';
  static const lessonMixerTitle = 'שברים: לערבב את אותו דבר שוב';
  static const lessonMixerSubtitle = 'בערך עשר דקות';
  static const lessonStart = 'להתחיל';
  static const menuSignOut = 'יציאה';
  static const menuDelete = 'מחיקת החשבון וכל המידע';
  static const deleteConfirmTitle = 'למחוק הכול?';
  static const deleteConfirmBody = 'החשבון וכל המידע על המשפחה יימחקו לצמיתות. אי אפשר לבטל את הפעולה.';
  static const deleteConfirm = 'מחיקה';

  // Coach
  static const coachEmpty =
      'כאן מדברים עם המאמן. אפשר להתחיל בתיאור קצר של מה שקשה עכשיו, או של מה שקרה היום.';
  static const coachHint = 'כתבו למאמן';
  static const coachThinking = 'המאמן כותב תשובה. זה יכול לקחת עד חצי דקה.';
  static const send = 'שליחה';

  // Log
  static const logEmpty = 'עדיין אין רשומות. רשומה יומית קצרה עוזרת למאמן לראות מה באמת קורה.';
  static const logAdd = 'רשומה חדשה';
  static const logWhatHappened = 'מה קרה?';
  static const logChildReaction = 'איך הילד/ה הגיב/ה?';
  static const logParentResponse = 'איך הגבת?';
  static const logMood = 'איך הרגשת היום?';
  static const logMoodLow = 'קשה מאוד';
  static const logMoodHigh = 'טוב';
  static const logOptional = 'לא חובה';

  // Accommodation map
  static const mapEmpty =
      'כאן רושמים את הדברים שהמשפחה עושה בגלל החרדה: לענות שוב ושוב על אותה שאלה, לדבר במקום הילד/ה, '
      'להימנע ממקומות. המאמן יעזור לבחור במה להתחיל.';
  static const mapAdd = 'הוספה למפה';
  static const mapDescription = 'מה אתם עושים בגלל החרדה?';
  static const mapStatusActive = 'פעיל';
  static const mapStatusTargeted = 'עובדים על זה';
  static const mapStatusReduced = 'צומצם';
  static const mapSetTarget = 'להתחיל לעבוד על זה';
  static const mapPlannedChange = 'מה תעשו אחרת?';
  static const mapMarkReduced = 'סימון כצומצם';
  static const mapBackToActive = 'החזרה לרשימה';
  static const mapOneAtATime = 'עובדים על דבר אחד בכל פעם. סיימו או החזירו את הנוכחי לפני שבוחרים חדש.';

  // Profile
  static const profileEmpty =
      'כאן נשמר מה שהאפליקציה יודעת על הילד/ה. שיחת היכרות קצרה עוזרת לבנות שיעורים מהעולם שהילד/ה אוהב/ת.';
  static const profileInterview = 'שיחת היכרות';
  static const profileAdd = 'הוספה לפרופיל';
  static const profileSection = 'נושא';
  static const profileItemText = 'מה כדאי שנדע?';
  static const profileWaiting = 'נרשם מהשיחה. זה נכון?';
  static const profileAccept = 'נכון';
  static const profileReject = 'לא נכון';
  static const profileRemove = 'הסרה מהפרופיל';
  static const profileSections = {
    'StrengthsAndInterests': 'חוזקות ותחומי עניין',
    'AnxietyPicture': 'תמונת החרדה',
    'WhatCalms': 'מה עוזר',
    'LearningPicture': 'מה קשה בלמידה',
    'OtherConditions': 'אבחנות של איש מקצוע',
    'FamilyContext': 'ההקשר המשפחתי',
    'WhatHasWorked': 'מה עבד',
  };
  static const interviewHint = 'כתבו תשובה';
  static const interviewThinking = 'רושמים את התשובה. זה יכול לקחת עד חצי דקה.';
  static const interviewComplete = 'שיחת ההיכרות הסתיימה. אפשר להמשיך לכתוב ולהוסיף בכל רגע.';

  // Weekly summary
  static const summaryEmpty =
      'כאן יופיע סיכום של השבוע מתוך היומן: מה קרה, מה חוזר על עצמו, מה עזר, והצעה לשבוע הבא.';
  static const summaryCreate = 'סיכום השבוע';
  static const summaryWorking = 'מכינים את הסיכום. זה יכול לקחת עד דקה.';
  static const summaryExisting = 'הסיכום של היום כבר מוכן.';
  static const summaryEntries = 'רשומות ביומן';
  static const summaryMood = 'מצב הרוח שלך, מ-1 עד 5';
  static const summaryPreviousMood = 'בשבוע הקודם';
  static const summaryWhatHappened = 'מה קרה';
  static const summaryPatterns = 'מה חוזר על עצמו';
  static const summaryObserved = 'מהיומן';
  static const summaryGuess = 'השערה';
  static const summaryWhatWorked = 'מה עזר';
  static const summaryProposal = 'הצעה לשבוע הבא';
  static const summaryNote = 'הסיכום נכתב על ידי בינה מלאכותית מתוך היומן שלך. המספרים נספרו מהיומן.';

  // Lesson. Read by a child whose gender the app does not know, so every form here fits a boy and a girl.
  static const lessonOpen = 'שיעור';
  static const lessonPreparing = 'מכינים את השיעור. זה יכול לקחת עד חצי דקה.';
  static const lessonNext = 'הלאה';
  static const lessonBack = 'אחורה';
  static const lessonRemove = 'להוציא חלק';
  static const lessonMine = 'מה שיצרת';
  static const lessonNow = 'מה שיש עכשיו';
  static String lessonNotFull(int missing) => missing == 1
      ? 'הכלי עוד לא מלא. חסר עוד חלק אחד.'
      : 'הכלי עוד לא מלא. חסרים עוד $missing חלקים.';
  static const lessonAgain = 'אפשר להתחיל מההתחלה';
  static String lessonMatch(String result) => 'שני העיגולים באותו צבע בדיוק. זה $result שיצרת.';
  static String lessonNotYet(String result) => 'שני העיגולים עוד לא באותו צבע, אז זה עוד לא $result שיצרת. אפשר לשנות.';
  static const lessonSame = 'זה בדיוק אותו חלק מהשלם, ולכן אותו צבע.';
  static const lessonNewWorld = 'עולם אחר';

  // Practice by grade and topic. Read by the learner, so every form fits a boy and a girl.
  static const practiceTitle = 'תרגול לפי כיתה ונושא';
  static const practiceSubtitle = 'לפי תוכנית הלימודים של משרד החינוך, כיתות ז עד ט';
  static const practiceOpen = 'לבחור נושא';
  static const practiceGo = 'תרגול';

  // Pictures of a solution. Every number is passed in by code.
  static const shelfFirst = 'הראשון';
  static const shelfSecond = 'השני';
  static String shelfLabel(String shelf, int perRound, int rounds, int things) =>
      '$shelf: $perRound בכל סיבוב, $rounds סיבובים, ביחד $things';
  static String shelvesCaption(int first, String firstName, int second, String secondName) =>
      // The names stand alone, with no prefix joined to them, so any name reads correctly.
      'בכל סיבוב: $firstName $first, $secondName $second. המספר שמעל כל קבוצה הוא מספר הסיבוב.';
  static String percentCaption(int percent, int whole, int part) => '$percent מכל 100. מתוך $whole זה $part.';
  // The main page: the tree of classes, the doors, and the looks.
  static const treeOwnClass = 'הכיתה שלי';
  static const hubChoose = 'לאן נכנסים?';
  static const hubGames = 'משחקים';
  static const hubGamesNote = 'לומדים תוך כדי משחק';
  static const hubBack = 'חזרה לעץ';
  static String hubDoorFrom(String grade) => 'מתחיל ב$grade';
  // What the friend on the tree says when it is touched.
  static const friendSays = [
    'היי! כיף שבאת.',
    'לאן קופצים היום?',
    'פה מותר לטעות.',
    'אפשר לבחור כל כיתה.',
    'בקצב שלך, אני כאן.',
  ];
  static const lookOpen = 'החלפת נוף';
  static const lookTitle = 'איפה לומדים היום?';
  static const lookWhy = 'אפשר להחליף מתי שרוצים. הבחירה נשמרת במכשיר הזה.';
  static const lookDone = 'זהו, נראה טוב';
  static const looks = {
    LookKind.world: 'העולם שלי',
    LookKind.meadow: 'אחו בשמש',
    LookKind.sea: 'מתחת לים',
    LookKind.space: 'בחלל',
    LookKind.candy: 'ארץ הממתקים',
    LookKind.snow: 'לילה מושלג',
  };
  static const subjectMath = 'מתמטיקה';
  // The subjects the server can send, by its name for each: a symbol and the Hebrew name.
  static const subjects = {'mathematics': ('➗', subjectMath), 'english': ('🔤', 'אנגלית')};
  // Subjects with no content yet. They are shown so the tree is whole, and marked as coming.
  static const subjectsComing = [('🔬', 'מדעים')];
  static const practiceSoon = 'בקרוב';
  static const practiceDomains = {'algebra': 'אלגברה', 'number': 'מספרים', 'geometry': 'גאומטריה', 'grammar': 'דקדוק', 'vocabulary': 'אוצר מילים', 'reading': 'קריאה', 'listening': 'הקשבה', 'writing': 'כתיבה'};
  static const practiceAnswerHint = 'התשובה';
  static const practiceCheck = 'בדיקה';
  static const practiceSame = 'זו התשובה.';
  // What the character says when an answer fits. Short, varied, and with no form that carries a gender.
  static const practiceCheers = [
    'בדיוק ככה.',
    'יצא מדויק.',
    'תודה, זה עזר לי.',
    'מעולה, אפשר להמשיך.',
    'זה מסתדר בדיוק.',
    'עכשיו זה ברור.',
    'יופי, זה מה שחיפשנו.',
  ];
  // The English words of the learner's world, in three circles that widen.
  static const wordsTitle = 'המילים של העולם שלי';
  static const wordsWhy = 'אנגלית שמתחילה מהעולם שלך, ומתרחבת לאט לאט.';
  static const wordsCircles = ['הלב של העולם', 'מסביב לעולם', 'העולם הרחב'];
  static const wordsPlay = 'לשחק';
  static const wordsLater = 'ייפתח כשהמילים של המעגל הקודם ירגישו מוכרות. אין מה למהר.';
  static String wordsNewCircle(String name) => 'נפתח לך מעגל חדש של מילים: $name!';
  static const wordOfDay = 'המילה של היום';
  static const wordOfDayPlay = 'לשחק במילים';
  static String personCaption(String name, String role) => '$name · $role';
  // What a person of the world says when the learner comes in. A different one each day.
  static const welcomeLines = [
    'טוב לראות אותך!',
    'איזה כיף שבאת!',
    'שמרתי לך משהו להיום.',
    'יש היום משהו חדש.',
    'בדיוק בזמן. מתחילים?',
  ];
  static String parentWords(int circle) => 'מילים באנגלית, מעגל $circle';
  static const parentWordsGroup = 'אנגלית · המילים של העולם';
  static const practiceNotYet = 'זו עוד לא התשובה. אפשר לנסות שוב, או לראות איך פותרים.';
  static const practiceShowHow = 'להראות לי איך';
  static const practiceSimilar = 'שאלה דומה.';
  static const practiceEasier = 'שאלה דומה, עם מספרים קטנים יותר.';
  static const practiceComeBackTitle = 'כדאי לחזור אליהם';
  static const practiceComeBackWhy = 'נושאים שעוד לא התיישבו. אין לחץ: אפשר לנסות שוב מתי שרוצים.';
  static const practiceComeBackMark = 'לחזור לזה';
  static const practiceSteadyMark = 'הולך טוב';
  static String practiceTheAnswer(String answer) => 'התשובה: $answer';
  static const practiceNextQuestion = 'שאלה הבאה';
  static const practiceNextStep = 'הצעד הבא';

  // An explanation told as a conversation. The curious lines are fixed and fit a boy and a girl alike.
  static const explainAskFirst = 'רגע, איך פותרים את זה?';
  static const explainAskMore = ['ואז?', 'ולמה ככה?', 'ומה עושים עכשיו?', 'ואיך ממשיכים?'];
  static const explainAskAnswer = 'אז מה יוצא?';
  static const explainStill = 'ואם זה עדיין לא ברור לי?';
  static const explainStillAnswer = 'אז מסבירים אחרת. יש עוד דרכים, וכל אחת מהן שונה.';

  // Another kind of help each time, for after a solution that did not make it clear. No line here says that
  // something should have been understood by now, and all fit a boy and a girl alike.
  static const helpStuck = 'עדיין לא הבנתי';
  static const helpTitle = 'בואו נסתכל על זה אחרת';
  static const helpExample = 'אותו רעיון, בתרגיל אחר:';
  static const helpWords = 'המילים';
  static const helpWordsWhy = 'לפעמים רק מילה אחת חוסמת את הדרך.';
  static const helpMove = 'להזיז ולראות';
  static const helpMore = 'דוגמה אחרת';
  static const helpSmall = 'צעד קטן';
  static const helpSmallWhy = 'שאלה קטנה יותר, על הרעיון שמתחת.';
  static const helpSimilar = 'שאלה דומה';
  static const helpSimilarWhy = 'אותו רעיון, מספרים אחרים. אפשר לנסות.';
  static const helpNext = 'לדרך הבאה';
  static const helpGotIt = 'הבנתי!';
  static const helpBack = 'צעד אחורה';
  static const helpForward = 'צעד קדימה';
  static const helpYes = 'כן, בדיוק.';
  static const helpNotThis = 'זו עוד לא התשובה. הנה למה:';
  static const helpAnother = 'זו עוד לא התשובה. אפשר לנסות אחרת.';
  static const helpSolved = 'זה הסתדר! אותו רעיון עובד גם בשאלה הקודמת.';
  static const helpDone = 'להמשיך';
  static const helpRestTitle = 'זה בסדר גמור';
  static const helpRest = 'יש רעיונות שצריכים עוד יום. נחזור לזה בפעם אחרת, בלי לחץ.';
  static const helpEasier = 'לעבור למשהו קל יותר';
  static const helpNone = 'העזרה לא נפתחה. אפשר לנסות שוב.';

  // Pictures of an expression as an area. Every number is passed in by code.
  static String squareCaption(int a) => 'שני המלבנים שווים, ויחד הם ${2 * a} פעמים x.';
  static String rectangleCaption(int a, int b) => 'החלק שבלי x הוא $a על $b, כלומר ${a * b}.';
  static String rowsCaption(int rows, int each) => '$rows שורות, ובכל שורה $each: יחד ${rows * each}.';
  static String shareCaption(int total, int groups) =>
      '$total מחולקים ל-$groups קבוצות שוות, סיבוב אחר סיבוב: בכל קבוצה ${total ~/ groups}.';
  static String groupsCaption(int lit, int groups, int each) =>
      '$lit מתוך $groups הקבוצות, ובכל קבוצה $each: יחד ${lit * each}.';
  static String splitCaption(int a, int b, int k) =>
      '$a/$b ו-${a * k}/${b * k} הם אותו חלק מהשלם. רק חתכנו כל חלק ל-$k.';
  static String compareCaption(String bigger) => 'החלק הצבוע של $bigger גדול יותר.';
  static String addCaption(int total, int parts, bool add) =>
      add ? 'יחד צבועים $total מתוך $parts החלקים: $total/$parts.' : 'נשארו צבועים $total מתוך $parts החלקים: $total/$parts.';
  static String thermometerCaption(int start, int change) =>
      'מתחילים ב-$start, עולים $change מעלות, ומגיעים ל-${start + change}.';
  static String gridCaption(int across, int down) => '$down שורות של $across ריבועים: ${across * down} סמ"ר.';
  static String graphCaption(int x, int y) => 'המקום הכי נמוך: x הוא \u2066${_signed(x)}\u2069, ו-\u2066f(x)\u2069 הוא \u2066${_signed(y)}\u2069';
  static String rootsCaption(int a, int b) => 'הקו פוגש את 0 בשני מקומות: כש-x הוא $a, וכש-x הוא $b.';
  static String factorsCaption(int base, int m, int n) => '$base מופיע $m פעמים ועוד $n: יחד ${m + n} פעמים.';
  static String pairsCaption(int fit, int all) => 'כל משבצת היא זוג אפשרי. הזוגות שמתאימים: ${fit * fit} מתוך ${all * all}.';
  static String besideCaption(int angle) => '$angle° ועוד ${180 - angle}° הם ביחד 180°.';
  static String midsegmentCaption(int side) => 'באמצע הדרך, הקטע הוא חצי מ-$side.';
  static String diagonalsCaption(int long) => 'שני האלכסונים שווים, ולכן הקו האדום הוא חצי מ-$long.';
  static String _signed(int n) => n < 0 ? '−${-n}' : '$n';
  static String triangleCaption(int base, int height) =>
      'המשולש הוא בדיוק חצי מהמלבן שסביבו: $base·$height : 2 = ${base * height ~/ 2}.';
  static const triangleHalf = 'החצי השני';
  static String practiceStepNumber(int step, int of) => 'צעד $step מתוך $of';
  static const practiceDone = 'סיימת את התרגול.';
  static const practiceMore = 'עוד שאלות';
  static String practiceCount(int index, int total) => 'שאלה $index מתוך $total';

  // "Not clear to me yet" is an honest answer, not a wrong one. Every form here fits a boy and a girl.
  static const practiceNotSure = 'עוד לא ברור לי';
  static const practiceNotSureReply = 'זה בסדר גמור. נראה את זה יחד, צעד אחר צעד.';

  // Finding where to start. It is a map of what the learner has, never a test.
  static const startLink = 'מאיפה להתחיל?';
  static const startTitle = 'מאיפה נוח להתחיל?';
  static const startIntro =
      'כמה שאלות קצרות, כדי לראות מה כבר אצלך ומאיפה נוח להתחיל. זה לא מבחן: אין ציון, ואפשר לעצור מתי שרוצים.';
  static const startBegin = 'בואו נתחיל';
  static const startAsking = 'שאלה קצרה';
  static const startWorking = 'בודקים את המפה...';
  static const startReadyTitle = 'הכול מוכן';
  static const startReady = 'כל מה שהנושא הזה נשען עליו כבר אצלך. אפשר ללמוד אותו עכשיו.';
  static const startPathTitle = 'המסלול שלך';
  static String startPathIntro(String target) =>
      'כך מגיעים אל "$target": מתחילים מהנושא הראשון ועולים צעד אחר צעד. כל נושא קטן.';
  static const startFirst = 'מכאן מתחילים';
  static const startHeldTitle = 'מה שכבר אצלך';
  static const startTarget = 'ובסוף:';
  static const startPractise = 'לתרגל את הנושא הראשון';
  static const startClose = 'סיום';

  // A short pause the learner starts, and the gentle offer of one. Nothing is lost by taking it.
  static const breakLabel = 'הפסקה קטנה';
  static const breakIntro = 'נושמים לאט. אין מה למהר.';
  static const breakIn = 'שואפים...';
  static const breakOut = 'נושפים...';
  static const breakBack = 'חוזרים כשרוצים';
  static const breakNudgeTitle = 'רוצים הפסקה קטנה?';
  static const breakNudgeBody = 'אפשר לנשום רגע, להמשיך, או לעצור להיום. כל מה שתרגלנו נשמר.';
  static const breakNudgeGo = 'להמשיך';
  static const breakNudgeStop = 'לעצור להיום';

  // Episodes: a short story in the learner's world, told as hands-on games. Read by the learner, so every
  // form fits a boy and a girl. Nothing is ever called wrong; "not yet" is the most that is said.
  static const episodeCardTitle = 'הפרק של היום';
  static const episodeCardBody = 'סיפור קצר מהעולם שלך, עם משחקים בידיים. בערך 4 דקות.';
  static const episodeStart = 'יוצאים לדרך';
  static const episodeLoading = 'מכינים את הפרק...';
  static const episodePath = 'מה עושים בפרק';
  static const episodeNext = 'הלאה';
  static const episodeAnother = 'לפרק הבא';
  static const episodeEnough = 'מספיק להיום';
  static const episodeNotYet = 'עוד לא. אפשר לנסות שוב, בלי למהר.';
  static const soundOff = 'בלי צלילים';
  static const soundOn = 'עם צלילים';
  // The steps of an episode, by kind: a symbol and a short name.
  static const episodeSteps = {'balance': ('⚖️', 'לאזן'), 'towers': ('📊', 'ממוצע'), 'notebook': ('📓', 'במחברת')};
  static const episodeDid = {
    'balance': '⚖️ פתרת משוואה בעזרת מאזניים',
    'towers': '📊 מצאת את הממוצע ליום',
    'notebook': '📓 כתבת משוואה כמו במחברת',
  };
  static const whatYouDid = 'מה עשית היום';

  // The balance.
  static const balanceRemove = 'לוחצים על צד כדי להוריד ממנו יחידה. מה שמורידים מצד אחד, מורידים גם מהשני.';
  static const balanceTipped = 'המאזניים נטו! מורידים יחידה גם מהצד השני, והם יתיישרו.';
  static const balanceDeal = 'בצד אחד נשארו רק קופסאות. מחלקים את היחידות שמולן לקבוצות, קבוצה לכל קופסה.';
  static const balanceDealButton = 'לחלק סיבוב';
  static const balanceAsk = 'כל קופסה שוקלת כמו קבוצה אחת. כמה יחידות בכל קופסה?';
  static String balanceSolved(int x) => 'בכל קופסה ${balanceSolvedUnits(x)}. המאזניים מאוזנים!';
  static String balanceShowRemove(int b) =>
      'מורידים ${b == 1 ? 'יחידה אחת' : '$b יחידות'} משני הצדדים, והמאזניים נשארים ישרים.';
  static String balanceShowDeal(int a) => 'מחלקים את מה שנשאר ל-$a קבוצות שוות, אחת לכל קופסה.';
  static const balanceShowCount = 'סופרים את היחידות בקבוצה אחת: זה מה שיש בכל קופסה.';
  static const demoStop = 'לעצור ולהמשיך לבד';
  static const demoAgain = 'להראות שוב';
  static const towersDemoMove = 'מעבירים אחד מהיום שיש בו הכי הרבה אל היום שיש בו הכי מעט.';
  static const towersDemoAgain = 'חוזרים על זה עד שבכל הימים אותה כמות.';
  static String towersDemoLevel(int n) => 'הכמות שבכל יום, $n, היא הממוצע.';
  static String itemLegend(String emoji, String name) =>
      name.trim().isEmpty ? '$emoji = יחידה אחת' : '$emoji = יחידה אחת של $name';
  static const balanceAnswerAnyTime = 'כמה יחידות בכל קופסה? אפשר לענות כבר עכשיו, או להיעזר במאזניים.';
  static const balanceUseScale = 'המאזניים יכולים לעזור: לוחצים על צד כדי להוריד ממנו יחידה.';
  static const towersAnswerAnyTime = 'כמה נמכרו ביום, בממוצע? אפשר לענות כבר עכשיו, או להעביר בין הימים קודם.';
  static const towersUseDays = 'הימים יכולים לעזור: מעבירים מיום שיש בו הרבה ליום שיש בו מעט.';
  static const tapHere = 'לוחצים כאן';
  static const balanceBoxes = 'הקופסאות';
  static const balanceUnits = 'היחידות';

  // The towers.
  static const towersIdea = 'ממוצע הוא כמה היה בכל יום, אילו בכל הימים הייתה אותה כמות.';
  static const towersPick = 'לוחצים על יום שיש בו הרבה, כדי להרים ממנו אחד.';
  static const towersDrop = 'עכשיו לוחצים על יום שיש בו מעט, כדי להניח אותו שם.';
  static const towersNothingLost = 'שום דבר לא נוסף ולא נעלם: רק מחלקים שווה בשווה.';
  static String towersLevel(int n) => 'בכל יום $n. זה הממוצע: $n ליום.';
  static String balanceSolvedUnits(int x) => x == 1 ? 'יחידה אחת' : '$x יחידות';
  static String towersDay(int i) => 'יום $i';
  static String towersMeanLine(int n) => 'ממוצע: $n';
  static String towersShowMe(int total, int count) => 'בכל הימים יחד $total. מחלקים שווה בשווה בין $count ימים, וזה הממוצע.';
  static String towerLabel(int day, int height) => 'יום $day: $height';

  // The notebook.
  static const notebookBalance = 'לראות את זה במאזניים';

  // The learner's own place. It only ever grows.
  static const placeTitle = 'המקום שלי';
  static const placeEmpty = 'כאן ייבנה המקום שלך. כל פרק מוסיף לו משהו.';
  static const placeNew = 'חדש';
  static const placeForever = 'אין נקודות ואין רצף. מה שנבנה כאן נשאר תמיד.';
  static const placeGrew = 'למקום שלך נוסף משהו חדש.';

  // How I like to learn. Each help is named for what it does, never for a difficulty. Every form fits a boy
  // and a girl, and the learner or a parent may read it.
  static const supportsTitle = 'איך נוח לי ללמוד';
  static const supportsOpen = 'איך נוח לי ללמוד';
  static const supportsIntro = 'כל אחד לומד אחרת. אפשר לבחור מה עוזר, ולשנות מתי שרוצים.';
  static const supportsWhy =
      'הבחירות נשמרות רק כדי שהאפליקציה תתאים את עצמה, גם במכשיר אחר. הן לא אומרות כלום על מי שבוחר אותן, ולא עוברות לאף אחד אחר.';
  static const supports = {
    'read-aloud': ('🔊', 'להקריא לי', 'כל שאלה וכל צעד בפתרון נקראים בקול מעצמם.'),
    'big-text': ('🔠', 'טקסט גדול ומרווח', 'אותיות גדולות יותר ויותר רווח בין השורות.'),
    'calm': ('🌿', 'מסך רגוע', 'שום דבר לא זז ברקע, ודברים מופיעים בלי לעוף ובלי לקפוץ.'),
    'short-sets': ('3️⃣', 'סטים קצרים', 'שלוש שאלות בכל פעם במקום חמש.'),
    'choose-answers': ('👆', 'לבחור במקום להקליד', 'בכל שאלה מופיעות כמה תשובות, ולוחצים על אחת. לא צריך להקליד.'),
    'frequent-breaks': ('☕', 'הפסקות קטנות', 'אחרי כל שלוש שאלות מוצעת הפסקה קצרה. אפשר לוותר עליה.'),
    'tools': ('🧮', 'כלים לחישוב', 'ליד כל שאלה: מסגרת עשר, ציר מספרים ופס שברים, לספור ולצייר בהם.'),
    'steps-checklist': ('✅', 'רשימת צעדים', 'השלבים של הדרך כרשימה, ומסמנים כל שלב שנעשה.'),
    'readable-font': ('🅰️', 'גופן קל לקריאה', 'אותיות פתוחות וברורות, שקל להבדיל ביניהן.'),
    'show-story': ('🎬', 'לראות את הסיפור', 'בחנות יש ימים שבהם מזיזים דברים ורואים מה קורה, ורק אחר כך המספרים.'),
  };
  static const practiceOrType = 'או להקליד';
  static const supportsFromProfile = 'מה עוזר בלמידה: הקראה, טקסט גדול, מסך רגוע ועוד.';

  // Suggestions: a learner or a parent marks what is true, and the helps that fit are switched on.
  // Each line is about learning, never about a condition.
  static const suggestTitle = 'מה נכון לגבי הלמידה?';
  static const suggestIntro = 'אפשר לסמן מה נכון, ונדליק את מה שיכול לעזור. אפשר גם לבחור לבד, בהמשך העמוד.';
  static const suggestions = [
    ('לקרוא שאלה ארוכה לוקח הרבה כוח', ['read-aloud', 'big-text']),
    ('האותיות מתערבבות או קופצות', ['big-text', 'read-aloud', 'readable-font']),
    ('קשה להתרכז הרבה זמן ברצף', ['short-sets', 'frequent-breaks']),
    ('דברים שזזים על המסך מפריעים', ['calm']),
    ('לכתוב או להקליד לוקח הרבה זמן', ['choose-answers']),
    ('קשה לזכור את השלבים של תרגיל', ['steps-checklist']),
    ('לחשב בראש קשה', ['tools']),
    ('קשה לדמיין מה קורה בשאלה', ['show-story', 'read-aloud']),
  ];
  static String suggestTurnedOn(String names) => 'הודלק: $names';

  // What helps in learning, on the parent's page, and the summary the family may give the school.
  // Each support said the way a teacher would do it in class. Nothing about scores, practice, or the app.
  static const helpsTitle = 'מה עוזר בלמידה';
  static const helpsWhy =
      'מה שנבחר ב"איך נוח לי ללמוד", ומה שאישרתם בפרופיל תחת "מה עבד". אפשר לבחור מה מהם ייכנס לסיכום לבית הספר. '
      'שום דבר לא נשלח: הסיכום מועתק, ואתם מחליטים אם ולמי לתת אותו.';
  static const helpsNone = 'עוד לא נבחר מה עוזר. אפשר לבחור ב"איך נוח לי ללמוד", בכפתור שבראש העמוד.';
  static const helpsFromProfile = 'מהפרופיל';
  static const helpsCopy = 'להעתיק סיכום לבית הספר';
  static const helpsCopied = 'הסיכום הועתק. אפשר להדביק אותו בהודעה, במייל, או במסמך להדפסה.';
  static String helpsSummaryTitle(String nickname) => 'מה עוזר ל$nickname בלמידה';
  static const helpsSummaryEnd = 'נכתב על ידי המשפחה.';
  static const supportsForSchool = {
    'read-aloud': 'להקריא בקול שאלות והוראות.',
    'big-text': 'דפים באותיות גדולות, עם רווח בין השורות.',
    'calm': 'מקום עבודה שקט, עם מעט דברים שזזים מסביב.',
    'short-sets': 'משימות קצרות: כמה שאלות בכל פעם.',
    'choose-answers': 'לאפשר לבחור תשובה מתוך כמה, במקום לכתוב.',
    'frequent-breaks': 'הפסקות קצרות לעתים קרובות.',
    'tools': 'עזרים לחישוב ביד: מונים, ציר מספרים, פס שברים.',
    'steps-checklist': 'רשימה של שלבי התרגיל מול העיניים.',
    'readable-font': 'דפים בגופן ברור ופתוח.',
    'show-story': 'להמחיש כל שאלה בחפצים שאפשר להזיז, לפני המספרים.',
  };
  static const supportsChooseTitle = 'לבחור לבד';
  static const meaningExample = 'למשל:';

  // Tools to count and draw with. They check nothing.
  static const toolsOpen = 'כלים';

  // The learner's shop. Customers speak in forms that fit anyone, and so does everything said to the learner.
  static const shopCardTitle = 'החנות';
  static String shopCardOpenTitle(String place) => 'לפתוח את $place';
  static const shopCardBody = 'הלקוחות כבר מחכים בפתח. כל אחד צריך משהו אחר, ורק מי שמנהל את החנות יודע לחשב את זה.';
  static const shopOpen = 'לפתוח את החנות';
  static const shopLoading = 'מרימים את התריס...';
  static const shopTill = 'בקופה';
  static String shopFromStaff(String? name) => name == null ? 'מהצוות של החנות' : '$name, מהצוות של החנות';
  static const shopAnswerHint = 'כמה?';
  static const shopGive = 'זה יוצא';
  static const shopNotYet = 'יש זמן. אפשר לבדוק שוב, או לבקש עזרה 🙂';
  // The nail studio.
  static const studioTitle = 'סטודיו הקסם';
  static const studioCardTitle = 'סטודיו הקסם פתוח';
  static const studioCardBody = 'לצבוע, לקשט, לצלם ולשמור באלבום';
  static const studioOpen = 'להיכנס לסטודיו';
  static const studioTabs = ['צורה', 'לק', 'קסם', 'קישוטים', 'צילום'];
  static const studioHints = [
    'איזו צורה וגוון יד לבחור?',
    'בוחרים בקבוק, ומעבירים את האצבע על ציפורן',
    'לק עם סודות. נגיעה בבקבוק מגלה איך הוא עובד',
    'בוחרים קישוט, ונוגעים במקום על הציפורן',
    'בוחרים רקע, ומצלמים',
  ];
  static const studioShape = ['שקד', 'סגלגל', 'מרובע', 'בלרינה', 'מחודד'];
  static String studioSkin(int number) => 'גוון יד $number';
  static const colorNames = [
    'אדום', 'ורוד', 'ורוד בהיר', 'אלמוג', 'כתום', 'שמנת', 'טורקיז', 'ירוק', //
    'כחול בהיר', 'כחול כהה', 'סגול', 'סגול בהיר', 'שחור', 'לבן', 'בורדו', 'כסף',
    // What is mixed in the lab, in the order of nailColors.
    'אדום', 'כתום', 'סגול', 'ורוד', 'בורדו', 'צהוב', 'ירוק', 'וניל', 'זית', 'כחול', 'תכלת', 'כחול לילה', 'לבן', 'כסף', 'שחור',
  ];
  static String studioColor(int number) => 'לק ${colorNames[number - 1]}';
  static const studioRemover = 'מסיר לק';
  static String studioNail(int number) => 'ציפורן $number';
  static String studioPattern(int number) => 'דוגמה $number';
  static const studioGems = ['יהלום', 'לב', 'כוכב', 'פנינה', 'ברקת', 'פרח', 'פרפר', 'ירח', 'אמטיסט'];
  static const studioFinishes = [
    'מבריק', 'נצנצים', 'כרום', 'הולוגרפי', 'עין חתול', //
    'ורד', 'פריחת הדובדבן', 'גבישים', 'זוהר הקוטב', 'טווס', 'שיש', 'ליל כוכבים', 'הגל הגדול', 'חבצלות מים', 'חלל',
  ];
  static const studioFacts = [
    '',
    'נצנצים הם פיסות קטנטנות ושטוחות. כל פיסה מחזירה אור לכיוון אחר, ולכן הן מהבהבות כשהיד זזה.',
    'כרום מבריק כמו מראה, כי הוא חלק מאוד והאור חוזר ממנו בצורה מסודרת.',
    'אור לבן הוא תערובת של צבעים. לק הולוגרפי מפריד ביניהם, ורואים קשת.',
    'בלק עין חתול יש אבקה שנמשכת למגנט. המגנט מסדר אותה לפס של אור.',
    'תצלום של ורד אמיתי. הצבע והריח של פרחים עוזרים להם למשוך חרקים.',
    'תצלום של פריחת הדובדבן ביפן. היא נמשכת רק שבוע או שבועיים, ורבים יוצאים לראות אותה.',
    'תצלום של אמטיסט, קוורץ סגול. הגבישים גדלים לאט מאוד בתוך חלל בסלע.',
    'תצלום של זוהר הקוטב. חלקיקים מהשמש פוגשים את האוויר הגבוה, והוא זוהר.',
    'תצלום של נוצות טווס. הכחול שלהן נוצר ממבנה זעיר שמחזיר אור, ולא מצבע כחול.',
    'שיש היה פעם אבן גיר. חום ולחץ בתוך האדמה שינו אותו.',
    'הציור "ליל כוכבים" של וינסנט ואן גוך, משנת 1889.',
    'ההדפס "הגל הגדול" של הוקוסאי מיפן, מלפני כמעט 200 שנה.',
    'הציור "חבצלות מים" של קלוד מונה, משנת 1906. מונה צייר את הבריכה הזאת שוב ושוב.',
    'צילום של טלסקופ החלל האבל. בעננים האלה של גז ואבק נולדים כוכבים.',
  ];
  static const studioIdeas = [
    '💃 לנשף תחת הכוכבים', '🌊 ליום בים', '🎤 להופעה על הבמה', '🌌 למסע בחלל', '🌸 לגינה באביב', '❄️ לארמון של קרח', '🎂 ליום הולדת', '⚡ לגיבורי על', //
  ];
  static const studioIdea = 'רעיון להיום';
  static const studioDice = 'הפתעה: עיצוב אקראי';
  static const studioAlbum = 'האלבום שלי';
  static const studioAlbumEmpty = 'כאן יופיעו התמונות מהסטודיו.';
  static const studioTreats = ['לק הקסם', 'קופסת האבנים', 'פינת הצילום'];
  static const studioTreatWhy = ['פותחים יחד את לק הקסם', 'פותחים יחד את קופסת האבנים', 'מדליקים יחד את פינת הצילום'];
  static const studioLocked = 'נפתח עם שאלה, ותמיד אפשר לקבל עזרה';
  static const studioTry = 'לפתוח';
  static const studioSolved = 'נפתח!';
  static const studioGotIt = 'הבנתי, פותחים!';
  static const studioGo = 'לעיצוב!';
  static const studioLater = 'אחר כך';
  static const studioShoot = 'לצלם';
  static const studioPaintFirst = 'קודם צובעים לפחות ציפורן אחת, ואז מצלמים.';
  static const studioWow = ['איזה עיצוב! ✨', 'ממש יצירת אמנות! 🎨', 'וואו! 💖', 'מגיע לזה שער של מגזין! 📸'];
  static const studioSaved = 'התמונה נשמרה באלבום';
  static const studioNotSaved = 'התמונה לא נשמרה הפעם. אפשר לצלם שוב.';
  static const studioAgain = 'עוד עיצוב';
  static const studioKeep = 'להמשיך לעצב';

  // The lab of the studio. All four things it makes take the same form of a colour's name.
  static const labTitle = 'מעבדת הקסם';
  static const labCardBody = 'לחשב, למדוד, לערבב צבעים, וליצור לק, ג׳ל, קצף ובושם';
  static const labOpen = 'להיכנס למעבדה';
  static const labFromStudio = 'למעבדה: לערבב לק חדש';
  static const labWhat = 'מה מכינים היום?';
  static const labKinds = ['לק', 'ג׳ל לציפורניים', 'קצף אמבטיה', 'בושם'];
  static const labPretend = 'זו מעבדת דמיון. בבית לא מערבבים חומרים בלי מבוגר.';
  static const labItems = ['דבש', 'חלב', 'נענע', 'ורד', 'לימון', 'קוקוס', 'לבנדר', 'וניל'];
  static const labItemsEnglish = ['honey', 'milk', 'mint', 'rose', 'lemon', 'coconut', 'lavender', 'vanilla'];
  static const labHow = 'מוזגים לכוס כמספר התשובה: בכפתורים, או בגרירה על הכוס';
  static const labHowEnglish = 'כל נגיעה בבקבוק היא טיפה אחת';
  static String labInGlass(int amount) => 'בכוס: $amount';
  static String labAdd(int amount) => amount > 0 ? '+$amount' : '−${-amount}';
  static const labEmpty = 'לרוקן';
  static const labCheck = 'לבדוק';
  static String labPoured(int amount, String? hint) => 'נמזגו $amount. ${hint ?? ''}';
  static String labMeans(int item) => '\u2066${labItemsEnglish[item]}\u2069 = ${labItems[item]}';
  static const labPigments = ['אדום', 'צהוב', 'כחול', 'לבן', 'שחור'];
  static const labFirst = '🎨 עכשיו בוחרים צבע ראשון';
  static const labSecond = '🎨 ומה מוסיפים לו? כל שני צבעים נותנים משהו אחר';
  static const labTop = '✨ מה מפזרים מלמעלה?';
  static const labToppings = ['נצנצים', 'לבבות', 'כוכבים', 'קשת', 'פנינים', 'אבק ירח'];
  static String labMixed(int first, int second, int color) =>
      first == second ? 'עוד ${labPigments[first]}: צבע חזק ומלא!' : '${labPigments[first]} + ${labPigments[second]} = ${colorNames[color]}!';
  static const labStir = '🥄 מערבבים במעגלים!';
  static const labStirButton = 'לערבב';
  static String labName(int kind, int color, int topping) => '${labKinds[kind]} ${colorNames[color]} עם ${labToppings[topping]}';
  static const labWow = ['נוצר משהו חדש! ✨', 'איזה ריח של קסם! 🌸', 'יצירה אחת ויחידה! 💖', 'ישר למדף של המעבדה! 🧪'];
  static const labNewColor = 'צבע חדש בספר הצבעים!';
  static const labTry = ['לצבוע ציפורניים', 'למרוח על הציפורניים', 'להפריח בועות', 'להתיז'];
  static const labGelDone = 'כל הציפורניים נוצצות! ✨';
  static const labTryHints = ['', 'מעבירים אצבע או עכבר על כל ציפורן, והג׳ל נמרח', 'נגיעה מפריחה בועה. נגיעה בבועה מפוצצת אותה', 'נוגעים איפה שרוצים ענן של בושם'];
  static const labMore = 'ליצור עוד משהו';
  static const labBack = 'חזרה למעבדה';
  static const labNotSaved = 'היצירה לא נשמרה הפעם, אבל אפשר לשחק איתה עכשיו.';
  static const labShelf = 'המדף שלי';
  static const labShelfEmpty = 'כאן יעמדו היצירות מהמעבדה.';
  static const labBook = 'ספר הצבעים';
  static const labUnknown = 'צבע שעוד לא נוצר';
  static const labGlass = 'כוס המדידה';
  static const labPot = 'הסיר';

  // Learning by playing, in the studio and in the arena.
  static const playSubjects = ['🔢 חשבון', '🔤 אנגלית'];
  static const playMore = ['🔢 לשחק בחשבון', '🔤 לשחק באנגלית'];
  // The adventure: run, jump, and hit the answer.
  static const questTitle = 'גיבורי הפורטל';
  static const questCardBody = 'לרוץ, לקפוץ, לחלץ את ניצוץ ולנצח את הענק. התשובות הן הכוח שלך, והן מחזירות לממלכה את האור';
  static const questOpen = 'לשחק!';
  static const questMap = 'לבחור נושא';
  static const questMapTitle = 'לאיזה עולם נכנסים?';
  static const questBosses = ['ענן הרעם', 'דרקון הקוצים', 'תמנון הדיו', 'העין מהחלל', 'מפלצת הקרמל', 'ענק הקרח'];
  static String questStory(String boss) => '$boss גנב את האור, והכול נהיה אפור. כל תשובה מחזירה קצת ממנו!';
  static String questTopic(String topic) => 'הכוח של העולם הזה: $topic';
  static const questGo = 'יוצאים לדרך!';
  static const questTeach = 'קודם דוגמה';
  static const questSide = ['לתפוס 15 בלובים', 'לאסוף 60 יהלומים', 'למצוא את הכוכב החבוי'];
  static const questRace = 'להגיע אל הענק לפני זיק';
  static const questFreeze = 'כשעומדים במקום ליד שאלה, גם העולם עומד. אפשר לחשוב בנחת.';
  static const questKeys = ['חצים: לרוץ\nרווח: לקפוץ', 'רווח פעמיים: גבוה!\nX: כוכב'];
  static const questTouch = ['החצים: לרוץ\nהכחול: לקפוץ', 'כחול פעמיים: גבוה!\nהזהוב: כוכב'];
  static const questAsk = ['התשובה בונה את הגשר', 'התשובה פותחת את הכלוב של ניצוץ', 'התשובה נותנת כוח-על', 'התשובה שוברת את המגן של הענק'];
  static const questHow = 'קפיצה כפולה לתוך התשובה, או נגיעה בה';
  static String questHowKeys(int many) => 'מקישים ${[for (var i = 1; i <= many; i++) i].join(', ')} במקלדת, או קופצים פעמיים לתוך התשובה';
  // A drawing of a question, once it was solved.
  static String pictureAnswer(String answer) => 'התשובה: $answer.';
  // What the light does when it comes back, one after another.
  static const lightBack = ['הצבעים מתחילים לחזור! 🎨', 'הפרחים פורחים שוב! 🌸', 'הפרפרים חזרו! 🦋', 'הציפורים חזרו! 🐦', 'יש קשת בשמיים! 🌈', 'כמעט כל הארץ מאירה! ☀️'];
  static String lightWon(int n) => n == 1 ? 'החזרת אור אחד לממלכה' : 'החזרת $n אורות לממלכה';
  static String lightBy(String topic) => 'בזכות מה שלמדת: $topic';
  static String lightBuilt(String thing) => 'נבנה עכשיו: $thing';
  static const kingdomTitle = 'הממלכה שלי';
  static String kingdomLights(int n) => n == 1 ? 'אור אחד כבר חזר' : '$n אורות כבר חזרו';
  static const kingdomDark = 'העמק מחכה לאור הראשון';
  static const kingdomKept = 'כל תשובה שמצאת בהרפתקה היא אור אחד. מה שנבנה כאן נשאר שלך.';
  static const kingdomThings = ['המדורה', 'הבית הראשון', 'הבוסתן', 'הגשר', 'טחנת הרוח', 'הבית הכחול', 'היער', 'המגדלור', 'הגלגל הענק', 'הכפר', 'הקשת', 'הארמון'];
  static String kingdomSeen(int lights, int built) => lights == 0 ? 'עמק חשוך בלילה. $kingdomDark.' : '${kingdomLights(lights)}. בעמק כבר עומדים: ${kingdomThings.take(built).join(', ')}.';
  // Those on the way who need help.
  static const errandGifts = ['הקרשים לגשר', 'המפתח של הכלוב', 'אש הכוח'];
  static const errandNames = ['פופי', 'ניני', 'קוקו'];
  static String errandThieves(int i) => 'חטפו לי את ${errandGifts[i]}!';
  static String errandChests(int i) => 'איפה החבאתי את ${errandGifts[i]}?';
  static const errandScroll = 'הרוח קרעה לי את המגילה!';
  static const errandSentence = 'הרוח פיזרה לי את המשפט!';
  static const errandThanks = 'תודה! איזו עזרה!';
  static const errandThievesHow = 'קופצים על הבלוב עם התשובה';
  static const errandChestsHow = 'קופצים ומכים מלמטה בתיבה עם התשובה';
  static const errandScrollHow = 'קופצים ותופסים את המספר החסר';
  static const errandSentenceHow = 'קופצים ואוספים את המילים לפי הסדר';
  static String errandFrom(int i) => 'משימה מ${errandNames[i]}';
  static String errandTry(String n) => 'עם \u2066$n\u2069 השורה לא יוצאת שווה. מה כן יתאים?';
  static const errandNew = 'משימה חדשה!';
  static String errandGot(int i) => '${errandGifts[i]} אצלך!';
  static const errandGoal = 'לעזור לפופי, לניני ולקוקו';
  static const errandBoss = 'החברים באו לעזור! 🛡';
  static const questHowStill = 'נוגעים בתשובה';
  static const questWaits = '⏸ העולם מחכה לך';
  static const questOpened = ['הגשר נבנה! 🌉', 'ניצוץ חופשי, ועוזר לך! ✨', 'כוח-על! ⚡'];
  static const questChase = 'הענק בא! לרוץ! 💨';
  static const questFirst = 'מקום ראשון! זיק עוד בדרך';
  static const questBoss = 'הנה הענק! 🛡';
  static const questStruck = 'המגן נשבר! עכשיו לתקוף! 💥';
  static const questShield = 'יש לו עוד מגן! 🛡';
  static const questBubble = 'בועה הצילה אותך. ממשיכים מכאן 🫧';
  // The gate where the answer is the length of the bridge.
  static const bridgeAsk = '🌉 אורך הגשר הוא התשובה';
  static const bridgeHow = 'נוגעים ב-✏️ וכותבים את האורך. אפשר גם לקפוץ לתוך הלבנים, ולשלוח ב-🌉';
  static const bridgeHowKeys = 'מקלידים את האורך במקלדת. אפשר גם לקפוץ לתוך הלבנים, ולשלוח ב-🌉';
  static const bridgeShort = 'קצר מדי, הגשר לא מגיע.';
  static const bridgeLong = 'ארוך מדי, הגשר עובר את הגדה.';
  static const bridgeFits = 'בדיוק! 🌉';
  // The gate where the answer is the angle of a cannon of light.
  static const cannonAsk = '🎯 מסובבים את תותח האור לזווית שבתשובה';
  static const cannonHow = 'נוגעים ב-✏️ וכותבים את הזווית. אפשר גם לקפוץ לתוך הלבנים, ולירות ב-🎯';
  static const cannonHowKeys = 'מקלידים את הזווית במקלדת. אפשר גם לקפוץ לתוך הלבנים, ולירות ב-🎯';
  static const cannonLow = 'הזווית קטנה מדי.';
  static const cannonHigh = 'הזווית גדולה מדי.';
  static const cannonFits = 'בדיוק! 🎯';
  // The gate where the answer is how full a tank of power is.
  static const tankAsk = '🔋 ממלאים את הטנק בדיוק לפי התשובה';
  static const partsAsk = '🔋 כותבים את השבר, והוא ממלא את הטנק';
  static const tankBlocks = ['אחורה', 'עוד חלק', 'עוד 5 חלקים', 'למלא חלק'];
  static const tankHow = 'נוגעים ב-✏️ וכותבים את המספר. אפשר גם לקפוץ לתוך הלבנים, ולשלוח ב-⚡';
  static const tankHowKeys = 'מקלידים את המספר במקלדת. אפשר גם לקפוץ לתוך הלבנים, ולשלוח ב-⚡';
  static const partsHow = 'נוגעים ב-✏️ וכותבים את השבר. אפשר גם לקפוץ לתוך הלבנים: לחלק, למלא, ולשלוח ב-⚡';
  static const partsHowKeys = 'מקלידים את השבר במקלדת. אפשר גם לקפוץ לתוך הלבנים: לחלק, למלא, ולשלוח ב-⚡';
  static const writeFraction = '✏️ לכתוב את השבר';
  static const writeNumber = '✏️ לכתוב את המספר';
  static const writeBridge = 'אורך הגשר';
  static const writeCannon = 'הזווית במעלות';
  static const writeTank = 'כמה ממלאים';
  static const writeSling = 'המרחק לזריקה';
  static const writePoint = 'נקודה עשרונית';
  static String writePlaces(int many) => many == 1 ? 'אחרי הנקודה כותבים ספרה אחת' : 'אחרי הנקודה כותבים עד $many ספרות';
  static String writeMost(int most) => 'התותח מסתובב עד $most מעלות';
  static const writeTop = 'כמה חלקים ממלאים';
  static const writeBottom = 'לכמה חלקים שווים מחלקים';
  static const writeEmpty = 'עוד לא נכתב';
  static const writeErase = 'מחיקה';
  static const writeNowBottom = 'עכשיו המספר שלמטה ⬇';
  static const writeNowTop = 'עכשיו המספר שלמעלה ⬆';
  static const writeSend = 'לשלוח ⚡';
  static const writeHelp = 'הסבר';
  static const writeClose = 'חזרה למשחק';
  static const tankLow = 'זה פחות ממה שצריך.';
  static const tankHigh = 'זה יותר ממה שצריך.';
  static const tankFits = 'בדיוק! ⚡';
  // The big one: a star is thrown as far as the answer, at the light that feeds its shield.
  static const slingAsk = '🌟 התשובה היא המרחק לזריקה';
  static const slingHow = 'נוגעים ב-✏️ וכותבים את המרחק. אפשר גם לקפוץ לתוך הלבנים, ולזרוק ב-🌟';
  static const slingHowKeys = 'מקלידים את המרחק במקלדת. אפשר גם לקפוץ לתוך הלבנים, ולזרוק ב-🌟';
  static const slingShort = 'קצר מדי, לפני המטרה.';
  static const slingLong = 'ארוך מדי, אחרי המטרה.';
  static const slingFits = 'בדיוק! 🌟';
  // No hearts left: a question fills them.
  static const reviveAsk = 'תשובה אחת ממלאת את כל הלבבות';
  static const reviveFull = 'הלבבות מלאים! ❤️';
  static const reviveGo = 'ממשיכים מכאן!';
  static const questStar = 'הכוכב החבוי! ⭐';
  static const questWin = 'ניצחון! 🎉';
  static const questWon = 'האור חזר לעולם הזה!';
  static String questScore(int score) => '$score נקודות';
  static const questRecord = 'שיא חדש!';
  static const questNext = 'לעולם הבא';
  static const questAgain = 'עוד סיבוב כאן';
  static const questDoor = 'חזרה';
  static const questPaused = 'הפסקה';
  static const questMore = 'אפשר ללחוץ על 💡 ולראות איך מחשבים.';
  static const questZoom = 'להגדיל את הציור';
  static const questResume = 'להמשיך';
  static const questRetry = 'הפורטל לא נפתח הפעם. מנסים שוב?';
  static const questLeft = 'שמאלה';
  static const questRight = 'ימינה';
  static const questJump = 'לקפוץ';
  static const questFire = 'לירות כוכב';
  static String questHearts(int n) => 'לבבות: $n';

  // The flight in the sky.
  static const skyTitle = 'רוכבי הרקיע';
  static const skyCardBody = 'לעוף על לוח, לפרוץ שערים לעולמות חדשים, ולבנות אי משלך בשמיים. בחשבון ובאנגלית, בכל נושא';
  static const skyOpen = 'להמריא!';
  /// Before the games that a sub-topic can be played in, each by its own name.
  static const topicGames = 'משחקים בנושא הזה:';
  static const skyMissions = 'לאן טסים היום?';
  static const skySurprise = 'משימת הפתעה';
  static const skyIsland = 'האי שלי';
  static const skyGarage = 'הלוח שלי';
  static const skyGarageTitle = 'על מה עפים?';
  static const skyGarageWhy = 'הכול פתוח. מחליפים מתי שרוצים.';
  static const skyBoardsTitle = 'הלוח';
  static const skyTrailsTitle = 'השובל';
  static const skyBoards = ['גלים', 'אבטיח', 'ענן', 'יהלום', 'קשת', 'חץ הלילה'];
  static const skyTrails = ['קשת', 'כוכבים', 'אש', 'בועות', 'לבבות', 'ברקים'];
  static const skyWordsMission = ['מילים מהלב של העולם שלי', 'עוד מילים מהעולם שלי', 'מילים מסביב לעולם שלי'];
  static const skyMore = 'עוד נושאים נבנים עכשיו, ויגיעו למפה.';
  static const skyHow = 'עפים אל השער של התשובה';
  static const skyOneGate = 'השער מואר! עפים פנימה';
  static const skyBuild = 'בונים משפט באנגלית: נוגעים במילים לפי הסדר, והשער נדלק';
  static const skyFirstWord = 'המשפט מתחיל במילה עם אות גדולה';
  static const skyLastWord = 'המילה עם הנקודה סוגרת את המשפט';
  static String skyNextWord(String after) => 'מה בא אחרי \u2066$after\u2069? המילה שמאירה היא הבאה';
  static const skyLock = '🔒 השער נעול. מזיזים את הציור, והוא נפתח';
  static const skyUnlocked = 'נפתח! אל השערים';
  static const skyPassLock = 'ישר אל השערים';
  static const skyFree = 'הדרך שלך: לאסוף כוכבים, וגם ללחוץ לסיבוב באוויר';
  static const skyCloud = 'השער הזה הפך לענן';
  static const skyGift = 'הגענו! מה בונים על האי?';
  static const skyGiftFull = 'האי מלא עד הקצה! אפשר להחזיר משהו לקופסה ולבנות חדש.';
  static const skyBuilt = 'זה עומד על האי, ויחכה לך שם';
  static const skyAgain = 'עוד טיסה';
  static const skyMap = 'למפת המשימות';
  static const skyGoIsland = 'לראות את האי';
  static const skyRetry = 'לא הצלחנו להמריא הפעם. מנסים שוב?';
  static const skyTryAgain = 'לנסות שוב';
  static const skyIslandEmpty = 'האי מחכה. אחרי כל טיסה בונים עליו משהו חדש.';
  static const skyIslandHow = 'נוגעים בדבר ומזיזים אותו לכל מקום';
  static const skyPutAway = 'להחזיר לקופסה';
  static const skyNotSaved = 'השינוי לא נשמר הפעם. ננסה שוב בשינוי הבא.';
  static const skyPieces = ['בית', 'טחנת רוח', 'מזרקה', 'קשת בענן', 'עץ עם נדנדה', 'מגדלור', 'אוהל', 'טירה', 'כדור פורח', 'גלגל ענק', 'רקטה', 'גינת פרחים', 'אגם עם ברווז', 'מצפה כוכבים', 'מדורה', 'קרוסלה', 'עץ קריסטל', 'פסל כוכב'];
  // Code Night: the line that is written is the laser.
  static const nightTitle = 'קוד לילה';
  static const nightCardBody = 'אופנוע רחף, עיר ניאון, ורחפנים על הזנב. כל משוואה שכותבים היא קרן לייזר. לכיתות ז׳ עד ט׳';
  static const nightOpen = 'להיכנס לעיר';
  static const nightDistrict = 'רובע הקווים';
  static const nightStory = 'המערכת השתלטה על העיר. נשאר אופנוע אחד שהיא לא שולטת בו: שלך.';
  static const nightRules = ['🏍️ רוכבים למעלה ולמטה, ועוברים בין המחסומים', '🎯 כשרחפנים ננעלים: ⚡ פריצה. העולם כמעט עוצר, וכותבים את קו הלייזר', '💥 קו אחד דרך כולם, וכולם מתפוצצים'];
  static const nightStill = 'בתוך פריצה שום דבר לא פוגע בך, ואין שעון.';
  static const nightGo = 'להניע!';
  static const nightHack = 'פריצה!';
  static const nightCalm = 'רק הפריצות, בלי הרכיבה';
  static const nightEcho = 'אקו';
  static const nightSays = [
    'השיפוע כבר נעול. צריך רק לבחור מאיזה גובה יורים.',
    'הגובה נעול. עכשיו מטים את הקרן.',
    'מכאן הקרן לא נראית מראש. מחשבים, ויורים.',
    'הם יורדים! ויש שם רחפן שלנו, הירוק. לא לפגוע בו.',
    'זה שומר הרובע. המגן שלו עשוי מקווים.',
    'הוא השתנה. עכשיו צריך קו מקביל.',
    'המגן האחרון!',
  ];
  static const nightArrive = 'רחפנים!';
  static const nightBoss = 'שומר הרובע';
  static const nightOpened = 'המגן נפל! לירות!';
  static const nightShut = 'עוד מגן!';
  static const nightHacked = ['בול!', 'כולם בקו אחד!', 'איזו קרן!'];
  static const nightNear = 'ממש צמוד!';
  static const nightDrive = 'טורבו! שום דבר לא עוצר אותך';
  static const nightFire = 'אש!';
  static const nightBack = 'חזרה לרכיבה';
  static const nightHelp = 'איך מוצאים את הקו?';
  static const nightSet = 'לכוון את הקרן כך';
  static const nightSlope = 'שיפוע';
  static const nightHeight = 'גובה';
  static const nightSlopeIs = 'כמה עולים בכל צעד ימינה';
  static const nightHeightIs = 'מאיפה הקרן יוצאת';
  static const nightUp = 'להגדיל';
  static const nightDown = 'להקטין';
  static String nightHud(int shield, int cells) => 'מגן: $shield. טורבו: $cells מתוך 3';
  static String hackHeight(String m) => 'השיפוע נעול על \u2066$m\u2069. מאיזה גובה הקרן יוצאת, כדי לעבור דרך שני הרחפנים?';
  static String hackSlope(int b) => 'הקרן יוצאת מגובה $b. איזה שיפוע מעביר אותה דרך שני הרחפנים?';
  static String hackBoth(int many) => many == 2 ? 'קו אחד דרך שני הרחפנים. מה השיפוע, ומאיזה גובה הוא יוצא?' : 'קו אחד דרך שלושת הרחפנים. מה השיפוע, ומאיזה גובה הוא יוצא?';
  static String hackParallel(String line, String point) => 'המגן נשבר רק מקו שמקביל לקו $line, ועובר דרך $point.';
  static const hackFriend = 'הקו עובר דרך הרחפן הירוק, והוא שלנו. צריך קו שעוקף אותו.';
  static const hackTooHigh = 'השיפוע מתאים! הקו רק גבוה מדי. מורידים את הגובה שממנו הוא יוצא.';
  static const hackTooLow = 'השיפוע מתאים! הקו רק נמוך מדי. מעלים את הגובה שממנו הוא יוצא.';
  static const hackNotParallel = 'לקווים מקבילים יש אותו שיפוע. השיפוע הוא המספר שכפול x.';
  static const hackGoesUp = 'כשהולכים ימינה הרחפנים עולים, אז השיפוע חיובי.';
  static const hackGoesDown = 'כשהולכים ימינה הרחפנים יורדים, אז השיפוע שלילי.';
  static const hackTooSteep = 'הגובה מתאים! הקו רק תלול מדי.';
  static const hackTooFlat = 'הגובה מתאים! הקו צריך להיות תלול יותר.';
  static const hackOneHit = 'פגעת באחד! עכשיו קו שעובר דרך כולם. המדרגות בציור מראות כמה עולים וכמה הולכים ימינה.';
  static const hackStairs = 'מתחילים מהשיפוע: המדרגות בציור מראות כמה עולים וכמה הולכים ימינה בין הרחפנים.';
  static String hackStepGiven(String m) => 'השיפוע הוא \u2066$m\u2069: על כל צעד אחד ימינה, הקו משתנה ב-\u2066$m\u2069.';
  static String hackStepFrom(int b, String p) => 'מהאופנוע, בנקודה \u2066(0, $b)\u2069, אל $p: כמה עולים, חלקי כמה הולכים ימינה. זה השיפוע.';
  static String hackStepRise(String a, String b) => 'מ-$a אל $b: כמה עולים? מספר שלילי אומר שיורדים.';
  static const hackStepRun = 'וכמה הולכים ימינה?';
  static const hackStepDivide = 'השיפוע: העלייה חלקי ההליכה ימינה.';
  static const hackStepParallel = 'לקווים מקבילים יש אותו שיפוע, אז לוקחים אותו מהמשוואה הנתונה.';
  static String hackBack(String p, int x, bool down, String each) =>
      'חוזרים מ-$p אל האופנוע, ב-\u2066x = 0\u2069. אלה $x צעדים שמאלה, ובכל צעד הקו ${down ? 'יורד' : 'עולה'} ב-$each. שם הגובה.';
  static const hackStepEnd = 'וזה הקו:';
  static const rebootTitle = 'האופנוע כבה. תשובה אחת מניעה אותו';
  static String rebootAsk(int x) => 'באיזה גובה הקו הזה, כאשר \u2066x = $x\u2069?';
  static String rebootForgot(int b) => 'זה רק הכפל. נשאר להוסיף $b.';
  static String rebootTimes(int m, int x) => 'קודם כופלים: $m כפול $x. אחר כך מוסיפים.';
  static const rebootFull = 'הוא חי! ⚡';
  static const rebootGo = 'ממשיכים מכאן!';
  static const nightWon = 'רובע הקווים חופשי!';
  static const nightPart = 'חלק חדש לאופנוע: תותח כפול';
  static const nightPartWhy = 'נבנה מהקווים שמצאת. הוא נשאר שלך, ומהנסיעה הבאה יורים בשתי קרניים.';
  static const nightPartOn = 'התותח הכפול כבר על האופנוע שלך';
  static const nightAgain = 'עוד נסיעה';
  static const nightOut = 'יציאה מהעיר';
  // The storm that flies off with a friend.
  static const stormFriends = ['שמשי', 'ניצן', 'גלי', 'כוכבי', 'טופי', 'פתיתי'];
  static String skyPieceName(int kind) => kind < skyPieces.length ? skyPieces[kind] : stormFriends[kind - skyPieces.length];
  static String stormBrief(String friend) => 'הסופה חטפה את $friend!';
  static String stormMission(int locks) => 'על הכלוב יש $locks מנעולים. כל תשובה שוברת אחד.';
  static const stormRules = ['🪨 אבן בדרך? זזים הצידה או קופצים', '⚡ פס מאיר? יוצאים ממנו, שם יכה הברק', '⭐ אוספים כוכבים, וזורקים אותם בסופה כשהיא נטענת'];
  static const stormStill = 'כשיש שאלה הסופה קופאת, ואפשר לחשוב בשקט.';
  static const stormGo = 'לרדוף אחריה!';
  static const stormCalm = 'טיסה רגועה, בלי סופה';
  static const stormNext = 'אל הסופה!';
  static const stormStones = 'אבנים! זזים או קופצים';
  static const stormLightning = 'לצאת מהפס המאיר!';
  static const stormFar = 'הסופה התרחקה! ממשיכים לרדוף';
  static const stormCharge = 'הסופה נטענת! לזרוק בה כוכבים!';
  static String stormNeed(int many) => many == 1 ? 'עוד כוכב אחד!' : 'עוד $many כוכבים!';
  static const stormAim = 'לטוס מתחתיה, ואז לזרוק';
  static const stormBurst = 'עצרת אותה! 💥';
  static const stormSlam = 'היא הכתה! ממשיכים';
  static const stormCaught = 'תפסנו אותה!';
  static const stormLock = 'מנעול נשבר! 🔓';
  static const stormRepair = 'הלוח נשבר! תשובה אחת מתקנת אותו';
  static String stormHud(int hearts, int stars, int broken, int locks) => '$hearts לבבות, $stars כוכבים לזריקה, נשברו $broken מתוך $locks מנעולים';
  static String stormFreed(String friend) => 'הצלת את $friend! 🎉';
  static String stormHome(String friend) => '$friend רוצה לגור על האי שלך';
  static const stormBring = 'אל האי!';
  static const playOther = 'נושא אחר';
  static const playExample = 'קודם דוגמה אחת ביחד, ואז משחקים';
  static const playWords = 'קודם מכירים את המילים, ואז משחקים';
  static const playStart = 'לשחק!';
  static const playGotIt = 'הבנתי, ממשיכים';
  static const playLater = 'קודם לעצב';
  static const playHelp = 'מה כתוב כאן?';
  static const playNext = 'הבא';
  static const playFinish = 'סיימנו!';
  static String playSetDone(String title) => '🎉 $title: כל הכבוד על הדרך!';
  static String playTurn(int turn, int turns) => 'שלב $turn מתוך $turns';
  static String playOpened(String treat) => 'נפתח: $treat! 🎁';
  static const arenaAnswer = 'בועטים אל התשובה';
  static const arenaAnswerHoop = 'זורקים לכיוון התשובה';
  static String arenaAnswerSign(String answer) => 'לשלוח את הכדור אל $answer';
  static const arenaNotThis = 'הנה רמז למעלה, ועוד כדור';
  static const studioCount = 'צובעים ציפורניים כמספר התשובה, בכל צבע';
  static const studioReady = 'מוכן! לבדוק';
  static const studioClear = 'לספור מחדש';
  static String studioCounted(int count, String? hint) => 'נצבעו $count. ${hint ?? ''}';

  // The arena.
  static const arenaTitle = 'זירת הקסם';
  static const arenaCardTitle = 'זירת הקסם פתוחה';
  static const arenaCardBody = 'לעצב חולצה וכדור, לשחק, ולאסוף קלפים';
  static const arenaOpen = 'לעלות למגרש';
  static const arenaTabs = ['חולצה', 'כדור', 'קסם', 'אצטדיון', 'קלף'];
  static const arenaHints = [
    'מעצבים חולצה. גם הקהל ביציע לובש את הצבעים!',
    'מחליקים אצבע מהכדור אל השער, או נוגעים בכוכב. החלקה בקשת מסובבת את הכדור',
    'בוחרים כדור קסם, ומשחקים איתו',
    '',
    'בוחרים מסגרת, ומדפיסים קלף לאוסף',
    'מחליקים אצבע מהכדור אל הסל, או נוגעים בסל. בכל סל נדלק כוכב',
  ];
  static const arenaShirtParts = ['צבע', 'צבע שני', 'דוגמה', 'מספר'];
  static const arenaBallParts = ['משחק', 'צבע', 'צבע שני'];
  static const arenaSports = ['כדורגל', 'כדורסל'];
  static String arenaColor(int number) => 'צבע $number';
  static String arenaAim(int number) => 'לבעוט אל כוכב $number';
  static const arenaHoop = 'לזרוק אל הסל';
  static const arenaMagics = ['כדור רגיל', 'אש', 'קרח', 'ברק', 'קשת', 'חלל', 'גביש', 'טווס', 'ליל כוכבים', 'הגל הגדול'];
  static const arenaMagicFacts = [
    '',
    'להבה היא גז חם שזוהר. החלק הכחול של להבת נר חם יותר מהחלק הצהוב.',
    'על קרח יש מעט חיכוך, ולכן דברים מחליקים עליו רחוק.',
    'קודם רואים את הברק ורק אחר כך שומעים את הרעם, כי האור מהיר הרבה יותר מהקול.',
    'קשת בענן נוצרת כשאור השמש עובר בטיפות מים ונפרד לצבעים.',
    'בחלל אין אוויר שמאט את הכדור. כדור שנזרק שם ממשיך וממשיך.',
    'גבישים נבנים שכבה על שכבה בסדר קבוע, ולכן יש להם צלעות ישרות.',
    'תצלום של נוצות טווס אמיתיות. הצבע שלהן משתנה לפי הכיוון שממנו מסתכלים.',
    'הציור "ליל כוכבים" של וינסנט ואן גוך, משנת 1889, על כדור.',
    'ההדפס "הגל הגדול" של הוקוסאי מיפן, על כדור.',
  ];
  static const arenaStadiums = ['אצטדיון בלילה', 'עיר בלילה', 'דיונות', 'שקיעה במדבר', 'הר געש', 'זוהר הקוטב', 'חלל', 'פריחת הדובדבן', 'ליל כוכבים'];
  static const arenaStadiumFacts = [
    'הקהל ביציע לובש את צבעי החולצה שעיצבת.',
    'תצלום של העיר סיאול בקוריאה. גובה המגדל המואר הוא יותר מ-550 מטר.',
    'תצלום של דיונות במדבר נמיב שבאפריקה. הרוח בונה אותן, גרגר אחרי גרגר.',
    'תצלום של דיונות בשעת שקיעה. אז האור עובר דרך יותר אוויר, ונשארים בו צבעים חמים.',
    'תצלום של הר הגעש אנטוקו בצ\'ילה. גם להר געש יכולה להיות פסגה מושלגת.',
    'תצלום של זוהר הקוטב. חלקיקים מהשמש פוגשים את האוויר הגבוה, והוא זוהר.',
    'צילום של טלסקופ החלל האבל. בעננים האלה של גז ואבק נולדים כוכבים.',
    'תצלום של פריחת הדובדבן ביפן. היא נמשכת רק שבוע או שבועיים.',
    'מגרש בתוך הציור "ליל כוכבים" של ואן גוך.',
  ];
  static const arenaFrames = ['מסגרת זהב', 'מסגרת כסף', 'מסגרת קשת', 'מסגרת אש'];
  static const arenaIdeas = [
    '🌀 לנסות כדור מסובב', '🎯 לכוון לפינה', '⭐ לפגוע בשלושה כוכבים', '🌙 משחק לילה', '🎂 חולצה ליום הולדת', '🌈 חולצה בצבעי הקשת', '🏜️ קבוצה מהמדבר', '🚀 קבוצה מהחלל', //
  ];
  static const arenaIdea = 'רעיון להיום';
  static const arenaGoals = ['גוווול! ⚽', 'איזו בעיטה! 🔥', 'בפנים! 🎉'];
  static const arenaBaskets = ['סל! 🏀', 'ישר לרשת! 🎉', 'איזו זריקה! 🔥'];
  static const arenaStar = 'בול בכוכב! ⭐';
  static const arenaTriple = 'שלישייה! ⭐⭐⭐';
  static const arenaSpin = '🌀 כדור מסובב! הסיבוב דוחף את האוויר לצד אחד, והאוויר דוחף את הכדור לצד השני.';
  static const arenaMissed = ['כמעט! הנה עוד כדור', 'עוד כדור בדרך!'];
  static const arenaRim = 'נגע בטבעת! עוד כדור';
  static const arenaTreats = ['כדורי הקסם', 'האצטדיונים', 'מכונת הקלפים'];
  static const arenaTreatWhy = ['פותחים יחד את כדורי הקסם', 'פותחים יחד את האצטדיונים', 'מפעילים יחד את מכונת הקלפים'];
  static const arenaPrint = 'להדפיס קלף';
  static const arenaWow = ['איזה קלף! ✨', 'קלף נדיר! 🌟', 'וואו! 🏆', 'קלף לאוסף! 🔥'];
  static const arenaSaved = 'הקלף נשמר באוסף';
  static const arenaNotSaved = 'הקלף לא נשמר הפעם. אפשר להדפיס שוב.';
  static const arenaAgain = 'עוד עיצוב';
  static const arenaPlay = 'לחזור למגרש';
  static const arenaAlbum = 'אוסף הקלפים שלי';
  static const arenaAlbumEmpty = 'כאן יופיעו הקלפים מהזירה.';
  static String arenaCard(int number) => 'קלף עם חולצה מספר $number';

  static const shopHow = 'איך מחשבים את זה?';
  static String shopPaid(int shekels) => 'נכנסו לקופה $shekels שקלים!';
  static const shopHelped = 'עוד בעיה של החנות נפתרה!';
  static const shopNext = 'הבא בתור';
  static const shopClose = 'לסגור את החנות להיום';
  static const shopDayEnd = 'היום בחנות נגמר!';
  static const shopDayFull = 'כולם קיבלו מה שביקשו 🛍️';
  static String shopDayTill(int shekels) => 'היום נכנסו לקופה $shekels שקלים 🪙';
  static String shopDayHappy(int customers) => '$customers יצאו מהחנות מרוצים 💖';
  static const shopAgain = 'עוד יום בחנות';
  // Choosing what a day in the shop is about.
  static const shopTopicsTitle = 'מה היום בחנות?';
  static const shopMixed = 'יום מעורב';
  static const shopMixedBody = 'לקוחות עם כל מיני בקשות, ולפעמים הפתעה';
  static const shopTopicsPick = 'או יום על נושא אחד';
  static String shopTopicsGrade(String grade) => 'הנושאים לפי $grade';
  static const shopWritten = 'כך כותבים את זה בכיתה';
  static const gradeChange = 'לשנות כיתה';
  static const gradeTitle = 'הכיתה שלי';
  static const gradeWhy = 'לפי הכיתה נבחרים הנושאים והשאלות בחנות. אפשר לשנות בכל רגע.';
  static const gradeLetters = {3: 'ג', 4: 'ד', 5: 'ה', 6: 'ו', 7: 'ז', 8: 'ח', 9: 'ט'};

  static const shopLetters = 'מה האותיות אומרות';

  // Stories to act out: the things first, and then the numbers.
  static const storyTitle = 'רואים את הסיפור';
  static const storyShow = 'להראות לי את הסיפור';
  static const storyNext = 'הלאה';
  static const storyAgain = 'מהתחלה';
  static const storySkip = 'אפשר לענות כבר עכשיו';
  static const storyWatch = 'מסתכלים...';
  static const storyWatchCount = 'סופרים...';
  static String storyFill(int each) => 'נוגעים, עד שיש $each בכל קבוצה.';
  static String storyTake(int count) => 'נוגעים ב-$count, והם עוברים לסל.';
  static const storyMoved = 'יופי! ככה זה נראה.';
  static const storyCountGroups = 'נוגעים בכל קבוצה וסופרים.';
  static const storyCountLeft = 'נוגעים במה שנשאר וסופרים.';
  static const storyCounted = 'ספרנו הכול. כמה יצא?';
  static String storyGroupsOf(int groups, int each) => '$groups קבוצות של $each';
  static String storyMinus(int start, int taken) => '$start פחות $taken';
  static String storyHolder(int which, int inside) => 'קבוצה $which. יש בה $inside';
  static String storyShelf(int left) => 'על המדף: $left';
  static String storyBasket(int taken) => 'בסל: $taken';

  // The learner's team: the second place to run, beside the shop. No sport is named, and nobody loses.
  static const teamTitle = 'הקבוצה שלי';
  static const teamCardBody = 'האימון מתחיל. מי שמנהל את הקבוצה יודע לחשב נקודות, זוויות ומגרשים.';
  static const teamOpen = 'למגרש!';
  static const teamLoading = 'מדליקים את האורות במגרש...';
  static const teamTopicsTitle = 'מה היום בקבוצה?';
  static const teamMixedBody = 'כל מיני שאלות מהמגרש, ובסוף בעיטה מסכמת';
  static String teamFromStaff(String? name) => name == null ? 'מהצוות של הקבוצה' : '$name, מהצוות של הקבוצה';
  static const teamShot = 'הבעיטה המסכמת';
  static const teamHelped = 'הכדור בפנים, והיציע מתמלא!';
  static const teamNext = 'מי הבא?';
  static const teamClose = 'לסיים את היום במגרש';
  static const teamDayEnd = 'היום במגרש נגמר!';
  static const teamDayFull = 'היציע מלא 🏟️';
  static String teamDayHappy(int people) => '$people קיבלו עזרה היום 💚';
  static const teamAgain = 'עוד יום במגרש';
  static String teamQueue(int at, int of) => 'שאלה $at מתוך $of';
  static String shotTurn(int angle) => 'מסובבים את הבעיטה עד $angle° מהצד הימני של הקו.';
  static const shotAsk = 'הזווית מימין מוכנה. ומה הזווית משמאל?';
  static const shotDone = 'איזו בעיטה!';
  static const shotLeft = 'לסובב שמאלה';
  static const shotRight = 'לסובב ימינה';
  static const shotShowLine = 'קו ישר הוא חצי סיבוב: 180°.';
  static String shotShowTurn(int angle) => 'הבעיטה מחלקת אותו לשתי זוויות. מימין: $angle°.';
  static const shotShowLeft = 'משמאל נשאר מה שחסר עד 180°.';

  // The last order of the day: wrapping a gift.
  static const shopGift = 'ההזמנה האחרונה להיום: מתנה';
  static const shopWrapped = 'המתנה ארוזה!';
  static const giftDragLid = 'גוררים את הנייר עד שכל המכסה מכוסה.';
  static const giftDragBox = 'הקופסה פרוסה. גוררים את הנייר מעל כל הצדדים.';
  static const giftAskSquares = 'הכול מכוסה. כמה ריבועים ביחד?';
  static const giftAskArea = 'הכול מכוסה. כמה סמ"ר של נייר ביחד?';
  static const giftDone = 'איזו עטיפה יפה!';
  static const giftMoreRow = 'עוד שורה';
  static const giftMoreSide = 'עוד צד';
  static const giftShow = 'להראות לי';
  static String giftLength(int n) => '$n ס"מ';
  static String giftCovered(int rows, int cols) => 'שורות מכוסות: $rows, ריבועים בכל שורה: $cols';
  static String giftShowRow(int cols) => 'מכסים שורה אחת. ריבועים בשורה: $cols.';
  static String giftShowRows(int rows) => 'ממשיכים שורה אחר שורה. מספר השורות: $rows.';
  static const giftShowTimes = 'כל השורות שוות, אז כופלים: שורות כפול ריבועים בשורה.';
  static const giftShowPair = 'מכסים צד אחד, ואת הצד שמולו. שניהם שווים.';
  static const giftShowSides = 'יש 3 זוגות כאלה. בכל צד כופלים את שני האורכים.';
  static const giftShowAdd = 'מחברים את השטחים של כל 6 הצדדים.';

  // Arranging the shop. The things are only pictures here, so no word has to agree with one.
  static const shopArrange = 'לסדר את החנות';
  static const shopArrangeHow = 'בוחרים משהו, ואז בוחרים לו מקום בחנות. תמיד אפשר לשנות.';
  static const shopArrangeDone = 'חזרה לחנות';
  static const shopSpots = {
    'window': 'בחלון',
    'door': 'מעל הדלת',
    'shelf': 'על המדף',
    'counter': 'על הדלפק',
    'cupboard': 'בארון',
  };
  static String shopSpotFull(String spot) => '$spot (מלא)';
  static String shopWhere(String thing) => 'איפה לשים? $thing';
  static const shopAllFull = 'החנות מלאה, אז החדש מחכה בארון. אפשר לפנות לו מקום בסידור החנות.';
  static const shopVip = 'ביקור מיוחד';
  static String shopParty(int part, int of) => 'המסיבה: חלק $part מתוך $of';
  static const shopDelivery = 'המשלוח';
  static const shopPartyPacked = 'הכול ארוז. איזו מסיבה זו תהיה! 🎉';
  static const shopUnpacked = 'הארגז ריק והמדפים מלאים!';
  static String shopQueue(int at, int of) => 'לקוח $at מתוך $of';

  // The steps of the method, to tick while working.
  static const checklistTitle = 'הדרך, צעד אחר צעד';
  static const checklistAllDone = 'כל הצעדים סומנו. עכשיו כותבים את התשובה.';

  // Spaced review: something learned before comes back after a day, three days, a week, and longer.
  static const reviewTitle = 'זוכרים?';
  static const reviewWhy = 'דברים שכבר הלכו טוב. שתי שאלות על כל אחד עוזרות שהם יישארו בזיכרון.';
  static const toolCounters = 'מונים';
  static const toolLine = 'ציר';
  static const toolBar = 'שברים';
  static const toolClear = 'לנקות';
  static const toolCountersHint = 'לוחצים על משבצת כדי לשים מונה או להוריד אותו. מסגרת מלאה היא עשר.';
  static String toolCount(int count, int tens, int ones) => '$count: $tens עשרות ו-$ones אחדות';
  static const toolLineHint = 'קופצים ימינה כדי להוסיף ושמאלה כדי להחסיר. כל קפיצה נשארת מצוירת.';
  static String toolLineAt(int at) => 'עכשיו על $at';
  static const toolBarHint = 'בוחרים לכמה חלקים שווים לחתוך, ולוחצים על חלקים כדי לצבוע אותם.';
  static String toolBarParts(int parts) => 'חתוך ל-$parts חלקים';

  // Finding the way: the map of the topics, and the trail at the top of every page.
  static const mapTitle = 'מפת הנושאים';
  static const mapOpen = 'למפה';
  static const trailLabel = 'איפה אני';

  static const readAloudNoHebrew =
      'בדפדפן הזה אין קול שקורא עברית, ולכן ההקראה בעברית לא פועלת. בדפדפן Edge יש קולות בעברית, ושם היא תעבוד.';

  // Reading a question aloud.
  static const readAloud = 'להקריא';
  static const writeWords = 'נוגעים במילים לפי הסדר. יש גם מילים מיותרות.';
  static const writeLetters = 'נוגעים באותיות לפי הסדר.';
  static const writeClear = 'מההתחלה';
  static const listenPlay = 'להקשיב';
  static const listenAgain = 'להקשיב שוב';
  static const listenSlow = 'לאט יותר';
  static const listenShowWords = 'לראות את המילים';
  static const listenHideWords = 'להסתיר את המילים';
  static const listenNoVoice = 'במכשיר הזה אין קול שמדבר אנגלית, ולכן המילים כתובות כאן.';
  static const readAloudStop = 'להפסיק';

  // The explanation of a step. Every number is passed in by code.
  static const explainOpen = 'להראות לי איך';
  static const explainMore = 'עוד צעד';
  static const explainGotIt = 'הבנתי, רוצה לנסות';
  static const explainMoveOn = 'להמשיך הלאה';
  static String explainSmall(int total, int partsA, String a, int partsB, String b) =>
      'בכלי הקטן יש $total חלקים: $partsA $a ו-$partsB $b.';
  static String explainTimes(int slots, int times, int small) =>
      'הכלי הגדול הוא $slots חלקים. זה בדיוק $times פעמים הכלי הקטן.';
  static String explainIngredient(String name, int times, int small, int big) =>
      'אז גם $name: $times פעמים $small, כלומר $big חלקים.';
  static String explainResult(int partsA, String a, int partsB, String b) =>
      '$partsA $a ו-$partsB $b. אותו חלק מהשלם, ולכן אותו צבע בדיוק.';
  static const lessonRestart = 'מההתחלה';
  static String lessonsAskInterest(String name) => 'מה $name הכי אוהב/ת?';
  static const lessonsAskInterestWhy = 'השיעור ייבנה מהעולם הזה: הסיפור, הצבעים ומי שמבקש עזרה.';
  static const lessonsInterestHint = 'למשל: לק ג\'ל וציפורניים, כדורגל, אפייה';
  static const lessonsSaveInterest = 'לשמור ולפתוח את השיעור';
  static const lessonLookAtBoth ='הנה שניהם זה ליד זה. אפשר לבחור שוב.';
  static const lessonParts = 'חלקים';

  // Crisis
  static const crisisButton = 'עזרה דחופה';
  static const crisisTitle = 'עזרה דחופה';
  static const crisisIntro =
      'אם יש סכנה מיידית לך או לילד/ה, התקשרו עכשיו. האפליקציה אינה מטפלת במצבי חירום.';
  static const crisisAlsoContact = 'כדאי לפנות בהקדם גם לרופא/ת הילדים, לפסיכולוג/ית או לקופת החולים.';
  static const call = 'חיוג';
  static const crisisOpenScreen = 'למסך העזרה הדחופה';

  // The mission of the bridge that collapsed. Pip speaks English, and what to do is also said in Hebrew.
  static const bridgeTitle = 'הגשר שנפל';
  static const bridgeCardBody = 'קוקו בצד השני, והגשר לא מגיע. בודקים מה קרה, חותכים קרשים ומתקנים. שברים ואנגלית, בלי שעון ובלי אויבים';
  static const bridgeOpen = 'לתקן את הגשר';
  static const bridgePip = 'פיפ הבנאי';
  static const bridgeListen = 'לשמוע את פיפ';
  static const bridgeInHebrew = 'בעברית';
  static const bridgeWordHow = 'אפשר לגעת במילה עם קו מתחתיה';
  static const bridgeCross = 'לעבור על הגשר';
  static const bridgeGuess = {4: 'רבע ארוך יותר', 2: 'שמינית ארוכה יותר'};
  static String bridgeGuessed(int part) => 'התשובה שלך: ${bridgeGuess[part]}. עכשיו חותכים ורואים.';
  static const bridgeBack = 'בחזרה לגשר';
  static const bridgeAgain = 'לתקן שוב, בדרך אחרת';
  static const bridgeHelp = 'רמז';
  static String bridgeHelpAt(int i, int of) => 'רמז $i מתוך $of';
  static String bridgeSawInto(int n) => 'לחתוך ל־$n חלקים שווים';
  static const bridgeParts = {16: 'קרש שלם', 8: 'חצי', 4: 'רבע', 2: 'שמינית', 1: 'חלק אחד מתוך 16'};
  static const bridgeColors = {8: 'חצי, אדום', 4: 'רבע, כחול', 2: 'שמינית, ירוק'};
  static const bridgeOtherWays = 'גם כך אפשר למלא רבע. נוגעים ורואים על הגשר:';

  static const bridgeClue = 'הגשר לממלכה נפל, וקוקו בצד השני. פיפ כתב באנגלית איזה חלק של הגשר הוא כל קרש.';
  static const bridgeClueLong = 'הקרש ארוך מהמקום הזה. אפשר לקרוא שוב מה כתוב עליו.';
  static const bridgeClueShort = 'הקרש קצר מהמקום הזה. אפשר לקרוא שוב מה כתוב עליו.';
  static const bridgeTell = 'העץ החדש מתאים בדיוק. עכשיו פיפ בונה, והוא עושה רק מה שאומרים לו באנגלית.';
  static const bridgeTellOn = 'פיפ עשה בדיוק מה ששמע: on פירושו על. העץ מונח למעלה, והרווח נשאר פתוח.';
  static const bridgeTellUnder = 'פיפ עשה בדיוק מה ששמע: under פירושו מתחת. העץ צף במים, והרווח נשאר פתוח.';
  static const bridgeTellNext = 'פיפ עשה בדיוק מה ששמע: העץ ליד הקרש האדום, על הגדה. הרווח נמצא ליד קרש אחר.';
  static const bridgeTellFixed = 'הקרש הזה כבר בגשר, והוא נשאר. מה שצריך להניח הוא העץ החדש.';
  static const bridgeTellUnclear = 'פיפ צריך לשמוע שלושה דברים לפי הסדר: מה לעשות, עם מה, ואיפה.';
  static const bridgeRun = 'העיגול מראה איזה חלק מהגשר כבר מאחור.';
  static const bridgeSend = 'לומר לפיפ';
  static const bridgeGive = 'לתת לפיפ לבנות';
  static const bridgeKept = 'הגשר עומד עכשיו בממלכה, והוא נשאר שם:';
  static const bridgeThing = 'הגשר של קוקו';
  static const bridgeTiedUp = {8: 'קרש אדום', 4: 'קרש כחול', 2: 'קרש ירוק'};
  static const bridgePlace = 'מקום על הגשר';

  /// The words that Pip can be told: English, and Hebrew.
  static const bridgeTiles = {
    'put': ('Put', 'להניח'),
    'new': ('the new wood', 'את העץ החדש'),
    'next': ('next to', 'ליד'),
    'on': ('on', 'על'),
    'under': ('under', 'מתחת ל'),
    'blue': ('the blue plank', 'הקרש הכחול'),
    'red': ('the red plank', 'הקרש האדום'),
  };

  static const bridgeFell = 'הקרשים מונחים בדיוק כמו בפתק. עכשיו רואים אם הגשר מגיע עד קוקו.';
  static const bridgeNoReach = 'הקרשים לא מגיעים לצד השני. פיפ היה צריך רבע, ולקח שמינית, כי 8 גדול מ־4.';
  static const bridgeCut = 'שני הקרשים ארוכים כמו הגשר. הכחול נחתך ל־4 חלקים שווים, והירוק ל־8.';
  static const bridgeBeside = 'החלקים יורדים למטה, זה מתחת לזה, וכך אפשר להשוות ביניהם.';
  static const bridgeWhich = 'פיפ צריך את החלק הארוך.';
  static const bridgeShorter = 'הירוק מכסה רק חצי מהכחול. פיפ צריך את החלק הארוך.';
  static const bridgeLearned = 'כשחותכים ליותר חלקים, כל חלק קטן יותר. לכן שמינית קטנה מרבע, אף על פי ש־8 גדול מ־4.';
  static const bridgeTake = 'פיפ אומר באנגלית מה צבע הקרש. נגיעה במילה מראה מה היא אומרת.';
  static const bridgeStays = 'הקרש הזה מתאים, והוא נשאר. אפשר לגעת במילה green ולראות איזה קרש פיפ מבקש.';
  static const bridgeRepair = 'חסר בגשר רבע. כל חלק שעל השולחן ארוך בדיוק כמו אותו חלק בגשר.';
  static const bridgeMore = 'החלק מונח, ועדיין יש רווח. אפשר להוסיף חלק. נגיעה בקרש החדש מורידה אותו.';
  static const bridgeStill = 'פיפ עצר: עדיין יש רווח. אפשר להוסיף חלק מהשולחן.';
  static const bridgeTooLong = 'הקרש ארוך מהרווח: החלק המסומן עולה על הגדה. אפשר לחתוך לחלקים קטנים יותר.';
  static const bridgeFull = 'החלקים ממלאים את הרווח בדיוק.';
  static const bridgeCrossed = 'הגשר מגיע לצד השני, ושם קוקו!';

  /// The one thing to do now, over the picture. It never gives away what is asked.
  static const bridgeDo = {
    'clue': 'קוראים את הפתק, ונוגעים בקרש',
    'clue-held': 'נוגעים במקום של הקרש הזה על הגשר',
    'clue-long': 'הקרש ארוך מדי. נוגעים במקום אחר',
    'clue-short': 'הקרש קצר מדי. נוגעים במקום אחר',
    'tell': 'בונים לפיפ משפט: נוגעים במילים',
    'tell-again': 'מחליפים מילה, ואומרים לפיפ שוב',
    'cross': 'נוגעים בקרש הבא ורצים אליו',
    'fell': 'נוגעים בפיפ, והוא מנסה לעבור על הגשר',
    'short': 'הגשר קצר מדי! מה ארוך יותר?',
    'cut': 'נוגעים בכל קרש כדי לחתוך אותו',
    'cut-2': 'עכשיו נוגעים בקרש הירוק',
    'cut-4': 'עכשיו נוגעים בקרש הכחול',
    'beside': 'נוגעים בחלק אחד כחול ובחלק אחד ירוק',
    'beside-2': 'עכשיו נוגעים בחלק ירוק',
    'beside-4': 'עכשיו נוגעים בחלק כחול',
    'which': 'איזה חלק ארוך יותר? נוגעים בו',
    'learned': 'פיפ הבין! חוזרים לתקן את הגשר',
    'take': 'נוגעים בקרש שפיפ מבקש להוריד',
    'saw': 'בוחרים לכמה חלקים לחתוך את הקרש',
    'repair': 'נוגעים בחלק, והוא עובר לרווח בגשר',
    'long': 'הקרש ארוך מדי. בוחרים מספר אחר',
    'full': 'הרווח מלא! נותנים לפיפ לבנות',
    'full-told': 'הרווח מלא! אפשר לעבור',
    'crossed': 'הגשר תוקן!',
  };

  /// One step at a time, and the last one says what to do.
  static const bridgeHints = {
    'clue': [
      'על הגשר מסומנים שלושה מקומות: חצי, רבע ושמינית.',
      'נוגעים במילים one half, one quarter, one eighth בפתק, ורואים איזה חלק הן.',
      'red הוא אדום, ו־one half הוא חצי: הקרש האדום שייך למקום הארוך ביותר.',
    ],
    'tell': [
      'עכשיו כתוב בעברית מתחת לכל מילה.',
      'קודם מה לעשות: Put. אחר כך עם מה, ואז איפה.',
      'הרווח נמצא ליד הקרש הכחול. אומרים:\nPut the new wood next to the blue plank',
    ],
    'cross': ['נוגעים בקרש שהיד מראה.'],
    'fell': ['נוגעים בפיפ או בכפתור, ורואים עד איפה הוא מגיע.'],
    'short': ['רבע הוא חלק אחד מתוך 4 חלקים שווים. שמינית היא חלק אחד מתוך 8.', 'אפשר לבחור מה שנראה לך. מיד חותכים שני קרשים ורואים.'],
    'cut': ['הקווים הלבנים מראים איפה הקרש ייחתך.', 'נוגעים בקרש הכחול, ואחריו בקרש הירוק.'],
    'beside': ['כל חלק כחול הוא רבע מהקרש, וכל חלק ירוק הוא שמינית.', 'נוגעים באחד מהחלקים הכחולים, ואחריו באחד מהירוקים. הם יורדים למטה.'],
    'which': ['שני החלקים מתחילים באותו מקום. מסתכלים איפה כל אחד מהם נגמר.', 'הכחול נגמר רחוק יותר. נוגעים בו.'],
    'learned': ['אם מחלקים עוגה ל־8 ילדים במקום ל־4, כל ילד מקבל פחות.'],
    'take': ['פיפ אמר green. נוגעים במילה ורואים מה היא אומרת.', 'green הוא ירוק. נוגעים בקרש הירוק.'],
    'repair': [
      'סופרים כמה רווחים כאלה ממלאים את כל הגשר.',
      'ארבעה רווחים ממלאים אותו. לכן הרווח הוא רבע מהגשר. בחיתוך ל־4, כל חלק הוא רבע.',
      'אפשר לחתוך ל־4 ולהניח חלק אחד. ואפשר לחתוך ל־8 ולהניח שני חלקים.',
    ],
    'full': ['נוגעים בכפתור וממשיכים.'],
    'crossed': ['שתי שמיניות הן רבע: 4 חלקים של הגשר, וכל אחד מהם נחתך לשניים.'],
  };

  /// The hints when a part of the gap is already filled, by the sixteenths that are left.
  static List<String> bridgeRest(int left) => [
        'משווים את הרווח שנשאר לחלקים שעל השולחן, ומחפשים חלק באותו אורך או קצר ממנו.',
        switch (left) {
          1 => 'בחיתוך ל־16, כל חלק ארוך בדיוק כמו הרווח שנשאר.',
          2 => 'נשארה שמינית. היא חלק אחד בחיתוך ל־8, או שני חלקים בחיתוך ל־16.',
          _ => 'נשארו שלושה חלקים מתוך 16. אפשר שמינית ועוד חלק אחד מתוך 16.',
        },
      ];

  /// What Pip says, and the same in Hebrew. A word in brackets can be touched for its picture, its sound and its Hebrew.
  static const bridgeSays = {
    'clue': ('The [red] [plank] is [one half] of the bridge. The [blue] [plank] is [one quarter]. The [green] [plank] is [one eighth].', 'הקרש האדום הוא חצי מהגשר. הקרש הכחול הוא רבע. הקרש הירוק הוא שמינית.'),
    'fell': ('The [bridge] is ready. Let\'s [cross] it!', 'הגשר מוכן. בואו נעבור עליו!'),
    'short': ('I [needed] [one quarter]. I [took] [one eighth], [because] 8 is [bigger] than 4.', 'הייתי צריך רבע. לקחתי שמינית, כי 8 גדול מ־4.'),
    'cut': ('[Cut] the [blue] [plank] into 4 [parts]. [Cut] the [green] [plank] into 8 [parts].', 'לחתוך את הקרש הכחול ל־4 חלקים. לחתוך את הקרש הירוק ל־8 חלקים.'),
    'beside': ('Put one [blue] part [next to] one [green] part.', 'להניח חלק כחול אחד ליד חלק ירוק אחד.'),
    'which': ('Which part is [longer]?', 'איזה חלק ארוך יותר?'),
    'shorter': ('This part is [shorter].', 'החלק הזה קצר יותר.'),
    'learned': ('Now I see! More [parts] means [smaller] [parts].', 'עכשיו הבנתי! יותר חלקים פירושם חלקים קטנים יותר.'),
    'take': ('Please [take away] the [green] [plank].', 'בבקשה להוריד את הקרש הירוק.'),
    'stays': ('This [plank] is good. Please [take away] the [green] [plank].', 'הקרש הזה טוב. בבקשה להוריד את הקרש הירוק.'),
    'repair': ('The [gap] is [one quarter]. [Cut] the wood and [fill] the [gap].', 'הרווח הוא רבע. לחתוך את העץ ולמלא את הרווח.'),
    'more': ('There is still a [gap].', 'עדיין יש רווח.'),
    'long': ('This [plank] is too [long].', 'הקרש הזה ארוך מדי.'),
    'full': ('The [gap] is [full]. It is just right!', 'הרווח מלא. זה בדיוק מתאים!'),
    'tell': ('I have the [new] wood. Where do I [put] it?', 'העץ החדש אצלי. איפה להניח אותו?'),
    'tell-on': ('I [put] it [on] the plank. There is still a [gap].', 'הנחתי אותו על הקרש. עדיין יש רווח.'),
    'tell-under': ('I [put] it [under] the plank. It is in the water!', 'הנחתי אותו מתחת לקרש. הוא במים!'),
    'tell-next': ('I [put] it [next to] the [red] plank. There is still a [gap].', 'הנחתי אותו ליד הקרש האדום. עדיין יש רווח.'),
    'tell-fixed': ('That [plank] stays. I have the [new] one.', 'הקרש ההוא נשאר. אצלי החדש.'),
    'tell-unclear': ('Sorry, I don\'t understand. What do I [put], and where?', 'סליחה, לא הבנתי. מה להניח, ואיפה?'),
    'cross': ('The [bridge] is strong now. [Run] to Koko!', 'הגשר חזק עכשיו. לרוץ אל קוקו!'),
    'crossed': ('Thank you! Now we can [cross] the [bridge].', 'תודה! עכשיו אפשר לעבור על הגשר.'),
  };

  /// The Hebrew of each English word, and its picture. A picture that is a number is that part of a plank.
  static const bridgeWords = <String, (String, Object)>{
    'bridge': ('גשר', '🌉'),
    'cross': ('לעבור לצד השני', '🚶'),
    'needed': ('הייתי צריך', '🤲'),
    'took': ('לקחתי', '✊'),
    'red': ('אדום', '🔴'),
    'one half': ('חצי: חלק אחד מתוך 2 חלקים שווים', 8),
    'new': ('חדש', '✨'),
    'put': ('להניח, לשים', '🫳'),
    'on': ('על', '🔛'),
    'under': ('מתחת', '⬇️'),
    'run': ('לרוץ', '🏃'),
    'one quarter': ('רבע: חלק אחד מתוך 4 חלקים שווים', 4),
    'one eighth': ('שמינית: חלק אחד מתוך 8 חלקים שווים', 2),
    'because': ('כי', '💬'),
    'bigger': ('גדול יותר', '🐘'),
    'smaller': ('קטן יותר', '🐭'),
    'cut': ('לחתוך', '✂️'),
    'plank': ('קרש', '🪵'),
    'parts': ('חלקים', '🍕'),
    'blue': ('כחול', '🔵'),
    'green': ('ירוק', '🟢'),
    'next to': ('ליד', '👫'),
    'longer': ('ארוך יותר', '🦒'),
    'shorter': ('קצר יותר', '🐛'),
    'long': ('ארוך', '🦒'),
    'take away': ('להוריד, להרחיק', '👋'),
    'gap': ('רווח, מקום ריק', '🕳️'),
    'fill': ('למלא', '🧩'),
    'full': ('מלא', '🥛'),
  };
}
