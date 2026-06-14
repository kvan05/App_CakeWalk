import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/colors.dart';
import '../core/api_client.dart';
import '../models/order.dart';
import '../models/product.dart';
import 'orders_screen.dart';
import 'products_screen.dart';
import 'create_order_screen.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import '../widgets/stat_card.dart';
import '../core/notification_service.dart';
import '../models/notification_model.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  List<Order> _recentOrders = [];
  double _todayRevenue = 0;
  int _pendingOrdersCount = 0;
  int _lowStockCount = 0;
  int _todayCompletedCount = 0;

  final NotificationService _notifService = NotificationService();

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
    _notifService.init(); // Khởi tạo socket & config
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final orders = await ApiClient.fetchOrders();
      final products = await ApiClient.fetchProducts();

      final now = DateTime.now();
      double revenue = 0;
      int pending = 0;
      int completedToday = 0;

      for (var order in orders) {
        // Tính doanh thu hôm nay (đơn delivered)
        if (order.status == 'delivered' && 
            order.orderDate != null &&
            order.orderDate!.day == now.day && 
            order.orderDate!.month == now.month && 
            order.orderDate!.year == now.year) {
          revenue += order.totalAmount;
          completedToday++;
        }
        
        // Đơn chờ xử lý
        if (order.status == 'pending') {
          pending++;
        }
      }

      // Sản phẩm sắp hết (stock < 5)
      int lowStock = products.where((p) => p.stock < 5).length;

      if (mounted) {
        setState(() {
          _recentOrders = orders.take(5).toList();
          _todayRevenue = revenue;
          _pendingOrdersCount = pending;
          _lowStockCount = lowStock;
          _todayCompletedCount = completedToday;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching dashboard data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _fetchDashboardData,
        color: AppColors.textPrimary,
        child: CustomScrollView(
          slivers: [
            // AppBar tinh tế
            SliverAppBar(
              floating: true,
              backgroundColor: AppColors.background,
              elevation: 0,
              centerTitle: false,
              title: Text(
                'CakeWalk Admin',
                style: GoogleFonts.playfairDisplay(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              actions: [
                StreamBuilder<List<NotificationModel>>(
                  stream: _notifService.stream,
                  builder: (context, snapshot) {
                    final unreadCount = _notifService.unreadCount;
                    return IconButton(
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 28),
                          if (unreadCount > 0)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                child: Text(
                                  '$unreadCount',
                                  style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                      onPressed: () => Navigator.push(
                        context, 
                        MaterialPageRoute(builder: (_) => const NotificationsScreen())
                      ).then((_) => setState(() {})),
                    );
                  },
                ),
                const SizedBox(width: 8),
              ],
            ),

            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: AppColors.textPrimary)),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 12),
                    
                    // Lời chào
                    Text(
                      _getGreeting(),
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hôm nay có gì!',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    
                    const SizedBox(height: 32),

                    // Quick Actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _quickAction(Icons.add_shopping_cart_rounded, 'Tạo đơn', () => _navigateToCreateOrder(context)),
                        _quickAction(Icons.inventory_2_outlined, 'Nhập kho', () => _navigateToProducts(context)),
                        _quickAction(Icons.bar_chart_rounded, 'Báo cáo', () => _navigateToReports(context)),
                        _quickAction(Icons.settings_outlined, 'Cài đặt', () {}),
                      ],
                    ),

                    const SizedBox(height: 36),

                    // Chỉ số chính (Revenue & Pending)
                    Row(
                      children: [
                        Expanded(
                          child: _insightCard(
                            'Doanh thu hôm nay',
                            '${_formatPrice(_todayRevenue)} ₫',
                            Icons.trending_up_rounded,
                            const Color(0xFF81C784),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _insightCard(
                            'Đơn chờ xử lý',
                            '$_pendingOrdersCount',
                            Icons.hourglass_empty_rounded,
                            const Color(0xFFFBC02D),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _insightCard(
                            'Đã hoàn thành',
                            '$_todayCompletedCount',
                            Icons.task_alt_rounded,
                            const Color(0xFF4DB6AC),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _insightCard(
                            'Cần nhập hàng',
                            '$_lowStockCount',
                            Icons.report_problem_outlined,
                            const Color(0xFFE57373),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Đơn hàng gần đây
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Đơn hàng gần đây',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: () => _navigateToOrders(context),
                          child: Text(
                            'Xem tất cả',
                            style: GoogleFonts.inter(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (_recentOrders.isEmpty)
                      _emptyState('Chưa có đơn hàng nào hôm nay')
                    else
                      ..._recentOrders.map((order) => _buildOrderTile(context, order)),

                    const SizedBox(height: 100),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Icon(icon, color: AppColors.textPrimary, size: 26),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _insightCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 20),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderTile(BuildContext context, Order order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.02)),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 50, height: 50,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.receipt_long_rounded, color: AppColors.accent),
        ),
        title: Text(
          'Đơn #${order.id}',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          order.user?.fullName ?? 'Khách #${order.userId}',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${_formatPrice(order.totalAmount)} ₫',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              order.displayStatus,
              style: GoogleFonts.inter(
                color: order.statusColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        onTap: () => _navigateToOrders(context),
      ),
    );
  }

  Widget _emptyState(String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text(msg, style: GoogleFonts.inter(color: AppColors.textSecondary)),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng!';
    if (hour < 18) return 'Chào buổi chiều!';
    return 'Chào buổi tối!';
  }

  String _formatPrice(double price) {
    return price.toInt().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => '.',
    );
  }

  void _navigateToCreateOrder(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateOrderScreen()))
        .then((_) => _fetchDashboardData());
  }

  void _navigateToOrders(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen()))
        .then((_) => _fetchDashboardData());
  }

  void _navigateToProducts(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductsScreen()))
        .then((_) => _fetchDashboardData());
  }

  void _navigateToReports(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
  }
}
