import 'customization.dart';

enum FriendStatus {
  accepted,
  pendingIncoming,
  pendingOutgoing,
}

class SkillOraFriend {
  const SkillOraFriend({
    required this.userId,
    required this.friendCode,
    required this.name,
    this.countryIso = '',
    this.goals = const [],
    this.goalCloseness = 0,
    this.streakDays = 0,
    this.bestStreakDays = 0,
    this.coursesCount = 0,
    this.textbooksCount = 0,
    this.todaySteps = 0,
    this.avatarConfig = const AvatarConfig(),
    this.splashyConfig = const SplashyConfig(),
    this.friendshipStatus = FriendStatus.accepted,
    this.updatedAtMs = 0,
  });

  final String userId;
  final String friendCode;
  final String name;
  final String countryIso;
  final List<String> goals;
  final int goalCloseness;
  final int streakDays;
  final int bestStreakDays;
  final int coursesCount;
  final int textbooksCount;
  final int todaySteps;
  final AvatarConfig avatarConfig;
  final SplashyConfig splashyConfig;
  final FriendStatus friendshipStatus;
  final int updatedAtMs;
}

class FriendsOverview {
  const FriendsOverview({
    this.friends = const [],
    this.incomingRequests = const [],
    this.outgoingRequests = const [],
  });

  static const empty = FriendsOverview();

  final List<SkillOraFriend> friends;
  final List<SkillOraFriend> incomingRequests;
  final List<SkillOraFriend> outgoingRequests;
}
