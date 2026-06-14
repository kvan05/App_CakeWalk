import 'package:flutter/material.dart';
import '../core/colors.dart';
import '../widgets/card_container.dart';
import '../models/product.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final bool isOutOfStock = product.stock <= 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Chi tiết sản phẩm'),
            Text(
              'ID: ${product.id}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh sản phẩm lớn
            Container(
              width: double.infinity,
              height: 280, // ← Giảm chiều cao
              color: AppColors.accent.withValues(alpha: 0.08),
              child: Image.network(
                product.imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.cake, size: 100, color: AppColors.accent),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tên sản phẩm + Trạng thái
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Chip(
                        label: Text(
                          isOutOfStock ? 'Hết hàng' : product.displayStatus,
                        ),
                        backgroundColor: isOutOfStock
                            ? Colors.red.withOpacity(0.12)
                            : product.statusColor.withOpacity(0.15),
                        labelStyle: TextStyle(
                          color: isOutOfStock
                              ? Colors.red
                              : product.statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Giá - Size - Tồn kho
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '${product.price.toStringAsFixed(0)} ₫',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Chip(
                        label: Text(product.size),
                        backgroundColor: AppColors.accent.withOpacity(0.15),
                        labelStyle: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 15,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Tồn kho: ${product.stock}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: product.stock > 10
                              ? AppColors.accent
                              : Colors.orange,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // Mô tả sản phẩm
                  CardContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mô tả sản phẩm',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          product.description,
                          style: const TextStyle(fontSize: 16, height: 1.55),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Thông tin quản trị
                  CardContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Thông tin quản trị',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildInfoRow(
                          Icons.category,
                          'Danh mục',
                          product.category,
                        ),
                        const Divider(),
                        _buildInfoRow(
                          Icons.straighten,
                          'Kích thước',
                          product.size,
                        ),
                        const Divider(),
                        _buildInfoRow(
                          Icons.inventory_2,
                          'Số lượng tồn kho',
                          '${product.stock}',
                        ),
                        const Divider(),
                        _buildInfoRow(
                          Icons.calendar_today,
                          'Ngày tạo',
                          product.createdAt != null
                              ? '${product.createdAt!.day.toString().padLeft(2, '0')}/'
                                    '${product.createdAt!.month.toString().padLeft(2, '0')}/'
                                    '${product.createdAt!.year}'
                              : 'Chưa có dữ liệu',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Nút Cập nhật
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Chuyển đến trang chỉnh sửa sản phẩm',
                            ),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit, size: 24),
                      label: const Text(
                        'Cập nhật sản phẩm',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 24),
          const SizedBox(width: 14),
          Text(
            label,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15.5),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              fontSize: 15.5,
            ),
          ),
        ],
      ),
    );
  }
}
