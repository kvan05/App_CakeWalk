import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/colors.dart';
import '../core/notification_service.dart';
import '../models/notification_model.dart';
import '../widgets/card_container.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _service = NotificationService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Thông báo', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: AppColors.accent),
            tooltip: 'Đánh dấu tất cả là đã đọc',
            onPressed: () {
              setState(() => _service.markAllAsRead());
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined, color: Colors.red),
            tooltip: 'Xóa tất cả',
            onPressed: () {
              setState(() => _service.clearAll());
            },
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _service.stream,
        initialData: _service.notifications,
        builder: (context, snapshot) {
          final notifs = snapshot.data ?? [];
          if (notifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_outlined, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text('Không có thông báo mới', style: TextStyle(color: Colors.grey.shade500)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: notifs.length,
            itemBuilder: (context, index) {
              final n = notifs[index];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.only(bottom: 12),
                child: CardContainer(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: n.isRead ? Colors.grey.shade100 : AppColors.primary.withOpacity(0.2),
                      child: Icon(
                        n.title.contains('Đơn hàng') ? Icons.shopping_bag_outlined : Icons.notifications_none,
                        color: n.isRead ? Colors.grey : AppColors.accent,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: GoogleFonts.inter(
                              fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(n.body, style: TextStyle(color: AppColors.textSecondary)),
                        const SizedBox(height: 8),
                        Text(
                          DateFormat('HH:mm - dd/MM').format(n.time),
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                    onTap: () {
                      setState(() => n.isRead = true);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
