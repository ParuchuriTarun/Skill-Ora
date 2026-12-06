import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../domain/models/course.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../shield/view_models/shield_view_model.dart';
import '../../shield/views/shield_screen.dart';
import '../view_models/focus_view_model.dart';
import 'focus_screen.dart';

/// Unified Focus & Shield workspace combining Deep Work Timer, Study Tasks,
/// Screen Time analytics, and App Blocker via a single smooth Claymorphism navbar.
class FocusShieldScreen extends StatefulWidget {
  const FocusShieldScreen({
    super.key,
    required this.focusVm,
    required this.shieldVm,
    required this.courses,
    this.subTabListenable,
  });

  final FocusViewModel focusVm;
  final ShieldViewModel shieldVm;
  final List<Course> courses;
  final ValueListenable<int>? subTabListenable;

  @override
  State<FocusShieldScreen> createState() => _FocusShieldScreenState();
}

class _FocusShieldScreenState extends State<FocusShieldScreen> {
  late int _subTab = (widget.subTabListenable?.value ?? 0).clamp(0, 1);
  late final PageController _pageCtrl = PageController(initialPage: _subTab);

  @override
  void initState() {
    super.initState();
    widget.subTabListenable?.addListener(_onExternalSubTab);
  }

  @override
  void didUpdateWidget(covariant FocusShieldScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabListenable != widget.subTabListenable) {
      oldWidget.subTabListenable?.removeListener(_onExternalSubTab);
      widget.subTabListenable?.addListener(_onExternalSubTab);
    }
  }

  void _onExternalSubTab() {
    final target = (widget.subTabListenable?.value ?? 0).clamp(0, 1);
    _selectSubTab(target);
  }

  void _selectSubTab(int index) {
    if (index == _subTab) return;
    setState(() => _subTab = index);
    if (_pageCtrl.hasClients) {
      _pageCtrl.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
      );
    }
    if (index == 1) {
      widget.shieldVm.refreshScreenTime();
    }
  }

  @override
  void dispose() {
    widget.subTabListenable?.removeListener(_onExternalSubTab);
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillOraColors.clayCanvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClayPageHeader(
            title: 'Focus & Shield',
            icon: Icons.bolt_rounded,
            trailing: _subTab == 1
                ? ClayIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh Usage',
                    onTap: widget.shieldVm.refreshScreenTime,
                  )
                : null,
            bottom: ClaySegmentedNavbar(
              selectedIndex: _subTab,
              onSelected: _selectSubTab,
              items: const [
                ClayNavItem(icon: Icons.bolt_rounded, label: 'Focus & Tasks'),
                ClayNavItem(icon: Icons.shield_rounded, label: 'App Shield'),
              ],
            ),
          ),
          Expanded(
            child: ClipRect(
              child: PageView(
                controller: _pageCtrl,
                onPageChanged: (idx) {
                  if (idx != _subTab) {
                    setState(() => _subTab = idx);
                    if (idx == 1) widget.shieldVm.refreshScreenTime();
                  }
                },
                children: [
                  _KeepAlivePage(
                    child: FocusScreen(
                      viewModel: widget.focusVm,
                      courses: widget.courses,
                      embedded: true,
                    ),
                  ),
                  _KeepAlivePage(
                    child: ShieldScreen(
                      viewModel: widget.shieldVm,
                      embedded: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
