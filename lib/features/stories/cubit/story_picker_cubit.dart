import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/permissions/app_permission.dart';
import 'package:travibe/core/permissions/permission_flow.dart';
import 'package:travibe/features/stories/data/story_editor_draft.dart';
import 'package:travibe/features/stories/data/story_photo_repo.dart';
import 'package:travibe/l10n/l10n.dart';

part 'story_picker_state.dart';

class StoryPickerCubit extends Cubit<StoryPickerState> {
  StoryPickerCubit({StoryPhotoRepo? repo})
    : _repo = repo ?? StoryPhotoRepo(),
      super(const StoryPickerState());

  final StoryPhotoRepo _repo;

  Future<StoryEditorDraft?> pick() => _run(_repo.pick);
  Future<StoryEditorDraft?> capture() => _run(_repo.capture, camera: true);
  Future<StoryEditorDraft?> recover() => _run(_repo.recover);

  Future<StoryEditorDraft?> _run(
    Future<StoryEditorDraft?> Function() operation, {
    bool camera = false,
  }) async {
    if (isClosed || state.busy) return null;
    emit(StoryPickerState(busy: true, capturing: camera));
    try {
      final draft = await operation();
      if (isClosed) return null;
      emit(const StoryPickerState());
      return draft;
    } catch (error) {
      if (!isClosed) {
        final denied = PermissionFlow.fromError(error);
        emit(
          denied != null
              ? StoryPickerState(permissionDenied: denied)
              : StoryPickerState(error: _message(error, camera: camera)),
        );
      }
      return null;
    }
  }

  String _message(Object error, {required bool camera}) {
    if (error is InvalidStoryImage) {
      return L10n.current.imageCouldNotOpenedChooseAnother;
    }
    if (error is MissingPluginException) {
      if (camera) return L10n.current.cameraUnavailableOnDevice;
      return L10n.current.photoPickerUnavailableOnDevice;
    }
    if (error is PlatformException && error.code == 'no_available_camera') {
      return L10n.current.cameraUnavailableOnDevice;
    }
    if (camera && (error is UnsupportedError || error is UnimplementedError)) {
      return L10n.current.cameraUnavailableOnDevice;
    }
    return camera
        ? L10n.current.unableTakePhotoTryAgain
        : L10n.current.unableOpenThatPhotoTryAgain;
  }
}
