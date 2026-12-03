import 'dart:ui' show Rect;

import 'package:flutter/rendering.dart' show RenderBox;
import 'package:material_ui/material_ui.dart';

/// Zona ecranului de la care porneste fereastra de partajare (necesara pe iPad).
Rect? shareOrigin(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}
