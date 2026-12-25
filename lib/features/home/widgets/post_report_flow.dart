import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/cubit/hidden_posts_cubit.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/home/widgets/report_reason_sheet.dart';
import 'package:travibe/l10n/l10n.dart';

/// Post ⋮ → Report: pick a reason, send `POST /reports`, then confirm.
/// Returns true when the report was accepted.
Future<bool> reportPostFlow(
  BuildContext context, {
  required String postId,
  required PostsRepo repo,
}) async {
  final submission = await ReportReasonSheet.show(context);
  if (submission == null || !context.mounted) return false;
  return _sendReport(context, postId, repo, submission);
}

Future<bool> _sendReport(
  BuildContext context,
  String postId,
  PostsRepo repo,
  ReportSubmission submission,
) async {
  final toast = TravibeToast.of(context);
  try {
    await repo.reportPost(
      postId,
      submission.reason,
      description: submission.description,
    );
    toast.present(TravibeToastData.info(L10n.current.thanksWellReviewPost));
    return true;
  } on ApiError catch (error) {
    if (isAlreadyReported(error)) {
      toast.present(
        TravibeToastData.info(
          L10n.current.youveAlreadyReportedPostWereReviewing,
        ),
      );
    } else {
      toast.present(
        TravibeToastData.error(
          error.message,
          actionLabel: L10n.current.commonRetry,
          onAction: () {
            if (context.mounted) _sendReport(context, postId, repo, submission);
          },
        ),
      );
    }
  } on ArgumentError {
    toast.present(TravibeToastData.error(L10n.current.postCanNoLongerReported));
  }
  return false;
}

/// Post ⋮ → Not interested. There is no dedicated endpoint yet, so this
/// hides the post (`POST /posts/{post}/hide`) with its own wording.
Future<bool> notInterestedFlow(
  BuildContext context, {
  required String postId,
  required HiddenPostsCubit hidden,
}) async {
  final toast = TravibeToast.of(context);
  final error = await hidden.setHidden(postId, true);
  if (error != null) {
    toast.present(TravibeToastData.error(error.message));
    return false;
  }
  if (!hidden.state.hidden.contains(postId)) return false;
  toast.present(
    TravibeToastData.info(
      L10n.current.gotWellShowFewerPostsLike,
      actionLabel: L10n.current.commonUndo,
      onAction: () async {
        // Unhide restores the post at its original position.
        final error = await hidden.setHidden(postId, false);
        if (error != null) toast.present(TravibeToastData.error(error.message));
      },
    ),
  );
  return true;
}
