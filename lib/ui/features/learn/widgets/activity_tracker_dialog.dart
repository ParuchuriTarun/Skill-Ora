import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../life/view_models/life_view_model.dart';
import '../../shield/view_models/shield_view_model.dart';

enum TrackerRange { sevenDays, thirtyDays, oneMonth }

Future<void> showActivityTrackerDialog(
  BuildContext context, {
  required LifeViewModel lifeVm,
  required UserProfile userProfile,
  ShieldViewModel? shieldVm,
}) async {
  final waterMap = await lifeVm.getWaterHistoryMap();
  final savedMinMap = await lifeVm.getSavedMinutesHistoryMap(
    dailyBaselineWasteMin: userProfile.dailyPhoneWasteMinutes,
    todayBlockedAttempts: shieldVm?.screenTime.blockedAttemptsToday ?? 0,
    todayScreenMinutes: shieldVm?.screenTime.totalMinutes ?? 0,
  );
  final stepMap = <String, int>{
    for (final pt in lifeVm.steps.history30) pt.date: pt.steps,
  };
  final now = DateTime.now();
  final todayKey = _fmtDateKey(now);
  if ((stepMap[todayKey] ?? 0) < lifeVm.steps.todaySteps) {
    stepMap[todayKey] = lifeVm.steps.todaySteps;
  }

  if (!context.mounted) return;

  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.clayCanvas,
    builder: (ctx) => _ActivityTrackerDialogBody(
      stepMap: stepMap,
      waterMap: waterMap,
      savedMinMap: savedMinMap,
      stepGoal: lifeVm.stepGoal,
    ),
  );
}

String _fmtDateKey(DateTime dt) =>
    '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

class _ActivityTrackerDialogBody extends StatefulWidget {
  const _ActivityTrackerDialogBody({
    required this.stepMap,
    required this.waterMap,
    required this.savedMinMap,
    required this.stepGoal,
  });

  final Map<String, int> stepMap;
  final Map<String, int> waterMap;
  final Map<String, int> savedMinMap;
  final int stepGoal;

  @override
  State<_ActivityTrackerDialogBody> createState() =>
      _ActivityTrackerDialogBodyState();
}

