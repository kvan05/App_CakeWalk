import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/colors.dart';
import '../core/api_client.dart';
import '../models/order.dart';
import 'order_detail_screen.dart';
import 'package:intl/intl.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String _selectedFilter = 'Tất cả';
  late Future<List<Order>> _ordersFuture;
  
  // Controllers & State cho Tìm kiếm/Lọc
  final _searchController = TextEditingController();
  DateTime? _filterOrderDate;
  DateTime? _filterDeliveryDate;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _ordersFuture = ApiClient.fetchOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _ordersFuture = ApiClient.fetchOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Quản lý đơn hàng',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.textPrimary,
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.textPrimary));
          }

          final allOrders = snapshot.data ?? [];
          
          // Logic lọc nâng cao kết hợp: Trạng thái + Tìm kiếm + Ngày
          final filteredOrders = allOrders.where((order) {
            // 1. Lọc theo trạng thái
            bool matchesStatus = _selectedFilter == 'Tất cả' || order.status == _selectedFilterKey;
            
            // 2. Lọc theo từ khóa tìm kiếm (ID, Tên, SĐT)
            bool matchesSearch = true;
            if (_searchQuery.isNotEmpty) {
              final q = _searchQuery.toLowerCase();
              final orderIdStr = order.id.toString();
              final custName = order.user?.fullName?.toLowerCase() ?? '';
              final phone = order.shippingPhone ?? '';
              matchesSearch = orderIdStr.contains(q) || custName.contains(q) || phone.contains(q);
            }

            // 3. Lọc theo Ngày đặt
            bool matchesOrderDate = true;
            if (_filterOrderDate != null && order.orderDate != null) {
              matchesOrderDate = order.orderDate!.year == _filterOrderDate!.year &&
                                 order.orderDate!.month == _filterOrderDate!.month &&
                                 order.orderDate!.day == _filterOrderDate!.day;
            }

            // 4. Lọc theo Ngày giao
            bool matchesDeliveryDate = true;
            if (_filterDeliveryDate != null && order.deliveryDate != null) {
              final selectedStr = DateFormat('dd/MM/yyyy').format(_filterDeliveryDate!);
              matchesDeliveryDate = order.deliveryDate == selectedStr;
            }

            return matchesStatus && matchesSearch && matchesOrderDate && matchesDeliveryDate;
          }).toList();

          return Column(
            children: [
              // Thanh tìm kiếm & Bộ lọc linh hoạt
              _buildSearchAndFilterHeader(),

              // Filter Chips (Trạng thái)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Tất cả', 'Tất cả', filteredOrders.length, allOrders.length),
                      const SizedBox(width: 8),
                      _buildFilterChip('Chờ xác nhận', 'pending', null, allOrders.where((o) => o.status == 'pending').length),
                      _buildFilterChip('Đang làm', 'processing', null, allOrders.where((o) => o.status == 'processing').length),
                      _buildFilterChip('Sẵn sàng', 'ready', null, allOrders.where((o) => o.status == 'ready').length),
                      _buildFilterChip('Hoàn thành', 'delivered', null, allOrders.where((o) => o.status == 'delivered').length),
                      _buildFilterChip('Đã hủy', 'cancelled', null, allOrders.where((o) => o.status == 'cancelled').length),
                    ],
                  ),
                ),
              ),

              // Hiển thị số lượng & Nút Xóa lọc
              _buildActiveFilters(filteredOrders.length),

              // List
              Expanded(
                child: filteredOrders.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: filteredOrders.length,
                        itemBuilder: (context, index) => _buildOrderCard(context, filteredOrders[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilterHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: const BoxDecoration(color: AppColors.background),
      child: Column(
        children: [
          // Tìm kiếm
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Tìm mã đơn, tên, số điện thoại...',
              prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
              suffixIcon: _searchQuery.isNotEmpty 
                ? IconButton(icon: const Icon(Icons.close), onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  })
                : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
          const SizedBox(height: 12),
          // Lọc theo ngày
          Row(
            children: [
              Expanded(child: _dateFilterButton('Ngày đặt', _filterOrderDate, (d) => setState(() => _filterOrderDate = d))),
              const SizedBox(width: 12),
              Expanded(child: _dateFilterButton('Ngày giao', _filterDeliveryDate, (d) => setState(() => _filterDeliveryDate = d))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateFilterButton(String label, DateTime? selected, Function(DateTime?) onSelected) {
    return GestureDetector(
      onTap: () async {
        final d = await showDatePicker(
          context: context, 
          initialDate: selected ?? DateTime.now(), 
          firstDate: DateTime(2020), 
          lastDate: DateTime(2030)
        );
        if (d != null) onSelected(d);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected != null ? AppColors.accent.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected != null ? AppColors.accent : Colors.black.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_month_outlined, size: 16, color: selected != null ? AppColors.accent : AppColors.textSecondary),
            const SizedBox(width: 8),
            Text(
              selected != null ? DateFormat('dd/MM/yyyy').format(selected) : label,
              style: GoogleFonts.inter(fontSize: 12, color: selected != null ? AppColors.accent : AppColors.textPrimary, fontWeight: selected != null ? FontWeight.bold : FontWeight.normal),
            ),
            if (selected != null) ...[
              const Spacer(),
              GestureDetector(onTap: () => onSelected(null), child: const Icon(Icons.close, size: 14, color: AppColors.accent)),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilters(int count) {
    bool hasFilters = _searchQuery.isNotEmpty || _filterOrderDate != null || _filterDeliveryDate != null || _selectedFilter != 'Tất cả';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$count đơn hàng', style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13)),
          if (hasFilters)
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _filterOrderDate = null;
                  _filterDeliveryDate = null;
                  _selectedFilter = 'Tất cả';
                });
              },
              child: Text('Xóa lọc', style: GoogleFonts.inter(color: Colors.red, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off_outlined, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text('Không tìm thấy đơn hàng phù hợp', style: GoogleFonts.inter(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  String get _selectedFilterKey {
    switch (_selectedFilter) {
      case 'Chờ xác nhận': return 'pending';
      case 'Đang làm': return 'processing';
      case 'Sẵn sàng': return 'ready';
      case 'Hoàn thành': return 'delivered';
      case 'Đã hủy': return 'cancelled';
      default: return '';
    }
  }

  Widget _buildFilterChip(String label, String key, int? count, int total) {
    final bool isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.textPrimary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.textPrimary : AppColors.textSecondary.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                color: isSelected ? Colors.white : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withOpacity(0.2) : AppColors.textSecondary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$total',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, Order order) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id.toString())),
        ).then((_) => _refresh());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: ID và trạng thái
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Đơn #${order.id}',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: order.statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order.displayStatus,
                    style: GoogleFonts.inter(
                      color: order.statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Khách hàng
            Row(
              children: [
                const Icon(Icons.person_outline, size: 16, color: Color(0xFF9E9E9E)),
                const SizedBox(width: 6),
                Text(
                  order.user?.fullName ?? 'Khách hàng #${order.userId}',
                  style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 4),

            if (order.shippingPhone != null) ...[
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 16, color: Color(0xFF9E9E9E)),
                  const SizedBox(width: 6),
                  Text(
                    order.shippingPhone!,
                    style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],

            if (order.deliveryDate != null) ...[
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF9E9E9E)),
                  const SizedBox(width: 6),
                  Text(
                    'Giao: ${order.deliveryDate}${order.deliveryTime != null ? ' lúc ${order.deliveryTime}' : ''}',
                    style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],

            const Divider(height: 16),

            // Tổng tiền & số món
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${order.orderItems.length} sản phẩm',
                  style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
                ),
                Text(
                  '${_formatPrice(order.totalAmount)} ₫',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    return price.toInt().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => '.',
    );
  }
}
