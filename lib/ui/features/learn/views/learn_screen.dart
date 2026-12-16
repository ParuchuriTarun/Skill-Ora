import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../domain/models/course.dart';
import '../../../../domain/models/textbook.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/skill_ora_loader.dart';
import '../../../core/widgets/splashy_loading_screen.dart';
import '../view_models/learn_view_model.dart';
import 'course_detail_screen.dart';
import 'textbook_reader_screen.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({
    super.key,
    required this.viewModel,
    this.userProfile = const UserProfile(),
    this.repository,
    this.onTabChanged,
    this.initialTab = 0,
  });

  final LearnViewModel viewModel;
  final UserProfile userProfile;
  final SkillOraRepository? repository;
  final ValueChanged<int>? onTabChanged;
  final int initialTab;

  @override
  State<LearnScreen> createState() => LearnScreenState();
}

class LearnScreenState extends State<LearnScreen> {
  late final PageController _pageCtrl =
      PageController(initialPage: widget.initialTab.clamp(0, 1));
  late int _tabIndex = widget.initialTab.clamp(0, 1); // 0 = Education (Textbooks), 1 = Knowledge (Courses)
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String? _selectedGoalFolder;
  bool _folderSearchOpen = false;

  int get currentSubTab => _tabIndex;

  /// Invoked by the `+` button docked at the top of the bottom panel.
  Future<void> openAddForActiveTab(BuildContext context) async {
    final vm = widget.viewModel;
    if (vm.isImporting) return;
    if (_tabIndex == 0) {
      await _showImportTextbookDialog(context, vm);
    } else {
      await _showAddCourseDialog(
        context,
        vm,
        defaultGoal: _selectedGoalFolder,
      );
    }
  }

  void _selectTab(int next) {
    if (next == _tabIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tabIndex = next;
      _searchQuery = '';
      _selectedCategory = 'All';
      _folderSearchOpen = false;
    });
    widget.onTabChanged?.call(next);
    if (_pageCtrl.hasClients) {
      _pageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
      );
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final goals = widget.userProfile.goals;
        if (_selectedGoalFolder != null &&
            _selectedGoalFolder != _generalGoalKey &&
            !goals.any(
              (g) =>
                  g.toLowerCase() == _selectedGoalFolder!.toLowerCase(),
            )) {
          _selectedGoalFolder = null;
        }

