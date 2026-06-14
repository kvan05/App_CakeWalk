import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/user.dart';

class ApiClient {
  // Android Emulator cần dùng 10.0.2.2 thay vì localhost
  // iOS Simulator / macOS dùng localhost bình thường
  static String get platformHost =>
      Platform.isAndroid ? '10.0.2.2' : 'localhost';

  static String get baseUrl => 'http://$platformHost:3000/api/admin';

  // Headers mặc định
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ─── ORDERS ───────────────────────────────────────────────────────────────

  /// Lấy tất cả đơn hàng từ DB
  static Future<List<Order>> fetchOrders() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/orders'), headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Order.fromJson(json)).toList();
      } else {
        throw Exception('Lỗi server: ${response.statusCode}');
      }
    } catch (e) {
      print('[ApiClient] fetchOrders error: $e');
      rethrow;
    }
  }

  /// Cập nhật trạng thái đơn hàng
  static Future<bool> updateOrderStatus(int orderId, String newStatus) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/orders'),
        headers: _headers,
        body: json.encode({'id': orderId, 'status': newStatus}),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('[ApiClient] updateOrderStatus error: $e');
      return false;
    }
  }

  /// Tải ảnh lên server
  static Future<String?> uploadImage(File file) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://$platformHost:3000/api/upload'),
      );

      final mimeType = lookupMimeType(file.path) ?? 'image/jpeg';
      final fileStream = http.ByteStream(file.openRead());
      final length = await file.length();

      final multipartFile = http.MultipartFile(
        'file',
        fileStream,
        length,
        filename: file.path.split('/').last,
        contentType: MediaType.parse(mimeType),
      );

      request.files.add(multipartFile);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['url'];
        }
      }
      return null;
    } catch (e) {
      print('[ApiClient] uploadImage error: $e');
      return null;
    }
  }

  /// Cập nhật URL ảnh hoàn thành cho đơn hàng
  static Future<bool> updateOrderFinishedImage(int orderId, String imageUrl) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders/$orderId/image'),
        headers: _headers,
        body: json.encode({'imageUrl': imageUrl}),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('[ApiClient] updateOrderFinishedImage error: $e');
      return false;
    }
  }

  /// Lấy danh sách khách hàng
  static Future<List<AppUser>> fetchCustomers() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/users'), headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => AppUser.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('[ApiClient] fetchCustomers error: $e');
      return [];
    }
  }

  /// Tạo đơn hàng mới từ admin
  static Future<bool> createOrder(Map<String, dynamic> orderData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders/create'),
        headers: _headers,
        body: json.encode(orderData),
      ).timeout(const Duration(seconds: 15));

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('[ApiClient] createOrder error: $e');
      return false;
    }
  }

  // ─── PRODUCTS ─────────────────────────────────────────────────────────────

  /// Lấy tất cả sản phẩm từ DB
  static Future<List<Product>> fetchProducts() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/products'), headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Product.fromJson(json)).toList();
      } else {
        throw Exception('Lỗi server: ${response.statusCode}');
      }
    } catch (e) {
      print('[ApiClient] fetchProducts error: $e');
      rethrow;
    }
  }

  /// Cập nhật tồn kho sản phẩm
  static Future<bool> updateProductStock(int productId, int newStock) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/products'),
        headers: _headers,
        body: json.encode({'id': productId, 'stock': newStock}),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('[ApiClient] updateProductStock error: $e');
      return false;
    }
  }

  /// Thêm sản phẩm mới
  static Future<bool> createProduct(Product product) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: _headers,
        body: json.encode(product.toJson()),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 201;
    } catch (e) {
      print('[ApiClient] createProduct error: $e');
      return false;
    }
  }

  /// Cập nhật thông tin sản phẩm
  static Future<bool> updateProduct(Product product) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/products/${product.id}'),
        headers: _headers,
        body: json.encode(product.toJson()),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('[ApiClient] updateProduct error: $e');
      return false;
    }
  }

  /// Xóa sản phẩm
  static Future<bool> deleteProduct(String productId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/products/$productId'),
        headers: _headers,
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('[ApiClient] deleteProduct error: $e');
      return false;
    }
  }
}
