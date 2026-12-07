import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../data/repositories/skill_ora_repository.dart';
import '../../../data/services/sound_fx.dart';
import '../../../data/services/turso_service.dart';
import '../../../domain/models/country.dart';
import '../../../domain/models/friend.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';
import 'progress_ring.dart';
import 'skill_ora_loader.dart';

/// Opens the centered Claymorphism pop-up for connecting with friends via Turso.
Future<void> showFriendsDialog(
  BuildContext context, {
  required UserProfile profile,
  required TursoService tursoService,
  required StreakInfo streak,
  required int coursesCount,
  required int textbooksCount,
  required int todaySteps,
}) async {
  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.clayCanvas,
    builder: (_) => _FriendsPopupContent(
      profile: profile,
      tursoService: tursoService,
      streak: streak,
      coursesCount: coursesCount,
      textbooksCount: textbooksCount,
      todaySteps: todaySteps,
    ),
  );
}

class _FriendsPopupContent extends StatefulWidget {
  const _FriendsPopupContent({
    required this.profile,
    required this.tursoService,
    required this.streak,
    required this.coursesCount,
    required this.textbooksCount,
    required this.todaySteps,
  });

  final UserProfile profile;
  final TursoService tursoService;
  final StreakInfo streak;
  final int coursesCount;
  final int textbooksCount;
  final int todaySteps;

  @override
  State<_FriendsPopupContent> createState() => _FriendsPopupContentState();
}

class _FriendsPopupContentState extends State<_FriendsPopupContent> {
  final TextEditingController _queryCtrl = TextEditingController();
  int _tab = 0; // 0 = Friends, 1 = Add Friend
  bool _loading = false;
  bool _sending = false;
  String? _statusMessage;
  bool _statusIsError = false;
  FriendsOverview _overview = FriendsOverview.empty;

