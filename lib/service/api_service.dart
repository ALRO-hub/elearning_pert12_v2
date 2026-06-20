import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:elearning_pert12_v2/model/product.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000/api'; 
  static const String storageUrl = 'http://10.0.2.2:8000/storage';

  static String getImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http')) return imageUrl;
    return '$storageUrl/$imageUrl';
  }

  static Future<List<Product>> getProducts() async {
    final response = await http.get(Uri.parse('$baseUrl/products'));
    if (response.statusCode == 200) {
      final List jsonResponse = jsonDecode(response.body);
      return jsonResponse.map((sec) => Product.fromJson(sec)).toList();
    } else {
      throw Exception('Gagal mengambil data produk');
    }
  }

  static Future<Product> createProduct({
    required String name,
    required String descriptions,
    required int price,
    required int stock,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/products'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'descriptions': descriptions,
        'price': price,
        'stock': stock,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      return Product.fromJson(jsonResponse['data'] ?? jsonResponse);
    } else {
      throw Exception('Gagal menambahkan produk: ${response.body}');
    }
  }

  static Future<void> updateProduct({
    required int id,
    required String name,
    required String descriptions,
    required int price,
    required int stock,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/products/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'descriptions': descriptions,
        'price': price,
        'stock': stock,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal memperbarui produk: ${response.body}');
    }
  }

  static Future<void> uploadImage(int productId, File imageFile) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/products/$productId/upload-image'), 
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        'image', 
        imageFile.path,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Gagal mengunggah gambar: ${response.body}');
    }
  }

  static Future<void> deleteProduct(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/products/$id'));
    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus produk');
    }
  }
}