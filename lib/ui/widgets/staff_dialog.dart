import 'package:material_ui/material_ui.dart';

/// Cere lista de persoane repartizate la un punct.
Future<List<String>?> showStaffDialog(
  BuildContext context, {
  required String pointName,
  required List<String> current,
}) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _StaffDialog(pointName: pointName, current: current),
  );
}

List<String> parseStaff(String text) {
  final seen = <String>{};
  final result = <String>[];
  for (final part in text.split(RegExp(r'[,;\n]'))) {
    final name = part.trim();
    if (name.isEmpty) continue;
    if (seen.add(name.toLowerCase())) result.add(name);
  }
  return result;
}

class _StaffDialog extends StatefulWidget {
  const _StaffDialog({required this.pointName, required this.current});

  final String pointName;
  final List<String> current;

  @override
  State<_StaffDialog> createState() => _StaffDialogState();
}

class _StaffDialogState extends State<_StaffDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.current.join('\n'));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Personal la punct'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.pointName, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nume (unul pe rând sau separate prin virgulă)',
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
          onPressed: () =>
              Navigator.of(context).pop(parseStaff(_controller.text)),
          child: const Text('Salvează'),
        ),
      ],
    );
  }
}
