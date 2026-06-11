import 'package:flutter/material.dart';
import 'package:elearning_pert12_v2/model/product.dart';
import 'package:elearning_pert12_v2/service/api_service.dart'; // Wajib diimport untuk menembak fungsi tambah/edit data

class AddProductScreen extends StatefulWidget {
  final Product? product;
  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

// PERBAIKAN 1: Menyelaraskan nama state class agar tidak bentrok (_AddProductScreenState)
class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  bool _isEditMode = false;
  bool _isSaving = false; // Sebagai indikator loading saat proses simpan ke server

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _isEditMode = true;
      _nameController.text = widget.product!.name;
      // Perhatikan penulisan field deskripsi, pastikan sesuai dengan model kamu (descriptions atau description)
      _descController.text = widget.product!.descriptions;
      _priceController.text = widget.product!.price.toString();
      _stockController.text = widget.product!.stock.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  // PERBAIKAN 2: Membuat fungsi submit data ke database Laravel
  Future<void> _submitData() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final name = _nameController.text.trim();
      final description = _descController.text.trim();
      final price = int.parse(_priceController.text.trim());
      final stock = int.parse(_stockController.text.trim());

      if (_isEditMode) {
        // Mode Edit: Panggil service updateProduct
        await ApiService.updateProduct(
          widget.product!.id,
          {
            'name': name,
            'descriptions': description, // Sesuaikan dengan key field di database Laravel dosenmu
            'price': price,
            'stock': stock,
          },
        );
      } else {
        // Mode Tambah Baru: Panggil service addProduct
        await ApiService.addProduct({
          'name': name,
          'descriptions': description,
          'price': price,
          'stock': stock,
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode ? 'Produk berhasil diperbarui' : 'Produk berhasil ditambahkan'),
          backgroundColor: Colors.green,
        ),
      );

      // Kembali ke halaman utama dengan status sukses (true) agar daftar produk otomatis auto-refresh
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Produk' : 'Tambah Produk'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator()) // Menampilkan animasi loading jika sedang memproses API
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Nama Produk', border: OutlineInputBorder()),
                    validator: (value) => value == null || value.trim().isEmpty ? 'Nama tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descController,
                    decoration: const InputDecoration(labelText: 'Deskripsi Produk', border: OutlineInputBorder()),
                    maxLines: 3,
                    validator: (value) => value == null || value.trim().isEmpty ? 'Deskripsi tidak boleh kosong' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(labelText: 'Harga (Rp)', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (value) => value == null || int.tryParse(value) == null ? 'Masukkan nominal harga yang valid' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _stockController,
                    decoration: const InputDecoration(labelText: 'Jumlah Stok', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (value) => value == null || int.tryParse(value) == null ? 'Masukkan jumlah stok yang valid' : null,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _submitData, // Memanggil fungsi API saat tombol diklik
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      _isEditMode ? 'Simpan Perubahan' : 'Tambah Produk Baru',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              ),
            ),
    );
  }
}