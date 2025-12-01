import 'package:flutter/material.dart';

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
  });
}

class NotificationService extends ChangeNotifier {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final List<NotificationItem> _notifications = [];

  List<NotificationItem> get notifications => List.unmodifiable(_notifications);

  // Tambah notifikasi baru
  void addNotification(NotificationItem item) {
    _notifications.insert(0, item); // terbaru ditaruh di atas
    notifyListeners();
  }

  // Hapus satu notifikasi
  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // Hapus semua notifikasi
  void clearAll() {
    _notifications.clear();
    notifyListeners();
  }

  // Hitung jumlah notifikasi
  int get count => _notifications.length;

  // Ambil notifikasi terakhir
  NotificationItem? get latest =>
      _notifications.isNotEmpty ? _notifications.first : null;
}
