import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/l10n/l10n.dart';

/// Maps follow / follow-request failures to user-facing messages.
///
/// [following] is the attempted direction: true for follow, false for
/// unfollow or cancelling a request, null for follow-request accept/decline.
ApiError followError(Object error, {bool? following}) {
  if (error is! ApiError) {
    return ApiError(message: L10n.current.unableUpdateFollowStatusTryAgain);
  }
  final message = error.message.toLowerCase();
  final status = error.statusCode;
  String? mapped;
  if (message.contains('block')) {
    mapped = following == true
        ? L10n.current.cantFollowAccount
        : L10n.current.userUnavailable;
  } else if (status == 409) {
    mapped = switch (following) {
      true => L10n.current.alreadyFollowOrRequestedAccount,
      false => L10n.current.followRequestAlreadyHandled,
      null => L10n.current.requestAlreadyHandled,
    };
  }
  if (mapped == null) return error;
  return ApiError(
    message: mapped,
    statusCode: status,
    fieldErrors: error.fieldErrors,
  );
}
