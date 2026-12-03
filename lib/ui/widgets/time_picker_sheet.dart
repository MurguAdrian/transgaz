import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../theme/app_colors.dart';

/// Selector modern de ora: roti pentru ore, minute si secunde, ziua si pasi rapidi.
/// Intoarce momentul ales, sau null daca se renunta.
///
/// [min] si [max] limiteaza ora permisa (de exemplu ora punctului anterior si a
/// celui urmator). Butonul „Salveaza" este activ doar in interval.
Future<DateTime?> showTimePickerSheet(
  BuildContext context, {
  required String title,
  required DateTime initial,
  DateTime? min,
  DateTime? max,
  String? minMessage,
  String? maxMessage,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 480),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TimePickerSheet(
      title: title,
      initial: initial,
      min: min,
      max: max,
      minMessage: minMessage,
      maxMessage: maxMessage,
    ),
  );
}

DateTime _ceilToSecond(DateTime d) {
  final ms = d.millisecondsSinceEpoch;
  return DateTime.fromMillisecondsSinceEpoch(((ms + 999) ~/ 1000) * 1000);
}

DateTime _floorToSecond(DateTime d) {
  final ms = d.millisecondsSinceEpoch;
  return DateTime.fromMillisecondsSinceEpoch((ms ~/ 1000) * 1000);
}

class _TimePickerSheet extends StatefulWidget {
  const _TimePickerSheet({
    required this.title,
    required this.initial,
    this.min,
    this.max,
    this.minMessage,
    this.maxMessage,
  });

  final String title;
  final DateTime initial;
  final DateTime? min;
  final DateTime? max;
  final String? minMessage;
  final String? maxMessage;

  @override
  State<_TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<_TimePickerSheet> {
  late DateTime _day;
  late int _h;
  late int _m;
  late int _s;
  late final FixedExtentScrollController _hc;
  late final FixedExtentScrollController _mc;
  late final FixedExtentScrollController _sc;

  @override
  void initState() {
    super.initState();
    final t = widget.initial.toLocal();
    _day = DateTime(t.year, t.month, t.day);
    _h = t.hour;
    _m = t.minute;
    _s = t.second;
    _hc = FixedExtentScrollController(initialItem: _h);
    _mc = FixedExtentScrollController(initialItem: _m);
    _sc = FixedExtentScrollController(initialItem: _s);
  }

  @override
  void dispose() {
    _hc.dispose();
    _mc.dispose();
    _sc.dispose();
    super.dispose();
  }

  DateTime get _value => DateTime(_day.year, _day.month, _day.day, _h, _m, _s);

  void _setValue(DateTime v) {
    setState(() {
      _day = DateTime(v.year, v.month, v.day);
      _h = v.hour;
      _m = v.minute;
      _s = v.second;
    });
    _hc.jumpToItem(_h);
    _mc.jumpToItem(_m);
    _sc.jumpToItem(_s);
  }

  void _shift(Duration delta) => _setValue(_value.add(delta));

  void _shiftDay(int days) {
    final v = _value;
    _setValue(
      DateTime(v.year, v.month, v.day + days, v.hour, v.minute, v.second),
    );
  }

  String _fmt(DateTime d) {
    final same = isSameLocalDay(d, _day);
    return same
        ? formatClock(d)
        : '${formatDate(d).substring(0, 5)} ${formatClock(d)}';
  }

  String? _error() {
    final v = _value;
    final min = widget.min == null ? null : _ceilToSecond(widget.min!);
    final max = widget.max == null ? null : _floorToSecond(widget.max!);
    if (min != null && v.isBefore(min)) {
      return widget.minMessage ?? 'Ora este prea devreme.';
    }
    if (max != null && v.isAfter(max)) {
      return widget.maxMessage ?? 'Ora este prea târziu.';
    }
    return null;
  }

  String? _rangeText() {
    final min = widget.min;
    final max = widget.max;
    if (min == null && max == null) return null;
    if (min != null && max != null) {
      return 'Interval permis: ${_fmt(_ceilToSecond(min))} – ${_fmt(_floorToSecond(max))}';
    }
    if (min != null) return 'Cel mai devreme: ${_fmt(_ceilToSecond(min))}';
    return 'Cel mai târziu: ${_fmt(_floorToSecond(max!))}';
  }

  @override
  Widget build(BuildContext context) {
    final error = _error();
    final range = _rangeText();
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (range != null) ...[
            const SizedBox(height: 4),
            Text(
              range,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => _shiftDay(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  formatDate(_day),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _shiftDay(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 196,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Wheel(
                      label: 'ORE',
                      controller: _hc,
                      count: 24,
                      selected: _h,
                      onChanged: (i) => setState(() => _h = i),
                    ),
                    const _Colon(),
                    _Wheel(
                      label: 'MIN',
                      controller: _mc,
                      count: 60,
                      selected: _m,
                      onChanged: (i) => setState(() => _m = i),
                    ),
                    const _Colon(),
                    _Wheel(
                      label: 'SEC',
                      controller: _sc,
                      count: 60,
                      selected: _s,
                      onChanged: (i) => setState(() => _s = i),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuickButton(
                label: '−1 min',
                onTap: () => _shift(const Duration(minutes: -1)),
              ),
              _QuickButton(
                label: '−10 s',
                onTap: () => _shift(const Duration(seconds: -10)),
              ),
              _QuickButton(
                label: '+10 s',
                onTap: () => _shift(const Duration(seconds: 10)),
              ),
              _QuickButton(
                label: '+1 min',
                onTap: () => _shift(const Duration(minutes: 1)),
              ),
              _QuickButton(
                label: 'Acum',
                accent: true,
                onTap: () => _setValue(DateTime.now()),
              ),
            ],
          ),
          SizedBox(
            height: 40,
            child: Center(
              child: error == null
                  ? const SizedBox.shrink()
                  : Text(
                      error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.bad,
                      ),
                    ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Anulează'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: error == null
                      ? () => Navigator.of(context).pop(_value)
                      : null,
                  child: const Text('Salvează'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({
    required this.label,
    required this.controller,
    required this.count,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final FixedExtentScrollController controller;
  final int count;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 58,
            perspective: 0.003,
            diameterRatio: 1.7,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: count,
              builder: (context, i) {
                final isSelected = i == selected;
                return Center(
                  child: Text(
                    i.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontSize: isSelected ? 38 : 26,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: isSelected ? AppColors.text : AppColors.textFaint,
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Colon extends StatelessWidget {
  const _Colon();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: AppColors.accent,
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent
          ? AppColors.accent.withValues(alpha: 0.18)
          : AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: accent ? AppColors.accent : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
