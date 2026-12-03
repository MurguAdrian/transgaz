import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Actiunile adminului asupra unui punct.
enum PointAction { setTime, deleteTime, staff, exclusion, position }

/// Meniul de actiuni al adminului pentru un punct.
Future<PointAction?> showPointActionsSheet(
  BuildContext context, {
  required String title,
  required bool hasTime,
  required bool canSetTime,
  required bool excluded,
}) {
  return showModalBottomSheet<PointAction>(
    context: context,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 480),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      Widget tile(
        IconData icon,
        String text,
        PointAction action, {
        Color? color,
      }) {
        return ListTile(
          leading: Icon(icon, color: color ?? AppColors.text),
          title: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: color ?? AppColors.text,
            ),
          ),
          onTap: () => Navigator.of(sheetContext).pop(action),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (hasTime || canSetTime)
                tile(
                  Icons.schedule,
                  hasTime ? 'Editează ora' : 'Setează ora',
                  PointAction.setTime,
                ),
              if (hasTime)
                tile(
                  Icons.delete_outline,
                  'Șterge ora',
                  PointAction.deleteTime,
                  color: AppColors.bad,
                ),
              tile(
                Icons.person_outline,
                'Personal la punct',
                PointAction.staff,
              ),
              tile(
                excluded ? Icons.add_circle_outline : Icons.block,
                'Observație și excludere din calcul',
                PointAction.exclusion,
                color: excluded ? AppColors.warn : null,
              ),
              tile(
                Icons.straighten,
                'Editează poziția (distanța)',
                PointAction.position,
              ),
            ],
          ),
        ),
      );
    },
  );
}
