import 'package:ritu_app/data/api.dart';
import 'package:ritu_app/data/models.dart';

class FakeBackend implements RituBackend {
  FakeBackend({bool signedIn = true}) {
    if (signedIn) {
      token = 'test-token';
    }
  }

  String? token;
  int _idCounter = 0;
  DailyLog? _todayLog;
  final List<DailyLog> logs = [];
  final List<Product> products = [];
  final List<PeriodStart> periodStarts = [];
  final List<Map<String, Object?>> profileUpdates = [];
  LogSaveResult? lastSavedLog;
  ScanMetricsPayload? lastScanPayload;
  final Map<String, Object?> _profile = {
    'id': 'user-1',
    'email': 'sakshi@example.com',
    'name': 'Sakshi',
    'skinType': 'Combination',
    'cycleLength': 29,
    'periodLength': 5,
    'breakoutWeek': 'before_period',
    'hormonalContraception': false,
    'remindersEnabled': true,
    'enableFunMemes': false,
    'anchorStats': {'meanL': 62.1},
    'hasAnchor': true,
  };

  String _nextId(String prefix) => '$prefix-${++_idCounter}';

  UserProfile get _user => UserProfile.fromJson(_profile);

  CurveData _curve() {
    return CurveData.fromJson({
      'ready': true,
      'status': 'Personal pattern ready',
      'byDaysUntilPeriod': [
        {
          'dayOffset': 7,
          'meanRednessZ': 0.2,
          'meanShineZ': 0.1,
          'combinedMeanScore': 0.15,
          'samples': 3,
        },
        {
          'dayOffset': 5,
          'meanRednessZ': 0.7,
          'meanShineZ': 0.3,
          'combinedMeanScore': 0.5,
          'samples': 4,
        },
        {
          'dayOffset': 4,
          'meanRednessZ': 1.6,
          'meanShineZ': 0.5,
          'combinedMeanScore': 1.05,
          'samples': 4,
        },
        {
          'dayOffset': 3,
          'meanRednessZ': 1.1,
          'meanShineZ': 1.3,
          'combinedMeanScore': 1.2,
          'samples': 4,
        },
        {
          'dayOffset': 2,
          'meanRednessZ': 0.8,
          'meanShineZ': 0.7,
          'combinedMeanScore': 0.75,
          'samples': 4,
        },
        {
          'dayOffset': 1,
          'meanRednessZ': 0.3,
          'meanShineZ': 0.2,
          'combinedMeanScore': 0.25,
          'samples': 3,
        },
      ],
      'flareOffset': 4,
      'cycleFlareOffsets': [4, 4],
      'cycleKcSpread': 1.0,
      'confidence': 'medium',
      'warning': {
        'shouldWarn': true,
        'warnToday': true,
        'warnDaysBeforePeriod': 6,
        'windowEndDaysBeforePeriod': 2,
        'flareStartDaysBeforePeriod': 5,
        'confidence': 'medium',
        'cycleKcSpread': 1.0,
        'reason': 'Your skin usually flares before your period.',
        'inWindow': true,
      },
      'window': {'startDaysBeforePeriod': 5, 'endDaysBeforePeriod': 2},
      'manualBreakoutDayOffset': 4,
      'breakoutWeek': 'before_period',
      'scoredScans': 24,
      'cycles': [
        {
          'cycleIndex': 0,
          'startedOn': '2026-10-20',
          'nextStartedOn': '2026-11-18',
          'cycleLength': 29,
          'source': 'user',
          'acceptedScans': 12,
          'scoredScans': 12,
          'finished': true,
          'eligible': true,
        },
        {
          'cycleIndex': 1,
          'startedOn': '2026-11-18',
          'nextStartedOn': '2026-12-17',
          'cycleLength': 29,
          'source': 'user',
          'acceptedScans': 12,
          'scoredScans': 12,
          'finished': true,
          'eligible': true,
        },
        {
          'cycleIndex': 2,
          'startedOn': '2026-12-17',
          'cycleLength': 29,
          'source': 'user',
          'acceptedScans': 4,
          'scoredScans': 0,
          'finished': false,
          'eligible': false,
        },
      ],
    });
  }

