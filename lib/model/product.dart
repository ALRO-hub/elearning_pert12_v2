import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:elearning_pert12_v2/service/api_service.dart';

class Product {
  final int id;
  final String name;
  final String descriptions;
  final int price;
  final int stock;
  final String imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Category>? categories;

  Product({
    required this.id,
    required this.name,
    required this.descriptions,
    required this.price,
    required this.stock,
    required this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.categories,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    String rawImage = json['image_url'] ?? json['image'] ?? '';
    
    var categoryList = json['categories'];
    List<Category> parsedCategories = [];
    if (categoryList != null && categoryList is List) {
      parsedCategories = categoryList
          .map((categoryJson) => Category.fromJson(categoryJson))
          .toList();
    }

    return Product(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      descriptions: json['descriptions'] ?? json['description'] ?? '',
      price: json['price'] ?? 0,
      stock: json['stock'] ?? 0,
      imageUrl: ApiService.getImageUrl(rawImage), 
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      categories: parsedCategories,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'descriptions': descriptions,
      'price': price,
      'stock': stock,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'categories': categories?.map((e) => e.toJson()).toList(),
    };
  }

  String get formattedPrice {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(price);
  }

  String get stockStatus => stock > 0 ? 'Tersedia: $stock' : 'Stok Habis';
  Color get stockColor => stock > 0 ? Colors.green : Colors.red;
}

class Category {
  final int id;
  final String name;

  Category({
    required this.id,
    required this.name,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}