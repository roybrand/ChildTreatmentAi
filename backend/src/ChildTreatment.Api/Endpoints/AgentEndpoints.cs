using ChildTreatment.Api.Data;
using ChildTreatment.Api.Learning;
using ChildTreatment.Api.Onboarding;
using ChildTreatment.Api.Planning;
using Microsoft.EntityFrameworkCore;

namespace ChildTreatment.Api.Endpoints;

public sealed record InterviewMessageResponse(
    Guid Id, CoachingRole Role, CoachingMessageKind Kind, string Text, DateTimeOffset CreatedAt);
public sealed record InterviewResponse(string Opening, bool Complete, IEnumerable<InterviewMessageResponse> Messages);
public sealed record SendInterviewMessageRequest(string Text);
public sealed record UpdateProfileItemRequest(ProfileItemStatus Status, string? Text);
public sealed record LessonProgressRequest(int Step, bool Completed);
public sealed record PracticeAnswer(string? QuestionId, string? Answer);
public sealed record PracticeOutcome(bool GotIt);
public sealed record PlaceResponse(int Built);
public sealed record GapProbeRequest(string? Target, List<GapProbeAnswer>? Answers);
public sealed record GapProbeAnswer(string? SubtopicId, bool GotIt);
public sealed record GapProbeResponse(
    bool Done, string? Subtopic, PracticeQuestion? Question, IReadOnlyList<string> Path, IReadOnlyList<string> Held, int Asked);

/// <summary>The Profile Agent's interview and the Planner's weekly summary.</summary>
public static class AgentEndpoints
{
    private const int MaxTextLength = 4000;

