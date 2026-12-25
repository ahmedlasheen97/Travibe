import 'package:dio/dio.dart';
import 'package:travibe/core/constants/api_constants.dart';
import 'buddies_diagnostics.dart';
import 'request_log.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/localdata/secure_storage_manager.dart';
import 'package:travibe/l10n/l10n.dart';

class DioClient {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );
  DioClient() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Device-token operations carry a captured principal, including stale
          // logout cleanup. Never replace its Authorization with another user.
          if (options.extra['capturedDeviceTokenCredentials'] == true &&
              RegExp(
                r'^device-tokens(?:/[1-9][0-9]*)?$',
              ).hasMatch(options.path) &&
              options.headers['Authorization'] is String) {
            RequestLog.apiRequest(options.method, options.path);
            return handler.next(options);
          }
          final expectedSession = options.extra['sessionRevision'];
          final token = SecureStorageManager().accessToken;
          if (expectedSession != null &&
              expectedSession != PreferencesManager().sessionRevision) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                message: L10n.current.accountSessionChanged,
              ),
            );
          }
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          RequestLog.apiRequest(options.method, options.path);
          return handler.next(options);
        },
        onResponse: (response, handler) {
          if (response.requestOptions.extra['sensitiveAccountDeletion'] ==
              true) {
            response.requestOptions.queryParameters.clear();
            final body = response.requestOptions.data;
            if (body is Map) body.clear();
          }
          logBuddiesResponse(response);
          // Handle successful responses here
          return handler.next(response);
        },
        onError: (DioException error, handler) {
          if (error.requestOptions.extra['sensitiveAccountDeletion'] == true) {
            error.requestOptions.queryParameters.clear();
            final body = error.requestOptions.data;
            if (body is Map) body.clear();
          }
          logBuddiesResponse(error.response, request: error.requestOptions);
          // Handle errors here
          return handler.next(error);
        },
      ),
    );
  }
  Dio get dio => _dio;
}
