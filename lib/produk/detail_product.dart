import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:elearning_pert12_v2/model/product.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            product.imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: product.imageUrl, 
                    height: 200, 
                    width: double.infinity, 
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 100),
                  )
                : const Icon(Icons.image, size: 100),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(product.formattedPrice, style: const TextStyle(fontSize: 20, color: Colors.green, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  Text(product.descriptions, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}