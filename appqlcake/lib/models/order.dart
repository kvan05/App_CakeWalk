import 'package:flutter/material.dart';

class Order {
  final int id;
  final int userId;
  final double totalAmount;
  final String? status;
  final String? shippingAddress;
  final String? shippingPhone;
  final String? deliveryDate;
  final String? deliveryTime;
  final String? paymentMethod;
  final String? note;
  final String? finishedImageUrl;
  final DateTime? orderDate;
  final OrderUser? user;
  final List<OrderItem> orderItems;

  Order({
    required this.id,
    required this.userId,
    required this.totalAmount,
    this.status,
    this.shippingAddress,
    this.shippingPhone,
    this.deliveryDate,
    this.deliveryTime,
    this.paymentMethod,
    this.note,
    this.finishedImageUrl,
    this.orderDate,
    this.user,
    required this.orderItems,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] ?? 0,
      userId: json['userId'] ?? 0,
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['status'],
      shippingAddress: json['shippingAddress'],
      shippingPhone: json['shippingPhone'],
      deliveryDate: json['deliveryDate'],
      deliveryTime: json['deliveryTime'],
      paymentMethod: json['paymentMethod'],
      note: json['note'],
      finishedImageUrl: json['finishedImageUrl'],
      orderDate: json['orderDate'] != null ? DateTime.tryParse(json['orderDate']) : null,
      user: json['user'] != null ? OrderUser.fromJson(json['user']) : null,
      orderItems: (json['orderItems'] as List<dynamic>?)
              ?.map((e) => OrderItem.fromJson(e))
              .toList() ??
          [],
    );
  }

  // Trạng thái đơn hàng hiện tại (từ DB)
  String get displayStatus {
    switch (status?.toLowerCase()) {
      case 'pending': return 'Chờ xác nhận';
      case 'processing': return 'Đang làm';
      case 'ready': return 'Sẵn sàng giao';
      case 'delivered': return 'Hoàn thành';
      case 'cancelled': return 'Đã hủy';
      default: return status ?? 'Không rõ';
    }
  }

  // Màu trạng thái
  Color get statusColor {
    switch (status?.toLowerCase()) {
      case 'pending': return const Color(0xFFFF9800);
      case 'processing': return const Color(0xFF2196F3);
      case 'ready': return const Color(0xFF9C27B0);
      case 'delivered': return const Color(0xFF4CAF50);
      case 'cancelled': return const Color(0xFFF44336);
      default: return const Color(0xFF9E9E9E);
    }
  }
}

class OrderUser {
  final int id;
  final String? fullName;
  final String email;
  final String? phone;

  OrderUser({
    required this.id,
    this.fullName,
    required this.email,
    this.phone,
  });

  factory OrderUser.fromJson(Map<String, dynamic> json) {
    return OrderUser(
      id: json['id'] ?? 0,
      fullName: json['fullName'],
      email: json['email'] ?? '',
      phone: json['phone'],
    );
  }
}

class OrderItem {
  final int id;
  final int orderId;
  final int productId;
  final int quantity;
  final double price;
  final OrderItemProduct? product;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.price,
    this.product,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] ?? 0,
      orderId: json['orderId'] ?? 0,
      productId: json['productId'] ?? 0,
      quantity: json['quantity'] ?? 1,
      price: (json['price'] ?? 0).toDouble(),
      product: json['product'] != null ? OrderItemProduct.fromJson(json['product']) : null,
    );
  }

  double get subtotal => price * quantity;
}

class OrderItemProduct {
  final int id;
  final String name;
  final String? imageUrl;
  final double price;

  OrderItemProduct({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.price,
  });

  factory OrderItemProduct.fromJson(Map<String, dynamic> json) {
    return OrderItemProduct(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      imageUrl: json['imageUrl'],
      price: (json['price'] ?? 0).toDouble(),
    );
  }
}