  ScanRecord _scan({bool accepted = true}) {
    final now = DateTime(2026, 12, 28, 9, 30);
    return ScanRecord.fromJson({
      'id': 'scan-1',
      'takenAt': now.toUtc().toIso8601String(),
      'takenOn': '2026-12-28',
      'cycleDay': 22,
      'cycleLength': 29,
      'daysToNext': 7,
      'phase': 'luteal',
      'confidence': 'high',
      'zones': {
        'tZone': {'rednessAStarMean': 14.2, 'shineFraction': 0.31},
        'leftCheek': {'rednessAStarMean': 11.0, 'shineFraction': 0.22},
        'rightCheek': {'rednessAStarMean': 12.1, 'shineFraction': 0.25},
      },
      'scores': {
        'available': true,
        'rednessZ': 1.2,
        'shineZ': 0.9,
        'rednessZByZone': {'tZone': 2.3, 'leftCheek': 0.7, 'rightCheek': 1.1},
        'zonesAboveRedness': 1,
      },
      'accepted': accepted,
      'rejectionReasons': accepted
          ? <String>[]
          : ['face_not_centered', 'lighting'],
      'quality': {
        'faceCentered': true,
        'poseDegrees': 3.2,
        'lightingOk': true,
        'sharpness': 0.72,
        'makeupWorn': false,
        'colorCastDelta': 6.5,
      },
    });
  }

