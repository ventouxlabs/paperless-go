import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Temporary copies made to share or save a document.
///
/// When such a copy may go: Android share targets never read it. share_plus
/// copies the file into its own cache folder before it opens the share sheet,
/// and clears that folder itself on the next share. "Save to folder" writes a
/// separate file through the Storage Access Framework. So once the share or
/// save call has returned, or failed, nothing reads our copy any more.

final _random = Random.secure();

/// The export directories this process has handed out and not yet removed.
final _inUse = <String>{};

/// A name part that no other file has, however quickly they are made.
String uniqueFileToken() => [
      for (var i = 0; i < 8; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();

/// Creates a new directory for one downloaded document, so that two exports of
/// the same document cannot overwrite or delete each other's file.
///
/// Also removes directories left by an earlier process that was killed before
/// it could clean up.
Future<Directory> createExportDirectory() async {
  final root = Directory('${(await getTemporaryDirectory()).path}/exports');
  final directory = Directory('${root.path}/${uniqueFileToken()}');
  _inUse.add(directory.path);
  await directory.create(recursive: true);
  try {
    await for (final entry in root.list(followLinks: false)) {
      if (!_inUse.contains(entry.path)) await entry.delete(recursive: true);
    }
  } on FileSystemException catch (e) {
    debugPrint('Could not remove old exports: ${e.osError?.message}');
  }
  return directory;
}

/// Removes [directory], from [createExportDirectory], and what is in it.
void deleteExportDirectory(Directory directory) {
  try {
    directory.deleteSync(recursive: true);
  } on FileSystemException catch (e) {
    debugPrint('Could not delete an export: ${e.osError?.message}');
  }
  // If it is still there, the next export tries again.
  _inUse.remove(directory.path);
}

/// Deletes a temporary copy, with its export directory if it has one. Does
/// nothing if [path] is null or already gone.
///
/// Synchronous, so an unprotected copy is gone before the caller moves on.
void deleteTempExport(String? path) {
  if (path == null) return;
  final file = File(path);
  if (_inUse.contains(file.parent.path)) {
    deleteExportDirectory(file.parent);
    return;
  }
  try {
    if (file.existsSync()) file.deleteSync();
  } on FileSystemException catch (e) {
    debugPrint('Could not delete a temporary copy: ${e.osError?.message}');
  }
}
