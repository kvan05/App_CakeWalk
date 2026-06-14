import 'package:flutter/material.dart';
import '../core/colors.dart';
import '../models/product.dart';
import '../core/api_client.dart';

class ProductEditScreen extends StatefulWidget {
  final Product? product; // null = Thêm mới, có dữ liệu = Chỉnh sửa

  const ProductEditScreen({super.key, this.product});

  @override
  State<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends State<ProductEditScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _sizeController;
  late TextEditingController _descriptionController;
  late TextEditingController _imageUrlController;
  late TextEditingController _stockController;

  String _selectedCategory = 'Bánh sinh nhật';

  final List<String> _categories = [
    'Bánh sinh nhật',
    'Bánh kem tươi',
    'Bánh Red Velvet',
    'Bánh Socola',
    'Bánh Tiramisu',
    'Bánh Matcha',
    'Bánh theo mùa',
    'Bánh trái cây',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.product;

    _nameController = TextEditingController(text: p?.name ?? '');
    _priceController = TextEditingController(text: p?.price.toString() ?? '');
    _sizeController = TextEditingController(text: p?.size ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _imageUrlController = TextEditingController(text: p?.imageUrl ?? '');
    _stockController = TextEditingController(text: (p?.stock ?? 0).toString());

    // Đảm bảo category có trong list, nếu không chọn cái đầu tiên
    _selectedCategory = p?.category != null && _categories.contains(p!.category)
        ? p.category
        : _categories[0];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _sizeController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final productData = Product(
        id: widget.product?.id ?? '0', // Server sẽ tự sinh ID nếu tạo mới
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.tryParse(_priceController.text) ?? 0,
        size: _sizeController.text.trim(),
        category: _selectedCategory,
        imageUrl: _imageUrlController.text.trim().isEmpty
            ? 'https://picsum.photos/id/1080/400/300'
            : _imageUrlController.text.trim(),
        stock: int.tryParse(_stockController.text) ?? 0,
      );

      bool success;
      if (widget.product == null) {
        success = await ApiClient.createProduct(productData);
      } else {
        success = await ApiClient.updateProduct(productData);
      }

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.product == null
                    ? 'Đã thêm sản phẩm mới thành công!'
                    : 'Đã cập nhật sản phẩm thành công!',
              ),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context, true); // Trả về true để báo reload
        }
      } else {
        throw Exception('Thao tác không thành công');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.product != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEditing ? 'Chỉnh sửa sản phẩm' : 'Thêm sản phẩm mới'),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // Ảnh preview (có thể cải tiến sau với image_picker)
              Center(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: AppColors.accent.withOpacity(0.1),
                    image: _imageUrlController.text.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(_imageUrlController.text),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _imageUrlController.text.isEmpty
                      ? const Icon(
                          Icons.cake,
                          size: 80,
                          color: AppColors.accent,
                        )
                      : null,
                ),
              ),

              const SizedBox(height: 24),

              // Tên sản phẩm
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Tên sản phẩm',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Vui lòng nhập tên sản phẩm'
                    : null,
              ),

              const SizedBox(height: 16),

              // Giá và Kích thước
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Giá (₫)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nhập giá sản phẩm'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _sizeController,
                      decoration: const InputDecoration(
                        labelText: 'Kích thước (ví dụ: 24cm)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Danh mục
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Danh mục',
                  border: OutlineInputBorder(),
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),

              const SizedBox(height: 16),

              // Tồn kho với nút +/-
              Row(
                children: [
                  const Text('Tồn kho', style: TextStyle(fontSize: 16)),
                  const Spacer(),
                  IconButton(
                    onPressed: () {
                      int current = int.tryParse(_stockController.text) ?? 0;
                      if (current > 0) {
                        _stockController.text = (current - 1).toString();
                      }
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  SizedBox(
                    width: 80,
                    child: TextFormField(
                      controller: _stockController,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      int current = int.tryParse(_stockController.text) ?? 0;
                      _stockController.text = (current + 1).toString();
                    },
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Mô tả
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Mô tả sản phẩm',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
              ),

              const SizedBox(height: 16),

              // URL ảnh
              TextFormField(
                controller: _imageUrlController,
                decoration: const InputDecoration(
                  labelText: 'URL hình ảnh',
                  border: OutlineInputBorder(),
                  hintText: 'https://...',
                ),
                onChanged: (value) => setState(() {}),
              ),

              const SizedBox(height: 40),

              // Nút lưu
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isLoading 
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : Text(
                        isEditing ? 'Lưu thay đổi' : 'Thêm sản phẩm',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
