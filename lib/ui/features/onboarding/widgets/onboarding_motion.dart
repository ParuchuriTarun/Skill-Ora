import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/skill_ora_loader.dart';
import '../../../../domain/models/customization.dart';

/// True when the user asked the OS to reduce motion. All decorative looping
/// animations in onboarding check this and fall back to a static look.
bool _reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

// ── Entrance: fade + slide (+ optional pop) ─────────────────────────────────

class StaggeredFadeSlide extends StatefulWidget {
  const StaggeredFadeSlide({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.pop = false,
  });

  final Widget child;
  final int delayMs;

  /// Adds an elastic scale-in, used for hero visuals (logo, Splashy, flags).
  final bool pop;

  @override
  State<StaggeredFadeSlide> createState() => _StaggeredFadeSlideState();
}

class _StaggeredFadeSlideState extends State<StaggeredFadeSlide> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: math.max(widget.delayMs, 16)), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion(context);
    final visible = _visible || reduce;
    final duration =
        reduce ? Duration.zero : Duration(milliseconds: widget.pop ? 560 : 360);
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.08),
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedScale(
          scale: visible ? 1.0 : (widget.pop ? 0.6 : 0.97),
          duration: duration,
          curve: widget.pop ? Curves.easeOutBack : Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

// ── Typewriter text ─────────────────────────────────────────────────────────

/// Reveals [text] one character at a time. The full text is laid out from the
/// first frame (untyped part is transparent), so nothing jumps around.
class TypewriterText extends StatefulWidget {
  const TypewriterText({
    super.key,
    required this.text,
    required this.style,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    final ms = (widget.text.length * 22).clamp(280, 1500);
    _ctrl
      ..duration = Duration(milliseconds: ms)
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion(context);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final total = widget.text.length;
        final shown =
            reduce ? total : (total * _ctrl.value).floor().clamp(0, total);
        return Text.rich(
          TextSpan(
            style: widget.style,
            children: [
              TextSpan(text: widget.text.substring(0, shown)),
              TextSpan(
                text: widget.text.substring(shown),
                style: const TextStyle(color: Colors.transparent),
              ),
            ],
          ),
          textAlign: widget.textAlign,
        );
      },
    );
  }
}

// ── Splashy's speech bubble ─────────────────────────────────────────────────

/// A speech bubble with a tail pointing at Splashy. It pops in and types its
/// text out whenever [retypeKey] (defaults to the text itself) changes. Text
/// edits that keep the same key (e.g. the user typing their name) update in
/// place without replaying the animation.
class SplashySpeechBubble extends StatelessWidget {
  const SplashySpeechBubble({super.key, required this.text, this.retypeKey});

