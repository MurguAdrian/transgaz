import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../theme/app_colors.dart';

/// Cere o pozitie noua (in metri) pentru un punct, in intervalul permis.
Future<int?> showPositionDialog(
  BuildContext context, {
  required String pointName,
  required int current,
  required int min,
  int? max,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _PositionDialog(
      pointName: pointName,
      current: current,
      min: min,
      max: max,
    ),
  );
}

class _PositionDialog extends StatefulWidget {
  const _PositionDialog({
    required this.pointName,
    required this.current,
    required this.min,
    this.max,
  });

  final String pointName;
  final int current;
  final int min;
  final int? max;

  @override
  State<_PositionDialog> createState() => _PositionDialogState();
}

class _PositionDialogState extends State<_PositionDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.current.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim().replaceAll('.', '');
    final value = int.tryParse(text);
    if (value == null) {
      setState(() => _error = 'Scrie un număr întreg de metri.');
      return;
    }
    if (value < widget.min || (widget.max != null && value > widget.max!)) {
      setState(() => _error = 'Poziția trebuie să fie între ${_range()}.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  String _range() {
    final max = widget.max;
    return max == null
        ? 'minimum ${formatMeters(widget.min)}'
        : '${formatMeters(widget.min)} și ${formatMeters(max)}';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Poziția punctului'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.pointName,
              style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              'Valori permise: ${_range()}',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'Poziție (m)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(fontSize: 13, color: AppColors.bad),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anulează'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
          onPressed: _save,
          child: const Text('Salvează'),
        ),
      ],
    );
  }
}
