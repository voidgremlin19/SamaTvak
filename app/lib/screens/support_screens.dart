import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../navigation/ritu_routes.dart';
import '../state/ritu_controller.dart';
import '../state/ritu_scope.dart';
import '../theme/ritu_theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/mascot.dart';
import '../widgets/ritu_extras.dart';
import '../widgets/ritu_scaffold.dart';
import '../widgets/ritu_widgets.dart';

String _mergeNote(String? existing, String addition) {
  final base = existing?.trim() ?? '';
  final joined = base.isEmpty ? addition : '$base · $addition';
  if (joined.length <= 280) return joined;
  return '${joined.substring(0, 277)}…';
}

DailyLog? _todayLog(RituController controller) {
  final today = formatYmd(DateTime.now());
  final current = controller.today?.log;
  if (current != null && current.loggedOn == today) return current;
  for (final log in controller.recentLogs) {
    if (log.loggedOn == today) return log;
  }
  return null;
}

class LogPeriodScreen extends StatefulWidget {
  const LogPeriodScreen({super.key});

  @override
  State<LogPeriodScreen> createState() => _LogPeriodScreenState();
}

class _LogPeriodScreenState extends State<LogPeriodScreen> {
  late DateTime _month;
  late String _selected;
  CalendarData? _calendar;
  bool _loading = true;
  bool _saving = false;
  String? _deletingId;
  String? _error;
  String? _actionError;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _selected = formatYmd(now);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _loadCalendar();
  }

  Future<void> _loadCalendar() async {
    final controller = RituScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final calendar = await controller.fetchCalendar(
        _month.year,
        _month.month,
      );
      if (!mounted) return;
      setState(() {
        _calendar = calendar;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = describeError(error);
        _loading = false;
      });
    }
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
      _calendar = null;
      _error = null;
      _actionError = null;
    });
    _loadCalendar();
  }

  Future<void> _save() async {
    if (_saving) return;
    final controller = RituScope.of(context);
    setState(() {
      _saving = true;
      _actionError = null;
    });
    try {
      final result = await controller.addPeriod(_selected);
      if (!mounted) return;
      showRituSnack(
        context,
        result.created
            ? 'Period start saved for ${formatHumanYmd(_selected)}.'
            : '${formatHumanYmd(_selected)} is already logged as a start.',
      );
      setState(() => _saving = false);
      await _loadCalendar();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _actionError = describeError(error);
      });
    }
  }

  Future<void> _removePeriod(String id, String label) async {
    final controller = RituScope.of(context);
    setState(() {
      _deletingId = id;
      _actionError = null;
    });
    try {
      await controller.deletePeriod(id);
      if (!mounted) return;
      showRituSnack(context, 'Removed period start for $label.');
      setState(() => _deletingId = null);
      await _loadCalendar();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _deletingId = null;
        _actionError = describeError(error);
      });
    }
  }

  Future<void> _confirmRemove(PeriodStart start) async {
    final label = formatHumanYmd(start.startedOn, year: true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove period start?'),
        content: Text(
          'Remove $label as a cycle start? Your scans and logs stay in your history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _removePeriod(start.id, label);
  }

  @override
  Widget build(BuildContext context) {
    final controller = RituScope.of(context);
    final periods = controller.periods?.starts ?? const <PeriodStart>[];
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final selectedDay = _calendar?.days
        .where((day) => day.date == _selected)
        .firstOrNull;
    final selectedIsStart =
        selectedDay?.isLoggedPeriod ??
        (_calendar?.loggedStarts.contains(_selected) ?? false);
    final selectedIsPredicted = selectedDay?.isPredictedPeriod ?? false;

    return RituScaffold(
      aurora: AuroraScene.period,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      sectionSpacing: RituSpacing.md,
      footerTop: RituSpacing.sm,
      footer: PrimaryButton(
        label: _saving ? 'Saving…' : 'Save period start',
        enabled: !_saving,
        onTap: _save,
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconCircleButton(
              icon: Symbols.arrow_back,
              semanticLabel: 'Go back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            Text('Log your period', style: RituText.headlineSm),
            const SizedBox(width: 40),
          ],
        ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          child: Column(
            spacing: RituSpacing.sm,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconCircleButton(
                    icon: Symbols.chevron_left,
                    semanticLabel: 'Previous month',
                    size: 32,
                    iconSize: 16,
                    onTap: () => _shiftMonth(-1),
                  ),
                  Text(formatMonthYear(_month), style: RituText.titleMd),
                  IconCircleButton(
                    icon: Symbols.chevron_right,
                    semanticLabel: 'Next month',
                    size: 32,
                    iconSize: 16,
                    onTap: () => _shiftMonth(1),
                  ),
                ],
              ),
              if (_loading && _calendar == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: RituSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && _calendar == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: RituSpacing.sm),
                  child: Column(
                    spacing: RituSpacing.sm,
                    children: [
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: RituText.bodyMd.copyWith(
                          color: context.ritu.error,
                        ),
                      ),
                      SecondaryPillButton(
                        label: 'Try again',
                        onTap: _loadCalendar,
                      ),
                    ],
                  ),
                )
              else
                _CalendarGrid(
                  month: _month,
                  calendar: _calendar,
                  selected: _selected,
                  today: todayDate,
                  onSelect: (ymd) => setState(() {
                    _selected = ymd;
                    _actionError = null;
                  }),
                ),
              if (_error != null && _calendar != null)
                Text(
                  _error!,
                  style: RituText.labelSm.copyWith(color: context.ritu.error),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: RituSpacing.md,
                children: [
                  _LegendDot(
                    color: context.ritu.primaryContainer,
                    label: 'Logged start',
                  ),
                  _LegendDot(
                    color: context.ritu.auroraBlush.withValues(alpha: 0.5),
                    label: 'Predicted',
                  ),
                ],
              ),
            ],
          ),
        ),
        RituCard(
          padding: const EdgeInsets.symmetric(
            horizontal: RituSpacing.md,
            vertical: RituSpacing.sm,
          ),
          child: Row(
            spacing: RituSpacing.sm,
            children: [
              RituIcon(
                selectedIsStart ? Symbols.check_circle : Symbols.calendar_month,
                size: 15,
                color: selectedIsStart
                    ? context.ritu.success
                    : context.ritu.primaryContainer,
                fill: selectedIsStart ? 1 : 0,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedIsStart
                          ? '${formatHumanYmd(_selected)} — logged as cycle start'
                          : '${formatHumanYmd(_selected)} — tap save to log as cycle start',
                      style: RituText.bodyMd.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (selectedIsPredicted && !selectedIsStart)
                      Text(
                        'Predicted period start based on your cycle.',
                        style: RituText.labelSm.copyWith(
                          color: context.ritu.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_actionError != null)
          Text(
            _actionError!,
            style: RituText.bodyMd.copyWith(color: context.ritu.error),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('Logged starts', style: RituText.titleMd),
            if (periods.isEmpty)
              RituCard(
                padding: const EdgeInsets.all(RituSpacing.md),
                child: Text(
                  'No period starts logged yet. Pick the first day of your period above.',
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
              )
            else
              RituCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < periods.length; i++) ...[
                      if (i > 0) const RituDivider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: RituSpacing.md,
                          vertical: RituSpacing.sm,
                        ),
                        child: Row(
                          spacing: RituSpacing.sm,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatHumanYmd(
                                      periods[i].startedOn,
                                      year: true,
                                    ),
                                    style: RituText.bodyLg.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    periods[i].source == 'seed'
                                        ? 'Estimated start'
                                        : 'Logged by you',
                                    style: RituText.labelSm.copyWith(
                                      color: context.ritu.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_deletingId == periods[i].id)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              IconCircleButton(
                                icon: Symbols.delete_outline,
                                semanticLabel: 'Remove period start',
                                size: 32,
                                iconSize: 15,
                                iconColor: context.ritu.error,
                                onTap: () => _confirmRemove(periods[i]),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.calendar,
    required this.selected,
    required this.today,
    required this.onSelect,
  });

  final DateTime month;
  final CalendarData? calendar;
  final String selected;
  final DateTime today;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final leading = first.weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final byDate = <String, CalendarDay>{
      for (final day in calendar?.days ?? const <CalendarDay>[]) day.date: day,
    };
    final cells = <Widget>[
      for (var i = 0; i < leading; i++) const SizedBox(height: 34),
      for (var day = 1; day <= daysInMonth; day++)
        Builder(
          builder: (context) {
            final date = DateTime(month.year, month.month, day);
            final ymd = formatYmd(date);
            final info = byDate[ymd];
            final isFuture = date.isAfter(today);
            return _CalendarDayCell(
              day: day,
              logged: info?.isLoggedPeriod ?? false,
              predicted: info?.isPredictedPeriod ?? false,
              isToday: date == today || (info?.isToday ?? false),
              selected: ymd == selected,
              disabled: isFuture,
              onTap: isFuture ? null : () => onSelect(ymd),
            );
          },
        ),
    ];

    return Column(
      spacing: RituSpacing.xs,
      children: [
        Row(
          children: [
            for (final label in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: RituText.labelSm.copyWith(
                      color: context.ritu.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Column(
          spacing: 2,
          children: [
            for (var i = 0; i < cells.length; i += 7)
              Row(
                children: [
                  for (var j = 0; j < 7; j++)
                    Expanded(
                      child: i + j < cells.length
                          ? cells[i + j]
                          : const SizedBox(height: 34),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.logged,
    required this.predicted,
    required this.isToday,
    required this.selected,
    required this.disabled,
    this.onTap,
  });

  final int day;
  final bool logged;
  final bool predicted;
  final bool isToday;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = disabled
        ? context.ritu.outline
        : logged
        ? context.ritu.onPrimaryContainer
        : predicted
        ? context.ritu.onSecondaryContainer
        : context.ritu.onSurface;
    final background = logged
        ? context.ritu.primaryContainer
        : predicted
        ? context.ritu.secondaryContainer.withValues(alpha: 0.6)
        : Colors.transparent;
    final base = RituText.bodyMd.copyWith(
      color: foreground,
      fontWeight: logged || selected ? FontWeight.w700 : null,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Pressable(
      onTap: onTap,
      semanticLabel:
          'Day $day${logged
              ? ', logged start'
              : predicted
              ? ', predicted period'
              : ''}',
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(RituRadii.full),
          border: selected
              ? Border.all(color: context.ritu.primary, width: 2)
              : isToday
              ? Border.all(color: context.ritu.outlineVariant)
              : null,
        ),
        child: Text('$day', style: base),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: RituSpacing.xs,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Text(
          label,
          style: RituText.labelSm.copyWith(color: context.ritu.onSurfaceVariant),
        ),
      ],
    );
  }
}

class BreakoutReportScreen extends StatefulWidget {
  const BreakoutReportScreen({super.key});

  @override
  State<BreakoutReportScreen> createState() => _BreakoutReportScreenState();
}

class _BreakoutReportScreenState extends State<BreakoutReportScreen> {
  final Set<String> _areas = {'L cheek', 'R cheek'};
  String _severity = '2 · noticeable';
  final _notesController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final controller = RituScope.of(context);
    final notes = _notesController.text.trim();
    final areaText = _areas.isEmpty ? 'no area selected' : _areas.join(', ');
    final note = _mergeNote(
      _todayLog(controller)?.note,
      'Breakout · areas: $areaText · severity: $_severity'
      '${notes.isEmpty ? '' : ' · $notes'}',
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await controller.saveLog(kind: 'breakout', note: note);
      if (!mounted) return;
      showRituSnack(context, 'Breakout report saved.');
      Navigator.of(context).maybePop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = describeError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.breakout,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      spacing: RituSpacing.lg,
      sectionSpacing: RituSpacing.md,
      footerTop: RituSpacing.sm,
      footer: PrimaryButton(
        label: _saving ? 'Saving…' : 'Submit report',
        enabled: !_saving,
        onTap: _submit,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconCircleButton(
                  icon: Symbols.arrow_back,
                  semanticLabel: 'Go back',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                RituPill(
                  label: 'Saved to your daily log',
                  foregroundColor: context.ritu.onSurfaceVariant,
                ),
              ],
            ),
            Text('Report a breakout', style: RituText.headlineLgMobile),
            Text(
              'A note you can look back on — not a diagnosis.',
              style: RituText.bodyMd.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('Where?', style: RituText.titleMd),
            Wrap(
              spacing: RituSpacing.sm,
              runSpacing: RituSpacing.sm,
              children: [
                for (final area in const [
                  'T-zone',
                  'L cheek',
                  'R cheek',
                  'Jawline',
                ])
                  RituChip(
                    label: area,
                    selected: _areas.contains(area),
                    selectedBackgroundColor: context.ritu.secondaryContainer,
                    selectedForegroundColor: context.ritu.onSecondaryContainer,
                    onTap: () => setState(() {
                      if (!_areas.add(area)) _areas.remove(area);
                    }),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('How bad?', style: RituText.titleMd),
            Wrap(
              spacing: RituSpacing.sm,
              runSpacing: RituSpacing.sm,
              children: [
                for (final level in const [
                  '1 · few bumps',
                  '2 · noticeable',
                  '3 · painful',
                ])
                  RituChip(
                    label: level,
                    textStyle: RituText.labelSm,
                    tabularNums: true,
                    selected: _severity == level,
                    onTap: () => setState(() => _severity = level),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.xs,
          children: [
            Text('Notes (optional)', style: RituText.titleMd),
            RituTextArea(
              controller: _notesController,
              hintText: 'e.g. popped up overnight after late night...',
            ),
          ],
        ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          child: Row(
            spacing: RituSpacing.sm,
            children: [
              RituIcon(Symbols.info, size: 15, color: context.ritu.warning),
              Expanded(
                child: Text(
                  "One log entry is kept per day. Saving updates today's log note.",
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: RituText.bodyMd.copyWith(color: context.ritu.error),
          ),
      ],
    );
  }
}

class WeeklyCheckInScreen extends StatefulWidget {
  const WeeklyCheckInScreen({super.key});

  @override
  State<WeeklyCheckInScreen> createState() => _WeeklyCheckInScreenState();
}

class _WeeklyCheckInScreenState extends State<WeeklyCheckInScreen> {
  String _newProduct = 'No';
  String _stress = 'Medium';
  String _breakout = 'No';
  bool _saving = false;
  String? _error;

  Future<void> _finish() async {
    if (_saving) return;
    final controller = RituScope.of(context);
    final existing = _todayLog(controller);
    final summary =
        'Weekly check-in: new product $_newProduct, stress $_stress, breakout $_breakout';
    String kind;
    if (_breakout == 'Yes — reported' || existing?.kind == 'breakout') {
      kind = 'breakout';
    } else if (_newProduct == 'Yes') {
      kind = 'new_product';
    } else if (_stress == 'High') {
      kind = 'stress';
    } else {
      kind = 'nothing';
    }
    final note = _mergeNote(existing?.note, summary);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await controller.saveLog(kind: kind, note: note);
      if (!mounted) return;
      showRituSnack(context, 'Weekly check-in saved.');
      Navigator.of(context).maybePop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = describeError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RituScaffold(
      aurora: AuroraScene.checkIn,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      spacing: RituSpacing.lg,
      sectionSpacing: RituSpacing.md,
      footerTop: RituSpacing.sm,
      footer: PrimaryButton(
        label: _saving ? 'Saving…' : 'Finish check-in',
        enabled: !_saving,
        onTap: _finish,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconCircleButton(
                  icon: Symbols.arrow_back,
                  semanticLabel: 'Go back',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                RituPill(
                  label: "Today's log",
                  foregroundColor: context.ritu.onSurfaceVariant,
                  textStyle: RituText.labelSm,
                ),
              ],
            ),
            Text('Weekly check-in', style: RituText.headlineLgMobile),
            Text(
              '3 quick questions — 15 seconds.',
              style: RituText.bodyMd.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
        _QuestionCard(
          question: 'Did you start any new product?',
          children: [
            for (final answer in const ['No', 'Yes'])
              _QuestionChip(
                label: answer,
                selected: _newProduct == answer,
                onTap: () => setState(() => _newProduct = answer),
              ),
          ],
        ),
        _QuestionCard(
          question: 'Stress level this week?',
          children: [
            for (final answer in const ['Low', 'Medium', 'High'])
              _QuestionChip(
                label: answer,
                selected: _stress == answer,
                onTap: () => setState(() => _stress = answer),
              ),
          ],
        ),
        _QuestionCard(
          question: 'Did a breakout happen?',
          children: [
            for (final answer in const ['No', 'Yes — reported'])
              _QuestionChip(
                label: answer,
                selected: _breakout == answer,
                selectedBackgroundColor: context.ritu.secondaryContainer,
                selectedForegroundColor: context.ritu.onSecondaryContainer,
                onTap: () async {
                  setState(() => _breakout = answer);
                  if (answer == 'Yes — reported') {
                    await Navigator.of(context)
                        .pushNamed(RituRoutes.breakoutReport);
                  }
                },
              ),
          ],
        ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          child: Row(
            spacing: RituSpacing.sm,
            children: [
              RituIcon(
                Symbols.check_circle,
                size: 15,
                color: context.ritu.success,
                fill: 1,
              ),
              Expanded(
                child: Text(
                  "Finishing updates today's log; details from a breakout report stay in the note.",
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: RituText.bodyMd.copyWith(color: context.ritu.error),
          ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, required this.children});

  final String question;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return RituCard(
      padding: const EdgeInsets.all(RituSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: RituSpacing.sm,
        children: [
          Text(question, style: RituText.titleMd),
          Row(spacing: RituSpacing.sm, children: children),
        ],
      ),
    );
  }
}

class _QuestionChip extends StatelessWidget {
  const _QuestionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedBackgroundColor,
    this.selectedForegroundColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? selectedBackgroundColor;
  final Color? selectedForegroundColor;

  @override
  Widget build(BuildContext context) {
    return RituChip(
      label: label,
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: RituSpacing.md,
        vertical: RituSpacing.xs,
      ),
      shadow: false,
      backgroundColor: context.ritu.surfaceContainerLow,
      selectedBackgroundColor: selectedBackgroundColor,
      selectedForegroundColor: selectedForegroundColor,
    );
  }
}

class LogChangeScreen extends StatefulWidget {
  const LogChangeScreen({super.key});

  @override
  State<LogChangeScreen> createState() => _LogChangeScreenState();
}

class _LogChangeScreenState extends State<LogChangeScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _logNothing() async {
    if (_saving) return;
    final controller = RituScope.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await controller.saveLog(kind: 'nothing');
      if (!mounted) return;
      showRituSnack(context, 'Logged: nothing changed.');
      Navigator.of(context).maybePop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = describeError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = RituScope.of(context);
    final logs = controller.recentLogs;
    return RituScaffold(
      aurora: AuroraScene.logChange,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      spacing: RituSpacing.lg,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            IconCircleButton(
              icon: Symbols.arrow_back,
              semanticLabel: 'Go back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            Text('Log a change', style: RituText.headlineLgMobile),
            Text(
              'Ritu tracks one change at a time.',
              style: RituText.bodyMd.copyWith(
                color: context.ritu.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Column(
          spacing: RituSpacing.sm,
          children: [
            _ChangeCard(
              icon: Symbols.spa,
              iconBackground: const Color(0x80FAB8CB),
              iconColor: RituColors.secondary,
              title: 'New product',
              description: 'Add to shelf & start 14-day guard',
              onTap: () =>
                  Navigator.of(context).pushNamed(RituRoutes.addProduct),
            ),
            _ChangeCard(
              icon: Symbols.bolt,
              iconBackground: const Color(0xB3FFDDB9),
              iconColor: RituColors.tertiary,
              title: 'High stress',
              description: 'Mark this week as high-stress',
              onTap: () =>
                  Navigator.of(context).pushNamed(RituRoutes.weeklyCheckIn),
            ),
            _ChangeCard(
              icon: Symbols.check,
              iconBackground: const Color(0x73C4C0FF),
              iconColor: RituColors.primary,
              title: 'Nothing changed',
              description: _saving ? 'Saving…' : 'Just checking in',
              onTap: _saving ? null : _logNothing,
            ),
          ],
        ),
        if (_error != null)
          Text(
            _error!,
            style: RituText.bodyMd.copyWith(color: context.ritu.error),
          ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: RituSpacing.sm,
            children: [
              Text(
                'RECENT LOGS',
                style: RituText.labelSm.copyWith(
                  color: context.ritu.onSurfaceVariant,
                ),
              ),
              if (logs.isEmpty)
                Text(
                  'No logs yet.',
                  style: RituText.bodyMd.copyWith(
                    color: context.ritu.onSurfaceVariant,
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RituSpacing.xs,
                  children: [
                    for (final log in logs)
                      Text(
                        '${formatHumanYmd(log.loggedOn)} · ${logKindLabel(log.kind)}'
                        '${(log.note?.trim().isNotEmpty ?? false) ? ' — ${log.note!.trim()}' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: RituText.bodyMd.copyWith(
                          color: logs.first == log
                              ? context.ritu.onSurface
                              : context.ritu.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChangeCard extends StatelessWidget {
  const _ChangeCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: '$title. $description',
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
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(RituRadii.md),
                    ),
                    alignment: Alignment.center,
                    child: RituIcon(icon, size: 16, color: iconColor),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: RituText.titleMd),
                        Text(
                          description,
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
            RituIcon(
              Symbols.arrow_forward,
              size: 16,
              color: context.ritu.primaryContainer,
            ),
          ],
        ),
      ),
    );
  }
}

const _productClasses = <String>[
  'cleanser',
  'vitamin_c',
  'bha',
  'aha',
  'retinoid',
  'moisturizer',
  'barrier_moisturizer',
  'sunscreen',
  'spot_treatment',
  'other',
];

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _nameController = TextEditingController();
  final _activeController = TextEditingController();
  String _type = 'cleanser';
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _activeController.dispose();
    super.dispose();
  }

  Product? _recentActive(RituController controller) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    Product? latest;
    DateTime? latestDate;
    for (final product in controller.products) {
      if (!product.isActive) continue;
      final started = parseYmd(product.startedOn);
      if (started == null) continue;
      final days = today.difference(started).inDays;
      if (days < 0 || days > 14) continue;
      if (latestDate == null || started.isAfter(latestDate)) {
        latest = product;
        latestDate = started;
      }
    }
    return latest;
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give this product a name.');
      return;
    }
    final controller = RituScope.of(context);
    final actives = _activeController.text.trim();
    final startedOn = _isActive ? formatYmd(DateTime.now()) : null;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await controller.addProduct(
        name: name,
        productClass: _type,
        actives: actives,
        isActive: _isActive,
        startedOn: startedOn,
      );
      try {
        final existing = _todayLog(controller);
        await controller.saveLog(
          kind: existing?.kind == 'breakout' ? 'breakout' : 'new_product',
          note: _mergeNote(existing?.note, 'Added $name'),
        );
      } catch (_) {
        // The product is on the shelf even if today's log note fails.
      }
      if (!mounted) return;
      showRituSnack(context, 'Saved to your shelf.');
      Navigator.of(context).maybePop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = describeError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = RituScope.of(context);
    final recentActive = _recentActive(controller);
    return RituScaffold(
      aurora: AuroraScene.addProduct,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      spacing: RituSpacing.md,
      footerTop: RituSpacing.sm,
      footer: PrimaryButton(
        label: _saving ? 'Saving…' : 'Save to shelf',
        enabled: !_saving,
        onTap: _save,
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconCircleButton(
              icon: Symbols.arrow_back,
              semanticLabel: 'Go back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            Text('Add to your shelf', style: RituText.headlineSm),
            const SizedBox(width: 40),
          ],
        ),
        RituLabeledField(
          label: 'Product name',
          child: RituInputField(
            controller: _nameController,
            hintText: 'e.g. The Ordinary Vitamin C Suspension',
            style: RituText.bodyMd,
            enabled: !_saving,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('Type', style: RituText.titleMd),
            Wrap(
              spacing: RituSpacing.sm,
              runSpacing: RituSpacing.sm,
              children: [
                for (final type in _productClasses)
                  RituChip(
                    label: productClassLabel(type),
                    textStyle: RituText.labelSm,
                    padding: const EdgeInsets.symmetric(
                      horizontal: RituSpacing.md,
                      vertical: RituSpacing.xs,
                    ),
                    selected: _type == type,
                    onTap: () => setState(() => _type = type),
                  ),
              ],
            ),
          ],
        ),
        RituLabeledField(
          label: 'Active ingredients (optional)',
          child: RituInputField(
            controller: _activeController,
            hintText: 'e.g. L-Ascorbic Acid 23%',
            style: RituText.bodyMd,
            enabled: !_saving,
          ),
        ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          child: Row(
            spacing: RituSpacing.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RituSpacing.xs,
                  children: [
                    Text('Active in my routine', style: RituText.titleMd),
                    Text(
                      'Inactive items stay on your shelf but are not called in your plan.',
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              RituToggle(
                value: _isActive,
                semanticLabel: 'Active in my routine',
                onChanged: (value) => setState(() => _isActive = value),
              ),
            ],
          ),
        ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          shadow: RituShadows.md,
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
                    Text('One-change guard', style: RituText.titleMd),
                    Text(
                      recentActive != null
                          ? 'You marked ${recentActive.name} active on ${formatHumanYmd(recentActive.startedOn!)}. Starting another active within 14 days makes it harder to tell what caused a skin change.'
                          : 'No active product has been started in the last 14 days.',
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                    if (recentActive != null)
                      Text(
                        'You can still save this product; the guard is a heads-up, not a block.',
                        style: RituText.labelSm.copyWith(
                          color: context.ritu.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: RituText.bodyMd.copyWith(color: context.ritu.error),
          ),
      ],
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _exportData(
    BuildContext context,
    RituController controller,
  ) async {
    try {
      final data = await controller.exportData();
      if (!context.mounted) return;
      final pretty = const JsonEncoder.withIndent('  ').convert(data);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Your data export'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(pretty, style: RituText.bodyMd),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: pretty));
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  showRituSnack(context, 'Data copied to clipboard.');
                }
              },
              child: const Text('Copy JSON'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (context.mounted) showRituSnack(context, describeError(error));
    }
  }

  Future<void> _deleteAccount(
    BuildContext context,
    RituController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete everything?'),
        content: const Text(
          'This permanently removes your account, profile, products, scans, cycle data, and logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await controller.deleteAccount();
      if (!context.mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(RituRoutes.signup, (_) => false);
    } catch (error) {
      if (context.mounted) showRituSnack(context, describeError(error));
    }
  }

  Future<void> _signOut(BuildContext context, RituController controller) async {
    await controller.logout();
    if (!context.mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(RituRoutes.signup, (_) => false);
  }

  Future<void> _setReminders(
    BuildContext context,
    RituController controller,
    bool value,
  ) async {
    try {
      await controller.updateProfile({'remindersEnabled': value});
      if (!context.mounted) return;
      showRituSnack(
        context,
        value
            ? 'Reminders on. You will get a daily notification at 9:00.'
            : 'Reminders off.',
      );
    } catch (error) {
      if (context.mounted) showRituSnack(context, describeError(error));
    }
  }

  Future<void> _changePassword(
    BuildContext context,
    RituController controller,
  ) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _ChangePasswordDialog(controller: controller),
    );
    if (updated == true && context.mounted) {
      showRituSnack(context, 'Password updated.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = RituScope.of(context);
    final user = controller.user;
    final cycleDay = controller.today?.cycle.cycleDay;
    final cycleText =
        'Cycle ~${user?.cycleLength ?? 28} days'
        '${cycleDay != null ? ' · Day $cycleDay' : ''}';
    final profileMode = user?.hormonalContraception == true
        ? 'Scan-only'
        : 'Cycle-aware';
    return RituScaffold(
      aurora: AuroraScene.settings,
      tab: RituTab.settings,
      spacing: RituSpacing.lg,
      topPadding: RituSpacing.lg,
      children: [
        Text('Settings', style: RituText.headlineLgMobile),
        Pressable(
          onTap: () => Navigator.of(context).pushNamed(RituRoutes.logPeriod),
          semanticLabel: 'Cycle profile. Log period',
          child: RituCard(
            padding: const EdgeInsets.all(RituSpacing.md),
            child: Row(
              spacing: RituSpacing.md,
              children: [
                MascotCircle(
                  asset: 'assets/images/mascot_lock.jpg',
                  size: 56,
                  backgroundColor: context.ritu.surfaceContainerLow,
                  shadow: RituShadows.sm,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: RituSpacing.xs,
                    children: [
                      Row(
                        spacing: RituSpacing.sm,
                        children: [
                          Flexible(
                            child: Text(
                              user?.name ?? 'Skin friend',
                              overflow: TextOverflow.ellipsis,
                              style: RituText.headlineSm,
                            ),
                          ),
                          RituPill(
                            label: profileMode,
                            shadow: false,
                            backgroundColor: context.ritu.secondaryContainer,
                            foregroundColor: context.ritu.onSecondaryContainer,
                            padding: const EdgeInsets.symmetric(
                              horizontal: RituSpacing.sm,
                              vertical: RituSpacing.xs,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        cycleText,
                        style: RituText.bodyMd.copyWith(
                          color: context.ritu.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (user?.email.isNotEmpty ?? false)
                        Text(
                          user!.email,
                          overflow: TextOverflow.ellipsis,
                          style: RituText.labelSm.copyWith(
                            color: context.ritu.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _SettingsSection(
          title: 'DATA & PRIVACY',
          rows: [
            _SettingRow(
              label: 'Edit profile',
              trailing: user?.skinType ?? '',
              onTap: () =>
                  Navigator.of(context).pushNamed(RituRoutes.editProfile),
            ),
            _SettingRow(
              label: 'Export my data',
              trailing: 'JSON',
              onTap: () => _exportData(context, controller),
            ),
            _SettingRow(
              label: 'Delete everything',
              icon: Symbols.delete_outline,
              destructive: true,
              onTap: () => _deleteAccount(context, controller),
            ),
          ],
        ),
        _SettingsSection(
          title: 'RITU',
          rows: [
            _SettingRow(
              label: 'Daily reminders',
              trailingWidget: RituToggle(
                value: user?.remindersEnabled ?? false,
                semanticLabel: 'Daily reminders',
                onChanged: (value) => _setReminders(context, controller, value),
              ),
            ),
            _SettingRow(
              label: 'Language',
              trailing: 'English',
              onTap: () =>
                  showRituSnack(context, 'English is the available language.'),
            ),
          ],
        ),
        _SettingsSection(
          title: 'ACCOUNT',
          rows: [
            _SettingRow(
              label: 'Change password',
              onTap: () => _changePassword(context, controller),
            ),
            _SettingRow(
              label: 'Sign out',
              onTap: () => _signOut(context, controller),
            ),
          ],
        ),
        const _SettingsSection(
          title: 'ABOUT',
          rows: [
            _SettingRow(
              label: 'Ritu observes patterns. It never diagnoses.',
              compact: true,
            ),
            _SettingRow(label: 'Version', trailing: '0.1 · app', tabular: true),
          ],
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.controller});

  final RituController controller;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _currentController = TextEditingController();
  final _nextController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _nextController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (_nextController.text.length < 8) {
      setState(() => _error = 'New password must be at least 8 characters.');
      return;
    }
    if (_nextController.text != _confirmController.text) {
      setState(() => _error = 'New passwords do not match.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.changePassword(
        currentPassword: _currentController.text,
        newPassword: _nextController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = describeError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change password'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: RituSpacing.sm,
            children: [
              Text('Current password', style: RituText.labelSm),
              RituInputField(
                controller: _currentController,
                obscureText: true,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
              ),
              Text('New password', style: RituText.labelSm),
              RituInputField(
                controller: _nextController,
                obscureText: true,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
              ),
              Text('Confirm new password', style: RituText.labelSm),
              RituInputField(
                controller: _confirmController,
                obscureText: true,
                enabled: !_saving,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: RituText.bodyMd.copyWith(color: context.ritu.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving…' : 'Update password'),
        ),
      ],
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  String _skinType = 'Combination';
  int _cycleLength = 28;
  int _periodLength = 5;
  String _breakoutWeek = 'none';
  bool _contraception = false;
  bool _saving = false;
  String? _error;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final user = RituScope.of(context).user;
    if (user != null) {
      _nameController.text = user.name;
      _skinType =
          const [
            'Oily',
            'Dry',
            'Combination',
            'Sensitive',
          ].contains(user.skinType)
          ? user.skinType
          : 'Combination';
      _cycleLength = user.cycleLength;
      _periodLength = user.periodLength;
      _breakoutWeek = breakoutWeekLabels.containsKey(user.breakoutWeek)
          ? user.breakoutWeek
          : 'none';
      _contraception = user.hormonalContraception;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name cannot be empty.');
      return;
    }
    final controller = RituScope.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await controller.updateProfile({
        'name': name,
        'skinType': _skinType,
        'cycleLength': _cycleLength,
        'periodLength': _periodLength,
        'breakoutWeek': _breakoutWeek,
        'hormonalContraception': _contraception,
      });
      if (!mounted) return;
      showRituSnack(context, 'Profile updated.');
      Navigator.of(context).maybePop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = describeError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cycleOptions = <int>{25, 28, 30, 32, 35, _cycleLength}.toList()
      ..sort();
    return RituScaffold(
      aurora: AuroraScene.settings,
      topPadding: RituSpacing.lg,
      bottomPadding: RituSpacing.lg,
      spacing: RituSpacing.md,
      footerTop: RituSpacing.sm,
      footer: PrimaryButton(
        label: _saving ? 'Saving…' : 'Save profile',
        enabled: !_saving,
        onTap: _save,
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconCircleButton(
              icon: Symbols.arrow_back,
              semanticLabel: 'Go back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            Text('Edit profile', style: RituText.headlineSm),
            const SizedBox(width: 40),
          ],
        ),
        RituLabeledField(
          label: 'Name',
          child: RituInputField(
            controller: _nameController,
            style: RituText.bodyMd,
            enabled: !_saving,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('Skin type', style: RituText.titleMd),
            Wrap(
              spacing: RituSpacing.sm,
              runSpacing: RituSpacing.sm,
              children: [
                for (final type in const [
                  'Oily',
                  'Dry',
                  'Combination',
                  'Sensitive',
                ])
                  RituChip(
                    label: type,
                    textStyle: RituText.labelSm,
                    selected: _skinType == type,
                    onTap: () => setState(() => _skinType = type),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('Cycle length', style: RituText.titleMd),
            Wrap(
              spacing: RituSpacing.sm,
              runSpacing: RituSpacing.sm,
              children: [
                for (final length in cycleOptions)
                  RituChip(
                    label: '$length days',
                    textStyle: RituText.labelSm,
                    tabularNums: true,
                    selected: _cycleLength == length,
                    onTap: () => setState(() => _cycleLength = length),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text('Period length', style: RituText.titleMd),
            Wrap(
              spacing: RituSpacing.sm,
              runSpacing: RituSpacing.sm,
              children: [
                for (final length in const [3, 4, 5, 6, 7])
                  RituChip(
                    label: '$length days',
                    textStyle: RituText.labelSm,
                    tabularNums: true,
                    selected: _periodLength == length,
                    onTap: () => setState(() => _periodLength = length),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: RituSpacing.sm,
          children: [
            Text(
              'When does a breakout usually show up?',
              style: RituText.titleMd,
            ),
            for (final entry in breakoutWeekLabels.entries)
              RituRadioCard(
                label: entry.value,
                selected: _breakoutWeek == entry.key,
                onTap: () => setState(() => _breakoutWeek = entry.key),
              ),
          ],
        ),
        RituCard(
          padding: const EdgeInsets.all(RituSpacing.md),
          child: Row(
            spacing: RituSpacing.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RituSpacing.xs,
                  children: [
                    Text('Hormonal contraception', style: RituText.titleMd),
                    Text(
                      'With hormonal contraception, Ritu uses scan-only mode until you log period starts.',
                      style: RituText.bodyMd.copyWith(
                        color: context.ritu.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              RituToggle(
                value: _contraception,
                semanticLabel: 'Hormonal contraception',
                onChanged: (value) => setState(() => _contraception = value),
              ),
            ],
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: RituText.bodyMd.copyWith(color: context.ritu.error),
          ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RituSpacing.xs,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: RituSpacing.xs),
          child: Text(
            title,
            style: RituText.labelSm.copyWith(
              color: context.ritu.onSurfaceVariant,
            ),
          ),
        ),
        RituCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const RituDivider(),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.label,
    this.trailing,
    this.trailingWidget,
    this.icon,
    this.onTap,
    this.destructive = false,
    this.tabular = false,
    this.compact = false,
  });

  final String label;
  final String? trailing;
  final Widget? trailingWidget;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool destructive;
  final bool tabular;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.all(RituSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: RituSpacing.md,
        children: [
          Expanded(
            child: Text(
              label,
              style: compact
                  ? RituText.bodyMd.copyWith(color: context.ritu.onSurfaceVariant)
                  : RituText.bodyLg.copyWith(
                      color: destructive
                          ? context.ritu.error
                          : context.ritu.onSurface,
                    ),
            ),
          ),
          ?trailingWidget,
          if (trailing != null && trailing!.isNotEmpty)
            Text(
              trailing!,
              style: RituText.labelSm.copyWith(
                color: context.ritu.onSurfaceVariant,
                fontFeatures: tabular
                    ? const [FontFeature.tabularFigures()]
                    : null,
              ),
            ),
          if (icon != null) RituIcon(icon!, size: 15, color: context.ritu.error),
        ],
      ),
    );

    if (onTap == null) return row;
    return Pressable(onTap: onTap, semanticLabel: label, child: row);
  }
}