  @override
  void initState() {
    super.initState();
    _syncAndLoad();
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncAndLoad({bool clearStatus = true}) async {
    if (!widget.tursoService.isConfigured) return;
    setState(() {
      _loading = true;
      if (clearStatus) _statusMessage = null;
    });
    try {
      await widget.tursoService.syncUserState(
        profile: widget.profile,
        streak: widget.streak,
        coursesCount: widget.coursesCount,
        textbooksCount: widget.textbooksCount,
        todaySteps: widget.todaySteps,
      );
      final overview =
          await widget.tursoService.loadFriendsOverview(widget.profile.userId);
      if (mounted) {
        setState(() => _overview = overview);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = e.toString().replaceFirst('Exception: ', '');
          _statusIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendRequest() async {
    final query = _queryCtrl.text.trim();
    if (query.isEmpty) return;

    HapticFeedback.lightImpact();
    setState(() {
      _sending = true;
      _statusMessage = null;
      _statusIsError = false;
    });

    try {
      await widget.tursoService.syncUserState(
        profile: widget.profile,
        streak: widget.streak,
        coursesCount: widget.coursesCount,
        textbooksCount: widget.textbooksCount,
        todaySteps: widget.todaySteps,
      );
      final res = await widget.tursoService.sendFriendRequest(
        me: widget.profile,
        queryText: query,
      );
      if (!mounted) return;
      switch (res.status) {
        case FriendRequestStatus.sent:
          SoundFx.success();
          _queryCtrl.clear();
          setState(() {
            _statusMessage = 'Friend request sent to ${res.targetName}!';
            _statusIsError = false;
          });
          await _syncAndLoad(clearStatus: false);
          break;
        case FriendRequestStatus.accepted:
          SoundFx.success();
          _queryCtrl.clear();
          setState(() {
            _statusMessage = 'You and ${res.targetName} are now friends!';
            _statusIsError = false;
            _tab = 0;
          });
          await _syncAndLoad(clearStatus: false);
          break;
        case FriendRequestStatus.alreadyFriends:
          setState(() {
            _statusMessage = 'Already friends with ${res.targetName}.';
            _statusIsError = false;
          });
          break;
        case FriendRequestStatus.alreadyRequested:
          setState(() {
            _statusMessage = 'Request already sent to ${res.targetName}.';
            _statusIsError = false;
          });
          break;
        case FriendRequestStatus.notFound:
          setState(() {
            _statusMessage =
                'No Skill Ora user found with that code or phone yet.';
            _statusIsError = true;
          });
          break;
        case FriendRequestStatus.notConfigured:
          setState(() {
            _statusMessage = 'Turso cloud sync is not configured in this build.';
            _statusIsError = true;
          });
          break;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _respond(SkillOraFriend friend, bool accept) async {
    HapticFeedback.selectionClick();
    if (accept) SoundFx.success();
    await widget.tursoService.respondToFriendRequest(
      myUserId: widget.profile.userId,
      otherUserId: friend.userId,
      accept: accept,
    );
    await _syncAndLoad();
  }

  Future<void> _removeFriend(SkillOraFriend friend) async {
    HapticFeedback.selectionClick();
    await widget.tursoService.removeFriend(
      myUserId: widget.profile.userId,
      otherUserId: friend.userId,
    );
    await _syncAndLoad();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.profile.friendCode.isEmpty
        ? 'ORA-LOCAL'
        : widget.profile.friendCode;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Friends',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (widget.tursoService.isConfigured)
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: _loading ? null : _syncAndLoad,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClayCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              onTap: () {
                Clipboard.setData(ClipboardData(text: code));
                HapticFeedback.selectionClick();
                setState(() {
                  _statusMessage = 'Copied Friend Code $code';
                  _statusIsError = false;
                });
              },
              child: Row(
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    color: SkillOraColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Friend Code',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: SkillOraColors.textTertiary,
                          ),
                        ),
                        Text(
                          code,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: SkillOraColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const StatusPill(label: 'Copy', filled: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClaySegmentedNavbar(
              selectedIndex: _tab,
              onSelected: (i) => setState(() {
                _tab = i;
                _statusMessage = null;
              }),
              items: [
                ClayNavItem(
                  label: 'Friends (${_overview.friends.length})',
                  icon: Icons.group_rounded,
                ),
                const ClayNavItem(
                  label: 'Add Friend',
                  icon: Icons.person_add_alt_1_rounded,
                ),
              ],
            ),
          ),
          if (_statusMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _statusIsError
                      ? SkillOraColors.danger
                      : SkillOraColors.primary,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: _tab == 0 ? _buildFriendsList() : _buildAddFriendTab(),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsList() {
    if (!widget.tursoService.isConfigured) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: const [
          ClayCard(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 38,
                  color: SkillOraColors.primary,
                ),
                SizedBox(height: 10),
                Text(
                  'Connect Turso Cloud DB',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 6),
                Text(
                  'Add TURSO_DATABASE_URL and TURSO_AUTH_TOKEN to sync profiles and connect with friends.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: SkillOraColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_loading) {
      return const Center(child: SkillOraLoader(size: 48));
    }

    if (_overview.friends.isEmpty &&
        _overview.incomingRequests.isEmpty &&
        _overview.outgoingRequests.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          ClayCard(
            onTap: () => setState(() => _tab = 1),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: const Column(
              children: [
                Icon(
                  Icons.group_add_rounded,
                  size: 40,
                  color: SkillOraColors.primary,
                ),
                SizedBox(height: 12),
                Text(
                  'No Friends Connected Yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 6),
                Text(
                  'Share your Friend Code above or tap Add Friend to connect.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: SkillOraColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        if (_overview.incomingRequests.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'FRIEND REQUESTS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: SkillOraColors.textTertiary,
              ),
            ),
          ),
          for (final req in _overview.incomingRequests)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ClayCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    _FriendAvatarPill(friend: req),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            req.friendCode,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SkillOraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Decline',
                      onPressed: () => _respond(req, false),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: SkillOraColors.textTertiary,
                      ),
                    ),
                    FilledButton(
                      onPressed: () => _respond(req, true),
                      child: const Text('Accept'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
        ],
        for (final friend in _overview.friends)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClayCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  _FriendAvatarPill(friend: friend),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          friend.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${friend.streakDays}d streak · ${friend.goalCloseness}% goals · ${NumberFormat.compact().format(friend.todaySteps)} steps',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: SkillOraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Remove friend',
                    onPressed: () => _removeFriend(friend),
                    icon: const Icon(
                      Icons.person_remove_outlined,
                      size: 20,
                      color: SkillOraColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_overview.outgoingRequests.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'SENT REQUESTS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: SkillOraColors.textTertiary,
              ),
            ),
          ),
          for (final out in _overview.outgoingRequests)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ClayCard(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  children: [
                    _FriendAvatarPill(friend: out),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        out.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const StatusPill(label: 'Pending'),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildAddFriendTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        ClayCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Find a Friend',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Enter your friend’s Friend Code (e.g. ORA-4K9P) or their phone number.',
                style: TextStyle(
                  fontSize: 13,
                  color: SkillOraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _queryCtrl,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendRequest(),
                decoration: const InputDecoration(
                  labelText: 'Friend Code or Phone Number',
                  hintText: 'ORA-XXXX or +91...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _sending ? null : _sendRequest,
                icon: _sending
                    ? const SkillOraLoader(size: 16, color: Colors.white)
                    : const Icon(Icons.person_add_rounded, size: 18),
                label: Text(_sending ? 'Sending...' : 'Send Friend Request'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FriendAvatarPill extends StatelessWidget {
  const _FriendAvatarPill({required this.friend});

  final SkillOraFriend friend;

  @override
  Widget build(BuildContext context) {
    final c = countryByIso(friend.countryIso);
    final initial =
        friend.name.trim().isNotEmpty ? friend.name.trim()[0].toUpperCase() : 'S';

    return Container(
      width: 42,
      height: 42,
      decoration: clayBoxDecoration(isCircle: true, active: true),
      alignment: Alignment.center,
      child: Text(
        c?.flag ?? initial,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
