import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';

/// Timpul scurs de la [from]. Daca [until] lipseste, se actualizeaza in fiecare
/// secunda (doar acest text se redeseneaza, nu intregul ecran).
class ElapsedText extends StatefulWidget {
  const ElapsedText({super.key, required this.from, this.until, this.style});

  final DateTime? from;
  final DateTime? until;
  final TextStyle? style;

  @override
  State<ElapsedText> createState() => _ElapsedTextState();
}

class _ElapsedTextState extends State<ElapsedText> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant ElapsedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimer();
  }

  void _syncTimer() {
    final needsTimer = widget.until == null && widget.from != null;
    if (needsTimer && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needsTimer) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = widget.from;
    if (from == null) return Text('—', style: widget.style);
    final end = widget.until ?? DateTime.now();
    final seconds = end.difference(from).inMilliseconds / 1000.0;
    return Text(formatDuration(seconds < 0 ? 0 : seconds), style: widget.style);
  }
}
