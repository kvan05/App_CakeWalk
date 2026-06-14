import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../core/colors.dart';
import '../core/api_client.dart';
import '../models/order.dart';
import '../widgets/card_container.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<List<Order>> _orderFuture;
  Order? _order;
  bool _isUpdating = false;

  // Status flow theo đúng giá trị trong DB
  final List<Map<String, String>> _statusOptions = [
    {'key': 'pending', 'label': 'Chờ xác nhận'},
    {'key': 'processing', 'label': 'Đang làm'},
    {'key': 'ready', 'label': 'Sẵn sàng giao'},
    {'key': 'delivered', 'label': 'Hoàn thành'},
    {'key': 'cancelled', 'label': 'Đã hủy'},
  ];

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    final orders = await ApiClient.fetchOrders();
    final id = int.tryParse(widget.orderId) ?? 0;
    final found = orders.where((o) => o.id == id).toList();
    if (found.isNotEmpty && mounted) {
      setState(() => _order = found.first);
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();

    // Hiển thị lựa chọn Nguồn ảnh
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Chụp ảnh mới'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null && mounted) {
      final pickedFile = await picker.pickImage(source: source, imageQuality: 80);

      if (pickedFile != null && mounted) {
        setState(() => _isUpdating = true);

        final file = File(pickedFile.path);
        final imageUrl = await ApiClient.uploadImage(file);

        if (imageUrl != null) {
          // Backend trả về FULL URL (có http://...), dùng luôn không cần cộng chuỗi
          final String fullUrl = imageUrl.startsWith('http') 
              ? imageUrl 
              : 'http://${ApiClient.platformHost}:3000$imageUrl';
              
          final success = await ApiClient.updateOrderFinishedImage(_order!.id, fullUrl);

          if (success && mounted) {
            await _loadOrder();
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('✅ Đã tải ảnh bánh thành công!'),
              backgroundColor: Colors.green,
            ));
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('❌ Không thể tải ảnh lên. Hãy thử lại.'),
              backgroundColor: Colors.red,
            ));
          }
        }

        if (mounted) setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _updateStatus(String newStatusKey, String newStatusLabel) async {
    if (_order == null) return;
    setState(() => _isUpdating = true);

    final success = await ApiClient.updateOrderStatus(_order!.id, newStatusKey);

    if (mounted) {
      setState(() => _isUpdating = false);
      if (success) {
        await _loadOrder(); // reload để lấy data mới nhất
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('✅ Đã cập nhật: $newStatusLabel'),
          backgroundColor: Colors.green,
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('❌ Không thể cập nhật. Kiểm tra kết nối server.'),
          backgroundColor: Colors.red,
        ));
      }
    }
    if (mounted) Navigator.pop(context); // đóng bottom sheet
  }

  void _showStatusBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cập nhật trạng thái',
                  style: GoogleFonts.playfairDisplay(
                      fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 16),
              ..._statusOptions.map((s) {
                final isCurrentStatus = _order?.status == s['key'];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  leading: Container(
                    width: 12, height: 12,
                    decoration: BoxDecoration(
                      color: _order != null && isCurrentStatus ? Colors.green : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: isCurrentStatus ? Colors.green : Colors.grey, width: 2),
                    ),
                  ),
                  title: Text(s['label']!, style: GoogleFonts.inter(
                    fontWeight: isCurrentStatus ? FontWeight.bold : FontWeight.normal,
                    color: isCurrentStatus ? AppColors.textPrimary : AppColors.textSecondary,
                  )),
                  trailing: isCurrentStatus
                      ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
                      : null,
                  onTap: isCurrentStatus ? null : () => _updateStatus(s['key']!, s['label']!),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_order == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Chi tiết đơn #${widget.orderId}',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          backgroundColor: AppColors.background, elevation: 0,
        ),
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator(color: AppColors.textPrimary)),
      );
    }

    final order = _order!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Đơn hàng #${order.id}',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: _isUpdating
          ? const Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [CircularProgressIndicator(color: AppColors.textPrimary), SizedBox(height: 16),
                Text('Đang cập nhật...')]))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── TRẠNG THÁI ──────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: order.statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            order.displayStatus,
                            style: GoogleFonts.inter(color: order.statusColor, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        const Spacer(),
                        if ((order.status == 'ready' || order.status == 'delivered') && 
                            (order.finishedImageUrl == null || order.finishedImageUrl!.isEmpty))
                          IconButton(
                            onPressed: _pickAndUploadImage,
                            icon: const Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                            tooltip: 'Tải ảnh hoàn thành',
                          ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _showStatusBottomSheet,
                          icon: const Icon(Icons.edit_rounded, size: 16),
                          label: Text('Cập nhật', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── KHÁCH HÀNG ──────────────────────────────
                  _buildSection('Thông tin khách hàng', [
                    _infoRow(Icons.person_outline, 'Khách hàng', order.user?.fullName ?? 'Khách #${order.userId}'),
                    _infoRow(Icons.phone_outlined, 'Điện thoại', order.shippingPhone ?? '—'),
                    _infoRow(Icons.location_on_outlined, 'Địa chỉ', order.shippingAddress ?? '—', maxLines: 2),
                    if (order.deliveryDate != null)
                      _infoRow(Icons.calendar_today_outlined, 'Ngày giao',
                          '${order.deliveryDate}${order.deliveryTime != null ? ' lúc ${order.deliveryTime}' : ''}'),
                    _infoRow(Icons.payment_outlined, 'Thanh toán', order.paymentMethod ?? '—'),
                  ]),

                  if (order.note != null && order.note!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSection('Ghi chú từ khách', [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(order.note!, style: GoogleFonts.inter(color: AppColors.textSecondary, height: 1.6)),
                      ),
                    ]),
                  ],

                  const SizedBox(height: 16),

                  // ── SẢN PHẨM ────────────────────────────────
                  _buildSection(
                    'Sản phẩm đã đặt (${order.orderItems.length})',
                    order.orderItems.map((item) => _buildProductItem(item)).toList(),
                  ),

                  const SizedBox(height: 16),

                  // ── TỔNG TIỀN ────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Tổng thanh toán',
                            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        Text(
                          '${_formatPrice(order.totalAmount)} ₫',
                          style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.accent),
                        ),
                      ],
                    ),
                  ),

                  if (order.finishedImageUrl != null && order.finishedImageUrl!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildSection('Ảnh bánh đã làm xong', [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(order.finishedImageUrl!,
                            fit: BoxFit.cover, width: double.infinity, height: 220,
                            errorBuilder: (ctx, _, __) => Container(
                              height: 220,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image_outlined, color: Colors.grey, size: 48),
                                  SizedBox(height: 8),
                                  Text('Không thể tải ảnh', style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            )),
                      ),
                    ]),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          SizedBox(width: 90, child: Text(label, style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13))),
          Expanded(
            child: Text(value, maxLines: maxLines, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _buildProductItem(OrderItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: item.product?.imageUrl != null
                ? Image.network(item.product!.imageUrl!, width: 60, height: 60, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _productPlaceholder())
                : _productPlaceholder(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product?.name ?? 'Sản phẩm #${item.productId}',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text('x${item.quantity}  ×  ${_formatPrice(item.price)} ₫',
                    style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
          ),
          Text('${_formatPrice(item.subtotal)} ₫',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _productPlaceholder() => Container(
    width: 60, height: 60,
    decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
    child: const Icon(Icons.cake_outlined, color: AppColors.accent),
  );

  String _formatPrice(double price) {
    return price.toInt().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.',
    );
  }
}
