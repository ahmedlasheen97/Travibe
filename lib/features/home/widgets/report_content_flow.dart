import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/widgets/report_reason_sheet.dart';

/// Report for a story or comment: pick a reason in the shared sheet, send it
/// with [send] (`POST /reports`), then confirm with the same toasts as posts
/// and messages. [noun] names the target in the toasts ("story",
/// "comment"). Returns true when the report was accepted.
Future<bool> reportContentFlow(
  BuildContext context, {
  required String noun,
  required Future<void> Function(ReportSubmission submission) send,
}) async {
  final submission = await ReportReasonSheet.show(context);
  if (submission == null || !context.mounted) return false;
  return _sendReport(context, noun, send, submission);
}

Future<bool> _sendReport(
  BuildContext context,
  String noun,
  Future<void> Function(ReportSubmission submission) send,
  ReportSubmission submission,
) async {
  final toast = TravibeToast.of(context);
  try {
    await send(submission);
    toast.present(TravibeToastData.success("Thanks, we'll review this $noun"));
    return true;
  } on ApiError catch (error) {
    if (isAlreadyReported(error)) {
      toast.present(
        TravibeToastData.info(
          "You've already reported this $noun. We're reviewing it.",
        ),
      );
    } else if (error.statusCode == 404) {
      toast.present(
        TravibeToastData.error('This $noun is no longer available.'),
      );
    } else {
      toast.present(
        TravibeToastData.error(
          error.message,
          actionLabel: 'Retry',
          onAction: () {
            if (context.mounted) _sendReport(context, noun, send, submission);
          },
        ),
      );
    }
  } on ArgumentError {
    toast.present(
      TravibeToastData.error('This $noun can no longer be reported.'),
    );
  }
  return false;
}
