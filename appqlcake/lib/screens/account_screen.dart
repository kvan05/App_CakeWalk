import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/colors.dart';
import '../widgets/card_container.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Header với Avatar và Thông tin
          SliverToBoxAdapter(
            child: _buildHeader(context),
          ),

          // Nội dung chính
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Thống kê nhanh
                _buildQuickStats(),
                const SizedBox(height: 24),

                // Quản trị hệ thống
                _buildSectionHeader('Quản trị hệ thống'),
                CardContainer(
                  child: Column(
                    children: [
                      _menuItem(Icons.inventory_2_outlined, 'Quản lý sản phẩm', 'Thêm mới, sửa kho & phân loại'),
                      _separator(),
                      _menuItem(Icons.receipt_long_outlined, 'Quản lý đơn hàng', 'Xử lý & lịch sử giao dịch'),
                      _separator(),
                      _menuItem(Icons.people_outline, 'Quản lý khách hàng', 'Dữ liệu & điểm tích lũy'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Cài đặt ứng dụng
                _buildSectionHeader('Ứng dụng & Bảo mật'),
                CardContainer(
                  child: Column(
                    children: [
                      _menuItem(Icons.notifications_none_outlined, 'Thông báo', 'Cấu hình cảnh báo đơn hàng'),
                      _separator(),
                      _menuItem(Icons.security_outlined, 'Bảo mật', 'Thay đổi mật khẩu & quyền hạn'),
                      _separator(),
                      _menuItem(Icons.cloud_upload_outlined, 'Sao lưu dữ liệu', 'Đồng bộ hóa Cloud & Local'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Hỗ trợ & Tài khoản
                _buildSectionHeader('Tài khoản'),
                CardContainer(
                  child: Column(
                    children: [
                      _menuItem(Icons.help_outline, 'Trung tâm hỗ trợ', 'Tài liệu hướng dẫn & FAQ'),
                      _separator(),
                      _menuItem(Icons.feedback_outlined, 'Góp ý ứng dụng', 'Phiên bản v1.2.0'),
                      _separator(),
                      _menuItem(
                        Icons.logout_rounded, 
                        'Đăng xuất', 
                        'Thoát khỏi phiên làm việc hiện tại',
                        isDestructive: true,
                        onTap: () => _showLogoutDialog(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
                Center(
                  child: Text(
                    '© 2026 Appcake Bakery Management',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary.withOpacity(0.5),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          // Avatar với viền kép trang trí
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 1),
                ),
              ),
              Container(
                width: 96,
                height: 96,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person_3_outlined, size: 45, color: AppColors.textPrimary),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 12, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Khánh Vân',
            style: GoogleFonts.playfairDisplay(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'QUẢN TRỊ VIÊN',
              style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: AppColors.accent),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'khanhvan@appcake.vn • 0987 654 321',
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Row(
      children: [
        _statBox('Đơn tháng này', '128', Icons.shopping_bag_outlined),
        const SizedBox(width: 12),
        _statBox('Khách mới', '+15', Icons.person_add_outlined),
        const SizedBox(width: 12),
        _statBox('Tỉ lệ hủy', '1.2%', Icons.cancel_outlined),
      ],
    );
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.black.withOpacity(0.04)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppColors.accent.withOpacity(0.6)),
            const SizedBox(height: 12),
            Text(value, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.inter(fontSize: 10, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5, color: AppColors.textSecondary.withOpacity(0.7)),
      ),
    );
  }

  Widget _menuItem(IconData icon, String title, String subtitle, {bool isDestructive = false, VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap ?? () {},
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDestructive ? Colors.red.withOpacity(0.05) : AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: isDestructive ? Colors.red : AppColors.accent),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: isDestructive ? Colors.red : AppColors.textPrimary),
      ),
      subtitle: Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary.withOpacity(0.8))),
      trailing: Icon(Icons.chevron_right_rounded, size: 20, color: isDestructive ? Colors.red.withOpacity(0.3) : Colors.grey.shade400),
    );
  }

  Widget _separator() => Divider(height: 1, indent: 64, endIndent: 16, color: Colors.black.withOpacity(0.03));

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('Đăng xuất', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold)),
        content: Text('Xác nhận kết thúc phiên đăng nhập hiện tại của quản trị viên?', style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Bỏ qua', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}
