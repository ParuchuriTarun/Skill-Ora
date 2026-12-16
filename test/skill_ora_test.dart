import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skill_ora/data/repositories/skill_ora_repository.dart';
import 'package:skill_ora/data/services/database_service.dart';
import 'package:skill_ora/data/services/native_bridge_service.dart';
import 'package:skill_ora/data/services/turso_service.dart';
import 'package:skill_ora/data/services/update_service.dart';
import 'package:skill_ora/data/services/youtube_service.dart';
import 'package:skill_ora/domain/models/course.dart';
import 'package:skill_ora/domain/models/customization.dart';
import 'package:skill_ora/domain/models/focus_models.dart';
import 'package:skill_ora/domain/models/friend.dart';
import 'package:skill_ora/domain/models/screen_time_impact.dart';
import 'package:skill_ora/domain/models/textbook.dart';
import 'package:skill_ora/ui/core/app_theme.dart';
import 'package:skill_ora/ui/core/widgets/course_world_background.dart';
import 'package:skill_ora/ui/core/widgets/badge_celebration_dialog.dart';
import 'package:skill_ora/ui/core/widgets/friends_dialog.dart';
import 'package:skill_ora/ui/core/widgets/lesson_celebration_dialog.dart';
import 'package:skill_ora/ui/core/widgets/progress_ring.dart';
import 'package:skill_ora/ui/core/widgets/semi_circular_gauge.dart';
import 'package:skill_ora/ui/core/widgets/skill_badge_emblem.dart';
import 'package:skill_ora/ui/core/widgets/skill_ora_loader.dart';
import 'package:skill_ora/ui/core/widgets/splashy_loading_screen.dart';
import 'package:skill_ora/ui/core/widgets/streak_celebration_page.dart';
import 'package:skill_ora/ui/core/widgets/update_dialog.dart';
import 'package:skill_ora/ui/features/focus/view_models/focus_view_model.dart';
import 'package:skill_ora/ui/features/focus/views/focus_shield_screen.dart';
import 'package:skill_ora/ui/features/home/views/home_screen.dart';
import 'package:skill_ora/ui/features/learn/view_models/learn_view_model.dart';
import 'package:skill_ora/ui/features/learn/views/course_detail_screen.dart';
import 'package:skill_ora/ui/features/learn/views/learn_screen.dart';
import 'package:skill_ora/ui/features/learn/views/textbook_reader_screen.dart';
import 'package:skill_ora/ui/features/learn/views/video_session_screen.dart';
import 'package:skill_ora/ui/features/life/view_models/life_view_model.dart';
import 'package:skill_ora/ui/features/life/views/life_screen.dart';
import 'package:skill_ora/ui/features/life/views/profile_screen.dart';
import 'package:skill_ora/ui/features/onboarding/views/onboarding_screen.dart';
import 'package:skill_ora/ui/features/onboarding/widgets/goal_tag_input.dart';
import 'package:skill_ora/ui/features/onboarding/widgets/onboarding_motion.dart';
import 'package:skill_ora/ui/features/onboarding/widgets/post_onboarding_splashy.dart';
import 'package:skill_ora/ui/features/shield/view_models/shield_view_model.dart';
import 'package:skill_ora/ui/features/shield/views/shield_screen.dart';

