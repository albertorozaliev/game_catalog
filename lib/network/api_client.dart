import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'app_exception.dart';
import 'request_handle.dart';

class ApiClient {
  static bool _publicAuthPath(String path) =>
      path.endsWith('/auth-with-password') || path.endsWith('/auth-refresh');
  static const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String resolveBaseUrl(String value) =>
      (value == 'same-origin' ? Uri.base.origin : value).replaceAll(
        RegExp(r'/$'),
        '',
      );
  final Dio dio;
  final String baseUrl;
  final Future<void> Function(Duration) wait;
  String? Function()? accessToken;
  String? Function()? currentUserId;
  Future<String?> Function()? refreshAccessToken;
  void Function()? onSessionExpired;
  Future<String?>? _refreshing;
  ApiClient({
    Dio? client,
    String? baseUrl,
    Future<void> Function(Duration)? wait,
  }) : baseUrl = resolveBaseUrl(baseUrl ?? configuredBaseUrl),
       wait = wait ?? Future<void>.delayed,
       dio =
           client ??
           Dio(
             BaseOptions(
               baseUrl: resolveBaseUrl(baseUrl ?? configuredBaseUrl),
               connectTimeout: const Duration(seconds: 5),
               receiveTimeout: const Duration(seconds: 8),
               sendTimeout: const Duration(seconds: 8),
               headers: {
                 'Accept': 'application/json',
                 'Content-Type': 'application/json',
               },
             ),
           ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.extra['_authRetry'] != true &&
              !options.path.endsWith('/auth-with-password') &&
              accessToken?.call() != null) {
            options.headers['Authorization'] = 'Bearer ${accessToken!()}';
          }
          options.extra['_startedAt'] = DateTime.now().millisecondsSinceEpoch;
          if (kDebugMode) {
            final safe = <String, String>{};
            for (final entry in options.queryParameters.entries) {
              safe[entry.key] =
                  ['search', 'email', 'username'].contains(entry.key)
                  ? '<скрыто>'
                  : '${entry.value}';
            }
            final uri = options.uri.replace(queryParameters: safe);
            debugPrint('[API] ${options.method} $uri params=$safe');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            final started = response.requestOptions.extra['_startedAt'] as int?;
            final elapsed = started == null
                ? 0
                : DateTime.now().millisecondsSinceEpoch - started;
            debugPrint(
              '[API] ${response.statusCode} ${response.requestOptions.method} '
              '${response.requestOptions.uri.path} $elapsedмс',
            );
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          if (error.response?.statusCode == 401 &&
              !_publicAuthPath(request.path) &&
              request.extra['_authRetry'] != true) {
            try {
              final future = _refreshing ??= refreshAccessToken?.call();
              final fresh = await future;
              _refreshing = null;
              if (fresh != null) {
                final retry = request.copyWith(
                  headers: {
                    ...request.headers,
                    'Authorization': 'Bearer $fresh',
                  },
                  extra: {...request.extra, '_authRetry': true},
                );
                handler.resolve(await dio.fetch<dynamic>(retry));
                return;
              }
            } on NetworkException catch (failure) {
              _refreshing = null;
              handler.next(error.copyWith(error: failure));
              return;
            } catch (_) {
              _refreshing = null;
            }
            onSessionExpired?.call();
            handler.next(error.copyWith(error: const UnauthorizedException()));
            return;
          }
          if (error.response?.statusCode == 401 &&
              request.extra['_authRetry'] == true) {
            onSessionExpired?.call();
            handler.next(error.copyWith(error: const UnauthorizedException()));
            return;
          }
          final attempt = request.extra['_retry'] as int? ?? 0;
          final cancelled =
              error.type == DioExceptionType.cancel ||
              error.requestOptions.cancelToken?.isCancelled == true;
          final transient =
              [
                DioExceptionType.connectionError,
                DioExceptionType.connectionTimeout,
                DioExceptionType.receiveTimeout,
                DioExceptionType.sendTimeout,
              ].contains(error.type) ||
              [502, 503, 504].contains(error.response?.statusCode);
          if (kDebugMode) {
            debugPrint(
              '[API] Ошибка ${request.method} ${request.uri.path}: '
              '${error.response?.statusCode ?? error.type.name}',
            );
          }
          if (request.method.toUpperCase() == 'GET' &&
              transient &&
              !cancelled &&
              attempt < 3) {
            await this.wait(Duration(milliseconds: 500 << attempt));
            if (request.cancelToken?.isCancelled == true) {
              handler.next(
                error.copyWith(error: const RequestCancelledException()),
              );
              return;
            }
            try {
              final retry = request.copyWith(
                extra: {...request.extra, '_retry': attempt + 1},
              );
              final response = await dio.fetch<dynamic>(retry);
              handler.resolve(response);
            } on DioException catch (next) {
              handler.next(next);
            }
            return;
          }
          handler.next(
            error.copyWith(
              error: cancelled
                  ? const RequestCancelledException()
                  : _map(error),
            ),
          );
        },
      ),
    );
  }

  AppException _map(DioException error) {
    final existing = error.error;
    if (existing is AppException) return existing;
    final status = error.response?.statusCode;
    final data = error.response?.data;
    final body = data is Map ? data : const <String, dynamic>{};
    final message = body['message'] is String ? body['message'] as String : '';
    if (error.type == DioExceptionType.cancel) {
      return const RequestCancelledException();
    }
    if (status == 422 || status == 400) {
      final fields = <String, List<String>>{};
      final source = body['data'] ?? body['errors'];
      if (source is Map) {
        for (final entry in source.entries) {
          fields[entry.key.toString()] = entry.value is Map
              ? ['${entry.value['message'] ?? 'Некорректное значение'}']
              : entry.value is List
              ? (entry.value as List).map((item) => '$item').toList()
              : ['${entry.value}'];
        }
      }
      return ValidationException(
        message.isEmpty ? 'Ошибка валидации' : message,
        fields,
      );
    }
    if (status == 409) {
      return ConflictException(
        message.isEmpty ? 'Конфликт данных' : message,
        body['relatedCount'] is num
            ? (body['relatedCount'] as num).toInt()
            : null,
      );
    }
    if (status == 404) {
      return NotFoundException(message.isEmpty ? 'Запись не найдена' : message);
    }
    if (status == 401) return const UnauthorizedException();
    if (status == 403) return const ForbiddenException();
    if (status != null && status >= 500) {
      return ServerException(
        message.isEmpty ? 'Ошибка сервера' : message,
        status,
      );
    }
    if ([
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.unknown,
    ].contains(error.type)) {
      return const NetworkException(
        'Нет связи с сервером. Проверьте подключение и нажмите «Повторить».',
      );
    }
    return ServerException(
      message.isEmpty ? 'Ошибка запроса' : message,
      status,
    );
  }

  Future<Response<dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? data,
    RequestHandle? handle,
  }) async {
    if (baseUrl.isEmpty) {
      throw const ConfigurationException(
        'Сервер приложения не настроен. Обратитесь к администратору.',
      );
    }
    try {
      return await dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        cancelToken: handle?.token,
        options: Options(method: method),
      );
    } on DioException catch (error) {
      throw error.error is AppException
          ? error.error as AppException
          : _map(error);
    }
  }
}
