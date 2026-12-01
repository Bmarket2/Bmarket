class ProductAttribute {
  final String id;
  final String name;
  final List<ProductAttributeValue> values;

  const ProductAttribute({
    required this.id,
    required this.name,
    required this.values,
  });
}

class ProductAttributeValue {
  final String id;
  final String value;

  const ProductAttributeValue({
    required this.id,
    required this.value,
  });
}

class ProductVariant {
  final String id;
  final String? sku;
  final int price;
  final int stock;
  final bool isActive;
  final Map<String, String> attributeValues;

  const ProductVariant({
    required this.id,
    this.sku,
    required this.price,
    required this.stock,
    required this.isActive,
    required this.attributeValues,
  });
}
