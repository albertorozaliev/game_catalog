class AppException implements Exception {
  final String message;
  const AppException(this.message);
  @override
  String toString() => message;
}

class ConfigurationException extends AppException {
  const ConfigurationException(super.message);
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class ServerException extends AppException {
  final int? statusCode;
  const ServerException(super.message, [this.statusCode]);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException() : super('Сессия истекла. Войдите снова.');
}

class ForbiddenException extends AppException {
  const ForbiddenException() : super('Доступ запрещён: недостаточно прав.');
}

class ValidationException extends AppException {
  final Map<String, List<String>> errors;
  const ValidationException(super.message, this.errors);
}

class ConflictException extends AppException {
  final int? relatedCount;
  const ConflictException(super.message, [this.relatedCount]);
}

class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

class RequestCancelledException extends AppException {
  const RequestCancelledException() : super('Запрос отменён');
}
