import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../core/colors.dart';
import '../core/api_client.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../widgets/stat_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _isLoading = true;
  List<Order> _allOrders = [];
  List<Product> _allProducts = [];

  // Thống kê
  double _totalRevenue = 0;
  int _totalOrdersCount = 0;
  double _avgOrderValue = 0;
  Map<int, double> _dailyRevenue = {};
  Map<String, double> _categoryRevenue = {};
  List<ProductQuantity> _topProducts = [];

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    setState(() => _isLoading = true);
    try {
      final orders = await ApiClient.fetchOrders();
      final products = await ApiClient.fetchProducts();

      _processData(orders, products);

      if (mounted) {
        setState(() {
          _allOrders = orders;
          _allProducts = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching report data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _processData(List<Order> orders, List<Product> products) {
    double totalRev = 0;
    int ordersCount = 0;
    Map<int, double> daily = {};
    Map<String, double> catRev = {};
    Map<String, int> productSales = {};

    final now = DateTime.now();
    final currentMonthOrders = orders.where((o) => o.orderDate != null && o.orderDate!.month == now.month).toList();

    for (var order in currentMonthOrders) {
      if (order.status == 'delivered') {
        totalRev += order.totalAmount;
        ordersCount++;

        // Daily
        int day = order.orderDate!.day;
        daily[day] = (daily[day] ?? 0) + order.totalAmount;

        // Category & Product Sales
        for (var item in order.orderItems) {
           // Find category from product models or item info
           // Note: OrderItemProduct doesn't have category, we might need to find it from _allProducts
           final p = products.firstWhere((element) => element.id == item.productId.toString(), orElse: () => products.first);
           catRev[p.category] = (catRev[p.category] ?? 0) + item.subtotal;
           
           productSales[p.name] = (productSales[p.name] ?? 0) + item.quantity;
        }
      }
    }

    // Sort top products
    var sortedProducts = productSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    _topProducts = sortedProducts.take(5).map((e) => ProductQuantity(e.key, e.value)).toList();

    _totalRevenue = totalRev;
    _totalOrdersCount = ordersCount;
    _avgOrderValue = ordersCount > 0 ? totalRev / ordersCount : 0;
    _dailyRevenue = daily;
    _categoryRevenue = catRev;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.textPrimary))
          : CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 120.0,
                  floating: false,
                  pinned: true,
                  elevation: 0,
                  backgroundColor: AppColors.background,
                  flexibleSpace: FlexibleSpaceBar(
                    titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                    title: Text(
                      'Báo Cáo Doanh Thu',
                      style: GoogleFonts.playfairDisplay(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.calendar_today_rounded, color: AppColors.textPrimary),
                      onPressed: () {},
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 10),
                      _buildSummaryGrid(),
                      const SizedBox(height: 32),
                      _buildRevenueChart(),
                      const SizedBox(height: 32),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: _buildCategoryChart()),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: _buildTopProducts()),
                        ],
                      ),
                      const SizedBox(height: 100),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSummaryGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        StatCard(
          title: 'Tổng doanh thu',
          value: _formatPrice(_totalRevenue),
          icon: Icons.payments_rounded,
          iconColor: Colors.green,
        ),
        StatCard(
          title: 'Đơn hoàn thành',
          value: '$_totalOrdersCount',
          icon: Icons.shopping_bag_rounded,
          iconColor: Colors.blue,
        ),
        StatCard(
          title: 'Giá trị TB đơn',
          value: _formatPrice(_avgOrderValue),
          icon: Icons.analytics_rounded,
          iconColor: Colors.orange,
        ),
        StatCard(
          title: 'Tăng trưởng',
          value: '+12.5%',
          icon: Icons.trending_up_rounded,
          iconColor: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildRevenueChart() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Biểu đồ doanh thu tháng này',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withOpacity(0.1), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 5,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text('${value.toInt()}', style: const TextStyle(color: Colors.grey, fontSize: 10)),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 500000,
                      reservedSize: 45,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox();
                        return Text('${(value / 1000).toInt()}k', style: const TextStyle(color: Colors.grey, fontSize: 10));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _getSpots(),
                    isCurved: true,
                    gradient: const LinearGradient(colors: [AppColors.primary, AppColors.accent]),
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [AppColors.primary.withOpacity(0.2), AppColors.accent.withOpacity(0.01)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _getSpots() {
    if (_dailyRevenue.isEmpty) {
      return [const FlSpot(0, 0), const FlSpot(30, 0)];
    }
    List<FlSpot> spots = [];
    for (int i = 1; i <= 31; i++) {
      spots.add(FlSpot(i.toDouble(), _dailyRevenue[i] ?? 0));
    }
    return spots;
  }

  Widget _buildCategoryChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cơ cấu doanh thu',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 40,
                sections: _getPieSections(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _getPieSections() {
    if (_categoryRevenue.isEmpty) {
      return [PieChartSectionData(color: Colors.grey.shade200, value: 1, title: '')];
    }
    final List<Color> colors = [Colors.pink.shade200, Colors.blue.shade200, Colors.orange.shade200, Colors.purple.shade200, Colors.teal.shade200];
    int index = 0;
    return _categoryRevenue.entries.map((e) {
      final color = colors[index % colors.length];
      index++;
      return PieChartSectionData(
        color: color,
        value: e.value,
        title: '',
        radius: 50,
        badgeWidget: _Badge(e.key, color: color),
        badgePositionPercentageOffset: 1.3,
      );
    }).toList();
  }

  Widget _buildTopProducts() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bán chạy',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 16),
          ..._topProducts.map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                Text('${p.quantity}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accent)),
              ],
            ),
          )),
        ],
      ),
    );
  }

  String _formatPrice(double price) {
    return NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0).format(price);
  }
}

class ProductQuantity {
  final String name;
  final int quantity;
  ProductQuantity(this.name, this.quantity);
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge(this.text, {required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)],
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }
}
