import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/device/device_report_info.dart';
import 'package:travibe/features/create_post/data/post_image.dart';
import 'package:travibe/features/profile/data/support_repo.dart';
import 'package:travibe/l10n/l10n.dart';

class ReportProblemState {
  const ReportProblemState({
    this.submitting = false,
    this.sent = false,
    this.error,
  });
  final bool submitting, sent;
  final String? error;
}

/// Uploads screenshots (once each, even across retries), then sends the
/// report with the device details. Results from a previous session are
/// dropped.
class ReportProblemCubit extends Cubit<ReportProblemState> {
  ReportProblemCubit({SupportRepo? repo, DeviceReportInfoSource? device})
    : _repo = repo ?? SupportRepo(),
      _device = device ?? const DeviceReportInfoSource(),
      super(const ReportProblemState());

  final SupportRepo _repo;
  final DeviceReportInfoSource _device;
  final _preferences = PreferencesManager();
  final _uploaded = <String, int>{};
  CancelToken? _cancel;

  Future<void> submit({
    required String description,
    List<PostImage> screenshots = const [],
  }) async {
    final text = description.trim();
    if (isClosed ||
        state.submitting ||
        state.sent ||
        text.length < SupportRepo.minDescription) {
      return;
    }
    final session = _preferences.sessionRevision;
    bool current() => !isClosed && session == _preferences.sessionRevision;
    final cancel = _cancel = CancelToken();
    emit(const ReportProblemState(submitting: true));
    try {
      final ids = <int>[];
      for (final image in screenshots) {
        ids.add(
          _uploaded[image.localId] ??= await _repo.uploadScreenshot(
            image,
            isActive: current,
            cancelToken: cancel,
          ),
        );
      }
      if (!current()) return;
      final device = await _device.read();
      if (!current()) return;
      await _repo.submitBugReport(
        description: text,
        device: device,
        mediaIds: ids,
      );
      if (!current()) return;
      emit(const ReportProblemState(sent: true));
    } catch (error) {
      if (!current()) return;
      // A rejected media id (expired, already attached) → upload again on
      // retry instead of resending the same ids.
      if (error is ApiError &&
          error.fieldErrors.keys.any((key) => key.startsWith('media_ids'))) {
        _uploaded.clear();
      }
      emit(
        ReportProblemState(
          error: error is ApiError
              ? error.message
              : L10n.current.unableSendReportRetry,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _cancel?.cancel();
    return super.close();
  }
}
