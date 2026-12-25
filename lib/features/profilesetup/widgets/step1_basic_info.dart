import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:flutter/cupertino.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/features/profilesetup/data/profile_identity_validation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/places/current_city_picker.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/dashed_avatar_picker.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/features/profilesetup/cubit/profile_setup_cubit.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/l10n/l10n.dart';

class Step1BasicInfo extends StatefulWidget {
  const Step1BasicInfo({super.key, required this.cubit});
  final ProfileSetupCubit cubit;

  @override
  State<Step1BasicInfo> createState() => _Step1BasicInfoState();
}

class _Step1BasicInfoState extends State<Step1BasicInfo> {
  ProfileSetupCubit get cubit => widget.cubit;
  ProfileSetupState get state => cubit.state;
  bool _nameTouched = false;
  bool _usernameTouched = false;
  bool _cityOpen = false;
  bool _avatarImageFailed = false;
  String? _lastAvatarUrl;
  @override
  void initState() {
    super.initState();
    cubit.fullNameController.addListener(_onChanged);
  }

  @override
  void dispose() {
    cubit.fullNameController.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() => setState(() {});

  bool get _canProceed =>
      !state.isSaving &&
      !state.restoring &&
      !state.selectingAvatar &&
      !state.uploadingAvatar &&
      state.avatar == null &&
      !state.fieldErrors.containsKey('full_name') &&
      !state.fieldErrors.containsKey('username') &&
      ProfileIdentityValidation.fullName(cubit.fullNameController.text) ==
          null &&
      ProfileIdentityValidation.username(cubit.usernameController.text) ==
          null &&
      state.usernameStatus == UsernameStatus.available;

  Future<void> _pickCity() async {
    if (_cityOpen || state.isSaving) return;
    _cityOpen = true;
    final session = PreferencesManager().sessionRevision;
    try {
      final city = await pickCurrentCity(context);
      if (!mounted ||
          city == null ||
          cubit.isClosed ||
          state.isSaving ||
          session != PreferencesManager().sessionRevision) {
        return;
      }
      await cubit.setCity(city);
    } finally {
      _cityOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1 on 390×844 and taller; tighter on short phones so Next fits.
    final gap = AppSizes.compactScale(context);
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: AppSizes.formSidePadding),
      children: [
        // Room for the taller shared field labels; Next stays above the fold.
        SizedBox(height: AppSizes.h16 * gap),
        Center(child: _buildAvatarPicker(gap)),
        SizedBox(height: 16 * gap),
        Center(
          child: Text(
            context.l10n.addProfilePhoto,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: 4 * gap),
        Center(
          child: Text(
            context.l10n.helpOthersRecognize,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 13,
            ),
          ),
        ),
        if (state.restoring) const Center(child: CupertinoActivityIndicator()),
        if (state.restoreError != null)
          TextButton(
            onPressed: cubit.restore,
            child: Text(state.restoreError!),
          ),
        // Upload failures are a toast (Retry / X); picker problems stay here.
        if (state.avatarError != null && !state.avatarUploadFailed) ...[
          Text(
            state.avatarError!,
            style: const TextStyle(color: DarkColors.dangerColor),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: state.avatar != null
                    ? cubit.uploadAvatar
                    : cubit.pickAvatar,
                child: Text(context.l10n.retryPhoto),
              ),
              if (state.avatar != null)
                TextButton(
                  onPressed: cubit.discardAvatar,
                  child: Text(context.l10n.removeSelectedPhoto),
                ),
            ],
          ),
        ],
        SizedBox(height: AppSizes.adaptiveHeight(24) * gap),
        CustomTextField(
          title: context.l10n.fullName,
          isRequired: true,
          reservePrefixSpace: false,
          enabled: !state.isSaving,
          errorText:
              state.fieldErrors['full_name']?.firstOrNull ??
              (_nameTouched
                  ? ProfileIdentityValidation.fullName(
                      cubit.fullNameController.text,
                    )
                  : null),
          onChanged: (_) => setState(() => _nameTouched = true),
          controller: cubit.fullNameController,
          hintText: context.l10n.enterFullName,
        ),
        SizedBox(height: 16 * gap),
        CustomTextField(
          title: context.l10n.userName,
          isRequired: true,
          enabled: !state.isSaving,
          errorText:
              state.fieldErrors['username']?.firstOrNull ??
              (_usernameTouched
                  ? ProfileIdentityValidation.username(
                      cubit.usernameController.text,
                    )
                  : null),
          controller: cubit.usernameController,
          hintText: context.l10n.enterYourUsername,
          prefixIcon: const Icon(
            Icons.alternate_email_rounded,
            color: Colors.white54,
          ),
          suffixIcon: _usernameSuffix(),
          onChanged: (value) {
            setState(() => _usernameTouched = true);
            cubit.onUsernameChanged(value);
          },
        ),
        _buildUsernameStatus(),
        SizedBox(height: 16 * gap),
        FieldLabel(context.l10n.currentCity),
        const SizedBox(height: AppSizes.fieldLabelGap),
        _buildCityField(),
        SizedBox(height: AppSizes.authActionGap * gap),
        CustomButton(
          title: state.isSaving
              ? context.l10n.commonSavingDots
              : context.l10n.commonNext,
          onPressed: _canProceed ? cubit.saveBasicInfo : null,
        ),
        SizedBox(height: 24 * gap),
      ],
    );
  }

  Widget? _usernameSuffix() {
    switch (state.usernameStatus) {
      case UsernameStatus.idle:
        return null;
      case UsernameStatus.checking:
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      case UsernameStatus.available:
        return const Icon(
          Icons.check_circle_rounded,
          color: Colors.greenAccent,
          size: 22,
        );
      case UsernameStatus.taken:
      case UsernameStatus.invalid:
        return const Icon(
          Icons.cancel_rounded,
          color: Color(0xFFDB4A3D),
          size: 22,
        );
    }
  }

  Widget _buildUsernameStatus() {
    if (state.usernameStatus == UsernameStatus.idle) {
      return const SizedBox.shrink();
    }

    final (String text, Color color) = switch (state.usernameStatus) {
      UsernameStatus.checking => (
        context.l10n.checkingAvailability,
        Colors.white54,
      ),
      UsernameStatus.available => (
        context.l10n.usernameIsAvailable,
        Colors.greenAccent,
      ),
      UsernameStatus.taken => (
        context.l10n.usernameAlreadyTaken,
        const Color(0xFFDB4A3D),
      ),
      UsernameStatus.invalid => (
        state.usernameMessage.isNotEmpty
            ? state.usernameMessage
            : context.l10n.invalidUsername,
        const Color(0xFFDB4A3D),
      ),
      UsernameStatus.idle => ('', Colors.transparent),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!state.fieldErrors.containsKey('username'))
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, start: 4),
            child: Text(text, style: TextStyle(color: color, fontSize: 13)),
          ),
        if (state.usernameStatus == UsernameStatus.invalid &&
            !state.fieldErrors.containsKey('username') &&
            ProfileIdentityValidation.username(cubit.usernameController.text) ==
                null)
          TextButton(
            onPressed: state.isSaving
                ? null
                : () => cubit.onUsernameChanged(cubit.usernameController.text),
            child: Text(context.l10n.retryUsernameCheck),
          ),
      ],
    );
  }

  /// [scale] shrinks the whole picker (ring, badge, icon) on short phones.
  Widget _buildAvatarPicker(double scale) {
    if (_lastAvatarUrl != state.avatarUrl) {
      _lastAvatarUrl = state.avatarUrl;
      _avatarImageFailed = false;
    }
    // The picked photo shows at once and stays after a successful upload.
    final local = state.avatar?.bytes ?? state.avatarPreview;
    final ImageProvider? image = local != null
        ? MemoryImage(local)
        : state.avatarUrl != null && !_avatarImageFailed
        ? appNetworkImage(state.avatarUrl!)
        : null;
    final picker = DashedAvatarPicker(
      image: image,
      onTap: state.selectingAvatar || state.uploadingAvatar || state.isSaving
          ? null
          : cubit.pickAvatar,
      onImageError: (_, _) {
        if (mounted) setState(() => _avatarImageFailed = true);
      },
    );
    if (scale == 1) return picker;
    return SizedBox.square(
      dimension: DashedAvatarPicker.size * scale,
      child: FittedBox(child: picker),
    );
  }

  Widget _buildCityField() {
    final location =
        state.currentLocation ??
        context.read<CurrentUserCubit?>()?.state.profile?.currentLocation;
    return InkWell(
      onTap: state.isSaving ? null : _pickCity,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                location ?? context.l10n.selectCurrentCity,
                style: TextStyle(
                  color: location != null
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.4),
                  fontSize: 14,
                ),
              ),
            ),
            // A selected city shows X (clear) in place of the arrow.
            if (location != null)
              IconButton(
                tooltip: context.l10n.clearCurrentCity,
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 24,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.close, color: Colors.white54),
                onPressed: state.isSaving ? null : cubit.clearCity,
              )
            else
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white54,
              ),
          ],
        ),
      ),
    );
  }
}
