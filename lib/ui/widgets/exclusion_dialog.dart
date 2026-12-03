import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Rezultatul dialogului de excludere/observatie.
class ExclusionResult {
  const ExclusionResult({required this.excluded, required this.note});

  final bool excluded;

  /// Observatia (null daca este goala).
  final String? note;
}

Future<ExclusionResult?> showExclusionDialog(
  BuildContext context, {
  required String pointName,
  required bool excluded,
  required String? note,
}) {
  return showDialog<ExclusionResult>(
    context: context,
    builder: (_) =>
        _ExclusionDialog(pointName: pointName, excluded: excluded, note: note),
  );
}

class _ExclusionDialog extends StatefulWidget {
  const _ExclusionDialog({
    required this.pointName,
    required this.excluded,
    required this.note,
  });

  final String pointName;
  final bool excluded;
  final String? note;

  @override
  State<_ExclusionDialog> createState() => _ExclusionDialogState();
}

class _ExclusionDialogState extends State<_ExclusionDialog> {
  late bool _excluded;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _excluded = widget.excluded;
    _note = TextEditingController(text: widget.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Observație și excludere'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.pointName,
              style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _excluded,
              onChanged: (v) => setState(() => _excluded = v),
              title: const Text(
                'Exclus din calcul',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Punctul rămâne vizibil, dar tronsonul până la el nu intră în medii.',
                style: TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 4,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Observație (de exemplu: PIG blocat 4 h)',
                border: OutlineInputBorder(),
              ),
            ),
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
          onPressed: () {
            final text = _note.text.trim();
            Navigator.of(context).pop(
              ExclusionResult(
                excluded: _excluded,
                note: text.isEmpty ? null : text,
              ),
            );
          },
          child: const Text('Salvează'),
        ),
      ],
    );
  }
}
