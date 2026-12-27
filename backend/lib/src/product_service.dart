import 'errors.dart';
import 'models.dart';
import 'security.dart';
import 'store.dart';
import 'validation.dart';

class ProductDraft {
  const ProductDraft({
    required this.name,
    required this.productClass,
    required this.actives,
    required this.isActive,
    required this.startedOn,
  });

  final String name;
  final String productClass;
  final String actives;
  final bool isActive;
  final DateTime? startedOn;
}

ProductDraft parseProductDraft(Map<String, dynamic> body) {
  final name = requireString(body, 'name', minLength: 1, maxLength: 80);
  final productClass = validateProductClass(body['productClass']);
  final actives = optionalString(body, 'actives', maxLength: 200) ?? '';
  final isActive = optionalBool(body, 'isActive') ?? false;
  final startedOn =
      validateProductStartedOn(optionalDateOnly(body, 'startedOn'));
  return ProductDraft(
    name: name,
    productClass: productClass,
    actives: actives,
    isActive: isActive,
    startedOn: startedOn,
  );
}

DateTime? validateProductStartedOn(DateTime? startedOn) {
  if (startedOn == null) return null;
  if (startedOn.year < 1900) {
    throw ApiException.badRequest(
      'startedOn must be after 1900.',
      code: 'validation_error',
    );
  }
  if (startedOn.isAfter(dateOnly(DateTime.now()))) {
    throw ApiException.badRequest(
      'startedOn cannot be in the future.',
      code: 'validation_error',
    );
  }
  return startedOn;
}

class ProductService {
  ProductService(this.store);

  final Store store;

  List<Product> listProducts(String userId) => store.listProducts(userId);

  Product getProduct(String userId, String id) {
    final product = store.findProduct(userId, id);
    if (product == null) {
      throw ApiException.notFound('Product not found.');
    }
    return product;
  }

  Product createProduct(String userId, Map<String, dynamic> body) {
    final draft = parseProductDraft(body);
    final now = DateTime.now().toUtc();
    final product = Product(
      id: generateId('p'),
      userId: userId,
      name: draft.name,
      productClass: draft.productClass,
      actives: draft.actives,
      isActive: draft.isActive,
      startedOn: draft.startedOn,
      createdAt: now,
      updatedAt: now,
    );
    return store.insertProduct(product);
  }

  Product updateProduct(String userId, String id, Map<String, dynamic> body) {
    final existing = getProduct(userId, id);
    final name = body.containsKey('name')
        ? requireString(body, 'name', minLength: 1, maxLength: 80)
        : existing.name;
    final productClass = body.containsKey('productClass')
        ? validateProductClass(body['productClass'])
        : existing.productClass;
    final actives = body.containsKey('actives')
        ? optionalString(body, 'actives', maxLength: 200) ?? ''
        : existing.actives;
    final isActive = body.containsKey('isActive')
        ? requireBool(body, 'isActive')
        : existing.isActive;
    final startedOn = body.containsKey('startedOn')
        ? validateProductStartedOn(optionalDateOnly(body, 'startedOn'))
        : existing.startedOn;
    final updated = Product(
      id: existing.id,
      userId: existing.userId,
      name: name,
      productClass: productClass,
      actives: actives,
      isActive: isActive,
      startedOn: startedOn,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    return store.updateProduct(updated);
  }

  void deleteProduct(String userId, String id) {
    final deleted = store.deleteProduct(userId, id);
    if (!deleted) {
      throw ApiException.notFound('Product not found.');
    }
  }
}
