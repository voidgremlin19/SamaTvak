import 'package:sqlite3/sqlite3.dart';

import 'config.dart';
import 'database.dart';
import 'errors.dart';
import 'models.dart';
import 'product_service.dart';
import 'security.dart';
import 'store.dart';
import 'validation.dart';

class AuthSession {
  const AuthSession({
    required this.user,
    required this.token,
    required this.expiresIn,
  });

  final User user;
  final String token;
  final int expiresIn;

  Map<String, Object?> toJson() => {
        'token': token,
        'tokenType': 'Bearer',
        'expiresIn': expiresIn,
        'user': user.toJson(),
      };
}

class AuthService {
  AuthService({
    required this.store,
    required this.config,
    required this.passwordHasher,
    required this.jwt,
  });

  final Store store;
  final AppConfig config;
  final PasswordHasher passwordHasher;
  final JwtService jwt;

  AuthSession register(Map<String, dynamic> body) {
    final email = validateEmail(body['email']);
    final password = validatePassword(body['password']);
    final name = optionalString(body, 'name', minLength: 1, maxLength: 80) ??
        'Skin friend';
    final skinType =
        normalizeSkinType(body['skinType'], fallback: 'Combination');
    final cycleLength =
        validateCycleLength(optionalInt(body, 'cycleLength') ?? 28);
    final periodLength =
        validatePeriodLength(optionalInt(body, 'periodLength') ?? 5);
    final hormonal = optionalBool(body, 'hormonalContraception') ?? false;
    final breakoutWeek = validateBreakoutWeek(
      body.containsKey('breakoutWeek')
          ? body['breakoutWeek']
          : body['breakout_week'],
    );
    final reminders = optionalBool(body, 'remindersEnabled') ?? true;
    final funMemes = optionalBool(body, 'enableFunMemes') ?? true;

    final periodSeeds = _parseRegistrationPeriods(body);
    final productDrafts = _parseRegistrationProducts(body);

    if (store.findUserByEmail(email) != null) {
      throw ApiException.conflict(
        'An account with this email already exists.',
        code: 'email_taken',
      );
    }

    final now = DateTime.now().toUtc();
    final hashed = passwordHasher.hash(password);
    final user = User(
      id: generateId('u'),
      email: email,
      passwordHash: hashed.hash,
      passwordSalt: hashed.salt,
      name: name,
      skinType: skinType,
      cycleLength: cycleLength,
      periodLength: periodLength,
      breakoutWeek: breakoutWeek,
      anchorStats: null,
      hormonalContraception: hormonal,
      remindersEnabled: reminders,
      enableFunMemes: funMemes,
      tokenVersion: 0,
      createdAt: now,
      updatedAt: now,
    );

    try {
      store.db.transaction(() {
        store.insertUser(user);
        for (final seed in periodSeeds) {
          store.insertPeriodStart(PeriodStart(
            id: generateId('ps'),
            userId: user.id,
            startedOn: seed.date,
            source: seed.source,
            createdAt: now,
          ));
        }
        for (final draft in productDrafts) {
          store.insertProduct(Product(
            id: generateId('p'),
            userId: user.id,
            name: draft.name,
            productClass: draft.productClass,
            actives: draft.actives,
            isActive: draft.isActive,
            startedOn: draft.startedOn,
            createdAt: now,
            updatedAt: now,
          ));
        }
      });
    } on SqliteException catch (error) {
      if (error.resultCode == 19) {
        throw ApiException.conflict(
          'An account with this email already exists.',
          code: 'email_taken',
        );
      }
      rethrow;
    }

    return _sessionFor(user);
  }

  AuthSession login(Map<String, dynamic> body) {
    final email = validateEmail(body['email']);
    final rawPassword = body['password'];
    if (rawPassword is! String || rawPassword.isEmpty) {
      throw ApiException.unauthorized('Invalid email or password.');
    }
    final user = store.findUserByEmail(email);
    if (user == null) {
      throw ApiException.unauthorized('Invalid email or password.');
    }
    final valid = passwordHasher.verify(
      rawPassword,
      salt: user.passwordSalt,
      hash: user.passwordHash,
    );
    if (!valid) {
      throw ApiException.unauthorized('Invalid email or password.');
    }
    return _sessionFor(user);
  }

  JwtPayload verifyToken(String token) => jwt.verify(token);

