import 'dart:io';

import 'package:file_picker/file_picker.dart';

/// A file written into the location selected through the platform picker.
class ExportedFile {
  final String fileName;
  final String location;

  const ExportedFile({required this.fileName, required this.location});
}

/// Uses the platform's default file picker to export generated files.
///
/// On Android the picker opens the system document saver, which lets the user
/// choose both the destination folder and the file name. The file is written
/// through the storage access framework, so no broad storage permissions are
/// needed.
class DirectoryExportService {
  DirectoryExportService._();
  static final DirectoryExportService instance = DirectoryExportService._();

  /// Prompts the user for a destination and writes [sourcePath]'s contents
  /// there as [fileName]. Returns null when the user cancels.
  Future<ExportedFile?> exportFile({
    required String sourcePath,
    required String fileName,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('Report file was not found', sourcePath);
    }

    final bytes = await source.readAsBytes();
    final savedLocation = await FilePicker.saveFile(
      dialogTitle: 'ذخیره فایل گزارش',
      fileName: fileName,
      type: FileType.any,
      bytes: bytes,
    );
    if (savedLocation == null) return null;

    return ExportedFile(
      fileName: fileName,
      location: _displayPath(savedLocation, fileName),
    );
  }

  String _displayPath(String savedLocation, String fileName) {
    const documentPrefix = '/document/';
    var value = savedLocation;
    if (value.startsWith(documentPrefix)) {
      value = value.substring(documentPrefix.length);
    }
    final colon = value.indexOf(':');
    if (colon > 0) {
      final volume = value.substring(0, colon);
      final relative = value.substring(colon + 1);
      if (volume == 'primary' && relative.isNotEmpty) {
        return '/storage/emulated/0/$relative';
      }
    }
    if (value.startsWith('/storage/') || value.startsWith('/sdcard/')) {
      return value;
    }
    // Some document providers return opaque document ids instead of a usable
    // path. In that case the file name is more helpful than the raw id.
    return fileName;
  }
}
