import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:elearning_pert12_v2/model/product.dart';

class ApiService {
  static const String baseUrl = 'http://10.19.75.224/rest-api/public/api';
  static const String storageUrl = 'http://10.19.75.224/rest-api/public/storage';

  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return '';
    String cleanPath = imagePath;
    if (cleanPath.startsWith('public/')) {
      cleanPath = cleanPath.substring(7);
    }
    while (cleanPath.contains('products/products/')) {
      cleanPath = cleanPath.replaceAll('products/products/', 'products/');
    }
    String base = storageUrl.endsWith('/') ? storageUrl : '$storageUrl/';
    String path = cleanPath.startsWith('/') ? cleanPath.substring(1) : cleanPath;
    return base + path;
  }

  // 1. FUNGSI AMBIL DATA (Tetap mempertahankan tipe asli List<Product> sesuai format awalmu)
  static Future<List<Product>> getProducts() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is List) {
          return decoded.map((json) => Product.fromJson(json)).toList();
        } else if (decoded is Map<String, dynamic>) {
          if (decoded.containsKey('data') && decoded['data'] is List) {
            return (decoded['data'] as List).map((json) => Product.fromJson(json)).toList();
          }
        }
        throw Exception('Format tidak dikenali');
      } else {
        throw Exception('Gagal memuat produk');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // 2. REVISI TAMBAHAN: Fungsi untuk menambahkan Produk Baru ke Server Laravel Dosen
  static Future<bool> addProduct(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return true;
      } else {
        throw Exception('Gagal menambah produk: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // 3. REVISI TAMBAHAN: Fungsi untuk memperbarui (Edit) Produk Lama di Server Laravel Dosen
  static Future<bool> updateProduct(int id, Map<String, dynamic> data) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/products/$id'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception('Gagal memperbarui produk: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // 4. FUNGSI HAPUS DATA (Bawaan awal kodemu)
  static Future<void> deleteProduct(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/products/$id'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menghapus produk');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}