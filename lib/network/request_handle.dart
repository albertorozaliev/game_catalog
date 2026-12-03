import 'package:dio/dio.dart';

class RequestHandle {
  final CancelToken token = CancelToken();
  bool get isCancelled => token.isCancelled;
  void cancel() {
    if (!token.isCancelled) token.cancel('Устаревший запрос');
  }
}
