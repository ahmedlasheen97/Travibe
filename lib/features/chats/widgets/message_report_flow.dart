import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/widgets/report_reason_sheet.dart';
import '../data/chat_message_reports.dart';
import 'package:travibe/l10n/l10n.dart';

/// Message long-press → Report: pick a reason, send `POST /reports`, then
/// confirm. Returns true when the report was accepted.
Future<bool> reportMessageFlow(
  BuildContext context, {
  required String messageId,
  required ChatMessageReports repo,
}) async {
  final submission = await ReportReasonSheet.show(context);
  if (submission == null || !context.mounted) return false;
  return _sendReport(context, messageId, repo, submission);
}

Future<bool> _sendReport(
  BuildContext context,
  String messageId,
  ChatMessageReports repo,
  ReportSubmission submission,
) async {
  final toast = TravibeToast.of(context);
  try {
    await repo.reportMessage(
      messageId,
      submission.reason,
      description: submission.description,
    );
    toast.present(
      TravibeToastData.success(L10n.current.thanksWellReviewMessage),
    );
    return true;
  } on ApiError catch (error) {
    if (isAlreadyReported(error)) {
      toast.present(
        TravibeToastData.info(
          L10n.current.youveAlreadyReportedMessageWereReviewing,
        ),
      );
    } else if (error.statusCode == 404) {
      toast.present(
        TravibeToastData.error(L10n.current.messageNoLongerAvailable),
      );
    } else {
      toast.present(
        TravibeToastData.error(
          error.message,
          actionLabel: L10n.current.commonRetry,
          onAction: () {
            if (context.mounted) {
              _sendReport(context, messageId, repo, submission);
            }
          },
        ),
      );
    }
  } on ArgumentError {
    toast.present(
      TravibeToastData.error(L10n.current.messageCanNoLongerReported),
    );
  }
  return false;
}
