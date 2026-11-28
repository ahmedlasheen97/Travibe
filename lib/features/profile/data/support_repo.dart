import 'package:dio/dio.dart';
import 'package:travibe/core/datasource/remotedata/api_exceptions.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/device/device_report_info.dart';
import 'package:travibe/core/media/media_upload_service.dart';
import 'package:travibe/features/create_post/data/post_image.dart';

/// App feedback: Settings → Report a Problem → `POST /bug-reports`
/// (docs/backend/BUG_REPORTS.md).
class SupportRepo {
  SupportRepo({ApiService? apiService, MediaUploadService? uploads})
    : _api = apiService ?? ApiService(),
      _injectedUploads = uploads;

  final ApiService _api;
  final MediaUploadService? _injectedUploads;
  late final MediaUploadService uploads =
      _injectedUploads ?? MediaUploadService(api: _api);

  /// `StoreBugReportRequest.description`: 10–5000 characters after trimming.
  static const minDescription = 10;
  static const maxDescription = 5000;

  /// `StoreBugReportRequest.media_ids` maxItems.
  static const maxScreenshots = 5;

  /// Presign → upload → finalize (JPEG/PNG/GIF/WebP, ≤ 20 MB). Returns the id.
  Future<int> uploadScreenshot(
    PostImage image, {
    required bool Function() isActive,
    required CancelToken cancelToken,
  }) => uploads.upload(
    filename: image.filename,
    contentType: image.contentType,
    bytes: image.bytes,
    isActive: isActive,
    cancelToken: cancelToken,
    onStage: (_) {},
  );

  /// `POST /bug-reports` (201). [mediaIds] are finalized image uploads.
  Future<void> submitBugReport({
    required String description,
    DeviceReportInfo? device,
    List<int> mediaIds = const [],
  }) async {
    try {
      await _api.post('bug-reports', {
        'description': description,
        ...?device?.toJson(),
        if (mediaIds.isNotEmpty) 'media_ids': mediaIds,
      });
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    }
  }
}
