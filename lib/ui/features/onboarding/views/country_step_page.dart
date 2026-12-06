import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../domain/models/country.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/progress_ring.dart';
import '../widgets/onboarding_motion.dart';

/// Onboarding step shown before the phone number: the user explicitly picks
/// their country, which sets the dial code used on the next page.
class CountryStepPage extends StatefulWidget {
  const CountryStepPage({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onNext,
    required this.onBlocked,
    required this.shake,
  });

  final Country? selected;
  final ValueChanged<Country> onSelected;
  final VoidCallback onNext;
  final VoidCallback onBlocked;
  final ShakeController shake;

  @override
  State<CountryStepPage> createState() => _CountryStepPageState();
}

class _CountryStepPageState extends State<CountryStepPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ScrollController _scroll = ScrollController();
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted && _searching != _searchFocus.hasFocus) {
        setState(() => _searching = _searchFocus.hasFocus);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
        });
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _select(Country country) {
    HapticFeedback.selectionClick();
    widget.onSelected(country);
    FocusScope.of(context).unfocus();
  }

  void _onQueryChanged() {
    setState(() {});
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clearQuery() {
    _searchCtrl.clear();
    _onQueryChanged();
  }

  /// Section labels (String) and countries, in display order.
  List<Object> _rows() {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) {
      return <Object>['All countries', ...kCountries];
    }

    final qDigits = q.replaceAll(RegExp(r'[^0-9]'), '');
    final first = <Country>[];
    final second = <Country>[];
    final third = <Country>[];
    for (final c in kCountries) {
      final name = c.name.toLowerCase();
      if (name.startsWith(q) || c.iso.toLowerCase() == q) {
        first.add(c);
      } else if (name.contains(q)) {
        second.add(c);
      } else if (qDigits.isNotEmpty && c.dialDigits.startsWith(qDigits)) {
        third.add(c);
      }
    }
    return [...first, ...second, ...third];
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final rows = _rows();

    // The hero lives inside the list, so it scrolls away and never steals
    // room from the countries (important with large system fonts). It is
    // hidden while searching so results get the whole screen.
    final showHero = !_searching;
    final headerCount = showHero ? 1 : 0;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: TextField(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            textInputAction: TextInputAction.search,
            onChanged: (_) => _onQueryChanged(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Search country or dial code',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: SkillOraColors.primary,
              ),
              suffixIcon: AnimatedScale(
                scale: _searchCtrl.text.isEmpty ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: IconButton(
                  tooltip: 'Clear search',
                  onPressed: _searchCtrl.text.isEmpty ? null : _clearQuery,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: SkillOraColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: rows.isEmpty
              ? _NoResults(query: _searchCtrl.text.trim())
              : ListView.builder(
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  itemCount: rows.length + headerCount,
                  itemBuilder: (context, i) {
                    if (showHero && i == 0) {
                      return _CountryHero(selected: selected, onPick: _select);
                    }
                    final row = rows[i - headerCount];
                    if (row is String) return _SectionLabel(row);
                    final c = row as Country;
                    return _CountryTile(
                      country: c,
                      selected: selected == c,
                      entranceIndex: i < 10 ? i : null,
                      onTap: () => _select(c),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Shake(
            controller: widget.shake,
            child: OnboardingCta(
              label: selected == null ? 'Select your country' : 'Continue',
              icon: Icons.arrow_forward_rounded,
              ready: selected != null,
              onPressed: widget.onNext,
              onBlocked: widget.onBlocked,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Hero ────────────────────────────────────────────────────────────────────

class _CountryHero extends StatelessWidget {
  const _CountryHero({required this.selected, required this.onPick});

  final Country? selected;
  final ValueChanged<Country> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 6),
        StaggeredFadeSlide(
          delayMs: 40,
          pop: true,
          child: _FlagOrbit(selected: selected, onPick: onPick),
        ),
        const SizedBox(height: 2),
        StaggeredFadeSlide(
          delayMs: 140,
          child: const Text(
            'Where are you from?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: SkillOraColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

const List<String> _orbitIsos = ['IN', 'US', 'GB', 'AE', 'AU', 'CA', 'SG', 'DE'];

/// The logo with popular flags circling it on a tilted ring. Flags at the
/// back are smaller and fainter, so it reads as 3D. Tapping one selects it.
class _FlagOrbit extends StatefulWidget {
  const _FlagOrbit({required this.selected, required this.onPick});

  final Country? selected;
  final ValueChanged<Country> onPick;

  @override
  State<_FlagOrbit> createState() => _FlagOrbitState();
}

class _FlagOrbitState extends State<_FlagOrbit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );

  late final List<Country> _flags = [
    for (final iso in _orbitIsos)
      if (countryByIso(iso) != null) countryByIso(iso)!,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncOrbitAnimation();
  }

  @override
  void didUpdateWidget(covariant _FlagOrbit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _syncOrbitAnimation();
    }
  }

  void _syncOrbitAnimation() {
    final shouldRun =
        widget.selected == null && !MediaQuery.disableAnimationsOf(context);
    if (shouldRun && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!shouldRun && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _flag(Country c, double x, double y, double depth) {
    final isSelected = widget.selected == c;
    return Transform.translate(
      offset: Offset(x, y),
      child: Opacity(
        opacity: 0.5 + 0.5 * depth,
        child: Transform.scale(
          scale: (0.72 + 0.38 * depth) * (isSelected ? 1.15 : 1.0),
          child: Semantics(
            button: true,
            label: 'Select ${c.name}',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onPick(c),
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? SkillOraColors.primarySoft
                      : SkillOraColors.surface,
                  border: Border.all(
                    color: isSelected
                        ? SkillOraColors.primary
                        : SkillOraColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: SkillOraColors.primary
                          .withValues(alpha: 0.10 + 0.10 * depth),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(c.flag, style: const TextStyle(fontSize: 21)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final hasSelection = selected != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final rx = math.min(constraints.maxWidth / 2 - 30, 128.0);
        const ry = 30.0;
        final center = PulseRings(
          size: 118,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 340),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.65, end: 1.0).animate(anim),
                child: child,
              ),
            ),
            child: selected == null
                ? Container(
                    key: const ValueKey('logo'),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: SkillOraColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: SkillOraColors.border),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 62,
                        height: 62,
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                : Semantics(
                    key: ValueKey('flag-${selected.iso}'),
                    label: '${selected.name} flag',
                    child: Container(
                      width: 74,
                      height: 74,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: SkillOraColors.primarySoft,
                        border: Border.all(
                          color: SkillOraColors.primary,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                SkillOraColors.primary.withValues(alpha: 0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        selected.flag,
                        style: const TextStyle(fontSize: 38),
                      ),
                    ),
                  ),
          ),
        );

        return SizedBox(
          height: 150,
          width: double.infinity,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final backEntries = <(double depth, Widget widget)>[];
                final frontEntries = <(double depth, Widget widget)>[];
                final n = _flags.length;
                for (var i = 0; i < n; i++) {
                  final a = _ctrl.value * 2 * math.pi + i * 2 * math.pi / n;
                  final depth = (math.sin(a) + 1) / 2; // 0 = back, 1 = front
                  final w = _flag(
                    _flags[i],
                    math.cos(a) * rx,
                    math.sin(a) * ry,
                    depth,
                  );
                  (depth < 0.5 ? backEntries : frontEntries).add((depth, w));
                }
                backEntries.sort((a, b) => a.$1.compareTo(b.$1));
                frontEntries.sort((a, b) => a.$1.compareTo(b.$1));
                final back = [for (final e in backEntries) e.$2];
                final front = [for (final e in frontEntries) e.$2];

                Widget orbitLayer(List<Widget> children) {
                  return Positioned.fill(
                    child: IgnorePointer(
                      ignoring: hasSelection,
                      child: AnimatedOpacity(
                        opacity: hasSelection ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: AnimatedScale(
                          scale: hasSelection ? 0.72 : 1.0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: children,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    orbitLayer([
                      CustomPaint(
                        size: Size(rx * 2, ry * 2),
                        painter: _OrbitGuidePainter(),
                      ),
                      ...back,
                    ]),
                    center,
                    orbitLayer(front),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _OrbitGuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = SkillOraColors.primary.withValues(alpha: 0.14);
    canvas.drawOval(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ── List pieces ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 0, 8),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: SkillOraColors.textTertiary,
        ),
      ),
    );
  }
}

class _CountryTile extends StatelessWidget {
  const _CountryTile({
    required this.country,
    required this.selected,
    required this.onTap,
    this.entranceIndex,
  });

  final Country country;
  final bool selected;
  final VoidCallback onTap;

  /// When set, the tile slides/fades in with a delay based on its position.
  final int? entranceIndex;

  @override
  Widget build(BuildContext context) {
    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${country.name}, ${country.dialCode}',
        excludeSemantics: true,
        child: PressableScale(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? SkillOraColors.primarySoft
                  : SkillOraColors.surface,
              borderRadius: BorderRadius.circular(SkillOraRadii.md),
              border: Border.all(
                color:
                    selected ? SkillOraColors.primary : SkillOraColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                AnimatedScale(
                  scale: selected ? 1.15 : 1.0,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: Text(country.flag, style: const TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    country.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: SkillOraColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  country.dialCode,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? SkillOraColors.primary
                        : SkillOraColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? SkillOraColors.primary : Colors.transparent,
                    border: Border.all(
                      color: selected
                          ? SkillOraColors.primary
                          : SkillOraColors.border,
                      width: 1.5,
                    ),
                  ),
                  child: AnimatedScale(
                    scale: selected ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final index = entranceIndex;
    if (index == null || MediaQuery.disableAnimationsOf(context)) return tile;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 320 + index * 40),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child),
      ),
      child: tile,
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.travel_explore_rounded,
              size: 44,
              color: SkillOraColors.primaryMuted,
            ),
            const SizedBox(height: 10),
            Text(
              'No country matches "$query"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: SkillOraColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Try the country name, or its dial code like +91.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: SkillOraColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