    public static void MapAgentEndpoints(this IEndpointRouteBuilder app)
    {
        // The skill map and practice questions. No model is involved: questions and checks are code.
        var learning = app.MapGroup("/api").RequireAuthorization().RequireFamily();

        learning.MapGet("/curriculum", (Curriculum curriculum) => curriculum.Files);

        learning.MapGet("/practice/{subtopicId}", (string subtopicId, int? count, Curriculum curriculum) =>
        {
            var questions = curriculum.Questions(subtopicId, Math.Clamp(count ?? 5, 1, 10), Random.Shared, mixed: true);
            return questions is null ? Results.NotFound() : Results.Ok(questions);
        });

        learning.MapPost("/practice/check", (PracticeAnswer answer, Curriculum curriculum) =>
        {
            var check = curriculum.Check(answer.QuestionId ?? "", answer.Answer);
            return check is null ? Results.NotFound() : Results.Ok(check);
        });

        // Another kind of help, for after a solution that did not make it clear. Made by code; no model is called.
        learning.MapGet("/practice/help/{questionId}", (string questionId, Curriculum curriculum) =>
            curriculum.Help(questionId, Random.Shared) is { } help ? Results.Ok(help) : Results.NotFound());

        var child = app.MapGroup("/api/children/{childId:guid}").RequireAuthorization().RequireFamily();

        var coaching = child.MapGroup("").RequireFamilyCoaching();

        child.MapGet("/profile/interview", async (Guid childId, AppDbContext db) =>
        {
            var profile = await db.Children.FirstOrDefaultAsync(c => c.Id == childId);
            if (profile is null)
                return Results.NotFound();

            var messages = await db.InterviewMessages
                .Where(m => m.ChildId == childId)
                .OrderByDescending(m => m.CreatedAt)
                .Take(100)
                .ToListAsync();
            messages.Reverse();

            return Results.Ok(new InterviewResponse(
                ProfileInterviewService.Opening(profile.Nickname),
                messages.Any(m => m.Completes),
                messages.Select(m => new InterviewMessageResponse(m.Id, m.Role, m.Kind, m.Text, m.CreatedAt))));
        });

        child.MapPost("/profile/interview/messages", async (
            Guid childId, SendInterviewMessageRequest request, ProfileInterviewService interview, CancellationToken ct) =>
        {
            if (string.IsNullOrWhiteSpace(request.Text) || request.Text.Length > MaxTextLength)
                return Results.Problem($"Text is required and may be up to {MaxTextLength} characters.", statusCode: 400);

            var reply = await interview.SendAsync(childId, request.Text.Trim(), ct);
            return reply is null ? Results.NotFound() : Results.Ok(reply);
        });

        // The parent accepts, rejects, or rewords a profile item. Rejected items are kept, hidden,
        // so the Profile Agent does not propose them again.
        child.MapPatch("/profile-items/{id:guid}", async (Guid childId, Guid id, UpdateProfileItemRequest request, AppDbContext db) =>
        {
            if (request.Status == ProfileItemStatus.Suggested)
                return Results.Problem("A parent can confirm or reject an item.", statusCode: 400);
            if (request.Text is not null && (string.IsNullOrWhiteSpace(request.Text) || request.Text.Length > MaxTextLength))
                return Results.Problem($"Text may be up to {MaxTextLength} characters.", statusCode: 400);

            var item = await db.ProfileItems.FirstOrDefaultAsync(i => i.Id == id && i.ChildId == childId);
            if (item is null)
                return Results.NotFound();

            item.Status = request.Status;
            if (request.Text is not null)
                item.Text = request.Text.Trim();
            await db.SaveChangesAsync();
            return Results.Ok(new ProfileItemResponse(item.Id, item.Section, item.Text, item.Status));
        });

        // Practice questions told as stories from the learner's world, where a question has a story.
        child.MapGet("/practice/{subtopicId}", async (
            Guid childId, string subtopicId, int? count, bool? easy, Curriculum curriculum, LessonService lessons,
            CancellationToken ct) =>
        {
            var world = await lessons.WorldAsync(childId, ct);
            if (world is null)
                return Results.NotFound();
            var questions = curriculum.Questions(
                subtopicId, Math.Clamp(count ?? 5, 1, 10), Random.Shared, Story.From(world.World, world.Items), easy ?? false, mixed: true);
            return questions is null ? Results.NotFound() : Results.Ok(questions);
        });

        // How one question went. It is kept so a sub-topic that did not go well can be brought back.
        child.MapPost("/practice/{subtopicId}/result", async (
            Guid childId, string subtopicId, PracticeOutcome outcome, Curriculum curriculum, AppDbContext db, TimeProvider time) =>
        {
            // A circle of world words is recorded like a sub-topic, under its own name.
            var known = curriculum.HasQuestions(subtopicId) || subtopicId.StartsWith(LessonService.WordsPrefix, StringComparison.Ordinal);
            if (!known || !await db.Children.AnyAsync(c => c.Id == childId))
                return Results.NotFound();

            db.PracticeRecords.Add(new PracticeRecord
            {
                Id = Guid.NewGuid(),
                ChildId = childId,
                SubtopicId = subtopicId,
                GotIt = outcome.GotIt,
                CreatedAt = time.GetUtcNow(),
            });
            await db.SaveChangesAsync();
            return Results.NoContent();
        });

        // The people and the English words of the learner's world. Words of circles not open yet are left out.
        child.MapGet("/world-guide", async (Guid childId, LessonService lessons, CancellationToken ct) =>
        {
            var guide = await lessons.GuideAsync(childId, ct);
            var world = await lessons.WorldAsync(childId, ct);
            if (guide is null || world is null)
                return Results.NotFound();
            var open = await lessons.OpenCircleAsync(childId, ct);
            return Results.Ok(new
            {
                People = WorldGuide.PeopleFor(guide, world),
                Words = guide.Words.Where(w => w.Circle <= open),
                OpenCircle = open,
            });
        });

        child.MapGet("/words/{circle:int}", async (
            Guid childId, int circle, int? count, LessonService lessons, CancellationToken ct) =>
        {
            var guide = await lessons.GuideAsync(childId, ct);
            if (guide is null || circle < 1 || circle > await lessons.OpenCircleAsync(childId, ct))
                return Results.NotFound();

            var questions = new List<PracticeQuestion>();
            var seen = new HashSet<string>();
            for (var attempt = 0; questions.Count < Math.Clamp(count ?? 6, 1, 10) && attempt < 60; attempt++)
            {
                var seed = Random.Shared.Next();
                var question = WordQuestions.Make(guide, circle, seed);
                if (seen.Add(question.Ask.Text + question.Ask.Math))
                    questions.Add(new PracticeQuestion(
                        $"{LessonService.WordsPrefix}{circle}:{seed}", question.Ask.Text, question.Ask.Math, question.Choices));
            }
            return Results.Ok(questions);
        });

        child.MapPost("/words/check", async (Guid childId, PracticeAnswer answer, LessonService lessons, CancellationToken ct) =>
        {
            var guide = await lessons.GuideAsync(childId, ct);
            var parts = (answer.QuestionId ?? "").Split(':');
            if (guide is null || parts.Length != 2 || !parts[0].StartsWith(LessonService.WordsPrefix, StringComparison.Ordinal) ||
                !int.TryParse(parts[0][LessonService.WordsPrefix.Length..], out var circle) ||
                circle < 1 || circle > WorldGuide.Circles || !int.TryParse(parts[1], out var seed))
                return Results.NotFound();

            var question = WordQuestions.Make(guide, circle, seed);
            var same = Rational.TryParse(answer.Answer, out var given) && given == question.Answer;
            return Results.Ok(new PracticeCheck(same, question.Choices![(int)question.Answer.Numerator], question.Steps, null, null));
        });

        child.MapGet("/practice-progress", async (Guid childId, AppDbContext db, TimeProvider time) =>
        {
            var records = await db.PracticeRecords
                .Where(p => p.ChildId == childId)
                .OrderByDescending(p => p.CreatedAt)
                .Take(3000)
                .ToListAsync();
            return PracticeProgress.Of(records, time.GetUtcNow());
        });

        // What comes back today: sub-topics learned before, a day, three days, a week, and longer later.
        // The app asks a short set of each, recorded like any practice. No model is involved.
        child.MapGet("/review", async (Guid childId, Curriculum curriculum, AppDbContext db, TimeProvider time) =>
        {
            if (!await db.Children.AnyAsync(c => c.Id == childId))
                return Results.NotFound();
            var records = await db.PracticeRecords
                .Where(p => p.ChildId == childId)
                .OrderByDescending(p => p.CreatedAt)
                .Take(3000)
                .ToListAsync();
            return Results.Ok(Review.Due(records, time.GetUtcNow(), curriculum.HasQuestions));
        });

        // Where to start on a sub-topic that is hard: a few questions on what it builds on, going further
        // back only where an answer did not hold. The app sends the answers so far and gets the next question,
        // or the path when there is nothing more to ask. No model is involved, and nothing is stored here:
        // the app records each answer like any other practice.
        child.MapPost("/gap-probe", async (
            Guid childId, GapProbeRequest request, Curriculum curriculum, AppDbContext db, TimeProvider time) =>
        {
            var target = request.Target ?? "";
            if (curriculum.Find(target) is null)
                return Results.NotFound();
            var sent = request.Answers ?? [];
            if (sent.Count > GapProbe.MaxQuestions * 2 || sent.Any(a => a.SubtopicId is null || !curriculum.HasQuestions(a.SubtopicId)))
                return Results.Problem("The answers are not valid.", statusCode: 400);
            if (!await db.Children.AnyAsync(c => c.Id == childId))
                return Results.NotFound();

            var records = await db.PracticeRecords
                .Where(p => p.ChildId == childId)
                .OrderByDescending(p => p.CreatedAt)
                .Take(3000)
                .ToListAsync();
            // What was practised steadily before is not asked again.
            var steady = PracticeProgress.Of(records, time.GetUtcNow())
                .Where(p => p.Tried >= 3 && !p.ComeBack)
                .Select(p => p.SubtopicId)
                .ToHashSet();

            var step = GapProbe.Next(curriculum, target, steady, [.. sent.Select(a => new ProbeAnswer(a.SubtopicId!, a.GotIt))]);
            PracticeQuestion? question = null;
            if (step.Ask is not null)
                question = curriculum.Questions(step.Ask, 1, Random.Shared)![0];
            return Results.Ok(new GapProbeResponse(step.Done, step.Ask, question, step.Path, step.Held, step.Asked));
        });

        // An episode: a short story in the learner's world, told as hands-on games. Made by code from the
        // question generators and the world already written; no model is called. Each answer is checked
        // through /api/practice/check and recorded like any practice question.
        child.MapGet("/episode", async (Guid childId, LessonService lessons, Curriculum curriculum, CancellationToken ct) =>
        {
            var world = await lessons.WorldAsync(childId, ct);
            if (world is null)
                return Results.NotFound();
            // The thing the episode is about comes from the guide already written. None is written here.
            var stored = await lessons.StoredGuideAsync(childId, ct);
            var fits = stored is { FromTutor: true } || (stored is not null && world.World == LessonWorld.Default.World);
            var item = Episodes.ItemFor(stored?.Guide, fits, world, Random.Shared);
            return Results.Ok(Episodes.Make(curriculum, Story.From(world.World, world.Items), Random.Shared, item));
        });

        // A day in the learner's own shop, in their world: customers come with requests that are questions of
        // their grade. Made by code from the question generators and the world already written; no model is
        // called. Each answer is checked through /api/practice/check and recorded like any practice question.
        child.MapGet("/shop", async (
            Guid childId, string? topic, LessonService lessons, Curriculum curriculum, AppDbContext db, TimeProvider time, CancellationToken ct) =>
        {
            var profile = await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct);
            var world = await lessons.WorldAsync(childId, ct);
            if (profile is null || world is null)
                return Results.NotFound();
            var stored = await lessons.StoredGuideAsync(childId, ct);
            var fits = stored is { FromTutor: true } || (stored is not null && world.World == LessonWorld.Default.World);
            var products = Shop.ProductsFor(stored?.Guide, fits, world);
            var now = time.GetUtcNow();
            var grade = Shop.GradeOf(profile, now);
            // Surprises begin once a first day in the shop has been finished.
            var openedBefore = await db.EpisodeCompletions.AnyAsync(e => e.ChildId == childId && e.EpisodeId == Shop.DayId, ct);
            // A day on one topic, chosen by the learner. What has not gone well lately comes with smaller numbers.
            if (!string.IsNullOrEmpty(topic))
            {
                // A day of one story to act out has its own small numbers.
                if (Shop.MakeStory(curriculum, world, products, topic, Random.Shared) is { } story)
                    return Results.Ok(story);
                var records = await db.PracticeRecords.Where(r => r.ChildId == childId).ToListAsync(ct);
                var easier = PracticeProgress.Of(records, now).Where(p => p.ComeBack).Select(p => p.SubtopicId).ToHashSet();
                return Shop.MakeTopic(curriculum, world, products, topic, Random.Shared, easier, surprises: openedBefore) is { } day
                    ? Results.Ok(day)
                    : Results.NotFound();
            }
            return Results.Ok(Shop.Make(curriculum, world, products, grade, Random.Shared, surprises: openedBefore));
        });

