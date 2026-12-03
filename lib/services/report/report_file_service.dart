import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Salvarea si partajarea fisierelor de raport.
class ReportFileService {
  const ReportFileService();

  static const String xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  bool get isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  Future<File> _writeTemp(String fileName, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Salveaza fisierul in folderul Descarcari (doar Windows, macOS, Linux).
  /// Intoarce calea, sau null pe telefon.
  Future<String?> saveToDownloads(String fileName, Uint8List bytes) async {
    if (!isDesktop) return null;
    final dir = await getDownloadsDirectory();
    if (dir == null) return null;
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Deschide fereastra de partajare a sistemului cu fisierul Excel
  /// (WhatsApp, e-mail, salvare in fisiere / Drive).
  Future<void> shareExcel({
    required String fileName,
    required Uint8List bytes,
    String? text,
    Rect? origin,
  }) async {
    final file = await _writeTemp(fileName, bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: xlsxMime, name: fileName)],
        text: text,
        subject: fileName,
        sharePositionOrigin: origin,
      ),
    );
  }

  Future<void> shareText(String text, {String? subject, Rect? origin}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject, sharePositionOrigin: origin),
    );
  }
}
