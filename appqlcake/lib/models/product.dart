import 'package:flutter/material.dart';

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String size;
  final String category;
  final String imageUrl;

  // === Các trường mới dành cho quản lý ===
  final int stock; // Số lượng tồn kho
  final String?
  status; // Trạng thái: 'in_stock', 'out_of_stock', 'discontinued'
  final bool isActive; // Sản phẩm đang hiển thị hay bị ẩn
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.size,
    required this.category,
    required this.imageUrl,
    this.stock = 0,
    this.status,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  // Trạng thái hiển thị dễ đọc
  String get displayStatus {
    if (!isActive) return 'Ngừng kinh doanh';
    if (stock <= 0) return 'Hết hàng';
    if (stock < 10) return 'Sắp hết hàng';
    return 'Còn hàng';
  }

  // Màu sắc tương ứng với trạng thái
  Color get statusColor {
    if (!isActive) return Colors.red;
    if (stock <= 0) return Colors.red;
    if (stock < 10) return Colors.orange;
    return Colors.green;
  }

  // CopyWith - rất hữu ích khi chỉnh sửa sản phẩm
  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? size,
    String? category,
    String? imageUrl,
    int? stock,
    String? status,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      size: size ?? this.size,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      stock: stock ?? this.stock,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      size: '', // không có trong DB, dùng biến thể thay thế
      category: json['category']?['name'] ?? json['categoryId']?.toString() ?? '',
      imageUrl: json['imageUrl'] ?? '',
      stock: json['stock'] ?? 0,
      status: json['badge'],
      isActive: true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'size': size,
      'category': category,
      'imageUrl': imageUrl,
      'stock': stock,
      'status': status,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}
