import 'package:dio/dio.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_exceptions.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/l10n/l10n.dart';

/// `POST /reports` reasons (`ReportReason` schema in docs/openapi.json).
enum ReportReason {
  spamOrScam('spam_or_scam'),
  harassment('harassment'),
  inappropriateContent('inappropriate_content'),
  somethingElse('something_else');

  final String apiValue;
  const ReportReason(this.apiValue);

  String get label => switch (this) {
    spamOrScam => L10n.current.spamOrScam,
    harassment => L10n.current.harassment,
    inappropriateContent => L10n.current.inappropriateContent,
    somethingElse => L10n.current.somethingElse,
  };
}

/// What the report sheet returns. [description] is only set for
/// [ReportReason.somethingElse] and is trimmed; null when empty.
class ReportSubmission {
  const ReportSubmission(this.reason, [this.description]);
  final ReportReason reason;
  final String? description;
}

/// `description` limit from `StoreReportRequest`.
const reportDescriptionMaxLength = 1000;

/// The API answers a second pending report on the same target with a plain
/// `422`; the only signal is the message wording.
bool isAlreadyReported(ApiError error) {
  if (error.statusCode != 422) return false;
  final text = [
    error.message,
    for (final messages in error.fieldErrors.values) ...messages,
  ].join(' ').toLowerCase();
  return text.contains('already') || text.contains('pending');
}

/// `POST /reports` for any target [type] (`post`, `comment`, `user`, `story`,
/// `message`). Trims and caps [description]; throws [ApiError] on failure or
/// when the response doesn't confirm the report.
Future<void> submitReport(
  ApiService api, {
  required String type,
  required int id,
  required ReportReason reason,
  String? description,
}) async {
  final note = description?.trim() ?? '';
  try {
    final response = await api.post('reports', {
      'type': type,
      'id': id,
      'reason': reason.apiValue,
      if (note.isNotEmpty)
        'description': note.length > reportDescriptionMaxLength
            ? note.substring(0, reportDescriptionMaxLength)
            : note,
    });
    if (response is! Map || response['data'] is! Map) {
      throw ApiError(message: L10n.current.unableConfirmReportRetry);
    }
  } on ApiError {
    rethrow;
  } on DioException catch (e) {
    throw ApiExceptions.handleError(e);
  } catch (_) {
    throw ApiError(message: L10n.current.unableSendReportTryAgain);
  }
}