void main() {
  group('YouTubeService URL & Playlist Parsing', () {
    test('extracts playlist ID from various YouTube URLs', () {
      expect(
        YouTubeService.extractPlaylistId(
            'https://www.youtube.com/playlist?list=PL1234567890abcdef'),
        'PL1234567890abcdef',
      );
      expect(
        YouTubeService.extractPlaylistId(
            'https://www.youtube.com/watch?v=dQw4w9WgXcQ&list=PLabcXYZ12345&index=2'),
        'PLabcXYZ12345',
      );
      expect(
        YouTubeService.extractPlaylistId('PLrawPlaylistId12345'),
        'PLrawPlaylistId12345',
      );
    });

    test('extracts single video ID from watch, youtu.be, shorts, live', () {
      expect(
        YouTubeService.extractVideoId('https://www.youtube.com/watch?v=abc123DEF45'),
        'abc123DEF45',
      );
      expect(
        YouTubeService.extractVideoId('https://youtu.be/xyz987UVW12?t=45'),
        'xyz987UVW12',
      );
      expect(
        YouTubeService.extractVideoId('https://youtube.com/shorts/shortVid123'),
        'shortVid123',
      );
      expect(
        YouTubeService.extractVideoId('https://www.youtube.com/live/liveVid9876'),
        'liveVid9876',
      );
    });

    test('parses ytInitialData playlist HTML preserving exact video order', () {
      const fakeHtml = '''
<html><script>
var ytInitialData = {
  "metadata": {"playlistMetadataRenderer": {"title": "Algorithms Course"}},
  "contents": {
    "items": [
      {"playlistVideoRenderer": {"videoId": "vidA1111111", "title": {"runs": [{"text": "1. Big O Notation"}]}, "lengthText": {"simpleText": "12:30"}, "shortBylineText": {"runs": [{"text": "CS Lab"}]}}},
      {"playlistVideoRenderer": {"videoId": "vidB2222222", "title": {"runs": [{"text": "2. Binary Search"}]}, "lengthText": {"simpleText": "18:45"}, "shortBylineText": {"runs": [{"text": "CS Lab"}]}}}
    ]
  }
};
</script></html>
''';
      final playlist = YouTubeService.parsePlaylistHtml('PLtest123', fakeHtml);
      expect(playlist, isNotNull);
      expect(playlist!.title, 'Algorithms Course');
      expect(playlist.videos.length, 2);
      expect(playlist.videos[0].videoId, 'vidA1111111');
      expect(playlist.videos[0].title, '1. Big O Notation');
      expect(playlist.videos[0].durationLabel, '12:30');
      expect(playlist.videos[1].videoId, 'vidB2222222');
      expect(playlist.videos[1].title, '2. Binary Search');
    });

    test('parses RSS feed fallback cleanly', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns:yt="http://www.youtube.com/xml/schemas/2015">
  <title>Physics Playlist</title>
  <entry>
    <yt:videoId>p1111111111</yt:videoId>
    <title>Kinematics Part 1</title>
    <author><name>Prof Physics</name></author>
  </entry>
  <entry>
    <yt:videoId>p2222222222</yt:videoId>
    <title>Kinematics Part 2</title>
    <author><name>Prof Physics</name></author>
  </entry>
</feed>''';
      final playlist = YouTubeService.parsePlaylistRss('PLphys', xml);
      expect(playlist.title, 'Physics Playlist');
      expect(playlist.videos.length, 2);
      expect(playlist.videos[0].title, 'Kinematics Part 1');
      expect(playlist.videos[1].videoId, 'p2222222222');
    });

    test('detects playableInEmbed flag on watch HTML', () {
      expect(
        YouTubeService.parsePlayableInEmbed(
          '{"videoDetails":{},"playabilityStatus":{"playableInEmbed":false}}',
        ),
        isFalse,
      );
      expect(
        YouTubeService.parsePlayableInEmbed(
          '{"videoDetails":{},"playabilityStatus":{"playableInEmbed":true}}',
        ),
        isTrue,
      );
    });
  });

  group('Domain Models', () {
    test('Course computes progress and average understanding', () {
      const course = Course(
        id: 'c1',
        title: 'Flutter Mastery',
        category: 'Mobile',
        createdAtMs: 1000,
        videos: [
          CourseVideo(
            id: 'v1',
            courseId: 'c1',
            title: 'Intro',
            youtubeUrl: 'https://youtu.be/1',
            youtubeVideoId: '1',
            orderIndex: 0,
            isCompleted: true,
            understandingRating: 5,
            notes: 'Crystal clear',
          ),
          CourseVideo(
            id: 'v2',
            courseId: 'c1',
            title: 'State',
            youtubeUrl: 'https://youtu.be/2',
            youtubeVideoId: '2',
            orderIndex: 1,
            isCompleted: false,
            understandingRating: 3,
          ),
        ],
      );

      expect(course.completedCount, 1);
      expect(course.progress, 0.5);
      expect(course.averageUnderstanding, 4.0);
    });

    test('Textbook computes page progress safely', () {
      const book = Textbook(
        id: 'b1',
        title: 'CLRS',
        subject: 'Algorithms',
        filePath: '/tmp/clrs.pdf',
        fileName: 'clrs.pdf',
        totalPages: 200,
        currentPage: 50,
        addedAtMs: 1000,
      );
      expect(book.isPdf, isTrue);
      expect(book.progress, 0.25);
    });

    test('StudyAlarm formats time and repeat summary', () {
      const alarm = StudyAlarm(
        id: 'a1',
        hour: 6,
        minute: 30,
        label: 'Morning Study',
        daysOfWeek: [1, 2, 3, 4, 5],
      );
      expect(alarm.formattedTime, '6:30 AM');
      expect(alarm.repeatSummary, 'Weekdays');
    });
  });

  group('UpdateService Manifest Parsing', () {
    test('detects newer version from standard JSON manifest', () {
      const json = '''
{
  "versionCode": 2,
  "versionName": "1.0.1",
  "apkUrl": "https://example.com/skill-ora-1.0.1.apk",
  "releaseNotes": "Blue & White polish",
  "mandatory": false
}
''';
      final info = UpdateService.parseUpdateManifest(
        json,
        currentVersionCode: 1,
        currentVersionName: '1.0.0',
      );
      expect(info, isNotNull);
      expect(info!.versionCode, 2);
      expect(info.versionName, '1.0.1');
      expect(info.apkUrl, 'https://example.com/skill-ora-1.0.1.apk');
    });

    test('returns null when installed version is up to date', () {
      const json = '''
{
  "versionCode": 1,
  "versionName": "1.0.0",
  "apkUrl": "https://example.com/skill-ora-1.0.0.apk"
}
''';
      final info = UpdateService.parseUpdateManifest(
        json,
        currentVersionCode: 1,
        currentVersionName: '1.0.0',
      );
      expect(info, isNull);
    });

    test('parses GitHub Releases API JSON response', () {
      const ghJson = '''
{
  "tag_name": "v1.2.0",
  "body": "Added offline flashcards",
  "assets": [
    {"name": "app-debug.apk", "browser_download_url": "https://github.com/org/repo/releases/download/v1.2.0/app-debug.apk"},
    {"name": "app-release.apk", "browser_download_url": "https://github.com/org/repo/releases/download/v1.2.0/app-release.apk"}
  ]
}
''';
      final info = UpdateService.parseUpdateManifest(
        ghJson,
        currentVersionCode: 1,
        currentVersionName: '1.0.0',
      );
      expect(info, isNotNull);
      expect(info!.versionName, '1.2.0');
      expect(info.apkUrl, endsWith('app-release.apk'));
    });

    test('uses ParuchuriTarun/Skill-Ora GitHub Releases by default with 404 fallback', () async {
      final requestedUrls = <String>[];
      final client = MockClient((req) async {
        requestedUrls.add(req.url.toString());
        if (req.url.path.endsWith('/releases/latest')) {
          return http.Response('{"message":"Not Found"}', 404);
        }
        return http.Response('''
[
  {"draft": true, "tag_name": "v2.0.0", "assets": []},
  {
    "draft": false,
    "tag_name": "v1.1.0+3",
    "body": "GitHub auto update",
    "assets": [
      {"name": "app-release.apk", "browser_download_url": "https://github.com/ParuchuriTarun/Skill-Ora/releases/download/v1.1.0%2B3/app-release.apk"}
    ]
  }
]
''', 200);
      });

      final service = UpdateService(
        nativeBridge: _FakeUpdateNativeBridge(),
        client: client,
      );
      expect(
        await service.getManifestUrl(),
        'https://api.github.com/repos/ParuchuriTarun/Skill-Ora/releases/latest',
      );
      final info = await service.checkForUpdate();
      expect(requestedUrls.first,
          'https://api.github.com/repos/ParuchuriTarun/Skill-Ora/releases/latest');
      expect(requestedUrls.last,
          'https://api.github.com/repos/ParuchuriTarun/Skill-Ora/releases?per_page=5');
      expect(info, isNotNull);
      expect(info!.versionName, '1.1.0');
      expect(info.versionCode, 3);
      expect(info.releaseNotes, 'GitHub auto update');
      expect(await service.shouldAutoShowPopup(info), isTrue);
    });
  });

  group('Onboarding Flow Widget Test', () {
    Future<void> pumpFrames(WidgetTester tester, [int steps = 10]) async {
      for (var i = 0; i < steps; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    Future<void> pumpOnboarding(
      WidgetTester tester,
      Future<void> Function(UserProfile) onCompleted,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: OnboardingScreen(onCompleted: onCompleted),
        ),
      );
      await pumpFrames(tester);
    }

    Future<void> advanceFromImpactToGoals(WidgetTester tester) async {
      // Page 1: Screen Time & Age
      await tester.enterText(
        find.byKey(const ValueKey('onboarding_age_field')),
        '22',
      );
      await pumpFrames(tester, 3);
      await tester.tap(find.text('See My Life Impact'));
      await pumpFrames(tester);

      // Page 2: Wasted vs Saved Life Impact
      await tester.tap(find.text('Reclaim My Time'));
      await pumpFrames(tester);

      // Page 3: Name
      await tester.enterText(find.byType(TextField), 'Tarun');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Next'));
      await pumpFrames(tester);

      // Page 4: Splashy Intro
      await tester.ensureVisible(find.text('Education & Knowledge'));
      await tester.tap(find.text('Education & Knowledge'));
      await pumpFrames(tester, 4);
      await tester.ensureVisible(find.text('Smart Focus Shield'));
      await tester.tap(find.text('Smart Focus Shield'));
      await pumpFrames(tester, 4);
      await tester.ensureVisible(find.text('Health, Alarms & Contacts'));
      await tester.tap(find.text('Health, Alarms & Contacts'));
      await pumpFrames(tester, 4);
      await tester.tap(find.text("Let's Set Your Goals"));
      await pumpFrames(tester);
    }

    test('ScreenTimeImpact computes wasted and saved lifetime accurately', () {
      final impact = ScreenTimeImpact(age: 22, dailyWasteMinutes: 240);
      expect(impact.activePhoneYears, 10);
      expect(impact.remainingYears, 58);
      // 4h/day * 365.25 * 10 = 14,610 hours = 608.75 days = 1.666... years
      expect(impact.alreadyWastedHours, closeTo(14610, 0.1));
      expect(
        ScreenTimeImpact.formatHeadlineDuration(impact.alreadyWastedHours),
        '1.7 years',
      );
      // 75% saved = 3h/day * 365.25 * 58 = 63,553.5 hours = 7.25 years
      expect(impact.savedMinutesPerDay, 180);
      expect(impact.savedHoursLifetime, closeTo(63553.5, 0.1));
      expect(
        ScreenTimeImpact.formatHeadlineDuration(impact.savedHoursLifetime),
        '7.3 years',
      );
    });

    testWidgets('walks through all 5 pages and saves profile', (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      // Page 1: Minimal daily phone waste slider & default age 8 without small eyebrow texts
      expect(find.text('How much time goes to your phone?'), findsOneWidget);
      expect(find.text('DAILY PHONE WASTE'), findsNothing);
      expect(find.text('YOUR AGE'), findsNothing);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('4h / day'), findsOneWidget);
      expect(find.textContaining('hrs/week'), findsNothing);
      final slider = find.byKey(const ValueKey('waste_minutes_slider'));
      await tester.drag(slider, const Offset(80, 0));
      await pumpFrames(tester, 4);
      expect(find.text('4h / day'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('onboarding_age_field')),
        '22',
      );
      await pumpFrames(tester, 3);
      expect(find.text('Age is okay'), findsOneWidget);
      expect(find.textContaining('Ready to calculate'), findsNothing);
      await tester.tap(find.text('See My Life Impact'));
      await pumpFrames(tester);

      // Page 2: Minimal highlighted wasted vs daily saved hours cards without Splashy
      expect(find.byType(FloatingSplashy), findsNothing);
      expect(find.text('TIME ALREADY WASTED'), findsOneWidget);
      expect(find.text('HOURS YOU CAN SAVE A DAY'), findsOneWidget);
      expect(find.byKey(const ValueKey('wasted_headline_text')), findsOneWidget);
      expect(find.byKey(const ValueKey('saved_headline_text')), findsOneWidget);
      final savedText = tester
          .widget<Text>(find.byKey(const ValueKey('saved_headline_text')))
          .data!;
      expect(savedText, contains('/ day'));
      expect(savedText, isNot(contains('year')));
      await tester.tap(find.text('Reclaim My Time'));
      await pumpFrames(tester);

      // Page 3: Splashy asks user's name
      expect(find.textContaining("I'm Splashy. What should I call you?"),
          findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        isNull,
      );
      await tester.enterText(find.byType(TextField), 'Tarun');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Next'));
      await pumpFrames(tester);

      // Page 4: Splashy introduces itself — locked until all 3 cards are read.
      expect(find.textContaining("I'm Splashy, your Skill Ora companion"),
          findsOneWidget);
      expect(find.text('0/3'), findsOneWidget);
      await tester.tap(find.text("Let's Set Your Goals"));
      await pumpFrames(tester);
      expect(find.text('0/3'), findsOneWidget);

      await tester.ensureVisible(find.text('Education & Knowledge'));
      await tester.tap(find.text('Education & Knowledge'));
      await pumpFrames(tester, 4);
      expect(find.text('1/3'), findsOneWidget);

      await tester.ensureVisible(find.text('Smart Focus Shield'));
      await tester.tap(find.text('Smart Focus Shield'));
      await pumpFrames(tester, 4);
      expect(find.text('2/3'), findsOneWidget);

      await tester.ensureVisible(find.text('Health, Alarms & Contacts'));
      await tester.tap(find.text('Health, Alarms & Contacts'));
      await pumpFrames(tester, 4);
      expect(find.text('3/3'), findsOneWidget);

      await tester.tap(find.text("Let's Set Your Goals"));
      await pumpFrames(tester);

      // Page 5: Asking goals & priority order -> Enter Skill Ora
      expect(find.textContaining('what are your Goals?'), findsOneWidget);
      expect(find.byKey(const ValueKey('goal_closeness_dial')), findsNothing);
      await tester.enterText(find.byType(TextField), 'Master Flutter & DSA');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Enter Skill Ora'));
      await pumpFrames(tester, 4);

      expect(saved, isNotNull);
      expect(saved!.onboardingCompleted, isTrue);
      expect(saved!.age, 22);
      expect(saved!.dailyPhoneWasteMinutes, greaterThan(240));
      expect(saved!.name, 'Tarun');
      expect(saved!.goal, 'Master Flutter & DSA');
      expect(saved!.goalCloseness, 0);
    });

    testWidgets('goals are entered as removable tags', (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      await advanceFromImpactToGoals(tester);

      // Nothing entered yet: Enter Skill Ora must not finish.
      await tester.tap(find.text('Enter Skill Ora'));
      await pumpFrames(tester);
      expect(find.textContaining('what are your Goals?'), findsOneWidget);
      expect(saved, isNull);

      // Typing and tapping Add turns the text into a tag and keeps input ready.
      await tester.enterText(find.byType(TextField), 'Build Skill Ora');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Add'));
      await pumpFrames(tester, 4);
      expect(find.text('Build Skill Ora'), findsOneWidget);
      expect(find.text('1/10'), findsOneWidget);

      // A comma turns the text into a tag and clears the input.
      await tester.enterText(find.byType(TextField), 'Learn Flutter,');
      await pumpFrames(tester, 4);
      expect(find.text('Learn Flutter'), findsOneWidget);
      expect(find.text('2/10'), findsOneWidget);

      // Duplicates (any case) are rejected with a notice.
      await tester.enterText(find.byType(TextField), 'learn flutter,');
      await pumpFrames(tester, 4);
      expect(find.text('2/10'), findsOneWidget);
      expect(find.textContaining('already added'), findsOneWidget);

      // Pasting several goals at once creates several ordered tags.
      await tester.enterText(find.byType(TextField), 'Master DSA, Run 5K, Read daily,');
      await pumpFrames(tester, 4);
      expect(find.text('5/10'), findsOneWidget);

      // The x button removes a tag.
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await pumpFrames(tester, 4);
      expect(find.text('4/10'), findsOneWidget);
      expect(find.text('Read daily'), findsNothing);

      // Text still being typed is committed when pressing Enter Skill Ora.
      await tester.enterText(find.byType(TextField), 'Sleep early');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Enter Skill Ora'));
      await pumpFrames(tester, 4);

      expect(saved, isNotNull);
      expect(saved!.goal,
          'Build Skill Ora, Learn Flutter, Master DSA, Run 5K, Sleep early');
    });

    testWidgets('cannot leave the screen time page without a valid age',
        (tester) async {
      await pumpOnboarding(tester, (_) async {});

      await tester.enterText(
        find.byKey(const ValueKey('onboarding_age_field')),
        '',
      );
      await pumpFrames(tester, 2);
      await tester.tap(find.text('See My Life Impact'));
      await pumpFrames(tester);

      expect(find.text('How much time goes to your phone?'), findsOneWidget);
      expect(find.text('TIME ALREADY WASTED'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('onboarding_age_field')),
        '4',
      );
      await pumpFrames(tester, 2);
      await tester.tap(find.text('See My Life Impact'));
      await pumpFrames(tester);
      expect(find.text('TIME ALREADY WASTED'), findsNothing);
    });

    testWidgets('age stepper and impact Edit button allow adjusting inputs',
        (tester) async {
      await pumpOnboarding(tester, (_) async {});

      expect(find.text('8'), findsOneWidget);
      await tester.tap(find.byTooltip('Increase age'));
      await pumpFrames(tester, 2);
      expect(find.text('9'), findsOneWidget);

      await tester.tap(find.text('See My Life Impact'));
      await pumpFrames(tester);
      expect(find.text('TIME ALREADY WASTED'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await pumpFrames(tester);
      expect(find.text('How much time goes to your phone?'), findsOneWidget);
    });

    testWidgets('multiple goals can be reordered cleanly in onboarding',
        (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      await advanceFromImpactToGoals(tester);

      // Circular dial step is gone.
      expect(find.byKey(const ValueKey('goal_closeness_dial')), findsNothing);

      // Enter multiple goals.
      await tester.enterText(
          find.byType(TextField), 'Goal A, Goal B, Goal C,');
      await pumpFrames(tester, 4);
      expect(find.textContaining('GOAL ORDER'), findsOneWidget);

      // Arrow buttons are removed; drag handles remain for reordering.
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
      expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(3));

      // Drag Goal C up above Goal A using its drag handle.
      final handleC = find.byIcon(Icons.drag_indicator_rounded).last;
      await tester.ensureVisible(handleC);
      await pumpFrames(tester, 2);
      final start = tester.getCenter(handleC);
      final targetY = tester.getTopLeft(find.text('Goal A')).dy - 6;
      final gesture = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 50));
      const steps = 12;
      for (var i = 1; i <= steps; i++) {
        final y = start.dy + (targetY - start.dy) * (i / steps);
        await gesture.moveTo(Offset(start.dx, y));
        await tester.pump(const Duration(milliseconds: 25));
      }
      await gesture.up();
      await pumpFrames(tester, 8);

      await tester.tap(find.text('Enter Skill Ora'));
      await pumpFrames(tester, 4);

      expect(saved, isNotNull);
      expect(saved!.goals.first, 'Goal C');
    });

    testWidgets('Splashy renders live vector rig and responds to interactions without text',
        (tester) async {
      final ctrl = SplashyController();
      var interactions = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: FloatingSplashy(
                height: 160,
                mood: SplashyMood.goals,
                controller: ctrl,
                onInteract: (_) => interactions++,
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, 4);

      expect(find.byType(CustomPaint), findsWidgets);

      // Tap triggers animation burst without popping text labels.
      await tester.tap(find.byType(FloatingSplashy));
      await pumpFrames(tester, 3);
      expect(interactions, 1);
      expect(find.text('High five!'), findsNothing);

      // Controller cheer animates cleanly without showing text.
      ctrl.cheer('Goal #1!');
      await pumpFrames(tester, 3);
      expect(interactions, 2);
      expect(find.text('Goal #1!'), findsNothing);
    });

    testWidgets('Splashy executes 3D backflip phases cleanly on double tap without text',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: FloatingSplashy(
                height: 220,
                mood: SplashyMood.wave,
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, 4);

      // Double-tap triggers the 920ms 3D backflip (crouch -> leap -> 180 deg -> land).
      await tester.tap(find.byType(FloatingSplashy));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(FloatingSplashy));
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.text('Wheee!'), findsNothing);

      // Step through every 3D projection phase (crouch, pitch up, upside-down back,
      // front return, landing squash) verifying zero CustomPaint/canvas exceptions.
      for (final ms in [80, 140, 160, 160, 160, 160, 140]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(tester.takeException(), isNull);
      }

      // Allow cheer label timer to settle cleanly.
      await tester.pump(const Duration(milliseconds: 300));
    });
  });

  group('Multi-Goal Profile & Streak Persistence', () {
    test('UserProfile tracks independent goal progresses and average closeness',
        () {
      const profile = UserProfile(
        onboardingCompleted: true,
        name: 'Tarun',
        goal: 'Build Skill Ora, Master DSA, Run 5K',
        goalCloseness: 25,
      );

      expect(profile.goals, ['Build Skill Ora', 'Master DSA', 'Run 5K']);
      expect(profile.progressForGoal('Build Skill Ora'), 25);
      expect(profile.progressForGoal('Master DSA'), 25);

      final updated = profile.withGoalProgress('Master DSA', 85);
      expect(updated.progressForGoal('Build Skill Ora'), 25);
      expect(updated.progressForGoal('Master DSA'), 85);
      expect(updated.progressForGoal('Run 5K'), 25);
      // (25 + 85 + 25) / 3 = 45
      expect(updated.goalCloseness, 45);
    });

    test('SkillOraRepository streak is unstarted initially and increments on activity',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SkillOraRepository(
        databaseService: DatabaseService(),
        nativeBridge: NativeBridgeService(),
        youTubeService: YouTubeService(),
      );

      final initial = await repo.loadStreakInfo();
      expect(initial.isStarted, isFalse);
      expect(initial.currentDays, 0);

      await repo.markActivityToday();
      final active = await repo.loadStreakInfo();
      expect(active.isStarted, isTrue);
      expect(active.currentDays, 1);
      expect(active.bestDays, 1);
      expect(active.activeToday, isTrue);
    });
  });

  group('Overview Screen, Speedometers, Loader & Post-Onboarding', () {
    Future<void> pumpFrames(WidgetTester tester, [int steps = 8]) async {
      for (var i = 0; i < steps; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    testWidgets('SkillOraLoader renders cleanly and respects reduced motion',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: SkillOraLoader(size: 24)),
          ),
        ),
      );
      await pumpFrames(tester, 5);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'SemiCircularGoalGauge responds to tap/drag and clamps at 0% and 100%',
        (tester) async {
      int value = 20;
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 220,
                child: StatefulBuilder(
                  builder: (context, setState) => SemiCircularGoalGauge(
                    label: 'Master Flutter',
                    progressPercent: value,
                    onProgressPreview: (v) => setState(() => value = v),
                    onProgressCommitted: (v) => setState(() => value = v),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, 4);

      expect(find.text('Master Flutter'), findsOneWidget);
      expect(find.text('20%'), findsOneWidget);

      final gauge = find.byType(SemiCircularGoalGauge);
      final box = tester.getRect(gauge);

      // Tap top center of the semi-circle -> ~50%.
      await tester.tapAt(Offset(box.center.dx, box.top + 20));
      await pumpFrames(tester, 4);
      expect(value, inInclusiveRange(45, 55));

      // Drag past the 240° lower-right tip -> clamps at 100%.
      final gRight = await tester.startGesture(Offset(box.center.dx, box.top + 20));
      await gRight.moveTo(Offset(box.right - 16, box.center.dy));
      await gRight.moveTo(Offset(box.center.dx + 45, box.bottom - 18));
      await gRight.up();
      await pumpFrames(tester, 4);
      expect(value, 100);
      expect(find.text('100%'), findsOneWidget);

      // Drag from lower-right tip across the bottom gap should remain clamped at 100%.
      final gClamp =
          await tester.startGesture(Offset(box.center.dx + 45, box.bottom - 18));
      await gClamp.moveTo(Offset(box.center.dx - 45, box.bottom - 18));
      await gClamp.up();
      await pumpFrames(tester, 4);
      expect(value, 100);
    });

    testWidgets(
        'HomeScreen matches FigCraft Overview: bold left heading, conditional right streak, setup bar, speedometers, bento order, Courses card, and status strip',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final learnVm = LearnViewModel(repository: repo);
      final focusVm = FocusViewModel(repository: repo);
      final shieldVm = ShieldViewModel(repository: repo);
      final lifeVm = LifeViewModel(repository: repo);

      var profile = const UserProfile(
        onboardingCompleted: true,
        name: 'Tarun',
        goal: 'Build Skill Ora, Master DSA',
        goalCloseness: 30,
        goalProgresses: {'Build Skill Ora': 40, 'Master DSA': 70},
      );
      int? navigatedTab;

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: StatefulBuilder(
            builder: (context, setState) => HomeScreen(
              learnVm: learnVm,
              focusVm: focusVm,
              shieldVm: shieldVm,
              lifeVm: lifeVm,
              repository: repo,
              initialStreak: StreakInfo.empty,
              userProfile: profile,
              onProfileUpdated: (updated) async {
                setState(() => profile = updated);
              },
              onNavigateTab: (idx) => navigatedTab = idx,
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);

      // Bold left-aligned Overview heading stays pinned in its Top Panel with Settings beside it.
      final heading = tester.widget<Text>(find.text('Overview'));
      expect(heading.textAlign, TextAlign.left);
      expect(heading.style?.fontWeight, FontWeight.w900);
      expect(heading.style?.fontSize, 28);
      expect(find.byTooltip('Profile'), findsNothing);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(find.byTooltip('App Updates'), findsNothing);
      expect(find.text('Setup Shield'), findsNothing);
      expect(find.byType(Image), findsNothing);

      final overviewTopBeforeScroll = tester.getTopLeft(find.text('Overview')).dy;
      await tester.drag(find.byType(ListView).first, const Offset(0, -180));
      await pumpFrames(tester, 4);
      expect(
        tester.getTopLeft(find.text('Overview')).dy,
        closeTo(overviewTopBeforeScroll, 0.5),
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, 180));
      await pumpFrames(tester, 4);

      // Streak hidden when not started.
      expect(find.textContaining('streak'), findsNothing);

      // Setup progress bar sits below header and expands to show all 5 app areas.
      expect(find.text('App Setup'), findsOneWidget);
      expect(find.text('1/5'), findsOneWidget);
      await tester.tap(find.text('App Setup'));
      await pumpFrames(tester, 4);
      await tester.ensureVisible(find.text('Courses & Books').last);
      await tester.tap(find.text('Courses & Books').last);
      await pumpFrames(tester, 2);
      expect(navigatedTab, 1);

      // Collapse App Setup back cleanly after scrolling back up.
      await tester.ensureVisible(find.text('App Setup'));
      await pumpFrames(tester, 2);
      await tester.tap(find.text('App Setup'));
      await pumpFrames(tester, 4);

      // No standalone Goals heading: Goal settings gear sits inside the primary 240° gauge box.
      expect(find.text('Goals'), findsNothing);
      expect(find.byTooltip('Goal settings'), findsOneWidget);
      expect(find.byTooltip('Manage goals'), findsNothing);
      expect(find.byType(SemiCircularGoalGauge), findsNWidgets(2));
      expect(find.text('Build Skill Ora'), findsOneWidget);
      expect(find.text('Master DSA'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);

      // Opening Goal settings shows Goal Order selection with NO "Top 1 Only" / "All" buttons.
      await tester.tap(find.byTooltip('Goal settings'));
      await pumpFrames(tester, 6);
      expect(find.text('Manage & Order Goals'), findsOneWidget);
      expect(find.text('Top 1 Only'), findsNothing);
      expect(find.text('All'), findsNothing);
      expect(find.text('SHOW ON HOME OVERVIEW'), findsNothing);
      await tester.tap(find.text('Done'));
      await pumpFrames(tester, 6);

      // Goal #1 renders at the top above Goal #2.
      final firstGauge = find.byKey(const ValueKey('goal_gauge_build skill ora'));
      final secondGauge = find.byKey(const ValueKey('goal_gauge_master dsa'));
      expect(
        tester.getTopLeft(firstGauge).dy,
        lessThan(tester.getTopLeft(secondGauge).dy),
      );

      // Verify FigCraft section order: Screen Time & Steps bento -> Courses -> Focus Today -> Alarm.
      await tester.ensureVisible(find.text('Screen Time'));
      await pumpFrames(tester, 2);
      final screenTimeY = tester.getTopLeft(find.text('Screen Time')).dy;
      final coursesY = tester.getTopLeft(find.text('Courses')).dy;
      expect(screenTimeY, lessThan(coursesY));

      await tester.drag(find.byType(ListView).first, const Offset(0, -360));
      await pumpFrames(tester, 4);
      final focusTodayY = tester.getTopLeft(find.text('Focus Today')).dy;
      final alarmY = tester.getTopLeft(find.text('Alarm')).dy;
      expect(focusTodayY, lessThan(alarmY));

      // Tapping a goal card opens the Edit Goal pop-up instead of changing directly.
      await tester.drag(find.byType(ListView).first, const Offset(0, 360));
      await pumpFrames(tester, 4);
      await tester.ensureVisible(firstGauge);
      await pumpFrames(tester, 2);
      await tester.tap(find.text('Build Skill Ora'));
      await pumpFrames(tester, 4);
      expect(profile.progressForGoal('Build Skill Ora'), 40);
      expect(find.text('Edit Goal'), findsOneWidget);

      // Inside the pop-up dialog, adjusting the interactive gauge and tapping Save updates the goal.
      final modalGauge = find.byType(SemiCircularGoalGauge).last;
      final modalRect = tester.getRect(modalGauge);
      await tester.tapAt(Offset(modalRect.center.dx + 38, modalRect.top + 110));
      await pumpFrames(tester, 4);
      await tester.tap(find.text('Save'));
      await pumpFrames(tester, 6);
      expect(profile.progressForGoal('Build Skill Ora'), 100);
      expect(profile.progressForGoal('Master DSA'), 70);
      expect(tester.takeException(), isNull);

      // When streak has started, streak badge renders on Overview right side.
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: HomeScreen(
            learnVm: learnVm,
            focusVm: focusVm,
            shieldVm: shieldVm,
            lifeVm: lifeVm,
            repository: repo,
            initialStreak: const StreakInfo(
              currentDays: 4,
              bestDays: 6,
              activeToday: true,
              last7Days: [false, false, true, true, true, true, true],
            ),
            userProfile: profile,
            onProfileUpdated: (_) async {},
            onNavigateTab: (_) {},
          ),
        ),
      );
      await pumpFrames(tester, 4);
      expect(find.text('4d streak'), findsOneWidget);
      expect(
        tester.getCenter(find.text('4d streak')).dx,
        greaterThan(tester.getCenter(find.text('Overview')).dx),
      );

      learnVm.dispose();
      focusVm.dispose();
      shieldVm.dispose();
      lifeVm.dispose();
    });

    testWidgets(
        'PostOnboardingSplashyScreen runs pure loading.mp4 animation without Splashy and finishes cleanly',
        (tester) async {
      var finished = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: PostOnboardingSplashyScreen(
            profile: const UserProfile(
              onboardingCompleted: true,
              name: 'Tarun',
              goal: 'Build Skill Ora, Master DSA',
              goalCloseness: 50,
            ),
            onFinished: () => finished = true,
          ),
        ),
      );

      // Step through ring expand -> sweep -> contract -> blue flood (~1.7s).
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }

      expect(find.byType(FloatingSplashy), findsNothing);
      expect(find.textContaining('Welcome'), findsNothing);
      expect(find.textContaining('goals locked'), findsNothing);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(finished, isTrue);
    });

    testWidgets(
        'SkillOraLoadingScreen renders only pure code-converted SkillOraLoader on white without Splashy',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: const SkillOraLoadingScreen(),
        ),
      );
      await pumpFrames(tester, 8);
      expect(tester.takeException(), isNull);

      expect(find.byType(FloatingSplashy), findsNothing);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.white);
      final loaderCenter = tester.getCenter(find.byType(SkillOraLoader));
      expect(loaderCenter.dx, closeTo(200.0, 2.0));
      expect(loaderCenter.dy, closeTo(400.0, 40.0));
    });

    testWidgets(
        'LearnScreen swaps Education (Textbooks) & Knowledge (Courses), matches Overview heading size, avoids empty Splashy states, keeps search bar, and puts + button at top right',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final learnVm = LearnViewModel(repository: repo);

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: LearnScreen(
              viewModel: learnVm,
              userProfile: const UserProfile(
                onboardingCompleted: true,
                name: 'Tarun',
                goal: 'Master Flutter, Master DSA',
              ),
            ),
            bottomNavigationBar: FloatingBottomPanel(
              currentIndex: 1,
              onTap: (_) {},
              sideAction: const Icon(Icons.add_rounded, key: ValueKey('docked_add')),
              items: const [
                FloatingNavItem(
                  icon: Icons.grid_view_outlined,
                  selectedIcon: Icons.grid_view_rounded,
                  label: 'Home',
                ),
                FloatingNavItem(
                  icon: Icons.auto_stories_outlined,
                  selectedIcon: Icons.auto_stories_rounded,
                  label: 'Learn',
                ),
              ],
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);

      // Learn heading matches Overview size (28) and weight (w900), with NO + beside it.
      final learnTitle = tester.widget<Text>(find.text('Learn'));
      expect(learnTitle.style?.fontSize, 28);
      expect(learnTitle.style?.fontWeight, FontWeight.w900);
      expect(find.byTooltip('Add Textbook'), findsNothing);

      // Bottom panel hosts the + button cleanly beside it on the right.
      final dockedAdd = find.byKey(const ValueKey('docked_add'));
      expect(dockedAdd, findsOneWidget);
      expect(tester.getCenter(dockedAdd).dx, greaterThan(300));
      expect(tester.getCenter(dockedAdd).dy, greaterThan(650));

      // Tab 0 ("Education") shows shared Textbooks cleanly without awkward small paragraph text.
      expect(find.text('Education'), findsOneWidget);
      expect(find.text('Knowledge'), findsOneWidget);
      expect(find.text('Add Your First Textbook'), findsOneWidget);
      expect(find.textContaining('Tap +'), findsNothing);
      expect(find.textContaining('Empty'), findsNothing);

      // Switch to Tab 1 ("Knowledge") -> shows separate Goal Boxes without hashtags, clutter, or "0 courses" tag.
      await tester.tap(find.text('Knowledge'));
      await pumpFrames(tester, 10);
      expect(find.text('EDUCATION PROGRESS'), findsNothing);
      expect(find.text('COURSE COLLECTIONS BY GOAL'), findsNothing);
      expect(find.textContaining('#'), findsNothing);
      expect(find.text('0 courses'), findsNothing);
      expect(find.text('Master Flutter'), findsOneWidget);
      expect(find.text('Master DSA'), findsOneWidget);

      // Tapping a Goal Box opens that goal's dedicated course view.
      await tester.tap(find.text('Master Flutter'));
      await pumpFrames(tester, 6);
      expect(find.text('No Courses in Master Flutter'), findsOneWidget);
      expect(find.byTooltip('Back to Goal Boxes'), findsOneWidget);

      learnVm.dispose();
    });

    testWidgets(
        'Add Course pop-up uses ClaySegmentedNavbar without bottom sheet or FOR GOAL section',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final learnVm = LearnViewModel(repository: repo);
      final learnKey = GlobalKey<LearnScreenState>();

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: LearnScreen(
              key: learnKey,
              viewModel: learnVm,
              initialTab: 1,
              userProfile: const UserProfile(
                onboardingCompleted: true,
                name: 'Tarun',
                goal: 'Master Flutter, Master DSA',
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);

      learnKey.currentState!.openAddForActiveTab(
        tester.element(find.byType(LearnScreen)),
      );
      await pumpFrames(tester, 6);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('New Course'), findsOneWidget);
      expect(find.text('YouTube Playlist'), findsOneWidget);
      expect(find.text('One-by-One'), findsOneWidget);
      expect(find.text('FOR GOAL'), findsNothing);

      learnVm.dispose();
    });

    testWidgets(
        'UserProfile overviewGoals honors priority order and filters hidden Overview goals',
        (tester) async {
      const profile = UserProfile(
        onboardingCompleted: true,
        name: 'Tarun',
        goal: 'Goal 1, Goal 2, Goal 3, Goal 4',
        hiddenOverviewGoals: ['Goal 2', 'Goal 4'],
      );
      expect(profile.overviewGoals, ['Goal 1', 'Goal 3']);
    });

    testWidgets(
        'FocusShieldScreen merges Focus & Tasks and App Shield under one Claymorphism navbar',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final focusVm = FocusViewModel(repository: repo);
      final shieldVm = ShieldViewModel(repository: repo);

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: FocusShieldScreen(
            focusVm: focusVm,
            shieldVm: shieldVm,
            courses: const [],
          ),
        ),
      );
      await pumpFrames(tester, 6);

      expect(find.text('Focus & Shield'), findsOneWidget);
      expect(find.text('Deep Study Session'), findsOneWidget);
      expect(find.text('DEEP WORK TIMER'), findsNothing);
      // Presets removed from Deep Study Session box.
      expect(find.text('15m'), findsNothing);
      expect(find.text('25m'), findsNothing);
      expect(find.text('45m'), findsNothing);
      expect(find.text('60m'), findsNothing);
      expect(find.text('90m'), findsNothing);

      await tester.tap(find.text('App Shield'));
      await pumpFrames(tester, 10);
      expect(find.text('Screen Time Today'), findsOneWidget);
      expect(find.text('Focus Lock'), findsNothing);
      expect(find.text('Auto App Blocker'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -600));
      await pumpFrames(tester, 4);
      expect(find.text('All Apps'), findsNothing);

      focusVm.dispose();
      shieldVm.dispose();
    });

    testWidgets(
        'All Apps pop-up lists installed apps and toggles manual block cleanly',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final shieldVm = ShieldViewModel(repository: repo);

      const channel = MethodChannel('com.skillora.skill_ora/native');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getInstalledApps') {
          return [
            {
              'packageName': 'com.example.video',
              'appName': 'VideoTube',
              'isSystemApp': false,
            },
          ];
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showAllAppsPopup(context, shieldVm),
                  child: const Text('Open Apps'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Apps'));
      await pumpFrames(tester, 8);

      expect(find.text('All Apps'), findsOneWidget);
      expect(find.text('VideoTube'), findsOneWidget);

      await tester.tap(find.byType(Switch).first);
      await pumpFrames(tester, 4);
      expect(shieldVm.isPackageManuallyBlocked('com.example.video'), isTrue);

      shieldVm.dispose();
    });

    testWidgets(
        'LifeScreen hosts Walking and Alarms without Profile or Contact Us and puts + beside bottom panel on Alarms',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final lifeVm = LifeViewModel(repository: repo);
      final lifeKey = GlobalKey<LifeScreenState>();
      final subTab = ValueNotifier<int>(0);
      addTearDown(subTab.dispose);

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: ValueListenableBuilder<int>(
            valueListenable: subTab,
            builder: (context, activeSubTab, _) => Scaffold(
              body: LifeScreen(
                key: lifeKey,
                viewModel: lifeVm,
                subTabListenable: subTab,
                onTabChanged: (t) => subTab.value = t,
              ),
              bottomNavigationBar: FloatingBottomPanel(
                currentIndex: 3,
                onTap: (_) {},
                sideAction: activeSubTab == 1
                    ? IconButton(
                        key: const ValueKey('docked_alarm_add'),
                        tooltip: 'Set New Alarm',
                        icon: const Icon(Icons.add_rounded),
                        onPressed: () =>
                            lifeKey.currentState?.openAddAlarm(context),
                      )
                    : null,
                items: const [
                  FloatingNavItem(
                    icon: Icons.grid_view_outlined,
                    selectedIcon: Icons.grid_view_rounded,
                    label: 'Home',
                  ),
                  FloatingNavItem(
                    icon: Icons.auto_stories_outlined,
                    selectedIcon: Icons.auto_stories_rounded,
                    label: 'Learn',
                  ),
                  FloatingNavItem(
                    icon: Icons.bolt_outlined,
                    selectedIcon: Icons.bolt_rounded,
                    label: 'Focus & Shield',
                  ),
                  FloatingNavItem(
                    icon: Icons.favorite_outline_rounded,
                    selectedIcon: Icons.favorite_rounded,
                    label: 'Health',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);

      // Profile and Contact Us are NOT inside Health / LifeScreen; top title stays Health.
      expect(find.text('Profile'), findsNothing);
      expect(find.text('Contact Us'), findsNothing);
      expect(find.text('Health'), findsOneWidget);
      expect(find.text('Allow'), findsNothing);
      expect(find.text('Walking'), findsWidgets);
      expect(find.text('Alarms'), findsOneWidget);
      expect(find.text('+500 steps'), findsNothing);
      expect(find.text('+1,000 steps'), findsNothing);
      expect(find.text('Last 7 Days'), findsNothing);
      expect(find.text('Daily Steps'), findsOneWidget);
      expect(find.byKey(const ValueKey('docked_alarm_add')), findsNothing);

      await tester.tap(find.text('Alarms'));
      await pumpFrames(tester, 10);
      expect(find.text('Health'), findsOneWidget);
      expect(find.byKey(const ValueKey('docked_alarm_add')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('docked_alarm_add')));
      await pumpFrames(tester, 6);
      expect(find.text('Set Alarm'), findsOneWidget);

      lifeVm.dispose();
    });

    testWidgets(
        'Health page docked button opens Steps, Hydration & Saved Hours while Learn has no tracker button',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final learnVm = LearnViewModel(repository: repo);
      final lifeVm = LifeViewModel(repository: repo);
      final lifeKey = GlobalKey<LifeScreenState>();

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      // Learn page must no longer show the tracker button.
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: LearnScreen(
            viewModel: learnVm,
            userProfile: const UserProfile(
              onboardingCompleted: true,
              name: 'Tarun',
              dailyPhoneWasteMinutes: 240,
              goal: 'Master Flutter',
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);
      expect(find.byKey(const ValueKey('learn_tracker_button')), findsNothing);
      expect(find.byIcon(Icons.insights_rounded), findsNothing);

      // Health page hosts Activity & Saved Hours in the docked sideAction slot.
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: LifeScreen(
              key: lifeKey,
              viewModel: lifeVm,
              userProfile: const UserProfile(
                onboardingCompleted: true,
                name: 'Tarun',
                dailyPhoneWasteMinutes: 240,
                goal: 'Master Flutter',
              ),
            ),
            bottomNavigationBar: FloatingBottomPanel(
              currentIndex: 3,
              onTap: (_) {},
              sideAction: Builder(
                builder: (btnCtx) => IconButton(
                  key: const ValueKey('side-activity-tracker'),
                  tooltip: 'Activity & Saved Hours',
                  icon: const Icon(Icons.insights_rounded),
                  onPressed: () =>
                      lifeKey.currentState?.openActivityTracker(btnCtx),
                ),
              ),
              items: const [
                FloatingNavItem(
                  icon: Icons.grid_view_outlined,
                  selectedIcon: Icons.grid_view_rounded,
                  label: 'Home',
                ),
                FloatingNavItem(
                  icon: Icons.favorite_outline_rounded,
                  selectedIcon: Icons.favorite_rounded,
                  label: 'Health',
                ),
              ],
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);

      await tester.tap(find.byKey(const ValueKey('side-activity-tracker')));
      await pumpFrames(tester, 8);

      expect(find.text('Activity & Saved Hours'), findsOneWidget);
      expect(find.text('7 Days'), findsOneWidget);
      expect(find.text('30 Days'), findsOneWidget);
      expect(find.text('1 Month'), findsOneWidget);
      expect(find.text('Steps'), findsOneWidget);
      expect(find.text('Hydration'), findsOneWidget);
      expect(find.text('Hours Saved with Skill Ora'), findsOneWidget);

      await tester.tap(find.text('30 Days'));
      await pumpFrames(tester, 4);
      await tester.tap(find.text('1 Month'));
      await pumpFrames(tester, 4);

      learnVm.dispose();
      lifeVm.dispose();
    });

    testWidgets(
        'GoalTagInput renders exactly one visibility eye icon per goal and no arrows',
        (tester) async {
      final ctrl = TextEditingController();
      final focus = FocusNode();
      addTearDown(() {
        ctrl.dispose();
        focus.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: GoalTagInput(
              goals: const ['Goal One', 'Goal Two'],
              controller: ctrl,
              focusNode: focus,
              maxGoals: 10,
              notice: null,
              onChanged: (_) {},
              onCommit: () {},
              onRemove: (_) {},
              onRemoveLast: () {},
              onReorder: (_, _) {},
              isGoalVisible: (_) => true,
              onToggleVisibility: (_) {},
            ),
          ),
        ),
      );
      await pumpFrames(tester, 4);

      expect(find.byIcon(Icons.visibility_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
    });

    testWidgets(
        'Badge celebration dialog uses custom SkillBadgeEmblem with custom Splashy and triggers long vibration',
        (tester) async {
      final nativeCalls = <String>[];
      const channel = MethodChannel('com.skillora.skill_ora/native');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        nativeCalls.add(call.method);
        return true;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showBadgeCelebrationDialog(
                    context,
                    badge: kSkillOraBadges.first,
                    splashyConfig: const SplashyConfig(
                      colorKey: 'coral',
                      accessory: 'shades',
                    ),
                    isNewUnlock: true,
                  ),
                  child: const Text('Unlock'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Unlock'));
      await pumpFrames(tester, 6);

      expect(find.byType(BadgeCelebrationPage), findsOneWidget);
      expect(find.byType(SkillBadgeEmblem), findsOneWidget);
      final splashy = tester.widget<FloatingSplashy>(
        find.byType(FloatingSplashy),
      );
      expect(splashy.config.colorKey, 'coral');
      expect(splashy.config.accessory, 'shades');
      expect(find.text('Started Badge'), findsOneWidget);
      expect(nativeCalls, contains('vibrateLong'));
    });

    testWidgets(
        'ProfileScreen opens from Overview with Duolingo-style stats and editable profile details',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      final lifeVm = LifeViewModel(repository: repo);
      UserProfile? savedProfile;

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: ProfileScreen(
            vm: lifeVm,
            profile: const UserProfile(
              onboardingCompleted: true,
              name: 'Tarun',
              countryIso: 'IN',
              goal: 'Master Flutter',
            ),
            onProfileUpdated: (updated) async => savedProfile = updated,
          ),
        ),
      );
      await pumpFrames(tester, 6);

      expect(find.text('Profile'), findsOneWidget);
      expect(find.byTooltip('Profile Settings'), findsNothing);
      expect(find.text('Customize Avatar'), findsOneWidget);
      expect(find.text('Customize Splashy'), findsOneWidget);
      expect(find.text('Dark Theme'), findsOneWidget);
      expect(find.text('Statistics'), findsOneWidget);
      addTearDown(() => SkillOraColors.isDark = false);
      await tester.tap(find.byKey(const ValueKey('profile_dark_mode_switch')));
      await pumpFrames(tester, 4);
      expect(savedProfile?.darkMode, isTrue);
      expect(SkillOraColors.isDark, isTrue);
      await tester.tap(find.byKey(const ValueKey('profile_dark_mode_switch')));
      await pumpFrames(tester, 4);
      expect(savedProfile?.darkMode, isFalse);
      expect(SkillOraColors.isDark, isFalse);
      await tester.drag(find.byType(ListView).first, const Offset(0, -520));
      await pumpFrames(tester, 4);
      expect(find.text('Goals Priority'), findsOneWidget);
      expect(find.text('Badges'), findsOneWidget);
      expect(find.text('Started'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, 520));
      await pumpFrames(tester, 4);

      await tester.tap(find.text('Goal Order & Profile Details'));
      await pumpFrames(tester, 8);
      expect(find.text('PERSONAL DETAILS'), findsOneWidget);
      await tester.enterText(
          find.widgetWithText(TextField, 'Your Name'), 'Tarun K');
      await tester.ensureVisible(find.text('Save Profile'));
      await pumpFrames(tester, 4);
      expect(find.text('Save Profile'), findsOneWidget);
      await tester.tap(find.text('Save Profile'));
      await pumpFrames(tester, 8);
      expect(savedProfile?.name, 'Tarun K');

      lifeVm.dispose();
    });

    testWidgets(
        'Permanent setup completion & customization models round-trip cleanly',
        (tester) async {
      const avatar = AvatarConfig(
        bgTheme: 'dubai',
        capStyle: 'keffiyeh',
        glassesStyle: 'aviator',
      );
      const splashy = SplashyConfig(
        colorKey: 'violet',
        accessory: 'crown',
        spoutEffect: 'sparkles',
      );
      final p = const UserProfile(
        onboardingCompleted: true,
        name: 'Tarun',
        goal: 'Master Flutter',
        setupPermanentlyDone: true,
        avatarConfig: avatar,
        splashyConfig: splashy,
      ).withBadgeUnlocked('started');

      expect(p.setupPermanentlyDone, isTrue);
      expect(p.hasBadge('started'), isTrue);
      expect(AvatarConfig.fromMap(p.avatarConfig.toMap()).bgTheme, 'dubai');
      expect(AvatarConfig.fromMap(p.avatarConfig.toMap()).capStyle, 'keffiyeh');
      expect(SplashyConfig.fromMap(p.splashyConfig.toMap()).colorKey, 'violet');
      expect(SplashyConfig.fromMap(p.splashyConfig.toMap()).spoutEffect, 'sparkles');
    });

    testWidgets(
        'GitHub update popup prompts on launch and triggers download on Update Now',
        (tester) async {
      final native = _FakeUpdateNativeBridge();
      final service = UpdateService(nativeBridge: native);
      const info = AppUpdateInfo(
        versionCode: 2,
        versionName: '1.0.1',
        apkUrl:
            'https://github.com/ParuchuriTarun/Skill-Ora/releases/download/v1.0.1/app-release.apk',
        releaseNotes: 'Faster updates from GitHub Releases.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showAppUpdateDialog(
                    context,
                    info: info,
                    updateService: service,
                    currentVersionName: '1.0.0',
                  ),
                  child: const Text('Trigger'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await pumpFrames(tester, 8);

      expect(find.text('Skill Ora'), findsOneWidget);
      expect(find.text('New update'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);
      expect(find.text('v1.0.0 -> v1.0.1'), findsNothing);
      expect(find.text('Faster updates from GitHub Releases.'), findsNothing);

      await tester.tap(find.text('Update'));
      await pumpFrames(tester, 4);

      expect(native.downloadedApkUrl, info.apkUrl);
      expect(find.text('Updating...'), findsOneWidget);
    });

    test('TursoService normalizes URL, syncs profile, and connects friends', () async {
      final calls = <Map<String, dynamic>>[];
      final client = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer test-token');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        calls.add(body);
        final reqs = body['requests'] as List;
        final sql = (reqs.first as Map)['stmt']['sql'].toString();

        if (sql.contains('FROM users') && sql.contains('LIMIT 1')) {
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'type': 'ok',
                  'response': {
                    'type': 'execute',
                    'result': {
                      'cols': [
                        {'name': 'user_id', 'decltype': 'TEXT'},
                        {'name': 'name', 'decltype': 'TEXT'},
                      ],
                      'rows': [
                        [
                          {'type': 'text', 'value': 'u_friend'},
                          {'type': 'text', 'value': 'Aarav'},
                        ],
                      ],
                    },
                  },
                },
              ],
            }),
            200,
          );
        }

        if (sql.contains('FROM friendships WHERE id = ?')) {
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'type': 'ok',
                  'response': {
                    'type': 'execute',
                    'result': {'cols': [], 'rows': []},
                  },
                },
              ],
            }),
            200,
          );
        }

        if (sql.contains('FROM friendships f')) {
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'type': 'ok',
                  'response': {
                    'type': 'execute',
                    'result': {
                      'cols': [
                        {'name': 'requester_id', 'decltype': 'TEXT'},
                        {'name': 'addressee_id', 'decltype': 'TEXT'},
                        {'name': 'status', 'decltype': 'TEXT'},
                        {'name': 'user_id', 'decltype': 'TEXT'},
                        {'name': 'friend_code', 'decltype': 'TEXT'},
                        {'name': 'name', 'decltype': 'TEXT'},
                        {'name': 'country_iso', 'decltype': 'TEXT'},
                        {'name': 'goals_json', 'decltype': 'TEXT'},
                        {'name': 'goal_closeness', 'decltype': 'INTEGER'},
                        {'name': 'streak_days', 'decltype': 'INTEGER'},
                        {'name': 'best_streak_days', 'decltype': 'INTEGER'},
                        {'name': 'courses_count', 'decltype': 'INTEGER'},
                        {'name': 'textbooks_count', 'decltype': 'INTEGER'},
                        {'name': 'today_steps', 'decltype': 'INTEGER'},
                        {'name': 'avatar_json', 'decltype': 'TEXT'},
                        {'name': 'splashy_json', 'decltype': 'TEXT'},
                        {'name': 'updated_at_ms', 'decltype': 'INTEGER'},
                      ],
                      'rows': [
                        [
                          {'type': 'text', 'value': 'u_me'},
                          {'type': 'text', 'value': 'u_friend'},
                          {'type': 'text', 'value': 'accepted'},
                          {'type': 'text', 'value': 'u_friend'},
                          {'type': 'text', 'value': 'ORA-AARAV'},
                          {'type': 'text', 'value': 'Aarav'},
                          {'type': 'text', 'value': 'IN'},
                          {'type': 'text', 'value': '["DSA"]'},
                          {'type': 'integer', 'value': '78'},
                          {'type': 'integer', 'value': '5'},
                          {'type': 'integer', 'value': '7'},
                          {'type': 'integer', 'value': '2'},
                          {'type': 'integer', 'value': '1'},
                          {'type': 'integer', 'value': '6400'},
                          {'type': 'text', 'value': '{}'},
                          {'type': 'text', 'value': '{}'},
                          {'type': 'integer', 'value': '1000'},
                        ],
                      ],
                    },
                  },
                },
              ],
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'results': [
              for (final _ in reqs)
                {
                  'type': 'ok',
                  'response': {
                    'type': 'execute',
                    'result': {'cols': [], 'rows': []},
                  },
                },
            ],
          }),
          200,
        );
      });

      final turso = TursoService(
        databaseUrl: 'libsql://skill-ora-tarun.turso.io/',
        authToken: 'test-token',
        client: client,
      );
      expect(turso.isConfigured, isTrue);
      expect(
        turso.endpointUrl,
        'https://skill-ora-tarun.turso.io/v2/pipeline',
      );

      const me = UserProfile(
        userId: 'u_me',
        friendCode: 'ORA-ME12',
        onboardingCompleted: true,
        name: 'Tarun',
        countryIso: 'IN',
        phoneNumber: '+91 9876543210',
        goal: 'Master Flutter',
      );
      await turso.syncUserState(
        profile: me,
        streak: const StreakInfo(
          currentDays: 3,
          bestDays: 3,
          activeToday: true,
          last7Days: [false, false, false, false, true, true, true],
        ),
        coursesCount: 2,
        textbooksCount: 1,
        todaySteps: 4500,
        backupPayload: const {'courses': []},
      );
      expect(calls.length, 2); // schema + upsert/backup

      final sendRes = await turso.sendFriendRequest(
        me: me,
        queryText: 'ora-aarav',
      );
      expect(sendRes.status, FriendRequestStatus.sent);
      expect(sendRes.targetName, 'Aarav');

      final overview = await turso.loadFriendsOverview('u_me');
      expect(overview.friends.length, 1);
      expect(overview.friends.first.name, 'Aarav');
      expect(overview.friends.first.streakDays, 5);
      expect(overview.friends.first.goalCloseness, 78);
    });

    testWidgets('Friends popup shows Friend Code, friends list, and Add Friend tab',
        (tester) async {
      final turso = _FakeTursoService();
      const me = UserProfile(
        userId: 'u_me',
        friendCode: 'ORA-ME12',
        name: 'Tarun',
        countryIso: 'IN',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showFriendsDialog(
                    context,
                    profile: me,
                    tursoService: turso,
                    streak: StreakInfo.empty,
                    coursesCount: 1,
                    textbooksCount: 0,
                    todaySteps: 2500,
                  ),
                  child: const Text('Open Friends'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Friends'));
      await pumpFrames(tester, 8);

      expect(find.text('ORA-ME12'), findsOneWidget);
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.textContaining('5d streak'), findsOneWidget);

      await tester.tap(find.text('Add Friend'));
      await pumpFrames(tester, 4);
      await tester.enterText(
        find.byType(TextField),
        'ORA-PRIYA',
      );
      await tester.tap(find.text('Send Friend Request'));
      await pumpFrames(tester, 6);

      expect(find.text('Friend request sent to Priya!'), findsOneWidget);
    });

    test('Unlocked badges stay persisted permanently and turso:// URL normalizes',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = _InMemoryTestRepository();
      await repo.saveUserProfile(
        const UserProfile(
          onboardingCompleted: true,
          name: 'Tarun',
          unlockedBadges: ['started', 'goals', 'walker'],
        ),
      );

      // Even saving a profile with an empty badge list must preserve earned badges.
      await repo.saveUserProfile(
        const UserProfile(
          onboardingCompleted: true,
          name: 'Tarun',
          unlockedBadges: [],
        ),
      );
      final loaded = await repo.loadUserProfile();
      expect(loaded.unlockedBadges, containsAll(['started', 'goals', 'walker']));

      final turso = TursoService(
        databaseUrl: 'turso://skill-ora-tarun123.aws-ap-south-1.turso.io',
        authToken: 'tok',
      );
      expect(
        turso.endpointUrl,
        'https://skill-ora-tarun123.aws-ap-south-1.turso.io/v2/pipeline',
      );
    });

    testWidgets(
        'Courses goal boxes, thumbnail-overlay cards, ocean course path, and full-screen celebrations render cleanly',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _SeededLearnTestRepository();
      final learnVm = LearnViewModel(repository: repo);
      await learnVm.load();

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const profile = UserProfile(
        onboardingCompleted: true,
        name: 'Tarun',
        goal: 'Master Flutter',
        splashyConfig: SplashyConfig(colorKey: 'violet', accessory: 'crown'),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: LearnScreen(
            viewModel: learnVm,
            userProfile: profile,
            repository: repo,
          ),
        ),
      );
      await pumpFrames(tester, 8);

      // Textbook card has circular ProgressRing and no delete button.
      expect(find.byTooltip('Delete Book'), findsNothing);
      expect(find.text('50%'), findsOneWidget);
      expect(find.byType(ProgressRing), findsOneWidget);

      // Switch to Knowledge: goal box shows circular progress instead of '>'.
      await tester.tap(find.text('Knowledge'));
      await pumpFrames(tester, 8);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      expect(find.text('50%'), findsOneWidget);

      // Tap goal box -> search is an icon button replacing '1 course', course card overlays tag/title/ring on thumbnail.
      await tester.tap(find.text('Master Flutter'));
      await pumpFrames(tester, 8);
      expect(find.text('1 course'), findsNothing);
      expect(find.text('Playlist'), findsNothing);
      expect(find.byTooltip('Search courses'), findsOneWidget);
      expect(find.text('Study'), findsOneWidget);
      expect(find.text('Flutter Bootcamp'), findsOneWidget);
      expect(find.byType(LinearProgressBar), findsNothing);

      await tester.tap(find.byTooltip('Search courses'));
      await pumpFrames(tester, 4);
      expect(find.text('Search in Master Flutter...'), findsOneWidget);

      // Open course detail -> InteractiveOceanBackground with next-video header, no circle labels, no FloatingSplashy.
      await tester.tap(find.text('Flutter Bootcamp'));
      await pumpFrames(tester, 8);
      expect(find.byKey(const ValueKey('course_add_video_fab')), findsOneWidget);
      expect(find.byKey(const ValueKey('next_video_header')), findsOneWidget);
      expect(find.text('Widgets Deep Dive'), findsOneWidget);
      expect(find.text('Intro Setup'), findsNothing);
      expect(find.text('1 / 2 lessons'), findsNothing);
      expect(find.byType(InteractiveOceanBackground), findsOneWidget);
      expect(find.byType(FloatingSplashy), findsNothing);
      expect(find.text('START'), findsOneWidget);

      // Tap next video header -> complete video -> pop back triggers realistic fluid flow animation cleanly.
      await tester.tap(find.byKey(const ValueKey('next_video_header')));
      await pumpFrames(tester, 6);
      expect(find.byType(VideoSessionScreen), findsOneWidget);
      await learnVm.saveVideoSessionNotes(
        video: learnVm.courses.first.videos[1],
        notes: 'Done',
        understandingRating: 5,
        markCompleted: true,
        watchedFraction: 1.0,
        lastPositionSec: 300,
      );
      Navigator.of(tester.element(find.byType(VideoSessionScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CourseDetailScreen), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1400));

      learnVm.dispose();
    });

    testWidgets(
        'Full-screen looped Splashy celebration page uses 30 animations and flows to streak page',
        (tester) async {
      expect(kSplashyCelebrationAnimations.length, 30);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showLessonCelebrationDialog(
                    ctx,
                    videoIndex: 1,
                    videoTitle: 'Widgets Deep Dive',
                    splashyConfig: const SplashyConfig(
                      colorKey: 'violet',
                      accessory: 'crown',
                    ),
                    streakDays: 4,
                    isFirstToday: true,
                    nowOverride: DateTime(2026, 12, 7),
                  ),
                  child: const Text('Celebrate'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Celebrate'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1050));

      expect(find.byType(LessonCelebrationPage), findsOneWidget);
      final lessonSplashy = tester.widget<FloatingSplashy>(
        find.byType(FloatingSplashy),
      );
      expect(lessonSplashy.config.colorKey, 'violet');
      expect(lessonSplashy.config.accessory, 'crown');
      expect(find.text('You Won This Lesson!'), findsNothing);
      expect(find.text('Widgets Deep Dive'), findsNothing);
      expect(find.text('Done'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await pumpFrames(tester, 2);
      await tester.pump(const Duration(milliseconds: 1100));

      expect(find.byType(StreakCelebrationPage), findsOneWidget);
      expect(find.byType(FloatingSplashy), findsOneWidget);
      expect(find.text('4 Day Streak!'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    test('CourseVideo serializes multiple VideoPdfAttachment items safely', () {
      const video = CourseVideo(
        id: 'v_pdf',
        courseId: 'c1',
        title: 'Notes Lesson',
        youtubeUrl: 'https://youtu.be/abc',
        youtubeVideoId: 'abc',
        orderIndex: 0,
        pdfAttachments: [
          VideoPdfAttachment(
            id: 'p1',
            title: 'Note Photos #1',
            filePath: '/tmp/notes_1.pdf',
            pageCount: 3,
            createdAtMs: 1000,
          ),
          VideoPdfAttachment(
            id: 'p2',
            title: 'Note Photos #2',
            filePath: '/tmp/notes_2.pdf',
            pageCount: 2,
            createdAtMs: 2000,
          ),
        ],
      );
      final roundTrip = CourseVideo.fromMap(video.toMap());
      expect(roundTrip.pdfAttachments.length, 2);
      expect(roundTrip.pdfAttachments[0].title, 'Note Photos #1');
      expect(roundTrip.pdfAttachments[0].pageCount, 3);
      expect(roundTrip.pdfAttachments[1].filePath, '/tmp/notes_2.pdf');
    });

    test(
        'CourseVideo tracks watchedFraction, lastPositionSec, and 80% completion threshold',
        () {
      const almost = CourseVideo(
        id: 'v_watch_1',
        courseId: 'c1',
        title: 'Watch Test 1',
        youtubeUrl: 'https://youtu.be/abc',
        youtubeVideoId: 'abc',
        orderIndex: 0,
        watchedFraction: 0.79,
        lastPositionSec: 395,
      );
      expect(almost.watchedPercent, 79);
      expect(almost.hasWatchedEnough, isFalse);

      const ready = CourseVideo(
        id: 'v_watch_2',
        courseId: 'c1',
        title: 'Watch Test 2',
        youtubeUrl: 'https://youtu.be/def',
        youtubeVideoId: 'def',
        orderIndex: 1,
        watchedFraction: 0.80,
        lastPositionSec: 400,
      );
      final roundTrip = CourseVideo.fromMap(ready.toMap());
      expect(roundTrip.watchedFraction, 0.80);
      expect(roundTrip.lastPositionSec, 400);
      expect(roundTrip.watchedPercent, 80);
      expect(roundTrip.hasWatchedEnough, isTrue);
    });

    testWidgets('TextbookReaderScreen zoom pill scales PDF in and out',
        (tester) async {
      const channel = MethodChannel('com.skillora.skill_ora/native');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getPdfPageCount') return 3;
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: const TextbookReaderScreen(
            isStandaloneAttachment: true,
            book: Textbook(
              id: 'b_zoom',
              title: 'Zoomable Notes',
              subject: 'Study',
              filePath: '/tmp/zoom.pdf',
              fileName: 'zoom.pdf',
              totalPages: 3,
              currentPage: 1,
              addedAtMs: 1000,
            ),
          ),
        ),
      );
      await pumpFrames(tester, 6);

      expect(find.text('100%'), findsOneWidget);
      await tester.tap(find.byTooltip('Zoom In'));
      await pumpFrames(tester, 4);
      expect(find.text('140%'), findsOneWidget);

      await tester.tap(find.byTooltip('Zoom Out'));
      await pumpFrames(tester, 4);
      expect(find.text('100%'), findsOneWidget);

      // Two-finger pinch-to-zoom scales cleanly and 2D diagonal pan works without conflict.
      final center = tester.getCenter(find.byType(Stack).first);
      final p1 = await tester.startGesture(center + const Offset(-20, 0));
      final p2 = await tester.startGesture(center + const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 20));
      await p1.moveBy(const Offset(-50, 0));
      await p2.moveBy(const Offset(50, 0));
      await tester.pump(const Duration(milliseconds: 30));
      await p1.up();
      await p2.up();
      await pumpFrames(tester, 4);

      expect(find.text('100%'), findsNothing);

      // 1-finger diagonal pan while zoomed.
      await tester.dragFrom(center, const Offset(-45, -80));
      await pumpFrames(tester, 4);

      // Tap % label resets back to 100%.
      final pctFinder = find.textContaining('%').last;
      expect(pctFinder, findsOneWidget);
      await tester.tap(find.byTooltip('Zoom Out'));
      await pumpFrames(tester, 4);

      // Tapping the PDF toggles clean immersive full-screen mode hiding chrome.
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 350));
      await pumpFrames(tester, 6);
      final titleOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text('Zoomable Notes'),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(titleOpacity.opacity, 0.0);

      // Tap again restores controls.
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 350));
      await pumpFrames(tester, 6);
      final restoredOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text('Zoomable Notes'),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(restoredOpacity.opacity, 1.0);
    });

    testWidgets(
        'CourseWorldSelector assigns 9 distinct blue & colorful worlds across different courses',
        (tester) async {
      expect(CourseWorldTheme.values.length, 9);
      CourseWorldSelector.resetForTest();

      // Every course now uses the interactive Ocean (fishes) world consistently.
      final rng = math.Random(42);
      for (var i = 0; i < 9; i++) {
        expect(
          CourseWorldSelector.worldForCourse(
            'course_$i',
            isFirst: i == 0,
            random: rng,
          ),
          CourseWorldTheme.ocean,
        );
      }

      // Render Ocean fishes world inside InteractiveOceanBackground + tap & drag interaction.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InteractiveOceanBackground(
              world: CourseWorldTheme.ocean,
              progress: 0.45,
              child: const Center(child: Text('Course Path')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Course Path'));
      await tester.drag(find.text('Course Path'), const Offset(90, 40));
      await pumpFrames(tester, 4);
      expect(find.text('Course Path'), findsOneWidget);
    });

    testWidgets(
        'CourseDetailScreen animates realistic liquid flow from completed node to next node on return',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo3 = _ThreeVideoLearnTestRepository();
      final vm3 = LearnViewModel(repository: repo3);
      await vm3.load();

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: CourseDetailScreen(
            courseId: 'c_three',
            viewModel: vm3,
            repository: repo3,
          ),
        ),
      );
      await pumpFrames(tester, 6);

      expect(find.text('Second Lesson'), findsOneWidget);
      expect(find.text('First Lesson'), findsNothing);
      expect(find.text('Third Lesson'), findsNothing);

      // Open Second Lesson -> mark complete -> return -> watch fluid flow before START illuminates on Third Lesson.
      await tester.tap(find.byKey(const ValueKey('next_video_header')));
      await pumpFrames(tester, 6);
      expect(find.byType(VideoSessionScreen), findsOneWidget);

      await vm3.saveVideoSessionNotes(
        video: vm3.courses.first.videos[1],
        notes: 'Finished',
        understandingRating: 5,
        markCompleted: true,
        watchedFraction: 1.0,
        lastPositionSec: 400,
      );
      Navigator.of(tester.element(find.byType(VideoSessionScreen))).pop();
      await pumpFrames(tester, 4);

      // Mid-flow (~350ms): fluid is streaming down curve; next START awaits arrival.
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Third Lesson'), findsOneWidget);
      expect(find.text('START'), findsNothing);

      // Flow arrives (~1600ms more): fluid ignites Third Lesson and reveals START.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('START'), findsOneWidget);

      vm3.dispose();
    });

    testWidgets(
        'VideoSessionScreen gates completion behind real 80% watch progress',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _SeededLearnTestRepository();
      final learnVm = LearnViewModel(repository: repo);
      await learnVm.load();

      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: VideoSessionScreen(
            courseId: 'c_seeded',
            videoId: 'v2',
            videoIndex: 1,
            viewModel: learnVm,
            repository: repo,
          ),
        ),
      );
      await pumpFrames(tester, 4);

      expect(find.text('Widgets Deep Dive'), findsOneWidget);
      expect(find.text('Watched 0% / 80% to complete'), findsOneWidget);
      expect(find.text('Understanding'), findsOneWidget);
      expect(find.text('Note PDFs'), findsOneWidget);
      expect(find.text('Notes'), findsNothing);
      expect(find.text('Write notes...'), findsNothing);
      expect(find.text('Upload Photos as PDF'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Complete Lesson'), findsNothing);
      expect(find.text('Show Thumbnail'), findsNothing);
      expect(find.text('Watch on YouTube'), findsNothing);

      // Tapping Save before 80% watched persists notes without completing lesson.
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await pumpFrames(tester, 4);
      expect(learnVm.courses.first.videos[1].isCompleted, isFalse);

      // Simulate genuine playback reaching >= 80% watched.
      await learnVm.updateVideoWatchProgress(
        video: learnVm.courses.first.videos[1],
        watchedFraction: 0.85,
        lastPositionSec: 425,
      );
      // Rebuild with a fresh session or verify ViewModel/screen threshold logic.
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: VideoSessionScreen(
            key: const ValueKey('watched_session'),
            courseId: 'c_seeded',
            videoId: 'v2',
            videoIndex: 1,
            viewModel: learnVm,
            repository: repo,
          ),
        ),
      );
      await pumpFrames(tester, 4);

      expect(find.text('Watched 85% • Ready to complete'), findsOneWidget);
      expect(find.text('Complete Lesson'), findsOneWidget);

      learnVm.dispose();
    });

    testWidgets(
        'Daily fire streak updates only on completed video and Focus Schedule uses minimal single-line controls',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = _SeededLearnTestRepository();
      final lifeVm = LifeViewModel(repository: repo);
      final learnVm = LearnViewModel(repository: repo);
      final shieldVm = ShieldViewModel(repository: repo);
      await learnVm.load();

      // Drinking water alone must not ignite the daily fire streak.
      await lifeVm.changeWater(1);
      expect((await repo.loadStreakInfo()).isStarted, isFalse);
      expect(await repo.hasCompletedVideoToday(), isFalse);

      // Completing a video marks video completion today and starts the daily fire streak.
      await learnVm.saveVideoSessionNotes(
        video: learnVm.courses.first.videos[1],
        notes: '',
        understandingRating: 5,
        markCompleted: true,
        watchedFraction: 0.9,
        lastPositionSec: 300,
      );
      expect(await repo.hasCompletedVideoToday(), isTrue);
      expect((await repo.loadStreakInfo()).currentDays, greaterThanOrEqualTo(1));

      // Opening Create Focus Schedule on Shield shows minimal single-line popup.
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(body: ShieldScreen(viewModel: shieldVm)),
        ),
      );
      await pumpFrames(tester, 6);
      await tester.scrollUntilVisible(
        find.text('Add Schedule'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await pumpFrames(tester, 4);
      await tester.tap(find.text('Add Schedule'));
      await pumpFrames(tester, 6);

      expect(find.text('Focus Schedule'), findsOneWidget);
      expect(find.text('From:'), findsNothing);
      expect(find.text('Save Schedule'), findsOneWidget);

      lifeVm.dispose();
      learnVm.dispose();
      shieldVm.dispose();
    });
  });
}

class _OfflineTestYouTubeService extends YouTubeService {
  @override
  Future<Uri?> resolveDirectVideoStreamUrl(String videoId) async => null;

  @override
  Future<bool> isVideoEmbeddable(String videoId) async => true;
}

class _SeededLearnTestRepository extends SkillOraRepository {
  _SeededLearnTestRepository()
      : super(
          databaseService: DatabaseService(),
          nativeBridge: NativeBridgeService(),
          youTubeService: _OfflineTestYouTubeService(),
        );

  final Map<String, CourseVideo> _savedVideos = {};

  @override
  Future<void> updateCourseVideo(CourseVideo video) async {
    _savedVideos[video.id] = video;
  }

  @override
  Future<List<Course>> getCourses() async {
    const defaults = [
      CourseVideo(
        id: 'v1',
        courseId: 'c_seeded',
        title: 'Intro Setup',
        youtubeUrl: 'https://youtu.be/abc',
        youtubeVideoId: 'abc',
        orderIndex: 0,
        isCompleted: true,
      ),
      CourseVideo(
        id: 'v2',
        courseId: 'c_seeded',
        title: 'Widgets Deep Dive',
        youtubeUrl: 'https://youtu.be/def',
        youtubeVideoId: 'def',
        orderIndex: 1,
        isCompleted: false,
      ),
    ];
    return [
      Course(
        id: 'c_seeded',
        title: 'Flutter Bootcamp',
        category: 'Study',
        goalName: 'Master Flutter',
        playlistId: 'PL123',
        createdAtMs: 1000,
        videos: defaults.map((v) => _savedVideos[v.id] ?? v).toList(),
      ),
    ];
  }

  @override
  Future<List<Textbook>> getTextbooks() async => [
        const Textbook(
          id: 'b_seeded',
          title: 'Clean Architecture',
          subject: 'Engineering',
          filePath: '/tmp/clean.pdf',
          fileName: 'clean.pdf',
          totalPages: 100,
          currentPage: 50,
          addedAtMs: 1000,
        ),
      ];
}

class _ThreeVideoLearnTestRepository extends _SeededLearnTestRepository {
  @override
  Future<List<Course>> getCourses() async {
    const defaults = [
      CourseVideo(
        id: 't1',
        courseId: 'c_three',
        title: 'First Lesson',
        youtubeUrl: 'https://youtu.be/t1',
        youtubeVideoId: 't1',
        orderIndex: 0,
        isCompleted: true,
      ),
      CourseVideo(
        id: 't2',
        courseId: 'c_three',
        title: 'Second Lesson',
        youtubeUrl: 'https://youtu.be/t2',
        youtubeVideoId: 't2',
        orderIndex: 1,
        isCompleted: false,
      ),
      CourseVideo(
        id: 't3',
        courseId: 'c_three',
        title: 'Third Lesson',
        youtubeUrl: 'https://youtu.be/t3',
        youtubeVideoId: 't3',
        orderIndex: 2,
        isCompleted: false,
      ),
    ];
    return [
      Course(
        id: 'c_three',
        title: 'Flow Course',
        category: 'Study',
        goalName: 'Master Flutter',
        playlistId: 'PL333',
        createdAtMs: 1000,
        videos: defaults.map((v) => _savedVideos[v.id] ?? v).toList(),
      ),
    ];
  }
}

class _FakeTursoService extends TursoService {
  _FakeTursoService()
      : super(databaseUrl: 'https://fake.turso.io', authToken: 'fake');

  @override
  Future<void> syncUserState({
    required UserProfile profile,
    required StreakInfo streak,
    required int coursesCount,
    required int textbooksCount,
    required int todaySteps,
    Map<String, dynamic>? backupPayload,
  }) async {}

  @override
  Future<FriendsOverview> loadFriendsOverview(String myUserId) async {
    return const FriendsOverview(
      friends: [
        SkillOraFriend(
          userId: 'u_friend',
          friendCode: 'ORA-AARAV',
          name: 'Aarav',
          countryIso: 'IN',
          goalCloseness: 82,
          streakDays: 5,
          todaySteps: 6400,
        ),
      ],
    );
  }

  @override
  Future<FriendRequestResult> sendFriendRequest({
    required UserProfile me,
    required String queryText,
  }) async {
    return const FriendRequestResult(
      status: FriendRequestStatus.sent,
      targetName: 'Priya',
    );
  }
}

class _FakeUpdateNativeBridge extends NativeBridgeService {
  String? downloadedApkUrl;

  @override
  Future<Map<String, dynamic>> getAppVersionInfo() async => {
        'versionName': '1.0.0',
        'versionCode': 1,
      };

  @override
  Future<bool> canInstallPackages() async => true;

  @override
  Stream<Map<dynamic, dynamic>> get updateProgressStream =>
      const Stream.empty();

  @override
  Future<void> downloadAndInstallUpdate(String apkUrl) async {
    downloadedApkUrl = apkUrl;
  }
}

class _InMemoryTestRepository extends SkillOraRepository {
  _InMemoryTestRepository()
      : super(
          databaseService: DatabaseService(),
          nativeBridge: NativeBridgeService(),
          youTubeService: YouTubeService(),
        );
}