  User updateProfile(User user, Map<String, dynamic> body) {
    var next = user;
    if (body.containsKey('name')) {
      next = next.copyWith(
          name: requireString(body, 'name', minLength: 1, maxLength: 80));
    }
    if (body.containsKey('skinType')) {
      next = next.copyWith(skinType: normalizeSkinType(body['skinType']));
    }
    if (body.containsKey('cycleLength')) {
      next = next.copyWith(
          cycleLength: validateCycleLength(requireInt(body, 'cycleLength')));
    }
    if (body.containsKey('periodLength')) {
      next = next.copyWith(
          periodLength: validatePeriodLength(requireInt(body, 'periodLength')));
    }
    if (body.containsKey('hormonalContraception')) {
      next = next.copyWith(
        hormonalContraception: requireBool(body, 'hormonalContraception'),
      );
    }
    if (body.containsKey('breakoutWeek') || body.containsKey('breakout_week')) {
      final raw = body.containsKey('breakoutWeek')
          ? body['breakoutWeek']
          : body['breakout_week'];
      next = next.copyWith(breakoutWeek: validateBreakoutWeek(raw));
    }
    if (body.containsKey('remindersEnabled')) {
      next = next.copyWith(
          remindersEnabled: requireBool(body, 'remindersEnabled'));
    }
    if (body.containsKey('enableFunMemes')) {
      next = next.copyWith(enableFunMemes: requireBool(body, 'enableFunMemes'));
    }
    next = next.copyWith(updatedAt: DateTime.now().toUtc());
    return store.updateUser(next);
  }

  AuthSession changePassword(User user, Map<String, dynamic> body) {
    final current = body['currentPassword'];
    final next = body['newPassword'];
    if (current is! String || current.isEmpty) {
      throw ApiException.badRequest(
        'currentPassword is required.',
        code: 'validation_error',
      );
    }
    final valid = passwordHasher.verify(
      current,
      salt: user.passwordSalt,
      hash: user.passwordHash,
    );
    if (!valid) {
      throw ApiException.badRequest(
        'currentPassword is incorrect.',
        code: 'invalid_password',
      );
    }
    final newPassword = validatePassword(next);
    final hashed = passwordHasher.hash(newPassword);
    final updated = user.copyWith(
      passwordHash: hashed.hash,
      passwordSalt: hashed.salt,
      tokenVersion: user.tokenVersion + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    final stored = store.updateUser(updated);
    return _sessionFor(stored);
  }

  void logout(User user) {
    store.updateUser(user.copyWith(
      tokenVersion: user.tokenVersion + 1,
      updatedAt: DateTime.now().toUtc(),
    ));
  }

  void deleteAccount(User user) {
    store.deleteUser(user.id);
  }

  Map<String, Object?> exportData(User user) {
    return {
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'schemaVersion': kSchemaVersion,
      'profile': user.toJson(),
      'periodStarts':
          store.listPeriodStarts(user.id).map((p) => p.toJson()).toList(),
      'products': store.listProducts(user.id).map((p) => p.toJson()).toList(),
      'scans': store.allScans(user.id).map((s) => s.toJson()).toList(),
      'logs': store.allLogs(user.id).map((l) => l.toJson()).toList(),
      'calls': store.allCalls(user.id).map((c) => c.toJson()).toList(),
    };
  }

  AuthSession _sessionFor(User user) {
    final token = jwt.issue(
      userId: user.id,
      email: user.email,
      version: user.tokenVersion,
    );
    return AuthSession(user: user, token: token, expiresIn: jwt.ttl.inSeconds);
  }

  List<({DateTime date, String source})> _parseRegistrationPeriods(
    Map<String, dynamic> body,
  ) {
    final raw = <({DateTime date, String source})>[];
    if (body.containsKey('periodStarts') && body['periodStarts'] != null) {
      final list =
          requireList(body['periodStarts'], 'periodStarts', maxLength: 250);
      for (var i = 0; i < list.length; i++) {
        final item = list[i];
        if (item is String) {
          raw.add(
              (date: parseDateOnly(item, 'periodStarts[$i]'), source: 'user'));
        } else if (item is Map) {
          final map = requireObject(item, 'periodStarts[$i]');
          final dateValue = map.containsKey('startedOn')
              ? map['startedOn']
              : map['periodStart'];
          final date = parseDateOnly(dateValue, 'periodStarts[$i].startedOn');
          final source = validateCycleSource(map['source']);
          raw.add((date: date, source: source));
        } else {
          throw ApiException.badRequest(
            'periodStarts[$i] must be a date string or an object.',
            code: 'validation_error',
          );
        }
      }
    }
    final lastStart = optionalDateOnly(body, 'lastPeriodStart');
    if (lastStart != null) {
      raw.add((date: lastStart, source: 'user'));
    }
    final byDate = <String, ({DateTime date, String source})>{};
    for (final seed in raw) {
      byDate[formatDateOnly(seed.date)] = seed;
    }
    final sorted = byDate.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final today = dateOnly(DateTime.now());
    for (final seed in sorted) {
      if (seed.date.isAfter(today)) {
        throw ApiException.badRequest(
          'Period start dates cannot be in the future.',
          code: 'validation_error',
        );
      }
      if (seed.date.year < 1900) {
        throw ApiException.badRequest(
          'Period start dates must be after 1900.',
          code: 'validation_error',
        );
      }
    }
    return sorted;
  }

  List<ProductDraft> _parseRegistrationProducts(Map<String, dynamic> body) {
    if (!body.containsKey('products') || body['products'] == null) {
      return const [];
    }
    final list = requireList(body['products'], 'products', maxLength: 20);
    final drafts = <ProductDraft>[];
    for (var i = 0; i < list.length; i++) {
      final item = requireObject(list[i], 'products[$i]');
      drafts.add(parseProductDraft(item));
    }
    return drafts;
  }
}
