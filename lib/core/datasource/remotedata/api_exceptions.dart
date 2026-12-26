import 'package:dio/dio.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/l10n/l10n.dart';

class ApiExceptions {
  static ApiError handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.cancel:
        return ApiError(message: L10n.current.requestCancelledTryAgain);

      case DioExceptionType.connectionTimeout:
        return ApiError(
          message: L10n.current.connectionTimedOutTryAgain,
          isConnectionError: true,
          isTimeout: true,
        );

      case DioExceptionType.sendTimeout:
        return ApiError(
          message: L10n.current.connectionTimedOutTryAgain,
          isTimeout: true,
        );

      case DioExceptionType.receiveTimeout:
        return ApiError(
          message: L10n.current.serverTookTooLongRespondTry,
          isTimeout: true,
        );

      case DioExceptionType.transformTimeout:
        return ApiError(message: ApiError.fallbackMessage);

      case DioExceptionType.badResponse:
        return _handleBadResponse(error);

      case DioExceptionType.connectionError:
        return ApiError(
          message: L10n.current.noInternetConnectionCheckConnectionRetry,
          isConnectionError: true,
        );

      case DioExceptionType.badCertificate:
        return ApiError(message: L10n.current.unableConnectSecurelyTryAgain);

      case DioExceptionType.unknown:
        return ApiError(message: ApiError.fallbackMessage);
    }
  }

  static ApiError _handleBadResponse(DioException error) {
    final response = error.response;

    if (response == null) {
      return ApiError(message: ApiError.fallbackMessage);
    }

    final data = response.data;

    // Make sure response is a Map before accessing ['message']
    if (data is Map<String, dynamic>) {
      final message = data['message']?.toString();

      // 422 Validation Error
      if (response.statusCode == 422) {
        final errors = data['errors'];

        final fields = <String, List<String>>{};
        if (errors is Map) {
          for (final entry in errors.entries) {
            final value = entry.value;
            if (value is List && value.isNotEmpty) {
              fields[entry.key.toString()] = List.unmodifiable(
                value.map((e) => e.toString()),
              );
            }
          }
        }
        return ApiError(
          message: fields.isNotEmpty
              ? fields.values.first.first
              : _nonEmpty(message) ?? ApiError.fallbackMessage,
          statusCode: response.statusCode,
          fieldErrors: Map.unmodifiable(fields),
        );
      }

      // 403
      if (response.statusCode == 403) {
        return ApiError(
          message: _nonEmpty(message) ?? ApiError.fallbackMessage,
          statusCode: response.statusCode,
        );
      }

      // Other errors
      return ApiError(
        message: _nonEmpty(message) ?? ApiError.fallbackMessage,
        statusCode: response.statusCode,
        retryAfter: _retryAfter(response),
      );
    }

    // If API returned a String instead of JSON
    if (data is String && data.isNotEmpty) {
      // Raw bodies (HTML error pages, stack traces) are not user-facing.
      return ApiError(
        message: ApiError.fallbackMessage,
        statusCode: response.statusCode,
      );
    }

    return ApiError(
      message: ApiError.fallbackMessage,
      statusCode: response.statusCode,
    );
  }

  static Duration? _retryAfter(Response<dynamic> response) {
    if (response.statusCode != 429) return null;
    final seconds = int.tryParse(response.headers.value('retry-after') ?? '');
    return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
  }

  static String? _nonEmpty(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
