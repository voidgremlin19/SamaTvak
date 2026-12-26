import 'errors.dart';

String formatDateOnly(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime parseDateOnly(Object? value, String field) {
  if (value is! String) {
    throw ApiException.badRequest('$field must be a date in YYYY-MM-DD format.',
        code: 'validation_error');
  }
  final trimmed = value.trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
  if (match == null) {
    throw ApiException.badRequest('$field must be a date in YYYY-MM-DD format.',
        code: 'validation_error');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final parsed = DateTime(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    throw ApiException.badRequest('$field is not a valid calendar date.',
        code: 'validation_error');
  }
  return parsed;
}

DateTime? optionalDateOnly(Map<String, dynamic> body, String field) {
  if (!body.containsKey(field) || body[field] == null) return null;
  return parseDateOnly(body[field], field);
}

Map<String, dynamic> requireObject(Object? value, String field) {
  if (value is! Map) {
    throw ApiException.badRequest('$field must be an object.',
        code: 'validation_error');
  }
  try {
    return Map<String, dynamic>.from(value);
  } catch (_) {
    throw ApiException.badRequest('$field must be an object with string keys.',
        code: 'validation_error');
  }
}

Map<String, dynamic> requireObjectField(
    Map<String, dynamic> body, String field) {
  if (!body.containsKey(field)) {
    throw ApiException.badRequest('$field is required.',
        code: 'validation_error');
  }
  return requireObject(body[field], field);
}

String requireString(
  Map<String, dynamic> body,
  String field, {
  int? minLength,
  int? maxLength,
  bool trim = true,
}) {
  final value = body[field];
  if (value is! String) {
    throw ApiException.badRequest('$field must be a string.',
        code: 'validation_error');
  }
  final result = trim ? value.trim() : value;
  if (minLength != null && result.length < minLength) {
    throw ApiException.badRequest(
        '$field must be at least $minLength characters.',
        code: 'validation_error');
  }
  if (maxLength != null && result.length > maxLength) {
    throw ApiException.badRequest(
        '$field must be at most $maxLength characters.',
        code: 'validation_error');
  }
  return result;
}

String? optionalString(
  Map<String, dynamic> body,
  String field, {
  int? minLength,
  int? maxLength,
  bool trim = true,
}) {
  if (!body.containsKey(field) || body[field] == null) return null;
  return requireString(body, field,
      minLength: minLength, maxLength: maxLength, trim: trim);
}

bool requireBool(Map<String, dynamic> body, String field) {
  final value = body[field];
  if (value is! bool) {
    throw ApiException.badRequest('$field must be a boolean.',
        code: 'validation_error');
  }
  return value;
}

bool? optionalBool(Map<String, dynamic> body, String field) {
  if (!body.containsKey(field) || body[field] == null) return null;
  return requireBool(body, field);
}

int requireInt(
  Map<String, dynamic> body,
  String field, {
  int? min,
  int? max,
}) {
  final value = body[field];
  if (value is! num || value != value.roundToDouble()) {
    throw ApiException.badRequest('$field must be an integer.',
        code: 'validation_error');
  }
  final result = value.toInt();
  if (min != null && result < min) {
    throw ApiException.badRequest('$field must be at least $min.',
        code: 'validation_error');
  }
  if (max != null && result > max) {
    throw ApiException.badRequest('$field must be at most $max.',
        code: 'validation_error');
  }
  return result;
}

int? optionalInt(
  Map<String, dynamic> body,
  String field, {
  int? min,
  int? max,
}) {
  if (!body.containsKey(field) || body[field] == null) return null;
  return requireInt(body, field, min: min, max: max);
}

double requireDouble(
  Map<String, dynamic> body,
  String field, {
  double? min,
  double? max,
}) {
  final value = body[field];
  if (value is! num) {
    throw ApiException.badRequest('$field must be a number.',
        code: 'validation_error');
  }
  final result = value.toDouble();
  if (result.isNaN || result.isInfinite) {
    throw ApiException.badRequest('$field must be a finite number.',
        code: 'validation_error');
  }
  if (min != null && result < min) {
    throw ApiException.badRequest('$field must be at least $min.',
        code: 'validation_error');
  }
  if (max != null && result > max) {
    throw ApiException.badRequest('$field must be at most $max.',
        code: 'validation_error');
  }
  return result;
}

double? optionalDouble(
  Map<String, dynamic> body,
  String field, {
  double? min,
  double? max,
}) {
  if (!body.containsKey(field) || body[field] == null) return null;
  return requireDouble(body, field, min: min, max: max);
}

List<dynamic> requireList(Object? value, String field, {int? maxLength}) {
  if (value is! List) {
    throw ApiException.badRequest('$field must be an array.',
        code: 'validation_error');
  }
  if (maxLength != null && value.length > maxLength) {
    throw ApiException.badRequest(
        '$field must contain at most $maxLength items.',
        code: 'validation_error');
  }
  return value;
}

String normalizeEmail(String email) => email.trim().toLowerCase();

String validateEmail(Object? value) {
  if (value is! String) {
    throw ApiException.badRequest('email must be a string.',
        code: 'validation_error');
  }
  final normalized = normalizeEmail(value);
  final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (normalized.length > 254 || !pattern.hasMatch(normalized)) {
    throw ApiException.badRequest('email must be a valid email address.',
        code: 'validation_error');
  }
  return normalized;
}

String validatePassword(Object? value) {
  if (value is! String) {
    throw ApiException.badRequest('password must be a string.',
        code: 'validation_error');
  }
  if (value.length < 8) {
    throw ApiException.badRequest('password must be at least 8 characters.',
        code: 'validation_error');
  }
  if (value.length > 128) {
    throw ApiException.badRequest('password must be at most 128 characters.',
        code: 'validation_error');
  }
  return value;
}

String normalizeSkinType(Object? value, {String? fallback}) {
  if (value == null && fallback != null) return fallback;
  if (value is! String) {
    throw ApiException.badRequest(
        'skinType must be one of Oily, Dry, Combination, Sensitive.',
        code: 'validation_error');
  }
  final lower = value.trim().toLowerCase();
  const mapping = {
    'oily': 'Oily',
    'dry': 'Dry',
    'combination': 'Combination',
    'sensitive': 'Sensitive',
  };
  final normalized = mapping[lower];
  if (normalized == null) {
    throw ApiException.badRequest(
        'skinType must be one of Oily, Dry, Combination, Sensitive.',
        code: 'validation_error');
  }
  return normalized;
}

const kProductClasses = {
  'cleanser',
  'bha',
  'aha',
  'scrub',
  'retinoid',
  'moisturizer',
  'heavy_moisturizer',
  'barrier_moisturizer',
  'ceramide',
  'sunscreen',
  'vitamin_c',
  'spot_treatment',
  'other',
};

String validateProductClass(Object? value) {
  if (value is! String) {
    throw ApiException.badRequest('productClass must be a string.',
        code: 'validation_error');
  }
  final normalized = value.trim().toLowerCase();
  if (!kProductClasses.contains(normalized)) {
    throw ApiException.badRequest(
      'productClass must be one of: ${kProductClasses.join(', ')}.',
      code: 'validation_error',
    );
  }
  return normalized;
}

const kLogKinds = {'new_product', 'stress', 'nothing'};

String validateLogKind(Object? value) {
  if (value is! String) {
    throw ApiException.badRequest(
        'kind must be one of: ${kLogKinds.join(', ')}.',
        code: 'validation_error');
  }
  final normalized = value.trim().toLowerCase();
  if (!kLogKinds.contains(normalized)) {
    throw ApiException.badRequest(
        'kind must be one of: ${kLogKinds.join(', ')}.',
        code: 'validation_error');
  }
  return normalized;
}

int validateCycleLength(int value) {
  if (value < 15 || value > 60) {
    throw ApiException.badRequest('cycleLength must be between 15 and 60 days.',
        code: 'validation_error');
  }
  return value;
}

int validatePeriodLength(int value) {
  if (value < 1 || value > 15) {
    throw ApiException.badRequest('periodLength must be between 1 and 15 days.',
        code: 'validation_error');
  }
  return value;
}

const kBreakoutWeeks = {'before_period', 'during', 'ovulation', 'none'};

String validateBreakoutWeek(Object? value, {String fallback = 'none'}) {
  if (value == null) return fallback;
  if (value is! String) {
    throw ApiException.badRequest(
      'breakoutWeek must be one of: ${kBreakoutWeeks.join(', ')}.',
      code: 'validation_error',
    );
  }
  final normalized = value.trim().toLowerCase();
  if (!kBreakoutWeeks.contains(normalized)) {
    throw ApiException.badRequest(
      'breakoutWeek must be one of: ${kBreakoutWeeks.join(', ')}.',
      code: 'validation_error',
    );
  }
  return normalized;
}

const kCycleSources = {'user', 'seed'};

String validateCycleSource(Object? value, {String fallback = 'user'}) {
  if (value == null) return fallback;
  if (value is! String) {
    throw ApiException.badRequest(
      'source must be one of: ${kCycleSources.join(', ')}.',
      code: 'validation_error',
    );
  }
  final normalized = value.trim().toLowerCase();
  if (!kCycleSources.contains(normalized)) {
    throw ApiException.badRequest(
      'source must be one of: ${kCycleSources.join(', ')}.',
      code: 'validation_error',
    );
  }
  return normalized;
}
