import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/features/reels/data/reel_files.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';

void main() {
  const mb = 1024 * 1024;
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('reel-files'));
  tearDown(() => folder.deleteSync(recursive: true));

  ReelFiles files({int? free, bool copies = true}) => ReelFiles(
    folder: () async => '${folder.path}/reels',
    freeSpace: (_) async => free,
    copiesParts: copies,
  );

  test('space: the copy plus 50 MB must fit', () async {
    expect(await files(free: 150 * mb).missingSpace(100 * mb), 0);
    expect(await files(free: 149 * mb).missingSpace(100 * mb), mb);
    // Android sends straight from the video, so nothing is copied.
    expect(await files(free: 0, copies: false).missingSpace(100 * mb), 0);
    // The phone does not say: try, rather than block the upload.
    expect(await files().missingSpace(100 * mb), 0);
  });

  test('keeps a picked video, and cleans up what no job needs', () async {
    final picked = File('${folder.path}/picked.bin')..writeAsBytesSync([1, 2]);
    final storage = files();
    final name = await storage.keep(
      'a',
      ReelDraft(
        path: picked.path,
        filename: 'reel-1.mov',
        contentType: 'video/quicktime',
        size: 2,
      ),
    );
    expect(name, 'a.mov');
    expect(picked.existsSync(), isFalse);
    final kept = await storage.file(name);
    expect(kept.readAsBytesSync(), [1, 2]);
    final stray = File('${folder.path}/reels/old.mp4')..writeAsBytesSync([0]);
    await storage.keepOnly({name});
    expect(stray.existsSync(), isFalse);
    expect(kept.existsSync(), isTrue);
    await storage.delete(name);
    await storage.delete(name);
    expect(kept.existsSync(), isFalse);
  });
}
