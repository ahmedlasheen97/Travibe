import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/device/device_report_info.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/create_post/data/post_image.dart';
import 'package:travibe/features/create_post/data/post_image_picker.dart';
import 'package:travibe/features/profile/cubit/report_problem_cubit.dart';
import 'package:travibe/features/profile/data/support_repo.dart';
import 'package:travibe/features/profile/widgets/settings_form.dart';
import 'package:travibe/core/permissions/app_permission.dart';
import 'package:travibe/core/permissions/permission_flow.dart';
import 'package:travibe/l10n/l10n.dart';

class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({super.key, this.repo, this.picker, this.device});

  final SupportRepo? repo;
  final PostImagePicker? picker;
  final DeviceReportInfoSource? device;

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  final _description = TextEditingController();
  late final _cubit = ReportProblemCubit(
    repo: widget.repo,
    device: widget.device,
  );
  late final _picker = widget.picker ?? PostImagePicker();
  final _screenshots = <PostImage>[];
  bool _picking = false;

  bool get _canSubmit =>
      _description.text.trim().length >= SupportRepo.minDescription;

  @override
  void initState() {
    super.initState();
    _description.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _description.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _addScreenshots() async {
    final remaining = SupportRepo.maxScreenshots - _screenshots.length;
    if (_picking || remaining < 1) return;
    _picking = true;
    final toast = TravibeToast.of(context);
    try {
      final pick = await _picker.pickGallery(limit: remaining);
      if (!mounted) return;
      final added = pick.images.take(remaining).toList();
      setState(() => _screenshots.addAll(added));
      if (pick.rejected > 0 || pick.images.length > added.length) {
        toast.present(
          TravibeToastData.error(
            pick.rejected > 0
                ? context.l10n.somePhotosWereSkippedUseJpeg2
                : context.l10n.canAddUpScreenshots(SupportRepo.maxScreenshots),
          ),
        );
      }
    } on PostImagePermissionDenied {
      if (mounted) {
        await PermissionFlow.showSettings(context, AppPermission.photos);
      }
    } catch (_) {
      toast.present(TravibeToastData.error(context.l10n.unableOpenPhotos));
    } finally {
      _picking = false;
    }
  }

  void _submit() {
    if (!mounted || !_canSubmit) return;
    FocusScope.of(context).unfocus();
    _cubit.submit(
      description: _description.text,
      screenshots: List.of(_screenshots),
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ReportProblemCubit, ReportProblemState>(
        bloc: _cubit,
        listener: (context, state) {
          if (state.sent) {
            final toast = TravibeToast.of(context);
            Navigator.of(context).pop();
            toast.present(
              TravibeToastData.success(context.l10n.thanksWeReceivedReport),
            );
          } else if (state.error case final message?) {
            TravibeToast.show(
              context,
              TravibeToastData.error(
                message,
                actionLabel: context.l10n.commonRetry,
                onAction: _submit,
              ),
            );
          }
        },
        builder: (context, state) {
          final busy = state.submitting || state.sent;
          return SettingsFormScaffold(
            title: context.l10n.reportAProblem,
            busy: busy,
            button: SettingsActionButton(
              key: const ValueKey('submit-report'),
              label: context.l10n.submitReport,
              loading: busy,
              loadingLabel: context.l10n.sendingReport,
              onPressed: _canSubmit ? _submit : null,
            ),
            children: [
              CustomTextField(
                fieldKey: const ValueKey('problem-description'),
                title: context.l10n.problem,
                isRequired: true,
                controller: _description,
                hintText: context.l10n.describeYourProblem,
                maxLength: SupportRepo.maxDescription,
                reservePrefixSpace: false,
                minLines: AppSizes.fieldMultilineMinLines,
                maxLines: AppSizes.fieldMultilineMaxLines,
                textCapitalization: TextCapitalization.sentences,
                enabled: !busy,
              ),
              SizedBox(height: AppSizes.h24),
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppSizes.sp16,
                  ),
                  children: [
                    TextSpan(text: context.l10n.addScreenshotLead),
                    TextSpan(
                      text: '(optional)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .55),
                        fontSize: AppSizes.sp14,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppSizes.h12),
              Wrap(
                spacing: AppSizes.adaptiveWidth(12),
                runSpacing: AppSizes.adaptiveHeight(12),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final shot in _screenshots)
                    _Thumbnail(
                      key: ValueKey('screenshot-${shot.localId}'),
                      image: shot,
                      onRemove: busy
                          ? null
                          : () => setState(() => _screenshots.remove(shot)),
                    ),
                  if (_screenshots.length < SupportRepo.maxScreenshots)
                    IconButton(
                      key: const ValueKey('add-screenshot'),
                      tooltip: context.l10n.addScreenshot,
                      onPressed: busy ? null : _addScreenshots,
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(44),
                      ),
                      icon: SvgPicture.asset(
                        'assets/images/icons/gallery-add.svg',
                        width: 28,
                        height: 28,
                        colorFilter: const ColorFilter.mode(
                          Colors.white70,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      );
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({super.key, required this.image, required this.onRemove});
  final PostImage image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final size = AppSizes.adaptiveRadius(72);
    return SizedBox.square(
      dimension: size + 8,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            bottom: 0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.adaptiveRadius(12)),
              child: Image.memory(
                image.bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: Semantics(
              button: true,
              label: context.l10n.removeScreenshot,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRemove,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