        // The topics of the learner's class that a day in the shop can be about.
        child.MapGet("/shop/topics", async (Guid childId, Curriculum curriculum, AppDbContext db, TimeProvider time, CancellationToken ct) =>
            await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct) is { } profile
                ? Results.Ok(Shop.TopicsFor(curriculum, Shop.GradeOf(profile, time.GetUtcNow())))
                : Results.NotFound());

        // A day with the learner's own team, for the classes that have one: the same questions, on a pitch. Made
        // by code; no model is called.
        child.MapGet("/team", async (
            Guid childId, string? topic, LessonService lessons, Curriculum curriculum, AppDbContext db, TimeProvider time, CancellationToken ct) =>
        {
            var profile = await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct);
            var world = await lessons.WorldAsync(childId, ct);
            if (profile is null || world is null)
                return Results.NotFound();
            var now = time.GetUtcNow();
            var records = await db.PracticeRecords.Where(r => r.ChildId == childId).ToListAsync(ct);
            var easier = PracticeProgress.Of(records, now).Where(p => p.ComeBack).Select(p => p.SubtopicId).ToHashSet();
            return Shop.MakeTeam(curriculum, world, Shop.GradeOf(profile, now), topic, Random.Shared, easier) is { } day
                ? Results.Ok(day)
                : Results.NotFound();
        });

        child.MapGet("/team/topics", async (Guid childId, Curriculum curriculum, AppDbContext db, TimeProvider time, CancellationToken ct) =>
            await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct) is { } profile
                ? Results.Ok(Shop.TeamTopicsFor(curriculum, Shop.GradeOf(profile, time.GetUtcNow())))
                : Results.NotFound());

        // A day in the nail-art studio of a beauty world: three questions of the class, each opening a treat. Made
        // by code; no model is called.
        child.MapGet("/studio", async (
            Guid childId, LessonService lessons, Curriculum curriculum, AppDbContext db, TimeProvider time, CancellationToken ct) =>
        {
            var profile = await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct);
            var world = await lessons.WorldAsync(childId, ct);
            if (profile is null || world is null)
                return Results.NotFound();
            var now = time.GetUtcNow();
            var records = await db.PracticeRecords.Where(r => r.ChildId == childId).ToListAsync(ct);
            var easier = PracticeProgress.Of(records, now).Where(p => p.ComeBack).Select(p => p.SubtopicId).ToHashSet();
            return Shop.MakeStudio(curriculum, world, Shop.GradeOf(profile, now), Random.Shared, easier) is { } day
                ? Results.Ok(day)
                : Results.NotFound();
        });

        // The album of what the learner made in the studio.
        child.MapGet("/studio/album", async (Guid childId, AppDbContext db, CancellationToken ct) =>
            await NailAlbum.GetAsync(db, childId, ct) is { } album ? Results.Ok(album) : Results.NotFound());

        child.MapPost("/studio/album", async (
            Guid childId, NailDesign design, AppDbContext db, TimeProvider time, CancellationToken ct) =>
            !NailAlbum.IsFine(design) ? Results.BadRequest()
            : await NailAlbum.AddAsync(db, childId, design, time.GetUtcNow(), ct) ? Results.NoContent()
            : Results.NotFound());

        // A day in the arena of a sports world: three questions of the class, each opening a treat. Made
        // by code; no model is called.
        child.MapGet("/arena", async (
            Guid childId, LessonService lessons, Curriculum curriculum, AppDbContext db, TimeProvider time, CancellationToken ct) =>
        {
            var profile = await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct);
            var world = await lessons.WorldAsync(childId, ct);
            if (profile is null || world is null)
                return Results.NotFound();
            var now = time.GetUtcNow();
            var records = await db.PracticeRecords.Where(r => r.ChildId == childId).ToListAsync(ct);
            var easier = PracticeProgress.Of(records, now).Where(p => p.ComeBack).Select(p => p.SubtopicId).ToHashSet();
            return Shop.MakeArena(curriculum, world, Shop.GradeOf(profile, now), Random.Shared, easier) is { } day
                ? Results.Ok(day)
                : Results.NotFound();
        });

        // The album of what the learner made in the arena.
        child.MapGet("/arena/album", async (Guid childId, AppDbContext db, CancellationToken ct) =>
            await SportAlbum.GetAsync(db, childId, ct) is { } album ? Results.Ok(album) : Results.NotFound());

        child.MapPost("/arena/album", async (
            Guid childId, SportDesign design, AppDbContext db, TimeProvider time, CancellationToken ct) =>
            !SportAlbum.IsFine(design) ? Results.BadRequest()
            : await SportAlbum.AddAsync(db, childId, design, time.GetUtcNow(), ct) ? Results.NoContent()
            : Results.NotFound());

        // The shelf of what the learner mixed in the lab of the studio.
        child.MapGet("/lab/shelf", async (Guid childId, AppDbContext db, CancellationToken ct) =>
            await LabShelf.GetAsync(db, childId, ct) is { } shelf ? Results.Ok(shelf) : Results.NotFound());

        child.MapPost("/lab/shelf", async (Guid childId, LabMix mix, AppDbContext db, TimeProvider time, CancellationToken ct) =>
            !LabShelf.IsFine(mix) ? Results.BadRequest()
            : await LabShelf.AddAsync(db, childId, mix, time.GetUtcNow(), ct) ? Results.NoContent()
            : Results.NotFound());

        // What is learned inside the arena, the studio and the lab: an explanation, and rounds that are answered by playing.
        // Made by code from the question generators and the words already written; no model is called.
        child.MapGet("/play/{game}", async (
            Guid childId, string game, string? subject, string? not, string? before, string? topic, LessonService lessons, Curriculum curriculum, AppDbContext db,
            TimeProvider time, CancellationToken ct) =>
        {
            var profile = await db.Children.FirstOrDefaultAsync(c => c.Id == childId, ct);
            var world = await lessons.WorldAsync(childId, ct);
            if (profile is null || world is null)
                return Results.NotFound();
            var now = time.GetUtcNow();
            var records = await db.PracticeRecords.Where(r => r.ChildId == childId).ToListAsync(ct);
            var easier = PracticeProgress.Of(records, now).Where(p => p.ComeBack).Select(p => p.SubtopicId).ToHashSet();
            var stored = await lessons.StoredGuideAsync(childId, ct);
            return PlaySets.Make(curriculum, stored?.Guide ?? WorldGuide.Default, game, subject ?? PlaySets.Math,
                    Shop.GradeOf(profile, now), Random.Shared, easier, not, await lessons.OpenCircleAsync(childId, ct), before, topic) is { } set
                ? Results.Ok(set)
                : Results.NotFound();
        });

        // The learner's island in the sky: what stands on it, and where.
        child.MapGet("/sky/island", async (Guid childId, AppDbContext db, CancellationToken ct) =>
            await SkyIsland.GetAsync(db, childId, ct) is { } pieces ? Results.Ok(pieces) : Results.NotFound());

        child.MapPut("/sky/island", async (Guid childId, List<IslandPiece> pieces, AppDbContext db, CancellationToken ct) =>
            !SkyIsland.IsFine(pieces) ? Results.BadRequest()
            : await SkyIsland.SetAsync(db, childId, pieces, ct) ? Results.NoContent()
            : Results.NotFound());

        // Where the things the learner earned stand in the shop. Only finished days and episodes bring things.
        child.MapGet("/shop/places", async (Guid childId, AppDbContext db, CancellationToken ct) =>
            await ShopPlaces.GetAsync(db, childId, ct) is { } placed ? Results.Ok(placed) : Results.NotFound());

        child.MapPut("/shop/places", async (Guid childId, List<PlacedThing> places, AppDbContext db, CancellationToken ct) =>
            await ShopPlaces.SetAsync(db, childId, places, ct) is { } placed ? Results.Ok(placed) : Results.NotFound());

        // An episode was finished: the learner's place gains something. Nothing is ever taken away.
        child.MapPost("/episode/{episodeId}/done", async (
            Guid childId, string episodeId, AppDbContext db, TimeProvider time) =>
        {
            if (!Episodes.Known.Contains(episodeId) || !await db.Children.AnyAsync(c => c.Id == childId))
                return Results.NotFound();
            db.EpisodeCompletions.Add(new EpisodeCompletion
            {
                Id = Guid.NewGuid(),
                ChildId = childId,
                EpisodeId = episodeId,
                CreatedAt = time.GetUtcNow(),
            });
            await db.SaveChangesAsync();
            return Results.Ok(new PlaceResponse(await db.EpisodeCompletions.CountAsync(e => e.ChildId == childId)));
        });

        // The learner's own place: how many things it holds, one for each episode finished.
        child.MapGet("/place", async (Guid childId, AppDbContext db) =>
            await db.Children.AnyAsync(c => c.Id == childId)
                ? Results.Ok(new PlaceResponse(await db.EpisodeCompletions.CountAsync(e => e.ChildId == childId)))
                : Results.NotFound());

        // Opening a lesson for the first time asks the Tutor to set it in the child's world.
        child.MapGet("/lessons/{lessonId}", async (
            Guid childId, string lessonId, bool? newWorld, LessonService lessons, CancellationToken ct) =>
        {
            var lesson = await lessons.GetAsync(childId, lessonId, newWorld ?? false, ct);
            return lesson is null ? Results.NotFound() : Results.Ok(lesson);
        });

        child.MapPut("/lessons/{lessonId}/progress", async (
            Guid childId, string lessonId, LessonProgressRequest request, LessonService lessons, CancellationToken ct) =>
        {
            if (request.Step is < 0 or > 100)
                return Results.Problem("Step is out of range.", statusCode: 400);
            var lesson = await lessons.SaveProgressAsync(childId, lessonId, request.Step, request.Completed, ct);
            return lesson is null ? Results.NotFound() : Results.Ok(lesson);
        });

        coaching.MapGet("/summaries", async (Guid childId, WeeklySummaryService summaries, CancellationToken ct) =>
            await summaries.ListAsync(childId, ct));

        coaching.MapPost("/summaries", async (Guid childId, WeeklySummaryService summaries, CancellationToken ct) =>
        {
            var result = await summaries.CreateAsync(childId, ct);
            return result is null ? Results.NotFound() : Results.Ok(result);
        });
    }
}