class _ActivityTrackerDialogBodyState
    extends State<_ActivityTrackerDialogBody> {
  TrackerRange _range = TrackerRange.sevenDays;

  List<DateTime> _datesForRange(TrackerRange r) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (r) {
      TrackerRange.sevenDays => [
          for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
        ],
      TrackerRange.thirtyDays => [
          for (var i = 29; i >= 0; i--) today.subtract(Duration(days: i)),
        ],
      TrackerRange.oneMonth => [
          for (var d = 1; d <= today.day; d++)
            DateTime(today.year, today.month, d),
        ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final dates = _datesForRange(_range);
    final keys = [for (final d in dates) _fmtDateKey(d)];
    final labels = [
      for (final d in dates)
        _range == TrackerRange.sevenDays
            ? DateFormat('EEE').format(d)
            : '${d.day}',
    ];

    final stepVals = [for (final k in keys) (widget.stepMap[k] ?? 0).toDouble()];
    final waterVals = [
      for (final k in keys) (widget.waterMap[k] ?? 0).toDouble(),
    ];
    final savedHourVals = [
      for (final k in keys) (widget.savedMinMap[k] ?? 0) / 60.0,
    ];

    final totalSteps = stepVals.fold<double>(0, (a, b) => a + b).round();
    final totalWater = waterVals.fold<double>(0, (a, b) => a + b).round();
    final totalSavedHours = savedHourVals.fold<double>(0, (a, b) => a + b);

    final dayCount = math.max(1, dates.length);
    final avgSteps = (totalSteps / dayCount).round();
    final avgWater = (totalWater / dayCount).toStringAsFixed(1);
    final avgSaved = (totalSavedHours / dayCount).toStringAsFixed(1);
    final numFmt = NumberFormat('#,###');

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                Icon(
                  Icons.insights_rounded,
                  color: SkillOraColors.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Activity & Saved Hours',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClaySegmentedNavbar(
              selectedIndex: _range.index,
              onSelected: (idx) {
                HapticFeedback.selectionClick();
                setState(() => _range = TrackerRange.values[idx]);
              },
              items: const [
                ClayNavItem(label: '7 Days'),
                ClayNavItem(label: '30 Days'),
                ClayNavItem(label: '1 Month'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MetricHistoryCard(
                    title: 'Steps',
                    icon: Icons.directions_walk_rounded,
                    headline: '${numFmt.format(totalSteps)} steps',
                    subline: 'Avg ${numFmt.format(avgSteps)} / day',
                    values: stepVals,
                    labels: labels,
                    minMaxScale: widget.stepGoal.toDouble(),
                    color: SkillOraColors.primary,
                    valueFormatter: (v) => v >= 1000
                        ? '${(v / 1000).toStringAsFixed(1)}k'
                        : '${v.round()}',
                  ),
                  const SizedBox(height: 12),
                  _MetricHistoryCard(
                    title: 'Hydration',
                    icon: Icons.water_drop_rounded,
                    headline: '$totalWater glasses',
                    subline: 'Avg $avgWater / day',
                    values: waterVals,
                    labels: labels,
                    minMaxScale: 8.0,
                    color: const Color(0xFF0EA5E9),
                    valueFormatter: (v) => '${v.round()}',
                  ),
                  const SizedBox(height: 12),
                  _MetricHistoryCard(
                    title: 'Hours Saved with Skill Ora',
                    icon: Icons.auto_awesome_rounded,
                    headline: '${totalSavedHours.toStringAsFixed(1)} hrs',
                    subline: 'Avg $avgSaved hrs / day',
                    values: savedHourVals,
                    labels: labels,
                    minMaxScale: 2.0,
                    color: const Color(0xFF10B981),
                    valueFormatter: (v) => '${v.toStringAsFixed(1)}h',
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

class _MetricHistoryCard extends StatelessWidget {
  const _MetricHistoryCard({
    required this.title,
    required this.icon,
    required this.headline,
    required this.subline,
    required this.values,
    required this.labels,
    required this.minMaxScale,
    required this.color,
    required this.valueFormatter,
  });

  final String title;
  final IconData icon;
  final String headline;
  final String subline;
  final List<double> values;
  final List<String> labels;
  final double minMaxScale;
  final Color color;
  final String Function(double) valueFormatter;

  @override
  Widget build(BuildContext context) {
    final peak = math.max(
      minMaxScale,
      values.fold<double>(0.0, (a, b) => math.max(a, b)),
    );
    final dense = values.length > 10;

    return ClayCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: SkillOraColors.textPrimary,
                  ),
                ),
              ),
              Text(
                subline,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SkillOraColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            headline,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 12),
          _SmoothLineChart(
            values: values,
            labels: labels,
            peak: peak,
            dense: dense,
            color: color,
            valueFormatter: valueFormatter,
          ),
        ],
      ),
    );
  }
}

class _SmoothLineChart extends StatelessWidget {
  const _SmoothLineChart({
    required this.values,
    required this.labels,
    required this.peak,
    required this.dense,
    required this.color,
    required this.valueFormatter,
  });

  final List<double> values;
  final List<String> labels;
  final double peak;
  final bool dense;
  final Color color;
  final String Function(double) valueFormatter;

  @override
  Widget build(BuildContext context) {
    final safePeak = peak <= 0 ? 1.0 : peak;
    final count = values.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!dense && count > 0)
          Row(
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Text(
                    valueFormatter(values[i]),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: SkillOraColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 4),
        SizedBox(
          height: 74,
          child: CustomPaint(
            painter: _SmoothLineChartPainter(
              values: values,
              peak: safePeak,
              color: color,
              gridColor: SkillOraColors.border,
              surfaceColor: SkillOraColors.surface,
              dense: dense,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < count; i++)
              Expanded(
                child: (!dense ||
                        i == 0 ||
                        i == count - 1 ||
                        i % 5 == 0)
                    ? Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: SkillOraColors.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ],
    );
  }
}

class _SmoothLineChartPainter extends CustomPainter {
  const _SmoothLineChartPainter({
    required this.values,
    required this.peak,
    required this.color,
    required this.gridColor,
    required this.surfaceColor,
    required this.dense,
  });

  final List<double> values;
  final double peak;
  final Color color;
  final Color gridColor;
  final Color surfaceColor;
  final bool dense;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const topPad = 8.0;
    const bottomPad = 6.0;
    final usableH = math.max(12.0, size.height - topPad - bottomPad);

    // Subtle baseline & midpoint guides
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, topPad + usableH * 0.5),
      Offset(size.width, topPad + usableH * 0.5),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, topPad + usableH),
      Offset(size.width, topPad + usableH),
      gridPaint,
    );

    final n = values.length;
    final stepX = size.width / n;
    final points = <Offset>[
      for (var i = 0; i < n; i++)
        Offset(
          n == 1 ? size.width / 2 : stepX * i + stepX / 2,
          topPad + usableH * (1.0 - (values[i] / peak).clamp(0.0, 1.0)),
        ),
    ];

    if (points.length == 1) {
      canvas.drawCircle(points.first, 4.5, Paint()..color = color);
      return;
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, topPad + usableH)
      ..lineTo(points.first.dx, topPad + usableH)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0.01),
          ],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, usableH)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = dense ? 2.2 : 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dotBorderPaint = Paint()..color = surfaceColor;
    final dotFillPaint = Paint()..color = color;
    for (var i = 0; i < points.length; i++) {
      if (dense && i != 0 && i != points.length - 1 && values[i] <= 0) {
        continue;
      }
      final r = dense ? (i == points.length - 1 ? 3.8 : 2.4) : 4.2;
      canvas.drawCircle(points[i], r + 1.5, dotBorderPaint);
      canvas.drawCircle(points[i], r, dotFillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothLineChartPainter old) =>
      old.values != values || old.peak != peak || old.color != color;
}