        return Scaffold(
          backgroundColor: SkillOraColors.clayCanvas,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Unified Top Panel hosting header + switcher; "+" animates beside bottom panel.
              ClayPageHeader(
                title: 'Learn',
                icon: Icons.auto_stories_rounded,
                bottom: ClaySegmentedNavbar(
                  selectedIndex: _tabIndex,
                  onSelected: _selectTab,
                  items: const [
                    ClayNavItem(
                      icon: Icons.menu_book_rounded,
                      label: 'Education',
                    ),
                    ClayNavItem(
                      icon: Icons.ondemand_video_rounded,
                      label: 'Knowledge',
                    ),
                  ],
                ),
              ),
              if (vm.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: ClayCard(
                    padding: const EdgeInsets.all(12),
                    radius: 18,
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: SkillOraColors.primary, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            vm.errorMessage!,
                            style: TextStyle(
                              color: SkillOraColors.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (vm.isImporting)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Center(child: SkillOraLoader(size: 26)),
                ),
              Expanded(
                child: ClipRect(
                  child: ResponsiveBody(
                    child: (vm.isLoading &&
                            vm.courses.isEmpty &&
                            vm.textbooks.isEmpty)
                        ? const SplashyContentLoader()
                        : PageView(
                            controller: _pageCtrl,
                            onPageChanged: (idx) {
                              if (idx != _tabIndex) {
                                setState(() {
                                  _tabIndex = idx;
                                  _searchQuery = '';
                                  _selectedCategory = 'All';
                                  _folderSearchOpen = false;
                                });
                                widget.onTabChanged?.call(idx);
                              }
                            },
                            children: [
                              _LearnKeepAlive(
                                child: _TextbooksTab(
                                  key: const ValueKey('education'),
                                  vm: vm,
                                  searchQuery: _searchQuery,
                                  onSearchChanged: (q) =>
                                      setState(() => _searchQuery = q),
                                ),
                              ),
                              _LearnKeepAlive(
                                child: _CoursesTab(
                                  key: const ValueKey('knowledge'),
                                  vm: vm,
                                  goals: goals,
                                  userProfile: widget.userProfile,
                                  repository: widget.repository,
                                  selectedGoalFolder: _selectedGoalFolder,
                                  searchQuery: _searchQuery,
                                  folderSearchOpen: _folderSearchOpen,
                                  selectedCategory: _selectedCategory,
                                  onSelectGoalFolder: (g) => setState(() {
                                    _selectedGoalFolder = g;
                                    _searchQuery = '';
                                    _selectedCategory = 'All';
                                    _folderSearchOpen = false;
                                  }),
                                  onToggleFolderSearch: () => setState(() {
                                    _folderSearchOpen = !_folderSearchOpen;
                                    if (!_folderSearchOpen) {
                                      _searchQuery = '';
                                    }
                                  }),
                                  onSearchChanged: (q) =>
                                      setState(() => _searchQuery = q),
                                  onCategorySelected: (cat) => setState(
                                      () => _selectedCategory = cat),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAddCourseDialog(
    BuildContext context,
    LearnViewModel vm, {
    String? defaultGoal,
  }) async {
    bool isPlaylistMode = true;
    final goals = widget.userProfile.goals;
    String selectedGoal = (defaultGoal != null &&
            defaultGoal != _generalGoalKey &&
            goals.any((g) => g.toLowerCase() == defaultGoal.toLowerCase()))
        ? goals.firstWhere(
            (g) => g.toLowerCase() == defaultGoal.toLowerCase(),
          )
        : (goals.isNotEmpty ? goals.first : '');
    final titleCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Study');
    final playlistCtrl = TextEditingController();
    final singleVideosCtrl = TextEditingController();

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.surface,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'New Course',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClaySegmentedNavbar(
                    selectedIndex: isPlaylistMode ? 0 : 1,
                    onSelected: (idx) {
                      setModalState(() => isPlaylistMode = idx == 0);
                    },
                    items: const [
                      ClayNavItem(
                        icon: Icons.playlist_play_rounded,
                        label: 'YouTube Playlist',
                      ),
                      ClayNavItem(
                        icon: Icons.video_library_rounded,
                        label: 'One-by-One',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: isPlaylistMode
                          ? 'Course Title (optional, auto-fills)'
                          : 'Course Title (required)',
                      hintText: 'e.g. Data Structures & Algorithms',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: categoryCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subject or Category',
                      hintText: 'e.g. CS, Physics, Design',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isPlaylistMode)
                    TextField(
                      controller: playlistCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'YouTube Playlist Link',
                        hintText: 'https://www.youtube.com/playlist?list=...',
                      ),
                    )
                  else
                    TextField(
                      controller: singleVideosCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'YouTube Video Links (one per line, optional)',
                        hintText:
                            'Paste links now, or add videos one by one inside the course.',
                      ),
                    ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () async {
                      if (isPlaylistMode) {
                        if (playlistCtrl.text.trim().isEmpty) return;
                        HapticFeedback.lightImpact();
                        Navigator.pop(ctx);
                        await vm.addCourseFromPlaylist(
                          playlistUrl: playlistCtrl.text.trim(),
                          title: titleCtrl.text.trim(),
                          category: categoryCtrl.text.trim(),
                          goalName: selectedGoal,
                        );
                      } else {
                        if (titleCtrl.text.trim().isEmpty) return;
                        final urls = singleVideosCtrl.text
                            .split('\n')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList();
                        HapticFeedback.lightImpact();
                        Navigator.pop(ctx);
                        await vm.addManualCourse(
                          title: titleCtrl.text.trim(),
                          category: categoryCtrl.text.trim(),
                          goalName: selectedGoal,
                          videoUrls: urls,
                        );
                      }
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(isPlaylistMode
                        ? 'Import Playlist in Order'
                        : 'Create Course'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showImportTextbookDialog(
      BuildContext context, LearnViewModel vm) async {
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController(text: 'General');

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.surface,
      builder: (ctx) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add Textbook',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                'Choose a PDF, EPUB, or text file from your device.',
                style: TextStyle(
                    color: SkillOraColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Textbook Title (optional, uses filename)',
                  hintText: 'e.g. Introduction to Algorithms',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  hintText: 'e.g. Algorithms, Biology',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  await vm.pickAndImportTextbook(
                    title: titleCtrl.text,
                    subject: subjectCtrl.text,
                  );
                },
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text('Pick Textbook File'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LearnKeepAlive extends StatefulWidget {
  const _LearnKeepAlive({required this.child});

  final Widget child;

  @override
  State<_LearnKeepAlive> createState() => _LearnKeepAliveState();
}

class _LearnKeepAliveState extends State<_LearnKeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

const _generalGoalKey = '__general__';

List<Course> _coursesMatchingGoal(
  List<Course> all,
  String goalKey,
  List<String> userGoals,
) {
  if (goalKey == _generalGoalKey) {
    final normalizedGoals =
        userGoals.map((g) => g.trim().toLowerCase()).toSet();
    return all
        .where(
          (c) =>
              c.goalName.trim().isEmpty ||
              !normalizedGoals.contains(c.goalName.trim().toLowerCase()),
        )
        .toList();
  }
  final target = goalKey.trim().toLowerCase();
  return all
      .where((c) => c.goalName.trim().toLowerCase() == target)
      .toList();
}

class _CoursesTab extends StatelessWidget {
  const _CoursesTab({
    super.key,
    required this.vm,
    required this.goals,
    required this.userProfile,
    required this.repository,
    required this.selectedGoalFolder,
    required this.searchQuery,
    required this.folderSearchOpen,
    required this.selectedCategory,
    required this.onSelectGoalFolder,
    required this.onToggleFolderSearch,
    required this.onSearchChanged,
    required this.onCategorySelected,
  });

  final LearnViewModel vm;
  final List<String> goals;
  final UserProfile userProfile;
  final SkillOraRepository? repository;
  final String? selectedGoalFolder;
  final String searchQuery;
  final bool folderSearchOpen;
  final String selectedCategory;
  final ValueChanged<String?> onSelectGoalFolder;
  final VoidCallback onToggleFolderSearch;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final unmappedCourses = _coursesMatchingGoal(
      vm.courses,
      _generalGoalKey,
      goals,
    );

    // Top-level Goal Boxes screen when goals exist and no goal box is opened.
    if (goals.isNotEmpty && selectedGoalFolder == null && searchQuery.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
        children: [
          TextField(
            onChanged: onSearchChanged,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search courses across goals...',
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < goals.length; i++)
            _GoalCoursesFolderBox(
              rank: i + 1,
              title: goals[i],
              courses: _coursesMatchingGoal(vm.courses, goals[i], goals),
              onTap: () => onSelectGoalFolder(goals[i]),
            ),
          if (unmappedCourses.isNotEmpty)
            _GoalCoursesFolderBox(
              rank: null,
              title: 'General Courses',
              courses: unmappedCourses,
              onTap: () => onSelectGoalFolder(_generalGoalKey),
            ),
        ],
      );
    }

    final scopedCourses = selectedGoalFolder != null
        ? _coursesMatchingGoal(vm.courses, selectedGoalFolder!, goals)
        : vm.courses;

    final categories = <String>{
      'All',
      ...scopedCourses.map((c) => c.category),
    }.toList();

    final filteredCourses = scopedCourses.where((c) {
      final catMatch =
          selectedCategory == 'All' || c.category == selectedCategory;
      final qMatch = searchQuery.isEmpty ||
          c.title.toLowerCase().contains(searchQuery.toLowerCase());
      return catMatch && qMatch;
    }).toList();

    final folderTitle = selectedGoalFolder == _generalGoalKey
        ? 'General Courses'
        : selectedGoalFolder;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
      children: [
        if (folderTitle != null) ...[
          Row(
            children: [
              ClayIconButton(
                icon: Icons.arrow_back_rounded,
                size: 38,
                iconSize: 20,
                tooltip: 'Back to Goal Boxes',
                onTap: () => onSelectGoalFolder(null),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  folderTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: SkillOraColors.textPrimary,
                  ),
                ),
              ),
              ClayIconButton(
                icon: folderSearchOpen
                    ? Icons.close_rounded
                    : Icons.search_rounded,
                size: 38,
                iconSize: 20,
                tooltip: folderSearchOpen ? 'Close search' : 'Search courses',
                onTap: onToggleFolderSearch,
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (folderTitle == null || folderSearchOpen) ...[
          TextField(
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: folderTitle != null
                  ? 'Search in $folderTitle...'
                  : 'Search courses and playlists...',
            ),
          ),
        ],
        if (categories.length > 2) ...[
          const SizedBox(height: 10),
          ClaySegmentedNavbar(
            selectedIndex: categories.indexOf(selectedCategory).clamp(0, categories.length - 1),
            onSelected: (idx) => onCategorySelected(categories[idx]),
            items: [
              for (final cat in categories.take(4))
                ClayNavItem(label: cat),
            ],
          ),
        ],
        const SizedBox(height: 14),
        if (scopedCourses.isEmpty)
          _EmptyLearnState(
            icon: Icons.ondemand_video_rounded,
            title: folderTitle != null
                ? 'No Courses in $folderTitle'
                : 'Start a Course',
          )
        else if (filteredCourses.isEmpty)
          const _EmptyLearnState(
            icon: Icons.search_off_rounded,
            title: 'No Matching Courses',
          )
        else
          ...filteredCourses.map(
            (c) => _CourseCard(
              course: c,
              vm: vm,
              userProfile: userProfile,
              repository: repository,
            ),
          ),
      ],
    );
  }
}

class _GoalCoursesFolderBox extends StatelessWidget {
  const _GoalCoursesFolderBox({
    required this.rank,
    required this.title,
    required this.courses,
    required this.onTap,
  });

  final int? rank;
  final String title;
  final List<Course> courses;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalLessons =
        courses.fold<int>(0, (acc, c) => acc + c.videos.length);
    final completedLessons =
        courses.fold<int>(0, (acc, c) => acc + c.completedCount);
    final progress =
        totalLessons == 0 ? 0.0 : (completedLessons / totalLessons);
    final pct = (progress * 100).round();
    final isPrimary = rank == 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClayCard(
        color: isPrimary ? const Color(0xFFE7F2FF) : SkillOraColors.claySurface,
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: clayBoxDecoration(
                    radius: 15,
                    active: isPrimary,
                  ),
                  alignment: Alignment.center,
                  child: rank != null
                      ? Text(
                          '$rank',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: isPrimary
                                ? Colors.white
                                : SkillOraColors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        )
                      : Icon(
                          Icons.folder_open_rounded,
                          color: SkillOraColors.primary,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: SkillOraColors.textPrimary,
                    ),
                  ),
                ),
                if (courses.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  StatusPill(
                    label:
                        '${courses.length} ${courses.length == 1 ? 'course' : 'courses'}',
                  ),
                  const SizedBox(width: 10),
                  ProgressRing(
                    progress: progress,
                    size: 42,
                    strokeWidth: 4.2,
                    child: Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: SkillOraColors.primary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: SkillOraColors.textSecondary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.vm,
    required this.userProfile,
    required this.repository,
  });

  final Course course;
  final LearnViewModel vm;
  final UserProfile userProfile;
  final SkillOraRepository? repository;

  @override
  Widget build(BuildContext context) {
    final pct = (course.progress * 100).round();
    final avgRating = course.averageUnderstanding;
    final nextVideo = course.videos.cast<CourseVideo?>().firstWhere(
          (v) => v != null && !v.isCompleted,
          orElse: () => course.videos.isNotEmpty ? course.videos.first : null,
        );
    final thumbUrl = nextVideo?.thumbnailUrl ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressableScale(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseDetailScreen(
                courseId: course.id,
                viewModel: vm,
                userProfile: userProfile,
                repository: repository,
              ),
            ),
          );
        },
        child: Container(
          height: 192,
          width: double.infinity,
          decoration: clayBoxDecoration(radius: 26),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumbUrl.isNotEmpty)
                SmoothNetworkImage(
                  url: thumbUrl,
                  fit: BoxFit.cover,
                  fallbackIconSize: 42,
                )
              else
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF38BDF8),
                        SkillOraColors.primary,
                        SkillOraColors.secondary,
                      ],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.ondemand_video_rounded,
                    color: Colors.white.withValues(alpha: 0.28),
                    size: 64,
                  ),
                ),
              // Rich gradient over thumbnail for crisp text & circular progress contrast
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.42, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.14),
                      const Color(0xFF0A2442).withValues(alpha: 0.54),
                      const Color(0xFF071B33).withValues(alpha: 0.90),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: SkillOraColors.primary.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(SkillOraRadii.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        course.category,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                course.title,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  color: Colors.white,
                                  height: 1.18,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                avgRating > 0
                                    ? '${course.completedCount}/${course.videos.length} lessons  •  ${avgRating.toStringAsFixed(1)}/5'
                                    : '${course.completedCount}/${course.videos.length} lessons',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.28),
                          ),
                          child: ProgressRing(
                            progress: course.progress,
                            size: 50,
                            strokeWidth: 4.5,
                            color: const Color(0xFF60B4FF),
                            trackColor: Colors.white.withValues(alpha: 0.28),
                            child: Text(
                              '$pct%',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextbooksTab extends StatelessWidget {
  const _TextbooksTab({
    super.key,
    required this.vm,
    required this.searchQuery,
    required this.onSearchChanged,
  });

  final LearnViewModel vm;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final books = vm.textbooks.where((b) {
      if (searchQuery.isEmpty) return true;
      final q = searchQuery.toLowerCase();
      return b.title.toLowerCase().contains(q) ||
          b.subject.toLowerCase().contains(q);
    }).toList();

    if (vm.textbooks.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
        children: const [
          _EmptyLearnState(
            icon: Icons.menu_book_rounded,
            title: 'Add Your First Textbook',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
      children: [
        TextField(
          onChanged: onSearchChanged,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search textbooks by title or subject...',
          ),
        ),
        const SizedBox(height: 12),
        ...books.map((book) => _TextbookCard(book: book, vm: vm)),
      ],
    );
  }
}

class _TextbookCard extends StatelessWidget {
  const _TextbookCard({required this.book, required this.vm});

  final Textbook book;
  final LearnViewModel vm;

  @override
  Widget build(BuildContext context) {
    final pct = (book.progress * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressableScale(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TextbookReaderScreen(book: book, viewModel: vm),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: clayBoxDecoration(radius: 24),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: SkillOraColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(SkillOraRadii.sm),
                  border: Border.all(color: SkillOraColors.border),
                ),
                child: Icon(Icons.menu_book_rounded,
                    color: SkillOraColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${book.subject}  •  Page ${book.currentPage} of ${book.totalPages}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: SkillOraColors.textSecondary,
                        fontSize: 12.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ProgressRing(
                progress: book.progress,
                size: 46,
                strokeWidth: 4.5,
                child: Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: SkillOraColors.primary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyLearnState extends StatelessWidget {
  const _EmptyLearnState({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: clayBoxDecoration(radius: 26),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: clayBoxDecoration(isCircle: true, active: true),
            alignment: Alignment.center,
            child: Icon(icon, size: 32, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
