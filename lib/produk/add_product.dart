import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:elearning_pert12_v2/service/api_service.dart';
import 'package:elearning_pert12_v2/model/product.dart'; // Diubah ke huruf kecil 'product.dart'
import 'package:flutter/foundation.dart' show kIsWeb;

class AddProductScreen extends StatefulWidget {
  final Product? product;

  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  File? imageFile;
  Uint8List? _webImageBytes;
  bool _isLoading = false;
  bool _isImageChanged = false; 
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _nameController.text = widget.product!.name;
      _descriptionController.text = widget.product!.descriptions;
      _priceController.text = widget.product!.price.toString();
      _stockController.text = widget.product!.stock.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        if (kIsWeb) {
          final bytes = await image.readAsBytes();
          setState(() {
            _webImageBytes = bytes;
            imageFile = null;
            _isImageChanged = true;
          });
        } else {
          setState(() {
            imageFile = File(image.path);
            _webImageBytes = null;
            _isImageChanged = true;
          });
        }
      }
    } catch (e) {
      _showSnackBar("Gagal memilih gambar: $e", Colors.red);
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (image != null) {
        if (kIsWeb) {
          final bytes = await image.readAsBytes();
          setState(() {
            _webImageBytes = bytes;
            imageFile = null;
            _isImageChanged = true;
          });
        } else {
          setState(() {
            imageFile = File(image.path);
            _webImageBytes = null;
            _isImageChanged = true;
          });
        }
      }
    } catch (e) {
      _showSnackBar("Gagal mengambil foto: $e", Colors.red);
    }
  }

  void _removeImage() {
    setState(() {
      imageFile = null;
      _webImageBytes = null;
      _isImageChanged = true;
    });
  }

  Widget _buildImagePreview() {
    if (kIsWeb && _webImageBytes != null) {
      return Image.memory(
        _webImageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    
    if (imageFile != null) {
      return Image.file(
        imageFile!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (!_isImageChanged && widget.product?.imageUrl != null && widget.product!.imageUrl.isNotEmpty) {
      // Dibungkus ApiService.getImageUrl agar URL-nya utuh dan tidak error 404
      String fullUrl = ApiService.getImageUrl(widget.product!.imageUrl);
      return Image.network(
        fullUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                  : null,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image, size: 50, color: Colors.grey),
                SizedBox(height: 8),
                Text('Gagal memuat gambar', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        },
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate, size: 50, color: Colors.grey[600]),
        const SizedBox(height: 8),
        Text(
          'Tap untuk pilih gambar',
          style: TextStyle(color: Colors.grey[600]),
        ),
      ],
    );
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Format: JPG, PNG",
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.blue),
              title: const Text("Pilih dari Galeri"),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green),
              title: const Text("Ambil Foto"),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            if (imageFile != null || _webImageBytes != null || (widget.product?.imageUrl != null && !_isImageChanged))
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text("Hapus Gambar", style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _removeImage();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final int price = int.parse(_priceController.text);
      final int stock = int.parse(_stockController.text);
      final String descriptions = _descriptionController.text.trim().isEmpty 
          ? '-' 
          : _descriptionController.text.trim();

      if (widget.product == null) {
        // 1. Create produk baru
        final newProduct = await ApiService.createProduct(
          name: _nameController.text.trim(),
          descriptions: descriptions,
          price: price,
          stock: stock,
        );

        // 2. Upload gambar jika ada (Mobile atau Web)
        if (imageFile != null) {
          await ApiService.uploadImage(newProduct.id, imageFile!);
        }

        if (mounted) {
          _showSnackBar('Produk berhasil ditambahkan', Colors.green);
          Navigator.pop(context, true);
        }
      } else {
        // UPDATE produk existing
        await ApiService.updateProduct(
          id: widget.product!.id,
          name: _nameController.text.trim(),
          descriptions: descriptions,
          price: price,
          stock: stock,
        );

        if (_isImageChanged && imageFile != null) {
          await ApiService.uploadImage(widget.product!.id, imageFile!);
        }

        if (mounted) {
          _showSnackBar("Produk berhasil diperbarui", Colors.green);
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Gagal menyimpan produk: $e', Colors.red);
      }
    } finally { // REVISI: Typo kata 'finaly' diperbaiki menjadi 'finally'
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? "Tambah Produk" : "Edit Produk"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  GestureDetector(
                    onTap: _showImagePickerDialog,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _buildImagePreview(),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.edit, color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.label),
                      hintText: 'Contoh: Baju Batik Modern',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Nama produk tidak boleh kosong";
                      }
                      if (value.length < 3) {
                        return "Nama produk minimal 3 karakter";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Deskripsi',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.description),
                      hintText: 'Deskripsi produk (opsional)',
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                    maxLength: 500,
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) {
                      return Text(
                        "$currentLength/$maxLength",
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(
                      labelText: 'Harga *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                      prefixText: 'Rp ',
                      hintText: 'Contoh: 50000',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Harga tidak boleh kosong';
                      final price = int.tryParse(value);
                      if (price == null) return 'Masukkan angka yang valid';
                      if (price < 0) return 'Harga tidak boleh negatif';
                      if (price == 0) return 'Harga tidak boleh 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _stockController,
                    decoration: const InputDecoration(
                      labelText: 'Stok *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.inventory),
                      hintText: 'Contoh: 100',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Stok tidak boleh kosong';
                      final stock = int.tryParse(value);
                      if (stock == null) return 'Masukkan angka yang valid';
                      if (stock < 0) return 'Stok tidak boleh negatif';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _saveProduct,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(widget.product == null ? Icons.save : Icons.update),
                        const SizedBox(width: 8),
                        Text(
                          widget.product == null ? 'Simpan Produk' : 'Update Produk',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.product != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        "Informasi tambahan: Mengubah data produk akan langsung memperbarui data di server.",
                        style: TextStyle(fontSize: 12, color: Colors.blue),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}