  TodayData _today() {
    final curve = _curve();
    final scan = _scan();
    return TodayData.fromJson({
      'date': '2026-12-28',
      'cycle': {
        'cycleDay': 22,
        'cycleLength': 29,
        'phase': 'luteal',
        'confidence': 'high',
        'daysUntilPredictedPeriod': 7,
        'isLate': false,
        'label': 'Luteal phase',
        'isLearning': false,
        'hormonalContraception': false,
        'effectiveCycleLength': 29,
        'nextPredictedStart': '2027-01-04',
        'nextPredictedEnd': '2027-01-08',
        'loggedPeriodStarts': ['2026-12-17', '2026-11-18'],
      },
      'scan': {
        'id': scan.id,
        'takenAt': scan.takenAt.toUtc().toIso8601String(),
        'takenOn': scan.takenOn,
        'cycleDay': scan.cycleDay,
        'cycleLength': scan.cycleLength,
        'daysToNext': scan.daysToNext,
        'phase': scan.phase,
        'confidence': scan.confidence,
        'zones': {
          'tZone': {'rednessAStarMean': 14.2, 'shineFraction': 0.31},
          'leftCheek': {'rednessAStarMean': 11.0, 'shineFraction': 0.22},
          'rightCheek': {'rednessAStarMean': 12.1, 'shineFraction': 0.25},
        },
        'scores': {
          'available': true,
          'rednessZ': 1.2,
          'shineZ': 0.9,
          'rednessZByZone': {'tZone': 2.3, 'leftCheek': 0.7, 'rightCheek': 1.1},
          'zonesAboveRedness': 1,
        },
        'accepted': true,
        'rejectionReasons': <String>[],
      },
      'scanIsToday': true,
      'scores': {
        'available': true,
        'rednessZ': 1.2,
        'shineZ': 0.9,
        'rednessZByZone': {'tZone': 2.3, 'leftCheek': 0.7, 'rightCheek': 1.1},
        'zonesAboveRedness': 1,
      },
      'plan': [
        {
          'productId': 'product-1',
          'productName': 'Salicylic gel',
          'productClass': 'bha',
          'actives': '2% BHA',
          'isActive': true,
          'action': 'pause',
          'reasonCode': 'high_redness_active',
          'shortReason': 'Redness is high in one zone',
          'line': 'Pause Salicylic gel while redness settles.',
        },
      ],
      'phraseSource': 'test',
      'log': _todayLog == null
          ? null
          : {
              'id': _todayLog!.id,
              'loggedOn': _todayLog!.loggedOn,
              'kind': _todayLog!.kind,
              'note': _todayLog!.note,
            },
      'curve': {
        'ready': true,
        'status': 'Personal pattern ready',
        'byDaysUntilPeriod': curve.byDaysUntilPeriod
            .map(
              (point) => {
                'dayOffset': point.dayOffset,
                'meanRednessZ': point.meanRednessZ,
                'meanShineZ': point.meanShineZ,
                'combinedMeanScore': point.combinedMeanScore,
                'samples': point.samples,
              },
            )
            .toList(),
        'flareOffset': 4,
        'cycleFlareOffsets': [4, 4],
        'cycleKcSpread': 1.0,
        'confidence': 'medium',
        'warning': {
          'shouldWarn': true,
          'warnToday': true,
          'warnDaysBeforePeriod': 6,
          'windowEndDaysBeforePeriod': 2,
          'flareStartDaysBeforePeriod': 5,
          'confidence': 'medium',
          'cycleKcSpread': 1.0,
          'reason': 'Your skin usually flares before your period.',
          'inWindow': true,
        },
        'window': {'startDaysBeforePeriod': 5, 'endDaysBeforePeriod': 2},
        'manualBreakoutDayOffset': 4,
        'breakoutWeek': 'before_period',
        'scoredScans': 24,
        'cycles': [
          {
            'cycleIndex': 0,
            'startedOn': '2026-10-20',
            'nextStartedOn': '2026-11-18',
            'cycleLength': 29,
            'source': 'user',
            'acceptedScans': 12,
            'scoredScans': 12,
            'finished': true,
            'eligible': true,
          },
          {
            'cycleIndex': 1,
            'startedOn': '2026-11-18',
            'nextStartedOn': '2026-12-17',
            'cycleLength': 29,
            'source': 'user',
            'acceptedScans': 12,
            'scoredScans': 12,
            'finished': true,
            'eligible': true,
          },
        ],
      },
      'inFlareWindow': true,
      'warnToday': true,
      'flareWarning': {
        'shouldWarn': true,
        'warnToday': true,
        'warnDaysBeforePeriod': 6,
        'windowEndDaysBeforePeriod': 2,
        'flareStartDaysBeforePeriod': 5,
        'confidence': 'medium',
        'cycleKcSpread': 1.0,
        'reason': 'Your skin usually flares before your period.',
        'inWindow': true,
      },
      'safety': {'persistentHighRedness14Days': false, 'seeDoctor': false},
    });
  }

  @override
  void setToken(String? value) {
    token = value;
  }

  @override
  Future<AuthSessionData> register({
    required String email,
    required String password,
    String? name,
  }) async {
    _profile['email'] = email;
    if (name != null && name.trim().isNotEmpty) _profile['name'] = name.trim();
    token = 'test-token';
    return AuthSessionData(token: token!, user: _user);
  }

  @override
  Future<AuthSessionData> login({
    required String email,
    required String password,
  }) async {
    token = 'test-token';
    return AuthSessionData(token: token!, user: _user);
  }

  @override
  Future<void> logout() async {
    token = null;
  }

  @override
  Future<UserProfile> fetchProfile() async => _user;

  @override
  Future<UserProfile> updateProfile(Map<String, Object?> fields) async {
    profileUpdates.add(Map.of(fields));
    _profile.addAll(fields);
    return _user;
  }

  @override
  Future<Map<String, dynamic>> exportData() async => {
    'profile': Map<String, dynamic>.from(_profile),
    'products': products.length,
    'logs': logs.length,
  };

  @override
  Future<void> deleteAccount() async {
    token = null;
  }