  final String text;
  final Object? retypeKey;

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(retypeKey ?? text),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, v, child) {
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.92 + 0.08 * v,
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
      child: Semantics(
        label: text,
        excludeSemantics: true,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 7),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: SkillOraColors.primarySoft,
                borderRadius: BorderRadius.circular(SkillOraRadii.lg),
                border:
                    Border.all(color: SkillOraColors.primaryMuted, width: 1.2),
              ),
              child: TypewriterText(
                text: text,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: SkillOraColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: SkillOraColors.primarySoft,
                      border: Border(
                        top: BorderSide(
                          color: SkillOraColors.primaryMuted,
                          width: 1.2,
                        ),
                        left: BorderSide(
                          color: SkillOraColors.primaryMuted,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Splashy: floats, waves, glows, and reacts ───────────────────────────────

/// Lets a page make Splashy react: [cheer] after something good happened,
/// [wave] to say hi, [nudge] as a tiny reaction while the user types.
class SplashyController {
  _FloatingSplashyState? _state;

  void cheer([String? label]) => _state?._cheer(label);
  void backflip([String? label]) => _state?._cheer(label, spin: true);
  void wave() => _state?._playWave(showHi: true);
  void nudge() => _state?._playNudge();
}

enum SplashyMood {
  /// Greeting & name page: friendly wave + curious look toward input.
  wave,

  /// Explore page: curious guiding pose pointing/leaning toward cards.
  explore,

  /// Goals page: energetic fist-pump + fluttering goal pennant flag.
  goals,

  /// Goal proximity page: dynamic sprinting stride + trailing water droplets.
  sprint,

  /// Joyful mid-air celebration dance (cheers, milestones, 85%+ closeness).
  celebrate,

  /// Loading animation: rhythmic swim paddling, figure-8 water bob, and orbiting droplets.
  loading,
}

/// Splashy rendered as a live 60fps articulated vector character rig:
/// independent blinking eyes, pupil tracking, expressive eyebrows, mouth
/// shapes, articulated flippers, wagging tail fin, animated water spout,
/// squash-and-stretch breathing, and full touch interactivity.
class FloatingSplashy extends StatefulWidget {
  const FloatingSplashy({
    super.key,
    this.height = 160,
    this.autoWave = false,
    this.mood = SplashyMood.wave,
    this.intensity = 0.5,
    this.controller,
    this.onInteract,
    this.config = const SplashyConfig(),
  });

  final double height;

  /// Waves hello shortly after appearing, then again every few seconds.
  final bool autoWave;
  final SplashyMood mood;

  /// 0..1 energy factor (e.g. sprint speed on the goal proximity page).
  final double intensity;
  final SplashyController? controller;
  final ValueChanged<String>? onInteract;
  final SplashyConfig config;

  @override
  State<FloatingSplashy> createState() => _FloatingSplashyState();
}

class _FloatingSplashyState extends State<FloatingSplashy>
    with TickerProviderStateMixin {
  static const double _rigAspect = 200 / 260;

  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );
  late final AnimationController _nudge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 920),
  );
  late final AnimationController _charge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _spring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );
  late final AnimationController _celebrateMorph = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  Timer? _waveTimer;
  Timer? _blinkTimer;
  Timer? _tempCelebrateTimer;
  bool _tempCelebrate = false;
  int _taps = 0;
  DateTime? _lastTapAt;
  String _label = 'High five!';
  bool _showHi = false;
  bool _isCharging = false;
  Offset _dragOffset = Offset.zero;
  Offset _springFrom = Offset.zero;
  double _petDistance = 0;
  bool _petCheered = false;

  static const _cheers = [
    'High five!',
    'Splash!',
    'Yay!',
    'Woohoo!',
    'You rock!',
  ];

  static const _spinCheers = [
    'Backflip!',
    'Wheee!',
    '360° Splash!',
  ];

  static const _petCheers = [
    'Tickles!',
    'Hehe!',
    'So cozy!',
  ];

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(covariant FloatingSplashy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
    if (oldWidget.mood != widget.mood) {
      _syncCelebrateMorph();
    }
  }

  void _syncCelebrateMorph() {
    final active = _tempCelebrate || widget.mood == SplashyMood.celebrate;
    if (_reduceMotion(context)) {
      _celebrateMorph.value = active ? 1.0 : 0.0;
    } else if (active) {
      _celebrateMorph.forward();
    } else {
      _celebrateMorph.reverse();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = _reduceMotion(context);
    if (reduce) {
      _float.stop();
      _life.stop();
      _blinkTimer?.cancel();
      _blinkTimer = null;
    } else {
      if (!_float.isAnimating) _float.repeat(reverse: true);
      if (!_life.isAnimating) _life.repeat();
      _blinkTimer ??= Timer(const Duration(milliseconds: 1800), _blinkTick);
    }
    if (widget.autoWave && !reduce) {
      _waveTimer ??= Timer(const Duration(milliseconds: 650), _autoWaveTick);
    } else {
      _waveTimer?.cancel();
      _waveTimer = null;
    }
    _syncCelebrateMorph();
  }

  void _autoWaveTick() {
    if (!mounted) return;
    _playWave(showHi: true);
    _waveTimer = Timer(const Duration(milliseconds: 5200), _autoWaveTick);
  }

  void _blinkTick() {
    if (!mounted) return;
    _blink.forward(from: 0);
    // Occasional quick double-blink feels super lifelike.
    final nextDelayMs = (_taps + DateTime.now().millisecond) % 4 == 0
        ? 340
        : 2600 + (DateTime.now().millisecond % 1400);
    _blinkTimer = Timer(Duration(milliseconds: nextDelayMs), _blinkTick);
  }

  @override
  void dispose() {
    _waveTimer?.cancel();
    _blinkTimer?.cancel();
    _tempCelebrateTimer?.cancel();
    if (widget.controller?._state == this) widget.controller?._state = null;
    _life.dispose();
    _float.dispose();
    _blink.dispose();
    _tap.dispose();
    _wave.dispose();
    _nudge.dispose();
    _spin.dispose();
    _charge.dispose();
    _spring.dispose();
    _celebrateMorph.dispose();
    super.dispose();
  }

  void _playWave({required bool showHi}) {
    if (!mounted) return;
    setState(() => _showHi = showHi);
    _wave.forward(from: 0);
  }

  void _playNudge() {
    if (!mounted) return;
    _nudge.forward(from: 0);
  }

  void _cheer(String? label, {bool spin = false}) {
    if (!mounted) return;
    _tempCelebrateTimer?.cancel();
    setState(() {
      _taps++;
      if (label != null) {
        _label = label;
      } else if (spin) {
        _label = _spinCheers[(_taps - 1) % _spinCheers.length];
      } else {
        _label = _cheers[(_taps - 1) % _cheers.length];
      }
      _showHi = false;
      _tempCelebrate = true;
    });
    _syncCelebrateMorph();
    _tempCelebrateTimer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() => _tempCelebrate = false);
      _syncCelebrateMorph();
    });
    _tap.forward(from: 0);
    _wave.forward(from: 0);
    if (spin && !_reduceMotion(context)) {
      _spin.forward(from: 0);
    }
    widget.onInteract?.call(_label);
  }

  void _onTap() {
    final now = DateTime.now();
    final isDoubleTap =
        _lastTapAt != null && now.difference(_lastTapAt!).inMilliseconds < 360;
    _lastTapAt = isDoubleTap ? null : now;
    if (isDoubleTap) {
      HapticFeedback.mediumImpact();
      _cheer(null, spin: true);
    } else {
      HapticFeedback.lightImpact();
      _cheer(null);
    }
  }

  void _onLongPressStart(LongPressStartDetails _) {
    HapticFeedback.selectionClick();
    setState(() => _isCharging = true);
    _charge.forward(from: 0);
  }

  void _onLongPressEnd(LongPressEndDetails _) {
    if (!_isCharging) return;
    setState(() => _isCharging = false);
    _charge.stop();
    _charge.value = 0;
    HapticFeedback.heavyImpact();
    _cheer('Super Splash!', spin: true);
  }

  void _onPanStart(DragStartDetails _) {
    _spring.stop();
    _petDistance = 0;
    _petCheered = false;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final next = Offset(
      (_dragOffset.dx + details.delta.dx).clamp(-26.0, 26.0),
      (_dragOffset.dy + details.delta.dy).clamp(-18.0, 18.0),
    );
    _petDistance += details.delta.distance;
    setState(() => _dragOffset = next);
    if (_petDistance > 36 && !_petCheered) {
      _petCheered = true;
      HapticFeedback.selectionClick();
      _cheer(_petCheers[_taps % _petCheers.length]);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    final vy = details.velocity.pixelsPerSecond.dy;
    _releasePan();
    if (vy < -420) {
      HapticFeedback.mediumImpact();
      _cheer('Whoosh!', spin: true);
    }
  }

  void _releasePan() {
    if (_dragOffset == Offset.zero) return;
    _springFrom = _dragOffset;
    _dragOffset = Offset.zero;
    _spring.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final layerH = h * 0.88;
    final reduce = _reduceMotion(context);

    return Semantics(
      button: true,
      label: 'Splashy, tap, double-tap, hold, or pet to play',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        onLongPressStart: _onLongPressStart,
        onLongPressEnd: _onLongPressEnd,
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        onPanCancel: _releasePan,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _life,
              _float,
              _blink,
              _tap,
              _wave,
              _nudge,
              _spin,
              _charge,
              _spring,
              _celebrateMorph,
            ]),
            builder: (context, _) {
              final l = _life.value;
              final f = Curves.easeInOutSine.transform(_float.value);
              final bl = _blink.value;
              final t = _tap.value;
              final w = _wave.value;
              final n = _nudge.value;
              final sp = _spin.value;
              final ch = _charge.value;
              final celeb = _celebrateMorph.value;
              final dir = _taps.isEven ? 1.0 : -1.0;

              final springT = Curves.elasticOut.transform(_spring.value);
              final currentDrag = _spring.isAnimating
                  ? Offset.lerp(_springFrom, Offset.zero, springT)!
                  : _dragOffset;

              // Natural eye blink curve: 1 -> 0 -> 1 over 240ms.
              final blinkClosed = bl > 0 && bl < 1 ? math.sin(bl * math.pi) : 0.0;
              final eyeOpenness = (1.0 - blinkClosed * 0.94).clamp(0.06, 1.0);

              // Base skeletal pose values driven by the active mood.
              final breath = math.sin(l * math.pi * 4);
              double moodDx = 0;
              double moodDy = -8 * f;
              double moodTilt = 0;
              double moodScaleX = 1.0 - breath * 0.028;
              double moodScaleY = 1.0 + breath * 0.034;

              double leftArmAngle = 0.52 + breath * 0.06;
              double rightArmAngle = 0.52 + breath * 0.06;
              double tailAngle = math.sin(l * math.pi * 2) * 0.14;
              double mouthOpen = 0.35;
              double mouthSurprise = 0.0;
              double leftBrowLift = 0.0;
              double rightBrowLift = 0.0;
              double browAngle = 0.0;
              double flagAmount = 0.0;
              double spoutEnergy = 0.45 + 0.15 * breath;
              Offset look = Offset(
                math.sin(l * math.pi * 2) * 0.25,
                math.cos(l * math.pi * 2) * 0.10,
              );

              switch (widget.mood) {
                case SplashyMood.wave:
                  moodTilt = math.sin(l * math.pi * 2) * 0.03;
                  // Signature inquisitive eyebrow!
                  rightBrowLift = 0.22;
                  look = Offset(
                    math.sin(l * math.pi * 2) * 0.35,
                    0.22,
                  );
                case SplashyMood.explore:
                  final bob = math.sin(l * math.pi * 2);
                  final beat = math.sin(l * math.pi * 4);
                  moodDx = bob * 5;
                  moodDy = -6 * f - beat.abs() * 6;
                  moodTilt = bob * 0.075;
                  // Right arm points inquisitively down toward the cards!
                  rightArmAngle = 0.18 + beat * 0.28;
                  leftArmAngle = 0.65 - bob * 0.12;
                  tailAngle = bob * 0.22;
                  leftBrowLift = 0.15;
                  rightBrowLift = 0.45;
                  mouthOpen = 0.48 + 0.12 * beat.abs();
                  spoutEnergy = 0.65 + 0.2 * beat.abs();
                  // Eyes scan between left/right and down toward cards.
                  look = Offset(bob * 0.65, 0.55);
                case SplashyMood.goals:
                  final pep = math.sin(l * math.pi * 4);
                  moodDy = -5 * f - pep.abs() * 9;
                  moodTilt = math.sin(l * math.pi * 2) * 0.05;
                  moodScaleX = 1.0 - pep * 0.04;
                  moodScaleY = 1.0 + pep * 0.048;
                  // Right arm fist-pumps enthusiastically; left holds pennant flag!
                  rightArmAngle = -0.82 + pep * 0.35;
                  leftArmAngle = 0.12 + math.sin(l * math.pi * 2) * 0.10;
                  tailAngle = math.sin(l * math.pi * 4) * 0.20;
                  browAngle = 0.16;
                  leftBrowLift = 0.15;
                  rightBrowLift = 0.25;
                  mouthOpen = 0.65 + 0.15 * pep.abs();
                  flagAmount = 1.0;
                  spoutEnergy = 0.72 + 0.2 * pep.abs();
                  look = Offset(math.sin(l * math.pi * 2) * 0.25, 0.30);
                case SplashyMood.sprint:
                  final speed = 2 + (widget.intensity * 2).round();
                  final stride = math.sin(l * math.pi * 2 * speed);
                  final strideCos = math.cos(l * math.pi * 2 * speed);
                  moodDx = strideCos * (4 + 5 * widget.intensity);
                  moodDy = -4 - stride.abs() * (7 + 6 * widget.intensity);
                  moodTilt = 0.12 + stride * (0.06 + 0.05 * widget.intensity);
                  moodScaleX = 1.0 + stride * 0.04;
                  moodScaleY = 1.0 - stride * 0.035;
                  // Alternating arm stride!
                  leftArmAngle = 0.15 + stride * (0.55 + 0.25 * widget.intensity);
                  rightArmAngle = 0.15 - stride * (0.55 + 0.25 * widget.intensity);
                  tailAngle = -stride * (0.28 + 0.14 * widget.intensity);
                  browAngle = 0.20;
                  mouthOpen = 0.58 + 0.18 * stride.abs();
                  spoutEnergy = 0.6 + 0.35 * widget.intensity;
                  look = const Offset(0.65, 0.05);
                case SplashyMood.celebrate:
                  final hop = math.sin(l * math.pi * 4);
                  moodDy = -6 * f - hop.abs() * 12;
                  moodTilt = math.sin(l * math.pi * 2) * 0.08;
                  moodScaleX = 1.0 - hop * 0.045;
                  moodScaleY = 1.0 + hop * 0.055;
                  leftArmAngle = -0.92 + hop * 0.24;
                  rightArmAngle = -0.92 - hop * 0.24;
                  tailAngle = math.sin(l * math.pi * 4) * 0.28;
                  mouthOpen = 0.92;
                  spoutEnergy = 0.95;
                  look = const Offset(0.0, -0.1);
                case SplashyMood.loading:
                  final swim = math.sin(l * math.pi * 4);
                  final swimCos = math.cos(l * math.pi * 4);
                  moodDx = math.sin(l * math.pi * 2) * 5.5;
                  moodDy = -4 * f + swimCos * 5.0;
                  moodTilt = math.cos(l * math.pi * 2) * 0.065;
                  moodScaleX = 1.0 - swim * 0.032;
                  moodScaleY = 1.0 + swim * 0.036;
                  leftArmAngle = 0.22 + swim * 0.42;
                  rightArmAngle = 0.22 + swimCos * 0.42;
                  tailAngle = swim * 0.26;
                  leftBrowLift = 0.18;
                  rightBrowLift = 0.26;
                  mouthOpen = 0.48 + 0.12 * swim.abs();
                  spoutEnergy = 0.78;
                  look = Offset(
                    math.cos(l * math.pi * 2) * 0.52,
                    -0.32 + math.sin(l * math.pi * 2) * 0.18,
                  );
              }

              // Blend smoothly toward celebrate pose when triggered!
              if (celeb > 0.001 && widget.mood != SplashyMood.celebrate) {
                final hop = math.sin(l * math.pi * 6);
                leftArmAngle = lerpDouble(leftArmAngle, -0.95 + hop * 0.26, celeb)!;
                rightArmAngle =
                    lerpDouble(rightArmAngle, -0.95 - hop * 0.26, celeb)!;
                mouthOpen = lerpDouble(mouthOpen, 0.95, celeb)!;
                leftBrowLift = lerpDouble(leftBrowLift, 0.45, celeb)!;
                rightBrowLift = lerpDouble(rightBrowLift, 0.45, celeb)!;
                browAngle = lerpDouble(browAngle, 0.0, celeb)!;
                spoutEnergy = lerpDouble(spoutEnergy, 1.0, celeb)!;
                tailAngle = lerpDouble(tailAngle, hop * 0.30, celeb)!;
              }

              // Wave gesture overlays the right flipper smoothly!
              final waveEnv = (w > 0 && w < 1) ? math.sin(math.pi * w) : 0.0;
              final waveSwing = math.sin(w * math.pi * 8) * waveEnv;
              if (waveEnv > 0.01 && celeb < 0.5) {
                rightArmAngle = lerpDouble(
                  rightArmAngle,
                  -0.98 + waveSwing * 0.36,
                  waveEnv,
                )!;
                mouthOpen = lerpDouble(mouthOpen, 0.72, waveEnv * 0.6)!;
                leftBrowLift = lerpDouble(leftBrowLift, 0.28, waveEnv * 0.5)!;
              }

              // Typing / nudge reaction: curious 'o' mouth + glance down at input!
              final nudgeEnv = (n > 0 && n < 1) ? math.sin(n * math.pi) : 0.0;
              final nudgeTilt = math.sin(n * math.pi * 2) * (1 - n) * 0.07;
              final nudgeHop = nudgeEnv * 5;
              if (nudgeEnv > 0.01) {
                mouthSurprise = (mouthSurprise + nudgeEnv * 0.75).clamp(0.0, 1.0);
                look = Offset.lerp(look, const Offset(0, 0.85), nudgeEnv)!;
                leftBrowLift += nudgeEnv * 0.25;
                rightBrowLift += nudgeEnv * 0.25;
              }

              // Tap & realistic 3D backflip physics (crouch -> leap -> 3D somersault -> squash land).
              final bounce = math.sin(t * math.pi) * 0.15;
              final wiggle = math.sin(t * math.pi * 3) * (1 - t) * 0.14 * dir;

              double flipAngle = 0.0;
              double flipDy = 0.0;
              double flipScaleX = 1.0;
              double flipScaleY = 1.0;
              double flipTilt = 0.0;
              double flipHeightNorm = 0.0;

              if (sp > 0 && sp < 1) {
                if (sp < 0.16) {
                  // Phase 1: anticipation crouch down before springing up.
                  final c = Curves.easeInOut.transform(sp / 0.16);
                  flipDy = 12.0 * c;
                  flipScaleX = 1.0 + 0.18 * c;
                  flipScaleY = 1.0 - 0.20 * c;
                  flipTilt = 0.04 * c;
                  browAngle = lerpDouble(browAngle, -0.18, c)!;
                  leftArmAngle = lerpDouble(leftArmAngle, 1.05, c)!;
                  rightArmAngle = lerpDouble(rightArmAngle, 1.05, c)!;
                  tailAngle = lerpDouble(tailAngle, -0.22, c)!;
                } else if (sp < 0.76) {
                  // Phase 2 & 3: parabolic leap + tucked 3D head-over-heels backflip.
                  final u = (sp - 0.16) / 0.60;
                  final air = 4.0 * u * (1.0 - u); // 0 -> 1 -> 0 gravity parabola
                  final tuck = math.sin(u * math.pi);
                  flipHeightNorm = air;
                  flipDy = -56.0 * air;
                  flipAngle = Curves.easeInOutCubic.transform(u) * 2 * math.pi;
                  flipScaleX = 1.0 - 0.08 * tuck;
                  flipScaleY = 1.0 + 0.12 * (1.0 - tuck) - 0.06 * tuck;
                  flipTilt = math.sin(flipAngle) * 0.05;
                  spoutEnergy = math.max(spoutEnergy, 0.90);
                  mouthSurprise = math.max(mouthSurprise, 0.45 * tuck);
                  leftArmAngle = lerpDouble(leftArmAngle, 0.78, tuck)!;
                  rightArmAngle = lerpDouble(rightArmAngle, 0.78, tuck)!;
                  tailAngle = math.sin(u * math.pi * 2) * 0.22;
                } else {
                  // Phase 4: elastic landing squash & ta-da rebound.
                  final r = (sp - 0.76) / 0.24;
                  final impact = math.sin(r * math.pi) * (1.0 - r * 0.45);
                  flipDy = 10.0 * impact;
                  flipScaleX = 1.0 + 0.22 * impact;
                  flipScaleY = 1.0 - 0.22 * impact;
                  leftArmAngle = lerpDouble(leftArmAngle, -1.05, 1.0 - r * 0.4)!;
                  rightArmAngle = lerpDouble(rightArmAngle, -1.05, 1.0 - r * 0.4)!;
                }
              }

              // Drag / pet look-tracking + elastic lean.
              if (currentDrag != Offset.zero) {
                look = Offset(
                  (currentDrag.dx / 24.0).clamp(-1.0, 1.0),
                  (currentDrag.dy / 18.0).clamp(-1.0, 1.0),
                );
              }
              final dragTilt = currentDrag.dx * 0.012;

              // Long-press charge squash & vibration.
              final chargeSquish =
                  _isCharging ? 0.16 * Curves.easeOut.transform(ch) : 0.0;
              final chargeShake =
                  _isCharging ? math.sin(ch * math.pi * 16) * 0.05 : 0.0;
              if (_isCharging) {
                leftArmAngle = lerpDouble(leftArmAngle, 0.85, ch)!;
                rightArmAngle = lerpDouble(rightArmAngle, 0.85, ch)!;
                spoutEnergy = 0.95;
                mouthSurprise = 0.6 * ch;
              }

              final scaleX = moodScaleX *
                      flipScaleX *
                      (1 - bounce * 0.35) *
                      (1 + chargeSquish) -
                  currentDrag.dy * 0.002;
              final scaleY = moodScaleY *
                      flipScaleY *
                      (1 + bounce) *
                      (1 - chargeSquish * 0.85) +
                  currentDrag.dy * 0.002;
              final bursting = _tap.isAnimating || _spin.isAnimating;

              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Soft glow behind Splashy.
                  Positioned.fill(
                    child: OverflowBox(
                      maxWidth: h * 1.5,
                      maxHeight: h * 1.5,
                      child: Container(
                        width: h * 1.15,
                        height: h * 1.15,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              SkillOraColors.primary.withValues(
                                alpha: 0.12 +
                                    0.06 * f +
                                    bounce +
                                    0.05 * waveEnv +
                                    (_isCharging ? 0.14 * ch : 0.0),
                              ),
                              SkillOraColors.primary.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Ground shadow that shrinks and shifts with Splashy's motion.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Center(
                      child: Transform.translate(
                        offset: Offset((currentDrag.dx + moodDx) * 0.5, 0),
                        child: Container(
                          width: (h *
                                  0.52 *
                                  (1 -
                                      0.18 *
                                          (-moodDy / 14).clamp(0.0, 1.0) -
                                      0.42 * flipHeightNorm))
                              .clamp(16.0, h),
                          height: 8,
                          decoration: BoxDecoration(
                            color: SkillOraColors.primary.withValues(
                              alpha: (0.12 - 0.04 * f - 0.06 * flipHeightNorm)
                                  .clamp(0.03, 0.20),
                            ),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Transform.translate(
                      offset: Offset(
                        currentDrag.dx + moodDx,
                        moodDy - nudgeHop + flipDy + currentDrag.dy,
                      ),
                      child: Transform.rotate(
                        angle: moodTilt +
                            wiggle +
                            nudgeTilt +
                            flipTilt +
                            dragTilt +
                            chargeShake,
                        child: Transform.scale(
                          scaleX: scaleX.clamp(0.70, 1.38),
                          scaleY: scaleY.clamp(0.70, 1.38),
                          child: SizedBox(
                            height: layerH,
                            child: AspectRatio(
                              aspectRatio: _rigAspect,
                              child: CustomPaint(
                                painter: _SplashyRigPainter(
                                  lifePhase: reduce ? 0.0 : l,
                                  eyeOpenness: eyeOpenness,
                                  happyEyes: celeb,
                                  lookOffset: look,
                                  leftArmAngle: leftArmAngle,
                                  rightArmAngle: rightArmAngle,
                                  tailAngle: tailAngle,
                                  mouthOpen: mouthOpen.clamp(0.0, 1.0),
                                  mouthSurprise: mouthSurprise,
                                  leftBrowLift: leftBrowLift,
                                  rightBrowLift: rightBrowLift,
                                  browAngle: browAngle,
                                  blushBoost:
                                      (celeb * 0.4 + (_petCheered ? 0.3 : 0.0))
                                          .clamp(0.0, 1.0),
                                  spoutEnergy: spoutEnergy.clamp(0.0, 1.0),
                                  flagAmount: flagAmount,
                                  sprintTrails:
                                      widget.mood == SplashyMood.sprint && !reduce
                                          ? widget.intensity
                                          : 0.0,
                                  loadingPhase:
                                      widget.mood == SplashyMood.loading
                                          ? (reduce ? 0.15 : l)
                                          : -1.0,
                                  flipAngle: flipAngle,
                                  config: widget.config,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_showHi &&
                      widget.mood == SplashyMood.wave &&
                      celeb < 0.3 &&
                      w > 0 &&
                      w < 1)
                    _hiBubble(layerH, w),
                  if (bursting)
                    ..._burst(h, _spin.isAnimating ? sp : t,
                        extra: _spin.isAnimating),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// The little "Hi!" that pops next to the waving flipper.
  Widget _hiBubble(double layerH, double w) {
    final pop = Curves.easeOutBack.transform((w / 0.12).clamp(0.0, 1.0));
    final fade = w > 0.85 ? ((1 - w) / 0.15).clamp(0.0, 1.0) : 1.0;
    final bob = math.sin(w * math.pi * 8) * 2.5;
    return Positioned(
      top: layerH * 0.16 + bob,
      right: -34,
      child: Opacity(
        opacity: fade,
        child: Transform.scale(
          scale: pop,
          alignment: Alignment.bottomLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: SkillOraColors.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
                bottomLeft: Radius.circular(3),
              ),
              boxShadow: [
                BoxShadow(
                  color: SkillOraColors.primary.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Text(
              'Hi!',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _burst(double h, double t, {bool extra = false}) {
    final eased = Curves.easeOutCubic.transform(t);
    final count = extra ? 11 : 7;
    final particles = List<Widget>.generate(count, (i) {
      final angle = (i / count) * 2 * math.pi - math.pi / 2;
      final dist = (extra ? 28 : 24) + h * (extra ? 0.72 : 0.62) * eased;
      return Positioned.fill(
        child: Center(
          child: Transform.translate(
            offset: Offset(math.cos(angle) * dist, math.sin(angle) * dist),
            child: Opacity(
              opacity: (1 - t).clamp(0.0, 1.0),
              child: Icon(
                i.isEven ? Icons.auto_awesome_rounded : Icons.water_drop_rounded,
                size: (extra ? 17 : 15) * (1 - 0.35 * t),
                color: i.isEven
                    ? SkillOraColors.primary
                    : SkillOraColors.primaryMuted,
              ),
            ),
          ),
        ),
      );
    });

    // Cheer label that rises above Splashy and fades out.
    final labelOpacity = t < 0.15 ? t / 0.15 : 1 - ((t - 0.15) / 0.85);
    final label = Positioned(
      top: -4 - 22 * eased,
      left: 0,
      right: 0,
      child: Center(
        child: Opacity(
          opacity: labelOpacity.clamp(0.0, 1.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: SkillOraColors.primary,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              _label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
    return [...particles, label];
  }
}

/// Pure 60fps vector character rig for Splashy, matching the mascot proportions
/// and palette with independent joints, blinking eyes, pupil tracking,
/// expressions, fluttering goal flag, and animated water spout.
class _SplashyRigPainter extends CustomPainter {
  _SplashyRigPainter({
    required this.lifePhase,
    required this.eyeOpenness,
    required this.happyEyes,
    required this.lookOffset,
    required this.leftArmAngle,
    required this.rightArmAngle,
    required this.tailAngle,
    required this.mouthOpen,
    required this.mouthSurprise,
    required this.leftBrowLift,
    required this.rightBrowLift,
    required this.browAngle,
    required this.blushBoost,
    required this.spoutEnergy,
    required this.flagAmount,
    required this.sprintTrails,
    this.loadingPhase = -1.0,
    this.flipAngle = 0.0,
    this.config = const SplashyConfig(),
  });

  final double lifePhase;
  final double eyeOpenness;
  final double happyEyes;
  final Offset lookOffset;
  final double leftArmAngle;
  final double rightArmAngle;
  final double tailAngle;
  final double mouthOpen;
  final double mouthSurprise;
  final double leftBrowLift;
  final double rightBrowLift;
  final double browAngle;
  final double blushBoost;
  final double spoutEnergy;
  final double flagAmount;
  final double sprintTrails;
  final double loadingPhase;
  final double flipAngle;
  final SplashyConfig config;

  Color get _cLight =>
      Color.lerp(config.resolvedColors.$1, Colors.white, 0.25)!;
  Color get _cMid => config.resolvedColors.$1;
  Color get _cDeep => config.resolvedColors.$2;
  Color get _cOutline => Color.lerp(_cDeep, Colors.black, 0.25)!;
  Color get _cSpoutLight => Color.lerp(_cLight, Colors.white, 0.35)!;

  static const _outlineColor = Color(0xFF185896);
  static const _bellyCream = Color(0xFFFAF6EA);
  static const _bellyShadow = Color(0xFFE9E0CC);
  static const _eyeDark = Color(0xFF153E6B);
  static const _eyeIrisBlue = Color(0xFF2E86D8);
  static const _eyePupil = Color(0xFF0C2744);
  static const _cheekPink = Color(0xFFF38A8F);
  static const _spoutMid = Color(0xFF44B0FA);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 260.0;
    canvas.save();
    canvas.translate(size.width / 2 - 100 * scale, 0);
    canvas.scale(scale, scale);

    final outline = Paint()
      ..color = _cOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final headShift = Offset(lookOffset.dx * 6.5, lookOffset.dy * 3.8);

    if (flipAngle.abs() < 0.001) {
      _paintNormal(canvas, outline, headShift);
    } else {
      _paintBackflip(canvas, outline, headShift);
    }

    canvas.restore();
  }

  void _paintNormal(Canvas canvas, Paint outline, Offset headShift) {
    // 1. Optional sprint speed droplets or loading water ripples behind Splashy.
    if (sprintTrails > 0.01) {
      _drawSprintTrails(canvas);
    }
    if (loadingPhase >= 0) {
      _drawLoadingWaterPool(canvas);
    }

    // 2. Animated water spout & flying droplets behind/top of head.
    _drawWaterSpout(canvas, headShift * 0.45, outline);

    // 3. Articulated tail fin behind body waist.
    _drawTailFin(canvas, outline);

    // 4. Resting/back flippers (left flipper sits behind torso unless raised high;
    //    right flipper sits behind when resting or in front when raised).
    if (leftArmAngle >= -0.25) {
      _drawFlipper(
        canvas,
        shoulder: const Offset(47, 137),
        angle: leftArmAngle,
        isLeft: true,
        outline: outline,
        drawBlendCap: false,
      );
    }
    if (rightArmAngle >= -0.25) {
      _drawFlipper(
        canvas,
        shoulder: const Offset(153, 137),
        angle: rightArmAngle,
        isLeft: false,
        outline: outline,
        drawBlendCap: false,
      );
    }

    // 5. Torso body + cream belly + glossy forehead highlights.
    _drawBody(canvas, headShift, outline);

    // 6. Raised/front flippers (drawn over torso edge with seamless shoulder blend).
    if (leftArmAngle < -0.25) {
      _drawFlipper(
        canvas,
        shoulder: const Offset(47, 137),
        angle: leftArmAngle,
        isLeft: true,
        outline: outline,
        drawBlendCap: true,
      );
    }
    if (rightArmAngle < -0.25) {
      _drawFlipper(
        canvas,
        shoulder: const Offset(153, 137),
        angle: rightArmAngle,
        isLeft: false,
        outline: outline,
        drawBlendCap: true,
      );
    }

    // 7. Pennant flag held in left flipper on Goals page.
    if (flagAmount > 0.05) {
      _drawPennantFlag(
        canvas,
        shoulder: const Offset(47, 137),
        armAngle: leftArmAngle,
        outline: outline,
      );
    }

    // 8. 2.5D Facial features (cheeks, eyes, eyebrows, mouth).
    _drawFace(canvas, headShift, outline);

    // 8b. Custom Splashy Accessory (shades, cap, crown, scarf, headphones).
    _drawAccessory(canvas, headShift, outline);

    // 9. Orbiting loading droplets in front arc when loading mood is active.
    if (loadingPhase >= 0) {
      _drawLoadingOrbitDroplets(canvas, outline);
    }
  }

  void _drawAccessory(Canvas canvas, Offset headShift, Paint outline) {
    switch (config.accessory) {
      case 'shades':
        final frame = Paint()..color = const Color(0xFF0F172A);
        final lens = Paint()..color = _cDeep.withValues(alpha: 0.78);
        final lx = 78 + headShift.dx;
        final rx = 122 + headShift.dx;
        final cy = 111 + headShift.dy;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(lx, cy), width: 32, height: 22),
            const Radius.circular(7),
          ),
          frame,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(rx, cy), width: 32, height: 22),
            const Radius.circular(7),
          ),
          frame,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(100 + headShift.dx, cy - 2),
            width: 14,
            height: 4.5,
          ),
          frame,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(lx, cy), width: 25, height: 15),
            const Radius.circular(5),
          ),
          lens,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(rx, cy), width: 25, height: 15),
            const Radius.circular(5),
          ),
          lens,
        );
      case 'crown':
        canvas.save();
        canvas.translate(100 + headShift.dx * 0.5, 65 + headShift.dy * 0.4);
        final crown = Path()
          ..moveTo(-22, 4)
          ..lineTo(-26, -16)
          ..lineTo(-10, -4)
          ..lineTo(0, -22)
          ..lineTo(10, -4)
          ..lineTo(26, -16)
          ..lineTo(22, 4)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawPath(
          crown,
          Paint()
            ..color = const Color(0xFFB45309)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawCircle(
          const Offset(0, -8),
          3.2,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.restore();
      case 'cap':
        canvas.save();
        canvas.translate(100 + headShift.dx * 0.6, 72 + headShift.dy * 0.4);
        canvas.drawArc(
          Rect.fromCenter(center: Offset.zero, width: 68, height: 42),
          math.pi,
          math.pi,
          true,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-40, -3, 82, 11),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFFB91C1C),
        );
        canvas.restore();
      case 'scarf':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(100 + headShift.dx * 0.3, 152),
              width: 98,
              height: 16,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFFF59E0B),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(116 + headShift.dx * 0.3, 154, 18, 28),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFFD97706),
        );
      case 'headphones':
        final band = Paint()
          ..color = const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(100 + headShift.dx * 0.4, 116),
            width: 124,
            height: 112,
          ),
          math.pi * 1.06,
          math.pi * 0.88,
          false,
          band,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(38 + headShift.dx * 0.3, 120),
              width: 16,
              height: 28,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF334155),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(162 + headShift.dx * 0.3, 120),
              width: 16,
              height: 28,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF334155),
        );
    }
  }

  /// Renders a true 3D head-over-heels backflip around the horizontal pitch axis:
  /// head and face roll up and behind the rounded torso while the tail swings forward
  /// over the top and the silhouette compacts into a tucked oval at 90 and 270 deg.
  void _paintBackflip(Canvas canvas, Paint outline, Offset headShift) {
    final cosT = math.cos(flipAngle);
    final sinT = math.sin(flipAngle);
    final absCos = cosT.abs();
    final signCos = cosT >= 0 ? 1.0 : -1.0;

    // Depth relative to torso center (100, 140): positive is toward the viewer.
    final spoutInFront = -sinT > 0.0;
    final tailInFront = sinT > 0.0;

    final crownY = 140.0 - cosT * (54.0 + 21.0 * absCos);
    final tailY = 140.0 + cosT * (54.0 + 20.0 * absCos);
    final limbScaleY = signCos * math.max(0.22, absCos);

    final shoulderY = 140.0 - 3.0 * cosT;
    final flipperScaleY = signCos * (0.42 + 0.58 * absCos);

    void drawTransformedLimb(
      Offset pivot,
      double targetY,
      double scaleY,
      VoidCallback drawFn,
    ) {
      canvas.save();
      canvas.translate(pivot.dx, targetY);
      canvas.scale(1.0, scaleY);
      canvas.translate(-pivot.dx, -pivot.dy);
      drawFn();
      canvas.restore();
    }

    void drawSpoutLayer() => drawTransformedLimb(
          const Offset(100, 65),
          crownY,
          limbScaleY,
          () => _drawWaterSpout(canvas, headShift * 0.45, outline),
        );

    void drawTailLayer() => drawTransformedLimb(
          const Offset(100, 214),
          tailY,
          limbScaleY,
          () => _drawTailFin(canvas, outline),
        );

    void drawFlipperLayer({required bool front}) {
      if ((leftArmAngle < -0.25) == front) {
        drawTransformedLimb(
          const Offset(47, 137),
          shoulderY,
          flipperScaleY,
          () => _drawFlipper(
            canvas,
            shoulder: const Offset(47, 137),
            angle: leftArmAngle,
            isLeft: true,
            outline: outline,
            drawBlendCap: front,
          ),
        );
      }
      if ((rightArmAngle < -0.25) == front) {
        drawTransformedLimb(
          const Offset(153, 137),
          shoulderY,
          flipperScaleY,
          () => _drawFlipper(
            canvas,
            shoulder: const Offset(153, 137),
            angle: rightArmAngle,
            isLeft: false,
            outline: outline,
            drawBlendCap: front,
          ),
        );
      }
    }

    if (sprintTrails > 0.01) {
      _drawSprintTrails(canvas);
    }

    // Back-hemisphere attachments behind torso.
    if (!spoutInFront) drawSpoutLayer();
    if (!tailInFront) drawTailLayer();
    drawFlipperLayer(front: false);

    // 3D morphed torso + wrapped belly + horizon-clipped face.
    _drawFlippedBody(canvas, headShift, outline, cosT, sinT);

    // Front-hemisphere attachments in front of torso.
    drawFlipperLayer(front: true);
    if (flagAmount > 0.05) {
      drawTransformedLimb(
        const Offset(47, 137),
        shoulderY,
        flipperScaleY,
        () => _drawPennantFlag(
          canvas,
          shoulder: const Offset(47, 137),
          armAngle: leftArmAngle,
          outline: outline,
        ),
      );
    }
    if (tailInFront) drawTailLayer();
    if (spoutInFront) drawSpoutLayer();
  }

  void _drawLoadingWaterPool(Canvas canvas) {
    const poolCenter = Offset(100, 238);
    for (var i = 0; i < 2; i++) {
      final p = (loadingPhase * 2 + i * 0.5) % 1.0;
      final rx = 38 + 44 * Curves.easeOut.transform(p);
      final ry = 10 + 11 * Curves.easeOut.transform(p);
      final alpha = (1.0 - p) * 0.34;
      canvas.drawOval(
        Rect.fromCenter(center: poolCenter, width: rx * 2, height: ry * 2),
        Paint()
          ..color = _spoutMid.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * (1.0 - 0.4 * p),
      );
    }
  }

  void _drawLoadingOrbitDroplets(Canvas canvas, Paint outline) {
    const orbitCenter = Offset(100, 128);
    const orbitRx = 82.0;
    const orbitRy = 22.0;
    final baseAngle = loadingPhase * math.pi * 2;

    // Subtle sweeping orbital water arc.
    final arcRect = Rect.fromCenter(
      center: orbitCenter,
      width: orbitRx * 2,
      height: orbitRy * 2,
    );
    canvas.drawArc(
      arcRect,
      baseAngle - 0.5,
      1.6,
      false,
      Paint()
        ..color = _cSpoutLight.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Three glossy droplets riding along the orbital arc.
    for (var i = 0; i < 3; i++) {
      final a = baseAngle + i * 0.55;
      final depth = math.sin(a); // > 0 means front hemisphere
      if (depth < -0.25) continue;
      final pos = Offset(
        orbitCenter.dx + math.cos(a) * orbitRx,
        orbitCenter.dy + math.sin(a) * orbitRy - 18,
      );
      final r = (5.4 - i * 1.1) * (0.85 + 0.15 * depth);
      final alpha = (0.45 + 0.55 * ((depth + 0.25) / 1.25)).clamp(0.0, 1.0);
      canvas.drawCircle(
        pos,
        r,
        Paint()..color = _cSpoutLight.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = _cOutline.withValues(alpha: alpha * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  void _drawSprintTrails(Canvas canvas) {
    for (var i = 0; i < 3; i++) {
      final p = (lifePhase * 3 + i / 3) % 1.0;
      final x = 44 - p * 46;
      final y = 112 + i * 26 + math.sin(p * math.pi * 2) * 3;
      final op = (1 - p).clamp(0.0, 1.0) * (0.45 + 0.35 * sprintTrails);
      canvas.drawLine(
        Offset(x, y),
        Offset(x - 16 - 10 * sprintTrails, y),
        Paint()
          ..color = SkillOraColors.primary.withValues(alpha: op)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawWaterSpout(Canvas canvas, Offset shift, Paint outline) {
    canvas.save();
    canvas.translate(100 + shift.dx, 65 + shift.dy * 0.5);
    final sway = math.sin(lifePhase * math.pi * 2) * 0.09;
    final pulse = 0.88 + 0.24 * spoutEnergy + 0.06 * math.sin(lifePhase * math.pi * 4);
    canvas.rotate(sway);
    canvas.scale(1.0, pulse);

    // Twin curling plumes.
    final spoutPath = Path()
      ..moveTo(-3.5, 2)
      ..cubicTo(-5, -18, -28, -28, -32, -16)
      ..cubicTo(-35, -7, -23, -3, -20, -10)
      ..cubicTo(-18, -14, -10, -14, -8, -4)
      ..cubicTo(-4, -18, 0, -28, 3, -30)
      ..cubicTo(7, -24, 9, -15, 7, -6)
      ..cubicTo(11, -15, 23, -17, 26, -9)
      ..cubicTo(29, -2, 19, 1, 17, -6)
      ..cubicTo(15, -10, 6, -6, 3.5, 2)
      ..close();

    const spoutRect = Rect.fromLTWH(-36, -34, 68, 38);
    canvas.drawPath(
      spoutPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_cSpoutLight, _cMid],
        ).createShader(spoutRect),
    );
    canvas.drawPath(spoutPath, outline);

    // Gloss highlight inside left curl.
    canvas.drawOval(
      const Rect.fromLTWH(-26, -21, 9, 4.5),
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );

    // Animated water droplets (or sparkles/hearts/stars) arcing out of the blowhole.
    final dropCount = spoutEnergy > 0.7 ? 4 : 3;
    for (var i = 0; i < dropCount; i++) {
      final p = (lifePhase * 2 + i / dropCount) % 1.0;
      final side = (i.isEven ? 1.0 : -1.0) * (10 + i * 7);
      final dx = side * p;
      final dy = -26 - 24 * p + 22 * p * p;
      final r = (3.4 - 1.4 * p) * (0.85 + 0.3 * spoutEnergy);
      final alpha = math.sin(p * math.pi).clamp(0.0, 1.0);
      if (alpha < 0.05) continue;

      final dropCenter = Offset(dx, dy);
      if (config.spoutEffect == 'hearts') {
        final hPaint = Paint()..color = const Color(0xFFF43F5E).withValues(alpha: alpha);
        canvas.drawCircle(dropCenter + Offset(-r * 0.45, 0), r * 0.6, hPaint);
        canvas.drawCircle(dropCenter + Offset(r * 0.45, 0), r * 0.6, hPaint);
        canvas.drawCircle(dropCenter + Offset(0, r * 0.35), r * 0.55, hPaint);
      } else if (config.spoutEffect == 'sparkles' || config.spoutEffect == 'stars') {
        final sColor = config.spoutEffect == 'stars'
            ? const Color(0xFFFBBF24)
            : Colors.white;
        canvas.drawCircle(dropCenter, r * 1.15, Paint()..color = sColor.withValues(alpha: alpha));
      } else {
        canvas.drawCircle(
          dropCenter,
          r,
          Paint()..color = _cSpoutLight.withValues(alpha: alpha),
        );
      }
      canvas.drawCircle(
        dropCenter,
        r,
        Paint()
          ..color = _outlineColor.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    canvas.restore();
  }

  void _drawTailFin(Canvas canvas, Paint outline) {
    canvas.save();
    canvas.translate(100, 214);
    canvas.rotate(tailAngle);
    canvas.scale(1.0, 1.0 - 0.14 * tailAngle.abs());

    final tailPath = Path()
      ..moveTo(-10, -4)
      ..cubicTo(-16, 10, -39, 10, -42, 24)
      ..cubicTo(-43, 33, -17, 29, 0, 18)
      ..cubicTo(17, 29, 43, 33, 42, 24)
      ..cubicTo(39, 10, 16, 10, 10, -4)
      ..close();

    const tailRect = Rect.fromLTWH(-44, -4, 88, 38);
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_cMid, _cDeep],
        ).createShader(tailRect),
    );
    canvas.drawPath(tailPath, outline);
    canvas.restore();
  }

  void _drawFlipper(
    Canvas canvas, {
    required Offset shoulder,
    required double angle,
    required bool isLeft,
    required Paint outline,
    required bool drawBlendCap,
  }) {
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(isLeft ? -angle : angle);

    final dir = isLeft ? -1.0 : 1.0;
    final path = Path()
      ..moveTo(dir * -4, -9)
      ..cubicTo(dir * 14, -12, dir * 35, -3, dir * 37, 6)
      ..cubicTo(dir * 38, 15, dir * 18, 16, dir * -2, 10)
      ..close();

    final rect = isLeft
        ? const Rect.fromLTWH(-40, -14, 44, 32)
        : const Rect.fromLTWH(-4, -14, 44, 32);

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_cLight, _cMid, _cDeep],
        ).createShader(rect),
    );
    canvas.drawPath(path, outline);

    // Subtle glossy shine on the flipper.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(dir * 21, 1.5),
        width: 11,
        height: 4.5,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    if (drawBlendCap) {
      // Blends shoulder cleanly into torso without exposing hard stroke ends.
      canvas.drawCircle(
        Offset(dir * -3, 1),
        9.5,
        Paint()..color = _cMid,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(dir * -1, 1), radius: 9),
        isLeft ? -0.4 : math.pi - 1.1,
        1.4,
        false,
        Paint()
          ..color = _cOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  void _drawPennantFlag(
    Canvas canvas, {
    required Offset shoulder,
    required double armAngle,
    required Paint outline,
  }) {
    // Compute tip of left flipper in world space.
    final worldAngle = -armAngle;
    const localHand = Offset(-31, 6);
    final handWorld = Offset(
      shoulder.dx +
          localHand.dx * math.cos(worldAngle) -
          localHand.dy * math.sin(worldAngle),
      shoulder.dy +
          localHand.dx * math.sin(worldAngle) +
          localHand.dy * math.cos(worldAngle),
    );

    canvas.save();
    canvas.translate(handWorld.dx, handWorld.dy);
    canvas.rotate(-0.18 + math.sin(lifePhase * math.pi * 4) * 0.08);
    canvas.scale(flagAmount);

    final flutter = math.sin(lifePhase * math.pi * 6) * 4.5;
    // Flag pole.
    canvas.drawLine(
      const Offset(0, 12),
      const Offset(0, -44),
      Paint()
        ..color = const Color(0xFF9ED4FC)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(0, 12),
      const Offset(0, -44),
      Paint()
        ..color = _outlineColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Waving triangular blue pennant.
    final flagPath = Path()
      ..moveTo(1, -43)
      ..quadraticBezierTo(-16, -40 + flutter, -34, -33 + flutter * 1.2)
      ..quadraticBezierTo(-16, -24 + flutter * 0.6, 1, -21)
      ..close();

    canvas.drawPath(flagPath, Paint()..color = SkillOraColors.primary);
    canvas.drawPath(flagPath, outline);
    canvas.restore();
  }

  void _drawBody(Canvas canvas, Offset headShift, Paint outline) {
    final bodyPath = Path()
      ..moveTo(100, 64)
      ..cubicTo(138, 64, 158, 90, 158, 128)
      ..cubicTo(158, 168, 130, 200, 112, 216)
      ..quadraticBezierTo(100, 222, 88, 216)
      ..cubicTo(70, 200, 42, 168, 42, 128)
      ..cubicTo(42, 90, 62, 64, 100, 64)
      ..close();

    const bodyRect = Rect.fromLTWH(42, 64, 116, 158);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 0.95,
          colors: [_cLight, _cMid, _cDeep],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(bodyRect),
    );

    // Clip inner shading, belly, and specular highlights to body silhouette.
    canvas.save();
    canvas.clipPath(bodyPath);

    // Subtle pale-cyan forehead sheen & glossy dots matching character.png.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(86 + headShift.dx * 0.3, 78),
        width: 56,
        height: 16,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.save();
    canvas.translate(125 + headShift.dx * 0.3, 79);
    canvas.rotate(0.45);
    canvas.drawOval(
      const Rect.fromLTWH(-9, -3.5, 18, 7),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
    canvas.drawCircle(
      Offset(139 + headShift.dx * 0.3, 89),
      2.6,
      Paint()..color = Colors.white.withValues(alpha: 0.50),
    );

    // Cream belly patch with soft lower shading.
    final bellyRect = Rect.fromCenter(
      center: Offset(100 + headShift.dx * 0.45, 181 + headShift.dy * 0.25),
      width: 72,
      height: 70,
    );
    canvas.drawOval(bellyRect, Paint()..color = _bellyCream);
    canvas.drawOval(
      bellyRect.translate(4, 12),
      Paint()..color = _bellyShadow.withValues(alpha: 0.55),
    );
    canvas.drawOval(
      bellyRect.deflate(2).translate(-2, -6),
      Paint()..color = _bellyCream,
    );

    canvas.restore();
    canvas.drawPath(bodyPath, outline);
  }

  /// Builds a smooth 3D-pitched silhouette centered around (100, 140), morphing
  /// cleanly between upright egg (`cosT = +1`), tucked sphere (`cosT = 0`),
  /// and upside-down egg (`cosT = -1`).
  Path _morphedBodyPath(double cosT) {
    final t = cosT.abs();
    final sign = cosT >= 0 ? 1.0 : -1.0;

    Offset pt(double eggDx, double sphereDx, double eggDy, double sphereDy) {
      final dx = sphereDx * (1.0 - t) + eggDx * t;
      final dy = sphereDy * (1.0 - t) + (eggDy * sign) * t;
      return Offset(100.0 + dx, 140.0 + dy);
    }

    final p0 = pt(0, 0, -76, -54);
    final c1a = pt(38, 32, -76, -54);
    final c1b = pt(58, 58, -50, -30);
    final p1 = pt(58, 58, -12, 0);

    final c2a = pt(58, 58, 28, 30);
    final c2b = pt(30, 32, 60, 54);
    final p2 = pt(12, 6, 76, 54);

    final q = pt(0, 0, 82, 54);
    final p3 = pt(-12, -6, 76, 54);

    final c3a = pt(-30, -32, 60, 54);
    final c3b = pt(-58, -58, 28, 30);
    final p4 = pt(-58, -58, -12, 0);

    final c4a = pt(-58, -58, -50, -30);
    final c4b = pt(-38, -32, -76, -54);

    return Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(c1a.dx, c1a.dy, c1b.dx, c1b.dy, p1.dx, p1.dy)
      ..cubicTo(c2a.dx, c2a.dy, c2b.dx, c2b.dy, p2.dx, p2.dy)
      ..quadraticBezierTo(q.dx, q.dy, p3.dx, p3.dy)
      ..cubicTo(c3a.dx, c3a.dy, c3b.dx, c3b.dy, p4.dx, p4.dy)
      ..cubicTo(c4a.dx, c4a.dy, c4b.dx, c4b.dy, p0.dx, p0.dy)
      ..close();
  }

  void _drawFlippedBody(
    Canvas canvas,
    Offset headShift,
    Paint outline,
    double cosT,
    double sinT,
  ) {
    final bodyPath = _morphedBodyPath(cosT);
    final bodyRect = bodyPath.getBounds();

    // Slightly deeper dorsal shading when Splashy's back faces the viewer.
    final backWeight = ((-cosT).clamp(0.0, 1.0)) * 0.25;
    final lightColor = Color.lerp(_cLight, _cMid, backWeight)!;
    final midColor = Color.lerp(_cMid, _cDeep, backWeight * 0.7)!;

    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-0.25, -0.35 * cosT),
          radius: 0.95,
          colors: [lightColor, midColor, _cDeep],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(bodyRect),
    );

    canvas.save();
    canvas.clipPath(bodyPath);

    // 1. Project curved cream belly on front hemisphere.
    const phiBelly = 0.707;
    final alphaBelly = phiBelly - flipAngle;
    final facingBelly = math.cos(alphaBelly);
    if (facingBelly > 0.04) {
      final bellyCenterY = 140.0 + 62.0 * math.sin(alphaBelly);
      final bellyScaleY =
          (facingBelly / math.cos(phiBelly)).clamp(0.05, 1.15);
      canvas.save();
      canvas.translate(100 + headShift.dx * 0.45, bellyCenterY);
      canvas.scale(1.0, bellyScaleY);
      final bellyRect =
          Rect.fromCenter(center: Offset.zero, width: 72, height: 70);
      canvas.drawOval(bellyRect, Paint()..color = _bellyCream);
      canvas.drawOval(
        bellyRect.translate(4, 12),
        Paint()..color = _bellyShadow.withValues(alpha: 0.55),
      );
      canvas.drawOval(
        bellyRect.deflate(2).translate(-2, -6),
        Paint()..color = _bellyCream,
      );
      canvas.restore();
    }

    // 2. Forehead glossy dots projected when crown faces forward/top.
    const phiGloss = -0.78;
    final alphaGloss = phiGloss - flipAngle;
    final facingGloss = math.cos(alphaGloss);
    if (facingGloss > 0.08) {
      final glossY = 140.0 + 68.0 * math.sin(alphaGloss);
      final glossScaleY = (facingGloss / math.cos(phiGloss)).clamp(0.1, 1.1);
      canvas.save();
      canvas.translate(0, glossY);
      canvas.scale(1.0, glossScaleY);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(86 + headShift.dx * 0.3, -4),
          width: 56,
          height: 16,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.22 * facingGloss),
      );
      canvas.save();
      canvas.translate(125 + headShift.dx * 0.3, -3);
      canvas.rotate(0.45);
      canvas.drawOval(
        const Rect.fromLTWH(-9, -3.5, 18, 7),
        Paint()..color = Colors.white.withValues(alpha: 0.55 * facingGloss),
      );
      canvas.restore();
      canvas.drawCircle(
        Offset(139 + headShift.dx * 0.3, 7),
        2.6,
        Paint()..color = Colors.white.withValues(alpha: 0.50 * facingGloss),
      );
      canvas.restore();
    }

    // 3. Soft dorsal back highlight during 180 deg back-facing phase.
    if (cosT < -0.1) {
      final backAlpha = ((-cosT - 0.1) / 0.9).clamp(0.0, 1.0) * 0.16;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(100, 140 - 18 * sinT),
          width: 44,
          height: 22 + 16 * cosT.abs(),
        ),
        Paint()..color = Colors.white.withValues(alpha: backAlpha),
      );
    }

    // 4. Horizon-clipped 3D facial features wrapping smoothly over the sphere.
    const phiFace = -0.345;
    final alphaFace = phiFace - flipAngle;
    final facingFace = math.cos(alphaFace);
    if (facingFace > 0.05) {
      final faceCenterY = 140.0 + 53.0 * math.sin(alphaFace);
      final faceScaleY = (facingFace / math.cos(phiFace)).clamp(0.05, 1.06);
      canvas.save();
      canvas.translate(100.0, faceCenterY);
      canvas.scale(1.0, faceScaleY);
      canvas.translate(-100.0, -122.0);
      _drawFace(canvas, headShift, outline);
      canvas.restore();
    }

    canvas.restore();
    canvas.drawPath(bodyPath, outline);
  }

  void _drawFace(Canvas canvas, Offset headShift, Paint outline) {
    canvas.save();
    canvas.translate(headShift.dx, headShift.dy);

    // Rosy blush cheeks.
    final cheekAlpha = (0.90 + 0.10 * blushBoost).clamp(0.0, 1.0);
    final cheekPaint = Paint()..color = _cheekPink.withValues(alpha: cheekAlpha);
    final cheekScale = 1.0 + 0.14 * blushBoost;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(62, 130),
        width: 15 * cheekScale,
        height: 8.2 * cheekScale,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(138, 130),
        width: 15 * cheekScale,
        height: 8.2 * cheekScale,
      ),
      cheekPaint,
    );

    // Left & right eyes.
    _drawEye(canvas, const Offset(77, 113), isLeft: true);
    _drawEye(canvas, const Offset(123, 113), isLeft: false);

    // Expressive eyebrows.
    _drawEyebrow(
      canvas,
      center: Offset(75, 90 - leftBrowLift * 5),
      tilt: -0.14 + browAngle,
    );
    _drawEyebrow(
      canvas,
      center: Offset(125, 90 - rightBrowLift * 5),
      tilt: 0.14 - browAngle,
    );

    // Expressive mouth.
    _drawMouth(canvas);

    canvas.restore();
  }

  void _drawEye(Canvas canvas, Offset center, {required bool isLeft}) {
    if (happyEyes >= 0.5) {
      // Joyful upturned crescent eye (^ ^).
      final arcPath = Path()
        ..moveTo(center.dx - 11, center.dy + 3)
        ..quadraticBezierTo(
          center.dx,
          center.dy - 11,
          center.dx + 11,
          center.dy + 3,
        );
      canvas.drawPath(
        arcPath,
        Paint()
          ..color = _eyeDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    if (eyeOpenness < 0.22) {
      // Closed blink arc.
      final blinkPath = Path()
        ..moveTo(center.dx - 12, center.dy + 1)
        ..quadraticBezierTo(
          center.dx,
          center.dy + 6,
          center.dx + 12,
          center.dy + 1,
        );
      canvas.drawPath(
        blinkPath,
        Paint()
          ..color = _eyeDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final scleraRect = Rect.fromCenter(
      center: center,
      width: 28,
      height: 29 * eyeOpenness,
    );
    final scleraPath = Path()..addOval(scleraRect);
    canvas.drawPath(scleraPath, Paint()..color = Colors.white);

    canvas.save();
    canvas.clipPath(scleraPath);

    final pupilCenter = center +
        Offset(lookOffset.dx * 3.8, lookOffset.dy * 3.2 * eyeOpenness);
    canvas.drawCircle(pupilCenter, 10.6, Paint()..color = _eyeDark);
    canvas.drawCircle(
      pupilCenter + const Offset(0, 3.2),
      7.4,
      Paint()..color = _eyeIrisBlue,
    );
    canvas.drawCircle(pupilCenter, 5.6, Paint()..color = _eyePupil);

    // Crisp glossy eye catchlights.
    canvas.drawCircle(
      pupilCenter + const Offset(-3.5, -3.8),
      3.4,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      pupilCenter + const Offset(3.4, 3.2),
      1.6,
      Paint()..color = Colors.white,
    );

    canvas.restore();
  }

  void _drawEyebrow(
    Canvas canvas, {
    required Offset center,
    required double tilt,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);
    final browPath = Path()
      ..moveTo(-9, 1.5)
      ..quadraticBezierTo(0, -3.5, 9, 1.5);
    canvas.drawPath(
      browPath,
      Paint()
        ..color = _outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drawMouth(Canvas canvas) {
    const center = Offset(100, 129);
    if (mouthSurprise > 0.35) {
      final r = 4.5 + 3.5 * mouthSurprise;
      canvas.drawOval(
        Rect.fromCenter(center: center + const Offset(0, 3), width: r * 1.8, height: r * 2.1),
        Paint()..color = _eyeDark,
      );
      canvas.drawOval(
        Rect.fromCenter(center: center + const Offset(0, 5.5), width: r * 1.1, height: r * 0.9),
        Paint()..color = _cheekPink,
      );
      return;
    }

    if (mouthOpen < 0.18) {
      final smile = Path()
        ..moveTo(center.dx - 9, center.dy)
        ..quadraticBezierTo(center.dx, center.dy + 7, center.dx + 9, center.dy);
      canvas.drawPath(
        smile,
        Paint()
          ..color = _eyeDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final width = 10.0 + 4.0 * mouthOpen;
    final depth = 6.0 + 10.5 * mouthOpen;
    final mouthPath = Path()
      ..moveTo(center.dx - width, center.dy)
      ..quadraticBezierTo(center.dx, center.dy + 2.5, center.dx + width, center.dy)
      ..cubicTo(
        center.dx + width * 0.9,
        center.dy + depth,
        center.dx - width * 0.9,
        center.dy + depth,
        center.dx - width,
        center.dy,
      )
      ..close();

    canvas.drawPath(mouthPath, Paint()..color = _eyeDark);
    canvas.save();
    canvas.clipPath(mouthPath);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + depth * 0.72),
        width: width * 1.1,
        height: depth * 0.68,
      ),
      Paint()..color = _cheekPink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashyRigPainter old) =>
      old.lifePhase != lifePhase ||
      old.eyeOpenness != eyeOpenness ||
      old.happyEyes != happyEyes ||
      old.lookOffset != lookOffset ||
      old.leftArmAngle != leftArmAngle ||
      old.rightArmAngle != rightArmAngle ||
      old.tailAngle != tailAngle ||
      old.mouthOpen != mouthOpen ||
      old.mouthSurprise != mouthSurprise ||
      old.leftBrowLift != leftBrowLift ||
      old.rightBrowLift != rightBrowLift ||
      old.browAngle != browAngle ||
      old.blushBoost != blushBoost ||
      old.spoutEnergy != spoutEnergy ||
      old.flagAmount != flagAmount ||
      old.sprintTrails != sprintTrails ||
      old.loadingPhase != loadingPhase ||
      old.flipAngle != flipAngle ||
      old.config != config;
}

// ── Pulsing rings around a hero visual ──────────────────────────────────────

class PulseRings extends StatefulWidget {
  const PulseRings({
    super.key,
    required this.child,
    this.size = 130,
    this.color = SkillOraColors.primary,
  });

  final Widget child;
  final double size;
  final Color color;

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _RingsPainter(_ctrl, widget.color),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.anim, this.color) : super(repaint: anim);

  final Animation<double> anim;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final inner = size.width * 0.30;
    final outer = size.width / 2;
    for (var k = 0; k < 2; k++) {
      final t = (anim.value + k * 0.5) % 1.0;
      final radius = inner + (outer - inner) * Curves.easeOut.transform(t);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: (1 - t) * 0.32);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter old) => old.color != color;
}

// ── Shake (invalid input feedback) ──────────────────────────────────────────

class ShakeController {
  VoidCallback? _listener;

  /// Plays the shake animation on the attached [Shake] widget, if any.
  void shake() => _listener?.call();
}

class Shake extends StatefulWidget {
  const Shake({super.key, required this.controller, required this.child});

  final ShakeController controller;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  @override
  void initState() {
    super.initState();
    widget.controller._listener = _run;
  }

  @override
  void didUpdateWidget(covariant Shake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._listener = null;
      widget.controller._listener = _run;
    }
  }

  void _run() {
    if (!mounted || _reduceMotion(context)) return;
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    if (widget.controller._listener == _run) {
      widget.controller._listener = null;
    }
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      child: widget.child,
      builder: (context, child) {
        final t = _ctrl.value;
        final dx = math.sin(t * math.pi * 6) * 9 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

// ── Page transition: parallax + fade + scale ────────────────────────────────

class ParallaxPage extends StatelessWidget {
  const ParallaxPage({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return child;
    final width = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        var page = controller.initialPage.toDouble();
        if (controller.hasClients && controller.position.haveDimensions) {
          page = controller.page ?? page;
        }
        final delta = (page - index).clamp(-1.0, 1.0);
        final dist = delta.abs();
        return Opacity(
          opacity: (1 - dist * 1.15).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(delta * width * 0.28, 0),
            child: Transform.scale(scale: 1 - 0.06 * dist, child: child),
          ),
        );
      },
    );
  }
}

// ── Animated bubble backdrop ────────────────────────────────────────────────

class _Bubble {
  const _Bubble(this.x, this.radius, this.speed, this.phase, this.depth);

  final double x; // 0..1 horizontal anchor
  final double radius;
  final int speed; // whole loops per cycle, so the loop is seamless
  final double phase; // 0..1
  final double depth; // parallax strength
}

/// Gentle rising bubbles + soft colour blobs that drift as the user moves
/// between onboarding pages. Cheap: a single CustomPainter, no per-bubble
/// widgets.
class BubbleBackdrop extends StatefulWidget {
  const BubbleBackdrop({super.key, required this.pageController});

  final PageController pageController;

  @override
  State<BubbleBackdrop> createState() => _BubbleBackdropState();
}

class _BubbleBackdropState extends State<BubbleBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 36),
  );

  static final List<_Bubble> _bubbles = () {
    final rnd = math.Random(11);
    return List<_Bubble>.generate(16, (i) {
      return _Bubble(
        rnd.nextDouble(),
        8 + rnd.nextDouble() * 26,
        1 + rnd.nextInt(3),
        rnd.nextDouble(),
        0.4 + rnd.nextDouble() * 1.2,
      );
    });
  }();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double _page() {
    final c = widget.pageController;
    if (c.hasClients && c.position.haveDimensions) {
      return c.page ?? c.initialPage.toDouble();
    }
    return c.initialPage.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BackdropPainter(
            anim: _ctrl,
            pageController: widget.pageController,
            pageValue: _page,
            bubbles: _bubbles,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({
    required this.anim,
    required this.pageController,
    required this.pageValue,
    required this.bubbles,
  }) : super(repaint: Listenable.merge([anim, pageController]));

  final Animation<double> anim;
  final PageController pageController;
  final double Function() pageValue;
  final List<_Bubble> bubbles;

  @override
  void paint(Canvas canvas, Size size) {
    final page = pageValue();
    final visibility = page.clamp(0.0, 1.0);
    if (visibility <= 0.001) return;
    final t = anim.value;

    // Soft colour blobs that slide as pages change.
    final blobA = Offset(size.width * (0.92 - page * 0.10), size.height * 0.08);
    final blobB = Offset(size.width * (0.05 + page * 0.08), size.height * 0.92);
    for (final blob in [(blobA, size.width * 0.75), (blobB, size.width * 0.65)]) {
      final rect = Rect.fromCircle(center: blob.$1, radius: blob.$2);
      canvas.drawCircle(
        blob.$1,
        blob.$2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              SkillOraColors.primary.withValues(alpha: 0.10 * visibility),
              SkillOraColors.primary.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );
    }

    for (final b in bubbles) {
      final progress = (t * b.speed + b.phase) % 1.0;
      final r = b.radius;
      final y = size.height + r - progress * (size.height + 2 * r);
      final wobble = math.sin((t * b.speed * 2 + b.phase) * 2 * math.pi) * 0.02;
      final x = (b.x + wobble) * size.width - page * size.width * 0.06 * b.depth;
      final center = Offset(x, y);

      // Fade in at the bottom, fade out at the top.
      final edge = math.min(progress, 1 - progress);
      final fade = (edge * 6).clamp(0.0, 1.0) * visibility;

      canvas.drawCircle(
        center,
        r,
        Paint()..color = SkillOraColors.primary.withValues(alpha: 0.07 * fade),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = SkillOraColors.primary.withValues(alpha: 0.20 * fade),
      );
      canvas.drawCircle(
        center.translate(-r * 0.35, -r * 0.35),
        r * 0.18,
        Paint()..color = SkillOraColors.primary.withValues(alpha: 0.16 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => false;
}

// ── Primary call-to-action button ───────────────────────────────────────────

/// Big Continue/Next button. Always tappable: when [ready] is false it looks
/// muted and tapping it calls [onBlocked] (used to shake the empty field)
/// instead of silently doing nothing.
class OnboardingCta extends StatefulWidget {
  const OnboardingCta({
    super.key,
    required this.label,
    required this.icon,
    required this.ready,
    required this.onPressed,
    required this.onBlocked,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final bool ready;
  final VoidCallback onPressed;
  final VoidCallback onBlocked;
  final bool loading;

  @override
  State<OnboardingCta> createState() => _OnboardingCtaState();
}

class _OnboardingCtaState extends State<OnboardingCta>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  @override
  void didUpdateWidget(covariant OnboardingCta oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A little bump the moment the button becomes available.
    if (!oldWidget.ready && widget.ready && !_reduceMotion(context)) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = widget.ready;
    final fg = ready ? Colors.white : SkillOraColors.textTertiary;
    return Semantics(
      button: true,
      enabled: ready && !widget.loading,
      label: widget.label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: widget.loading
            ? null
            : (ready ? widget.onPressed : widget.onBlocked),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => Transform.scale(
            scale: 1 + 0.04 * math.sin(_pulse.value * math.pi),
            child: child,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            height: 52,
            width: double.infinity,
            decoration: BoxDecoration(
              color: ready ? SkillOraColors.primary : SkillOraColors.surfaceAlt,
              borderRadius: BorderRadius.circular(SkillOraRadii.md),
              border: Border.all(
                color:
                    ready ? SkillOraColors.primary : SkillOraColors.border,
              ),
              boxShadow: ready
                  ? [
                      BoxShadow(
                        color: SkillOraColors.primary.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 240),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                  child: Text(widget.label),
                ),
                const SizedBox(width: 8),
                if (widget.loading)
                  SkillOraLoader(
                    size: 18,
                    color: fg,
                  )
                else
                  AnimatedSlide(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutBack,
                    offset: ready ? Offset.zero : const Offset(-0.35, 0),
                    child: Icon(widget.icon, size: 19, color: fg),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
