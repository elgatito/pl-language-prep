import 'dart:io';

import 'package:path/path.dart' as p;

/// The file `<name>.pltp` inside [dir], with characters that are invalid in file names replaced.
File exportTarget(Directory dir, String name) {
  final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
  return File(p.join(dir.path, '${safe.isEmpty ? 'profile' : safe}.pltp'));
}

/// Copies the finished export [src] to [dir] without loading it into memory.
/// Returns null when the file exists and [confirmOverwrite] says no.
Future<File?> saveExport(
  File src,
  Directory dir,
  String name,
  Future<bool> Function(File target) confirmOverwrite,
) async {
  final target = exportTarget(dir, name);
  if (target.existsSync() && !await confirmOverwrite(target)) return null;
  return src.copy(target.path);
}