  @override
  Future<AuthSessionData> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    token = 'test-token-new';
    return AuthSessionData(token: token!, user: _user);
  }

  @override
  Future<TodayData> fetchToday() async => _today();

  @override
  Future<CurveData> fetchCurve() async => _curve();

  @override
  Future<PeriodsData> fetchPeriods() async => PeriodsData(
    starts: List.of(periodStarts),
    predictedStarts: const ['2027-01-04'],
    periodLength: (_profile['periodLength'] as int?) ?? 5,
    effectiveCycleLength: 29,
    hormonalContraception: _profile['hormonalContraception'] == true,
  );

  @override
  Future<CalendarData> fetchCalendar(int year, int month) async {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return CalendarData.fromJson({
      'year': year,
      'month': month,
      'effectiveCycleLength': 29,
      'periodLength': 5,
      'days': [
        for (var day = 1; day <= daysInMonth; day++)
          {
            'date': formatYmd(DateTime(year, month, day)),
            'cycleDay': day,
            'phase': 'follicular',
            'isLoggedPeriod': periodStarts.any(
              (start) =>
                  start.startedOn == formatYmd(DateTime(year, month, day)),
            ),
            'isPredictedPeriod': day >= 4 && day <= 8,
            'isToday': false,
          },
      ],
      'loggedStarts': periodStarts.map((start) => start.startedOn).toList(),
    });
  }

  @override
  Future<AddPeriodResult> addPeriod(String startedOn) async {
    final existing = periodStarts
        .where((start) => start.startedOn == startedOn)
        .firstOrNull;
    if (existing != null) {
      return AddPeriodResult(created: false, period: existing);
    }
    final period = PeriodStart(
      id: _nextId('period'),
      startedOn: startedOn,
      source: 'user',
    );
    periodStarts.add(period);
    return AddPeriodResult(created: true, period: period);
  }

  @override
  Future<void> deletePeriod(String id) async {
    periodStarts.removeWhere((period) => period.id == id);
  }

  @override
  Future<List<Product>> fetchProducts() async => List.of(products);

  @override
  Future<Product> addProduct({
    required String name,
    required String productClass,
    required String actives,
    required bool isActive,
    String? startedOn,
  }) async {
    final product = Product(
      id: _nextId('product'),
      name: name,
      productClass: productClass,
      actives: actives,
      isActive: isActive,
      startedOn: startedOn,
    );
    products.add(product);
    return product;
  }

  @override
  Future<Product> updateProduct(String id, Map<String, Object?> fields) async {
    final index = products.indexWhere((product) => product.id == id);
    final current = products[index];
    final product = Product(
      id: current.id,
      name: fields['name'] as String? ?? current.name,
      productClass: fields['productClass'] as String? ?? current.productClass,
      actives: fields['actives'] as String? ?? current.actives,
      isActive: fields['isActive'] as bool? ?? current.isActive,
      startedOn: fields['startedOn'] as String? ?? current.startedOn,
    );
    products[index] = product;
    return product;
  }

  @override
  Future<void> deleteProduct(String id) async {
    products.removeWhere((product) => product.id == id);
  }

  @override
  Future<ScanRecord> submitScan(ScanMetricsPayload payload) async {
    lastScanPayload = payload;
    return _scan(accepted: true);
  }

  @override
  Future<LogSaveResult> saveLog({
    required String kind,
    String? note,
    String? loggedOn,
  }) async {
    final date = loggedOn ?? formatYmd(DateTime.now());
    final created = _todayLog?.loggedOn != date;
    final log = DailyLog(
      id: _todayLog?.id ?? _nextId('log'),
      loggedOn: date,
      kind: kind,
      note: note,
    );
    _todayLog = log;
    logs.removeWhere((item) => item.loggedOn == date);
    logs.insert(0, log);
    final result = LogSaveResult(log: log, created: created);
    lastSavedLog = result;
    return result;
  }

  @override
  Future<List<DailyLog>> fetchLogs({int limit = 10}) async =>
      logs.take(limit).toList();
}
