import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/services.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';

/// The videos of unfinished reels, in the app's own storage: the picker's copy
/// can disappear at any time. A video stays until its reel is published.
class ReelFiles {
  ReelFiles({
    Future<String> Function()? folder,
    Future<int?> Function(String folder)? freeSpace,
    bool? copiesParts,
  }) : _folderPath = folder ?? _appFolder,
       _freeSpace = freeSpace ?? _deviceFreeSpace,
       _copiesParts = copiesParts ?? Platform.isIOS;

  final Future<String> Function() _folderPath;
  final Future<int?> Function(String folder) _freeSpace;

  /// iOS uploads from files only, so `background_downloader` copies every
  /// queued part. Android reads the parts from the video itself.
  final bool _copiesParts;

  /// Left free for the rest of the phone.
  static const _margin = 50 * 1024 * 1024;

  static Future<String> _appFolder() async =>
      '${await Task.baseDirectoryPath(BaseDirectory.applicationSupport)}/reels';

  /// Also keeps the folder out of iCloud backups. Null when unknown.
  static Future<int?> _deviceFreeSpace(String folder) async {
    try {
      return await const MethodChannel(
        'travibe/chat_media',
      ).invokeMethod<int>('prepareReelStorage', {'path': folder});
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<Directory> _folder() async =>
      Directory(await _folderPath()).create(recursive: true);

  /// Moves the picked video here; returns its new name.
  Future<String> keep(String id, ReelDraft draft) async {
    final name = '$id.${draft.filename.split('.').last}';
    final target = '${(await _folder()).path}/$name';
    final source = File(draft.path);
    try {
      await source.rename(target);
    } on FileSystemException {
      // Another volume: copy, then drop the original.
      await source.copy(target);
      try {
        await source.delete();
      } on FileSystemException {
        // The system clears temporary files by itself.
      }
    }
    return name;
  }

  Future<File> file(String name) async =>
      File('${(await _folder()).path}/$name');

  Future<void> delete(String name) async {
    try {
      await (await file(name)).delete();
    } on FileSystemException {
      // Already gone.
    }
  }

  /// Removes every video not in [names].
  Future<void> keepOnly(Set<String> names) async {
    try {
      await for (final entry in (await _folder()).list()) {
        if (!names.contains(entry.path.split('/').last)) {
          await entry.delete(recursive: true);
        }
      }
    } on FileSystemException {
      // Tried again on the next start.
    }
  }

  /// How many bytes must be freed before parts of [bytes] in total can be
  /// queued; 0 when they fit, or when the phone does not say.
  Future<int> missingSpace(int bytes) async {
    final free = await _freeSpace((await _folder()).path);
    if (!_copiesParts || free == null) return 0;
    final missing = bytes + _margin - free;
    return missing > 0 ? missing : 0;
  }
}
