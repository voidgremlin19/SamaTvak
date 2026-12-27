import 'errors.dart';
import 'validation.dart';

const kPhraseMaxLineLength = 140;
const kPhraseMaxProductNameLength = 40;

const _phases = {'menstrual', 'follicular', 'ovulatory', 'luteal', 'unknown'};
const _confidences = {'high', 'medium', 'low'};
const _actions = {'use', 'pause', 'swap'};

class PhraseService {
  Map<String, Object?> generate(Map<String, dynamic> body) {
    _validateCycle(body['cycle']);
    _validateFlare(body['flare']);
    if (body.containsKey('phase')) _validatePhase(body['phase'], 'phase');

    final callsRaw = body['calls'];
    if (callsRaw is! List) {
      throw ApiException.badRequest(
        'calls must be an array.',
        code: 'validation_error',
      );
    }
    if (callsRaw.length > 24) {
      throw ApiException.badRequest(
        'calls must contain at most 24 items.',
        code: 'validation_error',
      );
    }

    final lines = <Map<String, Object?>>[];
    for (var i = 0; i < callsRaw.length; i++) {
      final item = requireObject(callsRaw[i], 'calls[$i]');
      final productId = _productId(item['productId'], 'calls[$i].productId');
      final rawName =
          requireString(item, 'productName', minLength: 1, maxLength: 120);
      final action = _action(item['action']);
      final reasonCode = _reasonCode(item['reasonCode']);
      final numbers = item['numbers'];
      if (numbers != null) {
        _validateNumbers(numbers, 'calls[$i].numbers');
      }
      final text =
          _limit(_template(action, reasonCode, sanitizeProductName(rawName)));
      lines.add({
        'productId': productId,
        'text': text,
        'action': action,
        'reasonCode': reasonCode,
      });
    }
    return {'source': 'fallback', 'lines': lines};
  }

  void _validateCycle(Object? raw) {
    if (raw == null) return;
    final cycle = requireObject(raw, 'cycle');
    if (cycle.containsKey('cycleDay')) {
      optionalInt(cycle, 'cycleDay', min: 0, max: 500);
    }
    if (cycle.containsKey('cycleLength')) {
      optionalInt(cycle, 'cycleLength', min: 1, max: 365);
    }
    if (cycle.containsKey('phase')) {
      _validatePhase(cycle['phase'], 'cycle.phase');
    }
    if (cycle.containsKey('confidence')) {
      _validateConfidence(cycle['confidence'], 'cycle.confidence');
    }
  }

  void _validateFlare(Object? raw) {
    if (raw == null) return;
    final flare = requireObject(raw, 'flare');
    if (flare.containsKey('inWindow')) optionalBool(flare, 'inWindow');
    if (flare.containsKey('warnToday')) optionalBool(flare, 'warnToday');
    if (flare.containsKey('flareOffset')) {
      optionalInt(flare, 'flareOffset', min: -10, max: 365);
    }
    if (flare.containsKey('confidence')) {
      _validateConfidence(flare['confidence'], 'flare.confidence');
    }
  }

  void _validatePhase(Object? value, String field) {
    if (value == null) return;
    if (value is! String || !_phases.contains(value.trim().toLowerCase())) {
      throw ApiException.badRequest(
        '$field must be one of: ${_phases.join(', ')}.',
        code: 'validation_error',
      );
    }
  }

  void _validateConfidence(Object? value, String field) {
    if (value == null) return;
    if (value is! String ||
        !_confidences.contains(value.trim().toLowerCase())) {
      throw ApiException.badRequest(
        '$field must be one of: ${_confidences.join(', ')}.',
        code: 'validation_error',
      );
    }
  }

  String _productId(Object? value, String field) {
    if (value is! String) {
      throw ApiException.badRequest('$field must be a string.',
          code: 'validation_error');
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw ApiException.badRequest(
        '$field must be 1..80 characters.',
        code: 'validation_error',
      );
    }
    if (!RegExp(r'^[A-Za-z0-9_.:-]+$').hasMatch(trimmed)) {
      throw ApiException.badRequest('$field has invalid characters.',
          code: 'validation_error');
    }
    return trimmed;
  }

  String _action(Object? value) {
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      final action = normalized == 'use_' ? 'use' : normalized;
      if (_actions.contains(action)) return action;
    }
    throw ApiException.badRequest(
      'calls.action must be one of: ${_actions.join(', ')}.',
      code: 'validation_error',
    );
  }

  String _reasonCode(Object? value) {
    if (value is! String) {
      throw ApiException.badRequest(
        'calls.reasonCode must be a string.',
        code: 'validation_error',
      );
    }
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty ||
        normalized.length > 64 ||
        !RegExp(r'^[a-z0-9_]+$').hasMatch(normalized)) {
      throw ApiException.badRequest(
        'calls.reasonCode has invalid characters.',
        code: 'validation_error',
      );
    }
    return normalized;
  }

  void _validateNumbers(Object? raw, String field) {
    final numbers = requireObject(raw, field);
    if (numbers.length > 50) {
      throw ApiException.badRequest(
        '$field must contain at most 50 keys.',
        code: 'validation_error',
      );
    }
    for (final entry in numbers.entries) {
      final value = entry.value;
      if (value == null || value is num || value is bool) continue;
      if (value is String && value.length <= 100) continue;
      throw ApiException.badRequest(
        '$field.${entry.key} must be a number, boolean, short string, or null.',
        code: 'validation_error',
      );
    }
  }

  String sanitizeProductName(String raw) {
    var value = raw.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ');
    value = value.replaceAll(RegExp(r'[<>"`\\]'), '');
    value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (value.length > kPhraseMaxProductNameLength) {
      value = value.substring(0, kPhraseMaxProductNameLength).trimRight();
    }
    return value.isEmpty ? 'This product' : value;
  }

  String _template(String action, String reasonCode, String name) {
    switch (reasonCode) {
      case 'high_redness':
        return '$name: pause tonight - redness is up in 2+ zones vs your baseline.';
      case 'high_redness_barrier':
        return '$name: keep barrier care steady - redness is up in 2+ zones vs your baseline.';
      case 'new_active_hold':
        return '$name: keep this as your only new active for now so the signal stays readable.';
      case 'one_change_guard':
        return '$name: pause tonight so only one new active is in play.';
      case 'period_redness':
        return '$name: pause tonight - period-day redness is above your baseline.';
      case 'period_barrier':
        return '$name: keep barrier care steady - period-day redness is above your baseline.';
      case 'flare_window_bha':
        return '$name: use tonight - shine is up and you are in your usual pre-flare window.';
      case 'flare_window_swap_gel':
        return '$name: swap for a lighter gel tonight - shine is up in your usual pre-flare window.';
      case 'follicular_allowed':
        return '$name: use if your skin feels calm - follicular phase and redness near your baseline.';
    }
    if (action == 'pause') {
      return '$name: pause tonight and keep the routine simple.';
    }
    if (action == 'swap') {
      return '$name: swap for a gentler option tonight.';
    }
    return '$name: no strong signal today; follow your normal routine.';
  }

  String _limit(String text) {
    if (text.length <= kPhraseMaxLineLength) return text;
    return '${text.substring(0, kPhraseMaxLineLength - 3)}...';
  }
}
