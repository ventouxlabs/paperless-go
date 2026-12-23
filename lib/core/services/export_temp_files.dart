import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Temporary copies made to scan, view, annotate, share or save a document.
///
/// When such a copy may go: Android share targets never read it. share_plus
/// copies the file into its own cache folder before it opens the share sheet,
/// and clears that folder itself on the next share. "Save to folder" writes a
/// separate file through the Storage Access Framework. So once the share or
/// save call has returned, or failed, nothing reads our copy any more.
///
/// A scan lives only in the screens that show it. They do not come back after a
/// restart, so its files are leftovers then, unless the upload queue has one.

final _random = Random.secure();

/// Names, directly in the cache, of files that only this app creates and that
/// nothing needs once the app has been restarted:
///
/// - `annotated.pdf`, `annotate_<id>.<ext>`, `preview_<id>.<ext>` and downloads
///   named `<id>_<title>.<ext>`, all from earlier versions;
/// - `compressed_` and `protected_` with the time (earlier versions) or a
///   [uniqueFileToken], left when the app is killed before it can share them;
/// - scanned pages (`enhanced_`, `cropped_`, `rotated_`) and the PDFs made of
///   them (`scan_`), with the time and, in later versions, a number.
///
/// The upload queue can point at a scan, when it could not be copied to safer
/// storage. Up to v1.1.8 a received file kept the sender's name, so any name
/// here can be one, say `2024_invoice.pdf`. So [deleteLeftoverExports] asks the
/// queue before it deletes.
///
/// Received files (`share_…`) must never be added: Android copies the one that
/// starts the app while it is starting, so it can be there before the search.
final _leftoverName = RegExp(
  r'^(?:annotated\.pdf'
  r'|(?:annotate|preview)_\d+\.[a-z0-9]{1,8}'
  r'|(?:compressed|protected)_(?:\d{13}|[0-9a-f]{16})\.pdf'
  r'|(?:enhanced|cropped|rotated)_\d{13}(?:_\d+)?\.jpg'
  r'|scan_(?:\d{13}|\d{16}_\d+)\.pdf'
  r'|\d{1,10}_.+\.[a-z0-9]{1,8})$',
);

/// Cache folders that hold nothing but the pages handed to the scan screens:
/// what the document scanner photographed and what the user picked instead.
const _scanInputFolders = ['mlkit_docscan_ui_client', 'file_picker'];

/// Where share_plus keeps what it shared last.
const _sharedFolder = 'share_plus';

/// How long a receiving app gets to read a shared file. Android does not say
/// when it has finished, and lets it read until the device restarts: a mail can
/// wait as a draft overnight. The app can be restarted while the share sheet is
/// still open, so a start alone proves nothing.
const _sharedFileLifetime = Duration(days: 1);

/// The export directories this process has handed out and not yet removed.
final _inUse = <String>{};

/// A name part that no other file has, however quickly they are made.
String uniqueFileToken() => [
      for (var i = 0; i < 8; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();

/// Finds the temporary copies an earlier process left behind. Call it before
/// the first screen exists: whatever is there then is not in use any more, as
/// this process has made nothing yet.
Future<List<FileSystemEntity>> findLeftoverExports() async {
  try {
    final cache = await getTemporaryDirectory();
    // share_plus makes the copy when it shares, so its age is the share's.
    final now = DateTime.now();
    List<FileSystemEntity> inFolder(String name) {
      final folder = Directory('${cache.path}/$name');
      return folder.existsSync() ? folder.listSync(followLinks: false) : const [];
    }

    return [
      if (cache.existsSync())
        for (final entry in cache.listSync(followLinks: false))
          if (entry is File &&
              _leftoverName.hasMatch(entry.uri.pathSegments.last))
            entry,
      for (final name in ['exports', ..._scanInputFolders]) ...inFolder(name),
      for (final entry in inFolder(_sharedFolder))
        if (now.difference(entry.statSync().modified) > _sharedFileLifetime)
          entry,
    ];
  } on Exception catch (e) {
    // Never a reason not to start. The next start tries again.
    debugPrint('Could not look for old exports: ${e.runtimeType}');
    return const [];
  }
}

/// Deletes what [findLeftoverExports] found, except files the upload queue
/// still points at. [queuedPaths] reads those. If it fails, nothing is deleted:
/// a queued file may be the only copy of that document.
Future<void> deleteLeftoverExports(
  List<FileSystemEntity> leftovers,
  Future<List<String>> Function() queuedPaths,
) async {
  if (leftovers.isEmpty) return;
  final Set<String> queued;
  try {
    // By name, as Android has more than one path to the same cache folder.
    queued = {for (final path in await queuedPaths()) p.basename(path)};
  } on Exception catch (e) {
    debugPrint('Kept old exports, queue unreadable: ${e.runtimeType}');
    return;
  }
  for (final entry in leftovers) {
    try {
      final files = entry is Directory
          ? entry.listSync(recursive: true, followLinks: false)
          : [entry];
      if (files.any((file) => queued.contains(p.basename(file.path)))) continue;
      await entry.delete(recursive: true);
    } on FileSystemException catch (e) {
      debugPrint('Could not delete an old export: ${e.osError?.message}');
    }
  }
}

/// Creates a new directory for one downloaded or generated file, so that two
/// exports of the same document cannot overwrite or delete each other's file.
///
/// Also removes directories left by an earlier process that was killed before
/// it could clean up.
Future<Directory> createExportDirectory() async {
  final root = Directory('${(await getTemporaryDirectory()).path}/exports');
  final directory = Directory('${root.path}/${uniqueFileToken()}');
  _inUse.add(directory.path);
  directory.createSync(recursive: true);
  try {
    for (final entry in root.listSync(followLinks: false)) {
      if (!_inUse.contains(entry.path)) entry.deleteSync(recursive: true);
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
