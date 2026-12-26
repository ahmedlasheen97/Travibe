import 'dart:convert';

import 'package:travibe/core/datasource/localdata/secure_storage_manager.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';

/// Unfinished reels of the signed-in account. Signing out wipes them with
/// every other secret ([SecureStorageManager.clear]).
class ReelJobStore {
  const ReelJobStore();

  Future<List<ReelUploadJob>> read() async {
    final raw = await SecureStorageManager().readReelJobs();
    if (raw == null) return const [];
    try {
      return [
        for (final item in jsonDecode(raw) as List)
          ?ReelUploadJob.tryParse(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> write(List<ReelUploadJob> jobs) =>
      SecureStorageManager().saveReelJobs(
        jobs.isEmpty
            ? null
            : jsonEncode([for (final job in jobs) job.toJson()]),
      );
}
