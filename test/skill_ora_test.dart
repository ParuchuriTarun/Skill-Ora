import 'dart:convert';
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
import 'package:skill_ora/domain/models/textbook.dart';
import 'package:skill_ora/ui/core/app_theme.dart';
import 'package:skill_ora/ui/core/widgets/badge_celebration_dialog.dart';
import 'package:skill_ora/ui/core/widgets/friends_dialog.dart';
import 'package:skill_ora/ui/core/widgets/lesson_celebration_dialog.dart';
import 'package:skill_ora/ui/core/widgets/progress_ring.dart';
import 'package:skill_ora/ui/core/widgets/semi_circular_gauge.dart';
import 'package:skill_ora/ui/core/widgets/skill_badge_emblem.dart';
import 'package:skill_ora/ui/core/widgets/skill_ora_loader.dart';
import 'package:skill_ora/ui/core/widgets/splashy_loading_screen.dart';
import 'package:skill_ora/ui/core/widgets/update_dialog.dart';
import 'package:skill_ora/ui/features/focus/view_models/focus_view_model.dart';
import 'package:skill_ora/ui/features/focus/views/focus_shield_screen.dart';
import 'package:skill_ora/ui/features/home/views/home_screen.dart';
import 'package:skill_ora/ui/features/learn/view_models/learn_view_model.dart';
import 'package:skill_ora/ui/features/learn/views/learn_screen.dart';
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

    testWidgets('walks through all 5 pages and saves profile', (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      // Page 1: Country
      expect(find.text('Where are you from?'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'India');
      await pumpFrames(tester, 4);
      await tester.tap(
        find.descendant(
          of: find.byType(ListView),
          matching: find.text('India'),
        ),
      );
      await pumpFrames(tester, 4);
      await tester.tap(find.text('Continue'));
      await pumpFrames(tester);

      // Page 2: Phone Number
      expect(find.text('Enter your phone number'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        isNull,
      );
      await tester.enterText(find.byType(TextField), '9876543210');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Continue'));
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
      expect(saved!.countryIso, 'IN');
      expect(saved!.phoneNumber, '+91 9876543210');
      expect(saved!.name, 'Tarun');
      expect(saved!.goal, 'Master Flutter & DSA');
      expect(saved!.goalCloseness, 0);
    });

    testWidgets('goals are entered as removable tags', (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      // Country -> phone -> name -> intro -> goals.
      await tester.enterText(find.byType(TextField), 'India');
      await pumpFrames(tester, 4);
      await tester.tap(find.descendant(
        of: find.byType(ListView),
        matching: find.text('India'),
      ));
      await pumpFrames(tester, 4);
      await tester.tap(find.text('Continue'));
      await pumpFrames(tester);
      await tester.enterText(find.byType(TextField), '9876543210');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Continue'));
      await pumpFrames(tester);
      await tester.enterText(find.byType(TextField), 'Tarun');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Next'));
      await pumpFrames(tester);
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

    testWidgets('cannot leave the country page without choosing a country',
        (tester) async {
      await pumpOnboarding(tester, (_) async {});

      await tester.tap(find.text('Select your country'));
      await pumpFrames(tester);

      expect(find.text('Where are you from?'), findsOneWidget);
      expect(find.text('Enter your phone number'), findsNothing);
    });

    testWidgets('searching by name or dial code finds the right country',
        (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      // By dial code: +44 -> United Kingdom.
      await tester.enterText(find.byType(TextField), '+44');
      await pumpFrames(tester, 4);
      expect(find.text('United Kingdom'), findsWidgets);
      expect(find.text('India'), findsNothing);

      await tester.tap(find.text('United Kingdom').first);
      await pumpFrames(tester, 4);
      await tester.tap(find.text('Continue'));
      await pumpFrames(tester);

      // The phone page reflects the chosen country and its dial code.
      expect(find.text('+44'), findsWidgets);
      expect(find.text('United Kingdom'), findsWidgets);
      expect(saved, isNull);
    });

    testWidgets('selecting a country shows its flag in the top animation',
        (tester) async {
      await pumpOnboarding(tester, (_) async {});

      expect(find.byKey(const ValueKey('logo')), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ListView),
          matching: find.text('Afghanistan'),
        ),
      );
      await pumpFrames(tester, 6);

      expect(find.byKey(const ValueKey('flag-AF')), findsOneWidget);
      expect(find.byKey(const ValueKey('logo')), findsNothing);
    });

    testWidgets('multiple goals can be reordered cleanly in onboarding',
        (tester) async {
      UserProfile? saved;
      await pumpOnboarding(tester, (profile) async => saved = profile);

      // Walk to Goals page (index 4).
      await tester.enterText(find.byType(TextField), 'India');
      await pumpFrames(tester, 4);
      await tester.tap(find.descendant(
        of: find.byType(ListView),
        matching: find.text('India'),
      ));
      await pumpFrames(tester, 4);
      await tester.tap(find.text('Continue'));
      await pumpFrames(tester);
      await tester.enterText(find.byType(TextField), '9876543210');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Continue'));
      await pumpFrames(tester);
      await tester.enterText(find.byType(TextField), 'Tarun');
      await pumpFrames(tester, 3);
      await tester.tap(find.text('Next'));
      await pumpFrames(tester);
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

    testWidgets('Splashy renders live vector rig and responds to interactions',
        (tester) async {
      final ctrl = SplashyController();
      await tester.pumpWidget(
        MaterialApp(
          theme: SkillOraTheme.lightTheme(),
          home: Scaffold(
            body: Center(
              child: FloatingSplashy(
                height: 160,
                mood: SplashyMood.goals,
                controller: ctrl,
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, 4);

      expect(find.byType(CustomPaint), findsWidgets);

      // Tap triggers cheer burst.
      await tester.tap(find.byType(FloatingSplashy));
      await pumpFrames(tester, 3);
      expect(find.text('High five!'), findsOneWidget);

      // Controller cheer switches label cleanly.
      ctrl.cheer('Goal #1!');
      await pumpFrames(tester, 3);
      expect(find.text('Goal #1!'), findsOneWidget);
    });

    testWidgets('Splashy executes 3D backflip phases cleanly on double tap',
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

      expect(find.text('Wheee!'), findsOneWidget);

      // Step through every 3D projection phase (crouch, pitch up, upside-down back,
      // front return, landing squash) verifying zero CustomPaint/canvas exceptions.
      for (final ms in [80, 140, 160, 160, 160, 160, 140]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(tester.takeException(), isNull);
      }

      // Allow cheer label timer to settle cleanly.
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('orbiting flags render behind and in front of logo',
        (tester) async {
      await pumpOnboarding(tester, (_) async {});

      final logo = find.byKey(const ValueKey('logo'));
      expect(logo, findsOneWidget);

      // The hero Stack must sandwich the center logo between the back-orbit
      // layer and the front-orbit layer so front flags pass in front of it.
      final heroStack = tester.widget<Stack>(
        find.ancestor(
          of: find.byType(PulseRings),
          matching: find.byType(Stack),
        ).first,
      );
      expect(heroStack.children.length, 3);
      expect(heroStack.children[1], isA<PulseRings>());

      // At t = 0, United Kingdom (index 2 of 8) is at sin(pi/2) = 1 (front)
      // overlapping the lower edge of the logo, and tapping it selects UK.
      final ukOrbitFlag = find.bySemanticsLabel('Select United Kingdom');
      expect(ukOrbitFlag, findsOneWidget);
      await tester.tap(ukOrbitFlag);
      await pumpFrames(tester, 6);

      expect(find.byKey(const ValueKey('flag-GB')), findsOneWidget);
      expect(find.byKey(const ValueKey('logo')), findsNothing);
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
      expect(find.text('All Apps'), findsOneWidget);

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

      // Profile and Contact Us are NOT inside Health / LifeScreen.
      expect(find.text('Profile'), findsNothing);
      expect(find.text('Contact Us'), findsNothing);
      expect(find.text('Walking'), findsWidgets);
      expect(find.text('Alarms'), findsOneWidget);
      expect(find.text('+500 steps'), findsNothing);
      expect(find.text('+1,000 steps'), findsNothing);
      expect(find.text('Daily Steps'), findsOneWidget);
      expect(find.byKey(const ValueKey('docked_alarm_add')), findsNothing);

      await tester.tap(find.text('Alarms'));
      await pumpFrames(tester, 10);
      expect(find.byKey(const ValueKey('docked_alarm_add')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('docked_alarm_add')));
      await pumpFrames(tester, 6);
      expect(find.text('Set Alarm'), findsOneWidget);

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
        'Badge celebration dialog uses custom SkillBadgeEmblem without Splashy and triggers long vibration',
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

      expect(find.byType(SkillBadgeEmblem), findsOneWidget);
      expect(find.byType(FloatingSplashy), findsNothing);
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
      expect(find.text('Statistics'), findsOneWidget);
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
        'Courses goal boxes, textbook cards, Duolingo path, and Splashy/streak celebrations render cleanly',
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

      // Tap goal box -> search is an icon button replacing '1 course', no Playlist tag.
      await tester.tap(find.text('Master Flutter'));
      await pumpFrames(tester, 8);
      expect(find.text('1 course'), findsNothing);
      expect(find.text('Playlist'), findsNothing);
      expect(find.byTooltip('Search courses'), findsOneWidget);

      await tester.tap(find.byTooltip('Search courses'));
      await pumpFrames(tester, 4);
      expect(find.text('Search in Master Flutter...'), findsOneWidget);

      // Open course detail -> Duolingo path, bottom-right +, no top progress bar or Add Video One by One.
      await tester.tap(find.text('Flutter Bootcamp'));
      await pumpFrames(tester, 8);
      expect(find.byKey(const ValueKey('course_add_video_fab')), findsOneWidget);
      expect(find.text('Add Video One by One'), findsNothing);
      expect(find.textContaining('Videos Watched'), findsNothing);
      expect(find.text('START'), findsOneWidget);
      expect(find.byType(FloatingSplashy), findsAtLeastNWidgets(1));

      learnVm.dispose();
    });

    testWidgets(
        'Per-video custom Splashy celebration and daily streak dialogs render cleanly',
        (tester) async {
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
      await pumpFrames(tester, 8);
      expect(find.text('You Won This Lesson!'), findsOneWidget);
      expect(find.text('Claim Daily Streak'), findsOneWidget);

      await tester.tap(find.text('Claim Daily Streak'));
      await pumpFrames(tester, 8);
      expect(find.text('4 Day Streak!'), findsOneWidget);
    });
  });
}

class _SeededLearnTestRepository extends SkillOraRepository {
  _SeededLearnTestRepository()
      : super(
          databaseService: DatabaseService(),
          nativeBridge: NativeBridgeService(),
          youTubeService: YouTubeService(),
        );

  @override
  Future<List<Course>> getCourses() async => [
        const Course(
          id: 'c_seeded',
          title: 'Flutter Bootcamp',
          category: 'Study',
          goalName: 'Master Flutter',
          playlistId: 'PL123',
          createdAtMs: 1000,
          videos: [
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
          ],
        ),
      ];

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
