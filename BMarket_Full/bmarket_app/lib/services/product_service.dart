import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart';
import '../models/product_variant.dart';

class ProductService {
  final SupabaseClient _db = Supabase.instance.client;

  String _formatRupiah(dynamic value) {
    final amount = (value as num?)?.toInt() ?? 0;
    final digits = amount.toString();
    final result = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write('.');
      }
      result.write(digits[i]);
    }
    return 'Rp $result';
  }

  Future<List<Product>> getProducts(
      {String? search, String? categoryId}) async {
    final categories = await _db.from('bmarket_categories').select('id, name');

    final categoryNames = <String, String>{
      for (final category in categories)
        category['id'].toString(): category['name'].toString(),
    };

    var query = _db
        .from('bmarket_products')
        .select(
            'id, name, description, price, stock, image_url, category_id, store_id')
        .eq('status', 'active');

    if (search != null && search.trim().isNotEmpty) {
      query = query.ilike('name', '%${search.trim()}%');
    }

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }

    final rows = await query.order('created_at', ascending: false);

    return rows.map<Product>((row) {
      final categoryId = row['category_id']?.toString() ?? '';

      return Product(
        id: row['id'].toString(),
        name: row['name']?.toString() ?? '',
        price: _formatRupiah(row['price']),
        image: row['image_url']?.toString() ?? '',
        category: categoryNames[categoryId] ?? 'Lainnya',
        description: row['description']?.toString() ?? '',
        stock: (row['stock'] as num?)?.toInt() ?? 0,
        storeId: row['store_id']?.toString(),
      );
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final rows =
        await _db.from('bmarket_categories').select('id, name').order('name');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<String> uploadProductImage({
    required String storeId,
    required XFile image,
  }) async {
    final extension = image.name.split('.').last.toLowerCase();

    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };

    final contentType = mimeTypes[extension];

    if (contentType == null) {
      throw Exception('Format foto harus JPG, JPEG, PNG, atau WebP.');
    }

    final bytes = await image.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('Foto tidak boleh kosong.');
    }

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Ukuran foto maksimal 5 MB.');
    }

    final fileName = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final storagePath = '$storeId/$fileName';

    await _db.storage.from('bmarket-products').uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    return _db.storage.from('bmarket-products').getPublicUrl(storagePath);
  }

  Future<Map<String, dynamic>> createSellerProduct({
    required String storeId,
    required String name,
    required int price,
    required int stock,
    String? description,
    String? categoryId,
    String? imageUrl,
    double? lengthCm,
    double? widthCm,
    double? heightCm,
    int? weightGrams,
  }) async {
    final result = await _db
        .from('bmarket_products')
        .insert({
          'store_id': storeId,
          'name': name.trim(),
          'description': description?.trim(),
          'price': price,
          'stock': stock,
          'category_id': categoryId,
          'image_url': imageUrl,
          'length_cm': lengthCm,
          'width_cm': widthCm,
          'height_cm': heightCm,
          'weight_grams': weightGrams,
          'status': 'active',
        })
        .select()
        .single();

    return Map<String, dynamic>.from(result);
  }

  Future<List<Map<String, dynamic>>> getSellerProducts(
    String storeId,
  ) async {
    final rows = await _db
        .from('bmarket_products')
        .select()
        .eq('store_id', storeId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>> updateSellerProduct({
    required String productId,
    required String storeId,
    required String name,
    required int price,
    required int stock,
    String? description,
    String? categoryId,
    String? imageUrl,
    double? lengthCm,
    double? widthCm,
    double? heightCm,
    int? weightGrams,
  }) async {
    final data = <String, dynamic>{
      'name': name.trim(),
      'description': description?.trim(),
      'price': price,
      'stock': stock,
      'category_id': categoryId,
      'length_cm': lengthCm,
      'width_cm': widthCm,
      'height_cm': heightCm,
      'weight_grams': weightGrams,
    };

    if (imageUrl != null) {
      data['image_url'] = imageUrl;
    }

    final result = await _db
        .from('bmarket_products')
        .update(data)
        .eq('id', productId)
        .eq('store_id', storeId)
        .select()
        .single();

    return Map<String, dynamic>.from(result);
  }

  Future<void> deleteSellerProduct({
    required String productId,
    required String storeId,
  }) async {
    await _db
        .from('bmarket_products')
        .delete()
        .eq('id', productId)
        .eq('store_id', storeId);
  }

  Future<List<Map<String, dynamic>>> getProductImages(
    String productId,
  ) async {
    final rows = await _db
        .from('bmarket_product_images')
        .select('id, product_id, image_url, sort_order, created_at')
        .eq('product_id', productId)
        .order('sort_order')
        .order('created_at');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> uploadAdditionalProductImages({
    required String productId,
    required String storeId,
    required List<XFile> images,
  }) async {
    if (images.isEmpty) return [];

    final product = await _db
        .from('bmarket_products')
        .select('id, image_url')
        .eq('id', productId)
        .eq('store_id', storeId)
        .single();

    final existingImages = await _db
        .from('bmarket_product_images')
        .select('id')
        .eq('product_id', productId);

    final hasMainImage =
        product['image_url']?.toString().trim().isNotEmpty ?? false;
    final currentCount = existingImages.length + (hasMainImage ? 1 : 0);

    if (currentCount + images.length > 10) {
      throw Exception(
        'Maksimal 10 foto per produk, termasuk foto utama.',
      );
    }

    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };

    final uploadedPaths = <String>[];
    final records = <Map<String, dynamic>>[];

    try {
      for (var i = 0; i < images.length; i++) {
        final image = images[i];
        final extension = image.name.split('.').last.toLowerCase();
        final contentType = mimeTypes[extension];

        if (contentType == null) {
          throw Exception('Format foto harus JPG, JPEG, PNG, atau WebP.');
        }

        final bytes = await image.readAsBytes();
        if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
          throw Exception('Setiap foto harus berukuran maksimal 5 MB.');
        }

        final fileName =
            '${DateTime.now().microsecondsSinceEpoch}_$i.$extension';
        final storagePath = '$storeId/$fileName';

        await _db.storage.from('bmarket-products').uploadBinary(
              storagePath,
              bytes,
              fileOptions: FileOptions(
                contentType: contentType,
                upsert: false,
              ),
            );

        uploadedPaths.add(storagePath);
        records.add({
          'product_id': productId,
          'image_url':
              _db.storage.from('bmarket-products').getPublicUrl(storagePath),
          'sort_order': currentCount + i,
        });
      }

      final inserted = await _db
          .from('bmarket_product_images')
          .insert(records)
          .select('id, product_id, image_url, sort_order, created_at');

      return List<Map<String, dynamic>>.from(inserted);
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _db.storage.from('bmarket-products').remove(uploadedPaths);
        } catch (_) {
          // Pertahankan error utama.
        }
      }
      rethrow;
    }
  }

  Future<List<ProductAttribute>> getProductAttributes(
    String productId,
  ) async {
    final rows = await _db
        .from('bmarket_product_attributes')
        .select('id, name')
        .eq('product_id', productId)
        .order('sort_order');

    final result = <ProductAttribute>[];

    for (final row in rows) {
      final attributeId = row['id'].toString();
      final valueRows = await _db
          .from('bmarket_product_attribute_values')
          .select('id, value')
          .eq('attribute_id', attributeId)
          .order('sort_order');

      result.add(ProductAttribute(
        id: attributeId,
        name: row['name'].toString(),
        values: valueRows.map<ProductAttributeValue>((value) {
          return ProductAttributeValue(
            id: value['id'].toString(),
            value: value['value'].toString(),
          );
        }).toList(),
      ));
    }

    return result;
  }

  Future<List<ProductVariant>> getProductVariants(
    String productId,
  ) async {
    final attributes = await getProductAttributes(productId);

    final attributeNames = {
      for (final attribute in attributes) attribute.id: attribute.name,
    };

    final valueNames = {
      for (final attribute in attributes)
        for (final value in attribute.values) value.id: value.value,
    };

    final rows = await _db
        .from('bmarket_product_variants')
        .select('id, sku, price, stock, is_active')
        .eq('product_id', productId)
        .eq('is_active', true)
        .order('created_at');

    final result = <ProductVariant>[];

    for (final row in rows) {
      final variantId = row['id'].toString();

      final valueRows = await _db
          .from('bmarket_product_variant_values')
          .select('attribute_id, attribute_value_id')
          .eq('variant_id', variantId);

      final selectedValues = <String, String>{};

      for (final valueRow in valueRows) {
        final attributeId = valueRow['attribute_id'].toString();
        final valueId = valueRow['attribute_value_id'].toString();
        final name = attributeNames[attributeId];
        final value = valueNames[valueId];

        if (name != null && value != null) {
          selectedValues[name] = value;
        }
      }

      result.add(ProductVariant(
        id: variantId,
        sku: row['sku']?.toString(),
        price: (row['price'] as num).toInt(),
        stock: (row['stock'] as num).toInt(),
        isActive: row['is_active'] == true,
        attributeValues: selectedValues,
      ));
    }

    return result;
  }

  Future<Map<String, dynamic>> saveProductVariants({
    required String productId,
    required List<Map<String, dynamic>> attributes,
    required List<Map<String, dynamic>> variants,
  }) async {
    final result = await _db.rpc(
      'bmarket_save_product_variants',
      params: {
        'p_product_id': productId,
        'p_attributes': attributes,
        'p_variants': variants,
      },
    );

    return Map<String, dynamic>.from(result as Map);
  }
}
