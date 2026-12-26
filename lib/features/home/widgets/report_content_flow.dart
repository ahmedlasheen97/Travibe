import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/widgets/report_reason_sheet.dart';
import 'package:travibe/l10n/l10n.dart';

/// Report for a story, comment or reel: pick a reason in the shared sheet, send it
/// with [send] (`POST /reports`), then confirm with the same toasts as posts
/// and messages. [noun] ("story", "comment" or "reel") selects the toast texts. Returns true when the report was accepted.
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
    toast.present(TravibeToastData.success(L10n.current.reportThanks(noun)));
    return true;
  } on ApiError catch (error) {
    if (isAlreadyReported(error)) {
      toast.present(
        TravibeToastData.info(L10n.current.reportAlreadySent(noun)),
      );
    } else if (error.statusCode == 404) {
      toast.present(
        TravibeToastData.error(L10n.current.reportTargetGone(noun)),
      );
    } else {
      toast.present(
        TravibeToastData.error(
          error.message,
          actionLabel: L10n.current.commonRetry,
          onAction: () {
            if (context.mounted) _sendReport(context, noun, send, submission);
          },
        ),
      );
    }
  } on ArgumentError {
    toast.present(
      TravibeToastData.error(L10n.current.reportTargetClosed(noun)),
    );
  }
  return false;
}
