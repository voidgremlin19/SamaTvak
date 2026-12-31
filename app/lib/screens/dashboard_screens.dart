import 'dart:math' as math;

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../navigation/ritu_routes.dart';
import '../state/ritu_controller.dart';
import '../theme/ritu_theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/mascot.dart';
import '../widgets/ritu_extras.dart';
import '../widgets/ritu_scaffold.dart';
import '../widgets/ritu_widgets.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RituDataGate(
      aurora: AuroraScene.today,
      tab: RituTab.today,
      builder: (context, controller) {
        final today = controller.today;
        if (today == null) {
          return _UnavailableTab(
            tab: RituTab.today,
            aurora: AuroraScene.today,
            controller: controller,
          );
        }
        final user = controller.user!;
        final cycle = today.cycle;
        final scores = today.scores;
        final scan = today.scan;
        final calls = today.plan;
        PlanCall? changing;
        for (final call in calls) {
          if (call.action == 'pause' || call.action == 'swap') {
            changing = call;
            break;
          }
        }
        final productCall = changing ?? (calls.isNotEmpty ? calls.first : null);

        String zoneValue(String key) {
          if (scores != null && scores.available) {
            final z = scores.rednessZByZone[key];
            if (z != null) return 'z ${_signed(z)} · ${_zStatus(z)}';
          }
          final reading = scan?.zones[key];
          if (reading != null) {
            return 'redness ${reading.rednessAStarMean.toStringAsFixed(1)} · shine ${(reading.shineFraction * 100).round()}%';
          }
          return 'No scan yet';
        }

        final readingCards = <_ReadingData>[
          _ReadingData(
            label: 'T-zone',
            value: zoneValue('tZone'),
            icon: Symbols.water_drop,
            iconBackground: context.ritu.surfaceVariant,
            iconColor: context.ritu.primary,
            onTap: () => _openReadings(context, scan != null),
          ),
          _ReadingData(
            label: 'L cheek',
            value: zoneValue('leftCheek'),
            icon: Symbols.flare,
            iconBackground: context.ritu.tertiaryContainer,
            iconColor: context.ritu.onTertiaryContainer,
            onTap: () => _openReadings(context, scan != null),
          ),
          _ReadingData(
            label: 'R cheek',
            value: zoneValue('rightCheek'),
            icon: Symbols.spa,
            iconBackground: context.ritu.secondaryContainer,
            iconColor: context.ritu.onSecondaryContainer,
            onTap: () => _openReadings(context, scan != null),
          ),
          _ReadingData(
            label: productCall?.productName ?? 'Shelf',
            value: productCall != null
                ? '${actionLabel(productCall.action)} today'
                : 'Add a product',
            icon: productCall != null ? Symbols.science : Symbols.add,
            iconBackground: context.ritu.surfaceVariant,
            iconColor: context.ritu.primaryContainer,
            onTap: () =>
                Navigator.of(context).pushReplacementNamed(RituRoutes.shelf),
          ),
        ];

        return RituScaffold(
          aurora: AuroraScene.today,
          tab: RituTab.today,
          spacing: RituSpacing.lg,
          topPadding: RituSpacing.lg,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  spacing: RituSpacing.sm,
                  children: [
                    const MascotAvatar(
                      asset: 'assets/images/mascot_glow.jpg',
                      size: 40,
                    ),
                    Text('Hey ${user.firstName}!', style: RituText.titleMd),
                  ],
                ),
                RituPlainIconButton(
                  icon: Symbols.menu,
                  semanticLabel: 'Menu',
                  onTap: () =>
                      Navigator.of(context).pushNamed(RituRoutes.logChange),
                ),
              ],
            ),
            if (today.safety.seeDoctor)
              RituCard(
                color: context.ritu.error.withValues(alpha: 0.06),
                border: Border.all(
                  color: context.ritu.error.withValues(alpha: 0.3),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RituSpacing.md,
                  children: [
                    IconBadge(
                      icon: Symbols.medical_services,
                      size: 36,
                      iconSize: 16,
                      backgroundColor: Color(0x1ABA1A1A),
                      iconColor: context.ritu.error,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: RituSpacing.xs,
                        children: [
                          Text(
                            'Consider checking in with a clinician',
                            style: RituText.titleMd.copyWith(
                              color: context.ritu.error,
                            ),
                          ),
                          Text(
                            today.safety.message ?? 'Redness has stayed high across zones for 14 days. This is an observation, not a diagnosis.',
                            style: RituText.bodyMd.copyWith(
                              color: context.ritu.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RituSpacing.xs,
              children: [
                Text(
                  "How's your skin feeling today?",
                  style: RituText.headlineSm.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
                Text(
                  cycle.cycleDay != null
                      ? 'Day ${cycle.cycleDay} · ${cycle.phaseName} · ${cycle.confidenceName} confidence'
                      : 'Cycle not dated yet — ${cycle.label}',
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RituSpacing.md,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      today.scanIsToday
                          ? "Today's Readings"
                          : 'Latest Readings',
                      style: RituText.titleMd,
                    ),
                    Pressable(
                      onTap: () =>
                          Navigator.of(context)
                              .pushReplacementNamed(RituRoutes.curve),
                      semanticLabel: 'View all readings',
                      child: Text(
                        'View all',
                        style: RituText.labelSm.copyWith(
                          color: context.ritu.onSurfaceVariant,
                          decoration: TextDecoration.underline,
                          decorationColor: context.ritu.onSurfaceVariant,
                          decorationThickness: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  spacing: RituSpacing.md,
                  children: [
                    for (var i = 0; i < readingCards.length; i += 2)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: RituSpacing.md,
                          children: [
                            Expanded(
                              child: _ReadingCard(data: readingCards[i]),
                            ),
                            if (i + 1 < readingCards.length)
                              Expanded(
                                child: _ReadingCard(data: readingCards[i + 1]),
                              )
                            else
                              const Spacer(),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            _FlareWindowCard(today: today),
          ],
        );
      },
    );
  }

  void _openReadings(BuildContext context, bool hasScan) {
    if (hasScan) {
      Navigator.of(context).pushReplacementNamed(RituRoutes.curve);
    } else {
      Navigator.of(context).pushNamed(RituRoutes.scan);
    }
  }
}

class _UnavailableTab extends StatelessWidget {
  const _UnavailableTab({
    required this.tab,
    required this.aurora,
    required this.controller,
  });

  final RituTab tab;
  final AuroraScene aurora;
  final RituController controller;

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: aurora,
      tab: tab,
      center: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: RituSpacing.md,
        children: [
          const IconBadge(icon: Symbols.cloud_off, size: 48, iconSize: 22),
          const Text(
            "We couldn't load this screen.",
            textAlign: TextAlign.center,
          ),
          SecondaryPillButton(label: 'Try again', onTap: controller.refreshAll),
        ],
      ),
      children: const [],
    );
  }
}

class _ReadingData {
  const _ReadingData({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final VoidCallback onTap;
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.data});

  final _ReadingData data;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: data.onTap,
      semanticLabel: '${data.label} ${data.value}',
      child: RituCard(
        padding: const EdgeInsets.all(RituSpacing.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RituSpacing.md,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: data.iconBackground,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: RituIcon(data.icon, size: 16, color: data.iconColor),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RituSpacing.xs,
              children: [
                Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RituText.titleMd,
                ),
                Text(
                  data.value,
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _signed(double value) =>
    '${value >= 0 ? '+' : ''}${value.toStringAsFixed(1)}';

String _zStatus(double z) {
  if (z >= 1) return 'Elevated';
  if (z >= 0.5) return 'Watch';
  return 'Calm';
}

String _flareStatus(TodayData today) {
  final cycle = today.cycle;
  final warning = today.flareWarning;
  final daysUntil = cycle.daysUntilPredictedPeriod;
  if (today.inFlareWindow) return 'Open now';
  if (today.warnToday) return 'Opens today';
  final warnAt = warning.warnDaysBeforePeriod;
  if (warnAt != null && daysUntil != null) {
    if (daysUntil > warnAt) {
      final days = daysUntil - warnAt;
      return 'Opens in $days ${days == 1 ? 'day' : 'days'}';
    }
    final end = warning.windowEndDaysBeforePeriod;
    if (end != null && daysUntil < end) return 'Window passed';
  }
  if (!today.curve.ready) return 'Learning your curve';
  return 'No window predicted';
}

class _FlareWindowCard extends StatelessWidget {
  const _FlareWindowCard({required this.today});

  final TodayData today;

  @override
  Widget build(BuildContext context) {
    void openCurve() =>
        Navigator.of(context).pushReplacementNamed(RituRoutes.curve);
    final cycle = today.cycle;
    final day = cycle.cycleDay;
    final length = cycle.cycleLength ?? cycle.effectiveCycleLength;
    final progress = day != null && length != null && length > 0
        ? day / length
        : 0.0;
    final hint = today.flareWarning.reason.isNotEmpty
        ? today.flareWarning.reason
        : 'Unlocks after two cycles with 10+ scored scans each.';

    return RituCard(
      padding: const EdgeInsets.all(RituSpacing.md),
      child: Row(
        spacing: RituSpacing.md,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: RituSpacing.xs,
              children: [
                Text(
                  'Flare window',
                  style: RituText.labelSm.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
                Text(_flareStatus(today), style: RituText.titleMd),
                Text(
                  hint,
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
                if (length != null)
                  Padding(
                    padding: const EdgeInsets.only(top: RituSpacing.xs),
                    child: Column(
                      spacing: RituSpacing.xs,
                      children: [
                        RituProgressBar(value: progress, height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              day != null ? 'Day $day' : 'Day —',
                              style: RituText.labelSm.copyWith(
                                color: context.ritu.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              '$length',
                              style: RituText.labelSm.copyWith(
                                color: context.ritu.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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
          Pressable(
            onTap: openCurve,
            semanticLabel: 'Inspect skin pattern',
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.ritu.primaryContainer,
                borderRadius: BorderRadius.circular(RituRadii.md),
                boxShadow: RituShadows.sm,
              ),
              alignment: Alignment.center,
              child: RituIcon(
                Symbols.show_chart,
                size: 20,
                color: context.ritu.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CurveScreen extends StatelessWidget {
  const CurveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RituDataGate(
      aurora: AuroraScene.curve,
      tab: RituTab.curve,
      builder: (context, controller) {
        final today = controller.today;
        final curve = today?.curve ?? controller.curve;
        if (today == null || curve == null) {
          return _UnavailableTab(
            tab: RituTab.curve,
            aurora: AuroraScene.curve,
            controller: controller,
          );
        }
        final cycle = today.cycle;
        final cycleLength =
            cycle.cycleLength ?? cycle.effectiveCycleLength ?? 28;
        final todayDay = cycle.cycleDay;
        final points = curve.byDaysUntilPeriod;
        final earns = curve.eligibleCycles;
        final statusHint = curve.ready
            ? (curve.flareOffset != null
                  ? '$earns eligible cycles learned'
                  : 'Personal curve ready — no repeatable flare found yet')
            : 'Learning ${earns >= 2 ? 2 : earns} of 2 cycles';

        int? flareStartDay;
        int? flareEndDay;
        if (points.isNotEmpty) {
          final window = curve.window;
          if (window?.startDaysBeforePeriod != null &&
              window?.endDaysBeforePeriod != null) {
            var startDay = cycleLength - window!.startDaysBeforePeriod!;
            var endDay = cycleLength - window.endDaysBeforePeriod!;
            if (startDay > endDay) {
              final tmp = startDay;
              startDay = endDay;
              endDay = tmp;
            }
            flareStartDay = startDay.clamp(1, cycleLength);
            flareEndDay = endDay.clamp(1, cycleLength);
          }
        }

        return RituScaffold(
          aurora: AuroraScene.curve,
          tab: RituTab.curve,
          spacing: RituSpacing.lg,
          topPadding: RituSpacing.lg,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RituPlainIconButton(
                  icon: Symbols.arrow_back,
                  semanticLabel: 'Back to Today',
                  onTap: () =>
                      Navigator.of(context)
                          .pushReplacementNamed(RituRoutes.today),
                ),
                RituPlainIconButton(
                  icon: Symbols.menu,
                  semanticLabel: 'Menu',
                  onTap: () =>
                      Navigator.of(context).pushNamed(RituRoutes.logChange),
                ),
              ],
            ),
            RituCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RituSpacing.md,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: RituSpacing.sm,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: RituSpacing.xs,
                          children: [
                            Text(
                              'Your skin pattern',
                              style: RituText.headlineSm,
                            ),
                            Text(
                              statusHint,
                              style: RituText.bodyMd.copyWith(
                                color: context.ritu.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      RituPill(
                        label: todayDay != null ? 'Day $todayDay' : 'Day —',
                        backgroundColor: context.ritu.secondaryContainer
                            .withValues(alpha: 0.28),
                        foregroundColor: context.ritu.onSecondaryContainer,
                        textStyle: RituText.labelSm.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        shadow: false,
                      ),
                    ],
                  ),
                  if (points.isEmpty)
                    _CurveEmptyState(curve: curve)
                  else ...[
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _ChartLegend(
                          color: context.ritu.secondary,
                          label: 'Redness',
                          dot: true,
                        ),
                        _ChartLegend(
                          color: context.ritu.warning,
                          label: 'Shine',
                          dot: true,
                        ),
                        _ChartLegend(
                          color: context.ritu.auroraPetal,
                          label: 'Flare window',
                          dot: false,
                        ),
                      ],
                    ),
                    Semantics(
                      label: _curveSemantics(
                        points: points,
                        cycleLength: cycleLength,
                        todayDay: todayDay,
                        flareStartDay: flareStartDay,
                        flareEndDay: flareEndDay,
                      ),
                      child: SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _SkinPatternPainter(
                            palette: context.ritu,
                            points: points,
                            cycleLength: cycleLength,
                            todayDay: todayDay,
                            flareStartDay: flareStartDay,
                            flareEndDay: flareEndDay,
                          ),
                        ),
                      ),
                    ),
                    _PatternPanel(points: points, cycleLength: cycleLength),
                  ],
                ],
              ),
            ),
            if (!curve.ready)
              Text(
                curve.status,
                style: RituText.labelSm.copyWith(
                  color: context.ritu.onSurfaceVariant,
                ),
              ),
            RituPillCta(
              label: "Explore today's routine",
              onTap: () =>
                  Navigator.of(context).pushReplacementNamed(RituRoutes.shelf),
            ),
          ],
        );
      },
    );
  }
}

class _CurveEmptyState extends StatelessWidget {
  const _CurveEmptyState({required this.curve});

  final CurveData curve;

  @override
  Widget build(BuildContext context) {
    final eligible = curve.eligibleCycles.clamp(0, 2);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(RituSpacing.md),
      decoration: BoxDecoration(
        color: context.ritu.surface,
        borderRadius: BorderRadius.circular(RituRadii.md),
        border: Border.all(
          color: context.ritu.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: RituSpacing.sm,
        children: [
          Row(
            spacing: RituSpacing.sm,
            children: [
              RituIcon(
                Symbols.show_chart,
                size: 16,
                color: context.ritu.primaryContainer,
              ),
              Expanded(
                child: Text(
                  'Your pattern unlocks after two cycles',
                  style: RituText.titleMd,
                ),
              ),
            ],
          ),
          Text(
            'Each finished cycle needs at least 10 scored accepted scans, so Ritu never draws a curve from guesses.',
            style: RituText.bodyMd.copyWith(color: context.ritu.onSurfaceVariant),
          ),
          RituProgressBar(value: eligible / 2, height: 6),
          Text(
            '$eligible of 2 eligible cycles · ${curve.scoredScans} scored scans so far',
            style: RituText.labelSm.copyWith(
              color: context.ritu.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          for (final cycle in curve.cycles)
            Text(
              'Cycle ${cycle.cycleIndex + 1} · ${cycle.scoredScans} scored scan${cycle.scoredScans == 1 ? '' : 's'}${cycle.finished ? '' : ' · in progress'}',
              style: RituText.labelSm.copyWith(
                color: context.ritu.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

String _curveSemantics({
  required List<DayAggregate> points,
  required int cycleLength,
  required int? todayDay,
  required int? flareStartDay,
  required int? flareEndDay,
}) {
  var rednessPeak = points.first;
  var shinePeak = points.first;
  for (final point in points) {
    if (point.meanRednessZ > rednessPeak.meanRednessZ) rednessPeak = point;
    if (point.meanShineZ > shinePeak.meanShineZ) shinePeak = point;
  }
  final rednessDay = (cycleLength - rednessPeak.dayOffset).clamp(
    1,
    cycleLength,
  );
  final shineDay = (cycleLength - shinePeak.dayOffset).clamp(1, cycleLength);
  final flare = flareStartDay != null && flareEndDay != null
      ? ' The flare window runs from day $flareStartDay to $flareEndDay.'
      : '';
  final today = todayDay != null ? ' Today is day $todayDay.' : '';
  return 'Skin pattern across a $cycleLength day cycle. '
      'Redness highest around day $rednessDay. '
      'Shine highest around day $shineDay.$flare$today';
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({
    required this.color,
    required this.label,
    required this.dot,
  });

  final Color color;
  final String label;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (dot)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          )
        else
          Container(
            width: 12,
            height: 8,
            decoration: BoxDecoration(
              color: context.ritu.auroraPetal.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: context.ritu.auroraPetal),
            ),
          ),
        Text(
          label,
          style: RituText.labelSm.copyWith(
            fontSize: 11.5,
            height: 1.2,
            letterSpacing: 0,
            color: context.ritu.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PatternPanel extends StatelessWidget {
  const _PatternPanel({required this.points, required this.cycleLength});

  final List<DayAggregate> points;
  final int cycleLength;

  @override
  Widget build(BuildContext context) {
    DayAggregate rednessPeak = points.first;
    DayAggregate shinePeak = points.first;
    for (final point in points) {
      if (point.meanRednessZ > rednessPeak.meanRednessZ) rednessPeak = point;
      if (point.meanShineZ > shinePeak.meanShineZ) shinePeak = point;
    }
    final rednessDay = (cycleLength - rednessPeak.dayOffset).clamp(
      1,
      cycleLength,
    );
    final shineDay = (cycleLength - shinePeak.dayOffset).clamp(1, cycleLength);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.ritu.surface,
        borderRadius: BorderRadius.circular(RituRadii.md),
        border: Border.all(
          color: context.ritu.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            spacing: 6,
            children: [
              RituIcon(
                Symbols.auto_awesome,
                size: 15,
                color: context.ritu.primaryContainer,
              ),
              Text('Your pattern', style: RituText.labelLg),
            ],
          ),
          _PatternNote(
            color: context.ritu.secondary,
            label: 'Redness',
            text:
                'highest around Day $rednessDay (mean z ${_signed(rednessPeak.meanRednessZ)}). Across ${points.length} sampled cycle days.',
          ),
          _PatternNote(
            color: context.ritu.warning,
            label: 'Shine',
            text:
                'highest around Day $shineDay (mean z ${_signed(shinePeak.meanShineZ)}).',
          ),
        ],
      ),
    );
  }
}

class _PatternNote extends StatelessWidget {
  const _PatternNote({
    required this.color,
    required this.label,
    required this.text,
  });

  final Color color;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RituSpacing.sm,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: text),
              ],
            ),
            style: RituText.bodyMd.copyWith(
              color: context.ritu.onSurfaceVariant,
              height: 1.42,
            ),
          ),
        ),
      ],
    );
  }
}

class _SkinPatternPainter extends CustomPainter {
  const _SkinPatternPainter({
    required this.palette,
    required this.points,
    required this.cycleLength,
    required this.todayDay,
    required this.flareStartDay,
    required this.flareEndDay,
  });

  final RituPalette palette;
  final List<DayAggregate> points;
  final int cycleLength;
  final int? todayDay;
  final int? flareStartDay;
  final int? flareEndDay;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final plot = Rect.fromLTRB(32, 24, size.width - 10, size.height - 24);

    var minY = -1.2;
    var maxY = 2.2;
    for (final point in points) {
      minY = math.min(
        minY,
        math.min(point.meanRednessZ, point.meanShineZ) - 0.4,
      );
      maxY = math.max(
        maxY,
        math.max(point.meanRednessZ, point.meanShineZ) + 0.4,
      );
    }
    if (maxY - minY < 1.0) maxY = minY + 1.0;

    double xFor(double day) =>
        plot.left +
        (day - 1) / math.max(1, cycleLength - 1).toDouble() * plot.width;
    double yFor(double value) =>
        plot.bottom - (value - minY) / (maxY - minY) * plot.height;
    Offset project(double day, double value) => Offset(xFor(day), yFor(value));

    if (flareStartDay != null && flareEndDay != null) {
      final flareRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          xFor(flareStartDay!.toDouble()),
          plot.top,
          xFor(flareEndDay!.toDouble()),
          plot.bottom,
        ),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        flareRect,
        Paint()..color = palette.auroraPetal.withValues(alpha: 0.16),
      );
      canvas.drawRRect(
        flareRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = palette.secondaryContainer.withValues(alpha: 0.55),
      );
    }

    final gridPaint = Paint()
      ..color = palette.outlineVariant.withValues(alpha: 0.38)
      ..strokeWidth = 1;
    final ticks = <double>[(maxY * 0.8), 0, if (minY < -0.2) (minY * 0.8)];
    for (final tick in ticks) {
      final y = yFor(tick);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      final label = _label(tick == 0 ? '0' : _signed(tick), palette.outline);
      label.paint(
        canvas,
        Offset(plot.left - 7 - label.width, y - label.height / 2),
      );
    }

    final dayTicks = <int>{
      1,
      (cycleLength * 0.25).round().clamp(1, cycleLength),
      (cycleLength * 0.5).round().clamp(1, cycleLength),
      (cycleLength * 0.75).round().clamp(1, cycleLength),
      cycleLength,
    }.toList()..sort();
    for (final day in dayTicks) {
      final label = _label('Day $day', palette.onSurfaceVariant);
      final centerX = xFor(day.toDouble());
      var dx = centerX - label.width / 2;
      if (dx < 0) dx = 0;
      if (dx + label.width > size.width) dx = size.width - label.width;
      label.paint(canvas, Offset(dx, plot.bottom + 8));
    }

    if (todayDay != null) {
      final todayX = xFor(todayDay!.toDouble());
      _drawDashedLine(
        canvas,
        Offset(todayX, plot.top),
        Offset(todayX, plot.bottom),
        Paint()
          ..color = palette.secondary.withValues(alpha: 0.5)
          ..strokeWidth = 1.2,
      );
      final todayLabel = _label('Today', palette.secondary, bold: true);
      final pill = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(todayX.clamp(24, size.width - 24).toDouble(), 11),
          width: todayLabel.width + 14,
          height: 18,
        ),
        const Radius.circular(9),
      );
      canvas.drawRRect(
        pill,
        Paint()..color = palette.surfaceContainerLowest,
      );
      canvas.drawRRect(
        pill,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = palette.secondary.withValues(alpha: 0.3),
      );
      todayLabel.paint(
        canvas,
        Offset(
          pill.center.dx - todayLabel.width / 2,
          pill.center.dy - todayLabel.height / 2,
        ),
      );
    }

    final sorted = [...points]
      ..sort(
        (a, b) =>
            (cycleLength - a.dayOffset).compareTo(cycleLength - b.dayOffset),
      );
    final rednessPoints = sorted
        .map(
          (p) => project(
            (cycleLength - p.dayOffset).clamp(1, cycleLength).toDouble(),
            p.meanRednessZ,
          ),
        )
        .toList(growable: false);
    final shinePoints = sorted
        .map(
          (p) => project(
            (cycleLength - p.dayOffset).clamp(1, cycleLength).toDouble(),
            p.meanShineZ,
          ),
        )
        .toList(growable: false);

    final rednessPath = _smoothPath(rednessPoints);
    if (rednessPoints.length > 1) {
      final fillPath = Path.from(rednessPath)
        ..lineTo(rednessPoints.last.dx, plot.bottom)
        ..lineTo(rednessPoints.first.dx, plot.bottom)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.secondaryContainer.withValues(alpha: 0.24),
              palette.secondaryContainer.withValues(alpha: 0),
            ],
          ).createShader(plot),
      );
    }

    canvas.drawPath(
      _smoothPath(shinePoints),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = palette.warning,
    );
    canvas.drawPath(
      rednessPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = palette.secondary,
    );

    for (var i = 0; i < shinePoints.length; i++) {
      final point = shinePoints[i];
      canvas.drawCircle(
        point,
        2.3,
        Paint()..color = palette.surfaceContainerLowest,
      );
      canvas.drawCircle(
        point,
        2.3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = palette.warning,
      );
    }
    for (var i = 0; i < rednessPoints.length; i++) {
      final point = rednessPoints[i];
      canvas.drawCircle(
        point,
        2.8,
        Paint()..color = palette.surfaceContainerLowest,
      );
      canvas.drawCircle(
        point,
        2.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..color = palette.secondary,
      );
    }
  }

  TextPainter _label(String text, Color color, {bool bold = false}) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: RituText.family,
          fontSize: bold ? 10 : 9.5,
          height: 1,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
          letterSpacing: 0,
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  Path _smoothPath(List<Offset> points) {
    final path = Path();
    if (points.isEmpty) return path;
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final from = points[i];
      final to = points[i + 1];
      final dx = to.dx - from.dx;
      path.cubicTo(
        from.dx + dx * 0.4,
        from.dy,
        to.dx - dx * 0.4,
        to.dy,
        to.dx,
        to.dy,
      );
    }
    return path;
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset from,
    Offset to,
    Paint paint, {
    double dash = 4,
    double gap = 4,
  }) {
    final total = (to - from).distance;
    if (total == 0) return;
    final direction = (to - from) / total;
    var traveled = 0.0;
    while (traveled < total) {
      final end = traveled + dash > total ? total : traveled + dash;
      canvas.drawLine(
        from + direction * traveled,
        from + direction * end,
        paint,
      );
      traveled = end + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _SkinPatternPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.points != points ||
        oldDelegate.cycleLength != cycleLength ||
        oldDelegate.todayDay != todayDay ||
        oldDelegate.flareStartDay != flareStartDay ||
        oldDelegate.flareEndDay != flareEndDay;
  }
}

class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RituDataGate(
      aurora: AuroraScene.shelf,
      tab: RituTab.shelf,
      builder: (context, controller) {
        final products = controller.products;
        final plan = controller.today?.plan ?? const <PlanCall>[];
        final callByProduct = {for (final call in plan) call.productId: call};
        PlanCall? focusCall;
        for (final call in plan) {
          if (call.action == 'pause' || call.action == 'swap') {
            focusCall = call;
            break;
          }
        }
        focusCall ??= plan.isNotEmpty ? plan.first : null;

        return RituScaffold(
          aurora: AuroraScene.shelf,
          tab: RituTab.shelf,
          spacing: RituSpacing.lg,
          topPadding: RituSpacing.lg,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Your shelf', style: RituText.headlineLgMobile),
                Pressable(
                  onTap: () =>
                      Navigator.of(context).pushNamed(RituRoutes.addProduct),
                  semanticLabel: 'Add product',
                  child: RituPill(
                    label: 'Add',
                    textStyle: RituText.labelLg,
                    foregroundColor: context.ritu.onSurface,
                    leading: RituIcon(
                      Symbols.add,
                      size: 15,
                      color: context.ritu.primaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            RituCard(
              padding: const EdgeInsets.all(RituSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RituSpacing.md,
                children: [
                  IconBadge(
                    icon: Symbols.shield,
                    size: 40,
                    iconSize: 16,
                    radius: RituRadii.md,
                    backgroundColor: Color(0xB3FFDDB9),
                    iconColor: RituColors.warning,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: RituSpacing.xs,
                      children: [
                        Text(
                          'One new active at a time',
                          style: RituText.titleMd,
                        ),
                        Text(
                          'Wait 14 days between new actives to learn what works. High redness pauses actives first.',
                          style: RituText.bodyMd.copyWith(
                            color: context.ritu.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (products.isEmpty)
              RituCard(
                padding: const EdgeInsets.all(RituSpacing.lg),
                child: Column(
                  spacing: RituSpacing.md,
                  children: [
                    const IconBadge(icon: Symbols.spa, size: 48, iconSize: 22),
                    Text('Add what you already use', style: RituText.titleMd),
                    Text(
                      'Ritu only calls use, pause, or swap on products you add here.',
                      textAlign: TextAlign.center,
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                    SecondaryPillButton(
                      label: 'Add a product',
                      onTap: () =>
                          Navigator.of(context)
                              .pushNamed(RituRoutes.addProduct),
                    ),
                  ],
                ),
              )
            else
              Column(
                spacing: RituSpacing.sm,
                children: [
                  for (var i = 0; i < products.length; i++)
                    _ShelfProductRow(
                      product: products[i],
                      call: callByProduct[products[i].id],
                      index: i,
                      onTap: () =>
                          _openProduct(context, controller, products[i]),
                    ),
                ],
              ),
            if (focusCall != null)
              _WhyCallCard(call: focusCall)
            else
              RituCard(
                padding: const EdgeInsets.all(RituSpacing.lg),
                shadow: RituShadows.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: RituSpacing.sm,
                  children: [
                    Text('No product call yet', style: RituText.titleMd),
                    Text(
                      products.isEmpty
                          ? 'Add a product and take a scan to see your plan.'
                          : 'Take a scan to get your first use, pause, or swap call.',
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openProduct(
    BuildContext context,
    RituController controller,
    Product product,
  ) async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(product.name),
        content: Text(
          '${productClassLabel(product.productClass)}'
          '${product.actives.trim().isNotEmpty ? ' · ${product.actives}' : ''}\n'
          '${product.isActive ? 'Currently active' : 'Currently paused'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('toggle'),
            child: Text(product.isActive ? 'Mark paused' : 'Mark active'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('delete'),
            child: const Text('Delete'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (action == null || !context.mounted) return;
    try {
      if (action == 'toggle') {
        final fields = <String, Object?>{'isActive': !product.isActive};
        if (!product.isActive && product.startedOn == null) {
          fields['startedOn'] = formatYmd(DateTime.now());
        }
        await controller.updateProduct(product.id, fields);
        if (context.mounted) {
          showRituSnack(
            context,
            product.isActive
                ? '${product.name} marked paused.'
                : '${product.name} marked active.',
          );
        }
      } else if (action == 'delete') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Delete ${product.name}?'),
            content: const Text('This removes it from your shelf.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await controller.deleteProduct(product.id);
        if (context.mounted) {
          showRituSnack(context, '${product.name} deleted.');
        }
      }
    } catch (error) {
      if (context.mounted) showRituSnack(context, describeError(error));
    }
  }
}

class _ShelfProductRow extends StatelessWidget {
  const _ShelfProductRow({
    required this.product,
    required this.call,
    required this.index,
    required this.onTap,
  });

  final Product product;
  final PlanCall? call;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palettes = [
      (Color(0xB3FFDDB9), RituColors.tertiary),
      (Color(0x73C4C0FF), RituColors.primary),
      (Color(0x80FAB8CB), RituColors.secondary),
    ];
    final palette = palettes[index % palettes.length];
    final initial = product.name.trim().isEmpty
        ? '?'
        : product.name.trim()[0].toUpperCase();
    final action = call?.action ?? (product.isActive ? 'use' : 'off');
    final String status;
    final Color background;
    final Color foreground;
    switch (action) {
      case 'pause':
        status = 'Paused';
        background = context.ritu.tertiaryContainer;
        foreground = context.ritu.onTertiaryContainer;
      case 'swap':
        status = 'Swap out';
        background = context.ritu.secondaryContainer;
        foreground = context.ritu.onSecondaryContainer;
      case 'use':
        status = 'In use';
        background = context.ritu.success;
        foreground = context.ritu.onSuccess;
      default:
        status = 'Inactive';
        background = context.ritu.surfaceVariant;
        foreground = context.ritu.onSurfaceVariant;
    }
    final parts = <String>[
      productClassLabel(product.productClass),
      if (product.actives.trim().isNotEmpty) product.actives.trim(),
      if (call != null) actionLabel(call!.action),
    ];
    return Pressable(
      onTap: onTap,
      semanticLabel: '${product.name}. ${parts.join(', ')}',
      child: RituCard(
        padding: const EdgeInsets.all(RituSpacing.md),
        child: Row(
          spacing: RituSpacing.md,
          children: [
            Expanded(
              child: Row(
                spacing: RituSpacing.md,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: palette.$1,
                      borderRadius: BorderRadius.circular(RituRadii.md),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: RituText.headlineSm.copyWith(color: palette.$2),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.name, style: RituText.titleMd),
                        Text(
                          parts.join(' · '),
                          style: RituText.bodyMd.copyWith(
                            color: context.ritu.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            RituStatusBadge(
              label: status,
              backgroundColor: background,
              foregroundColor: foreground,
            ),
          ],
        ),
      ),
    );
  }
}

class _WhyCallCard extends StatelessWidget {
  const _WhyCallCard({required this.call});

  final PlanCall call;

  @override
  Widget build(BuildContext context) {
    final verb = switch (call.action) {
      'pause' => 'pause',
      'swap' => 'swap out',
      'use' => 'use',
      _ => call.action,
    };
    final explanation = call.line.trim().isNotEmpty
        ? call.line.trim()
        : call.shortReason.trim().isNotEmpty
        ? call.shortReason.trim()
        : 'Ritu scored today against your recent baseline.';
    return RituCard(
      padding: const EdgeInsets.all(RituSpacing.lg),
      shadow: RituShadows.md,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RituSpacing.sm,
        children: [
          Text('Why $verb ${call.productName}?', style: RituText.titleMd),
          Text(
            explanation,
            style: RituText.bodyMd.copyWith(color: context.ritu.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
