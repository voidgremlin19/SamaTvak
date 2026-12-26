class ApiException implements Exception {
  const ApiException(this.statusCode, this.code, this.message);

  final int statusCode;
  final String code;
  final String message;

  Map<String, Object?> toJson() => {
        'error': {'code': code, 'message': message},
      };

  static ApiException badRequest(String message,
          {String code = 'bad_request'}) =>
      ApiException(400, code, message);

  static ApiException unauthorized(
          [String message = 'Authentication required.']) =>
      ApiException(401, 'unauthorized', message);

  static ApiException notFound([String message = 'Resource not found.']) =>
      ApiException(404, 'not_found', message);

  static ApiException conflict(String message, {String code = 'conflict'}) =>
      ApiException(409, code, message);

  @override
  String toString() => 'ApiException($statusCode, $code, $message)';
}
