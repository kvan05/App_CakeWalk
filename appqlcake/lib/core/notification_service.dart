import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_client.dart';
import '../models/notification_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  late IO.Socket socket;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  
  final List<NotificationModel> _notifications = [];
  final _controller = StreamController<List<NotificationModel>>.broadcast();

  Stream<List<NotificationModel>> get stream => _controller.stream;
  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> init() async {
    // 1. Khởi tạo Local Notifications
    const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettingsDarwin = DarwinInitializationSettings();
    const initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
      macOS: initializationSettingsDarwin,
    );
    
    // Sửa lỗi positional arguments cho version 21.0.0
    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        print('Notification clicked: ${details.payload}');
      },
    );

    // 2. Kết nối Socket.io
    // ApiClient.baseUrl đã được sửa thành public
    final socketUrl = ApiClient.baseUrl.replaceAll('/api/admin', '');
    socket = IO.io(socketUrl, IO.OptionBuilder()
      .setTransports(['websocket'])
      .disableAutoConnect()
      .build());

    socket.connect();

    socket.onConnect((_) => print('✅ [NotificationService] Socket connected successfully'));
    socket.onDisconnect((_) => print('❌ [NotificationService] Socket disconnected'));
    socket.onConnectError((err) => print('⚠️ [NotificationService] Socket connection error: $err'));
    
    socket.on('new_order', (data) {
      print('🔔 [NotificationService] New order event received: $data');
      _handleNewOrder(data);
    });
  }

  void _handleNewOrder(dynamic data) {
    try {
      final orderId = data['orderId']?.toString() ?? 'N/A';
      final customer = data['customerName'] ?? 'Khách hàng';
      final amount = data['totalAmount'] ?? 0;

      print('📝 [NotificationService] Handling notification for order #$orderId');

      final title = '🔔 Đơn hàng mới #$orderId';
      final body = '$customer vừa đặt đơn ${amount.toInt()} ₫';

      // 1. Thêm vào danh sách local
      final newNotif = NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        body: body,
        time: DateTime.now(),
      );
      _notifications.insert(0, newNotif);
      _controller.add(List.from(_notifications)); 

      // 2. Phát âm thanh
      _playSound();

      // 3. Hiển thị thông báo hệ thống
      _showLocalNotification(title, body);
    } catch (e, stack) {
      print('❌ [NotificationService] Error in _handleNewOrder: $e');
      print(stack);
    }
  }

  Future<void> _playSound() async {
    try {
      print('🔊 [NotificationService] Playing notification sound...');
      await _audioPlayer.play(UrlSource('https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3'));
    } catch (e) {
      print('⚠️ [NotificationService] Could not play sound: $e');
    }
  }

  Future<void> _showLocalNotification(String title, String body) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'orders_channel',
        'Thông báo đơn hàng',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
      );
      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        macOS: DarwinNotificationDetails(),
      );
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch % 100000, 
        title: title, 
        body: body, 
        notificationDetails: notificationDetails,
        payload: 'order_notification',
      );
      print('✅ [NotificationService] System notification shown');
    } catch (e) {
      print('⚠️ [NotificationService] Error showing local notification: $e');
    }
  }

  void markAllAsRead() {
    for (var n in _notifications) {
      n.isRead = true;
    }
    _controller.add(_notifications);
  }

  void clearAll() {
    _notifications.clear();
    _controller.add(_notifications);
  }
}
