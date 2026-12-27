import 'cycle.dart';
import 'metrics.dart';

enum ActionKind { use_, pause, swap }

class Product {
  final String id;
  final String name;
  final String productClass;
  final DateTime? startedOn;
  final bool isActive;
  const Product({
    required this.id,
    required this.name,
    required this.productClass,
    this.startedOn,
    this.isActive = false,
  });
}

class ProductRecommendation {
  final String productId;
  final ActionKind action;
  final String reasonCode;
  final String shortReason;
  const ProductRecommendation({
    required this.productId,
    required this.action,
    required this.reasonCode,
    required this.shortReason,
  });
}

class RuleContext {
  final CycleStatus cycle;
  final ScanZScores? scores;
  final List<Product> products;
  final DateTime today;
  final bool inFlareWindow;
  const RuleContext({
    required this.cycle,
    required this.scores,
    required this.products,
    required this.today,
    required this.inFlareWindow,
  });
}

const kRednessPauseZ = 1.5;
const kRednessMildZ = 1.0;
const kShineZ = 1.0;
const kNewActiveDays = 14;

bool _isNewActive(Product p, DateTime today) {
  if (p.startedOn == null) return false;
  return today.difference(p.startedOn!).inDays < kNewActiveDays;
}

List<ProductRecommendation> evaluateRules(RuleContext ctx) {
  final out = <ProductRecommendation>[];
  final scores = ctx.scores;
  final highRednessTwoZones = scores != null &&
      scores.rednessZ >= kRednessPauseZ &&
      scores.zonesAboveRedness >= 2;
  final mildRedness = scores != null && scores.rednessZ >= kRednessMildZ;
  final shiny = scores != null && scores.shineZ >= kShineZ;

  for (final p in ctx.products) {
    if (highRednessTwoZones && p.isActive) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.pause,
        reasonCode: 'high_redness',
        shortReason:
            'Redness is up in 2+ zones vs your baseline; give actives a rest today.',
      ));
      continue;
    }

    if (_isNewActive(p, ctx.today) && p.isActive) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.use_,
        reasonCode: 'new_active_hold',
        shortReason:
            'New active in last 14 days; keep only this change so the result is readable.',
      ));
      continue;
    }
    final otherNewActive = ctx.products
        .any((o) => o.id != p.id && _isNewActive(o, ctx.today) && o.isActive);
    if (otherNewActive && p.isActive && !_isNewActive(p, ctx.today)) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.pause,
        reasonCode: 'one_change_guard',
        shortReason:
            'Another active was started recently; pause this one to keep one change at a time.',
      ));
      continue;
    }

    if (ctx.cycle.phase == CyclePhase.menstrual && mildRedness && p.isActive) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.pause,
        reasonCode: 'period_redness',
        shortReason:
            'Period day with redness above your baseline; skip actives today.',
      ));
      continue;
    }
    if (ctx.cycle.phase == CyclePhase.menstrual &&
        mildRedness &&
        _isBarrier(p)) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.use_,
        reasonCode: 'period_barrier',
        shortReason:
            'Period day with redness up; barrier support is the safe pick.',
      ));
      continue;
    }

    if (ctx.inFlareWindow && shiny && p.productClass == 'bha') {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.use_,
        reasonCode: 'flare_window_bha',
        shortReason:
            'You are in your usual pre-flare window and shine is up; BHA tonight fits your pattern.',
      ));
      continue;
    }
    if (ctx.inFlareWindow && shiny && p.productClass == 'heavy_moisturizer') {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.swap,
        reasonCode: 'flare_window_swap_gel',
        shortReason:
            'Shine is up in your usual pre-flare window; swap heavy cream for a gel tonight.',
      ));
      continue;
    }

    if (highRednessTwoZones && _isBarrier(p)) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.use_,
        reasonCode: 'high_redness_barrier',
        shortReason: 'Redness is up in 2+ zones; keep barrier care steady.',
      ));
      continue;
    }

    if (ctx.cycle.phase == CyclePhase.follicular &&
        (scores == null || scores.rednessZ < 0.5) &&
        p.isActive) {
      out.add(ProductRecommendation(
        productId: p.id,
        action: ActionKind.use_,
        reasonCode: 'follicular_allowed',
        shortReason:
            'Follicular phase and redness is calm vs your baseline; active is allowed if your skin feels ok.',
      ));
      continue;
    }

    out.add(ProductRecommendation(
      productId: p.id,
      action: ActionKind.use_,
      reasonCode: 'default',
      shortReason: 'No strong signal today; follow your normal routine.',
    ));
  }
  return out;
}

bool _isBarrier(Product p) {
  const barrier = {
    'moisturizer',
    'barrier_moisturizer',
    'ceramide',
    'sunscreen',
    'cleanser'
  };
  return barrier.contains(p.productClass);
}
