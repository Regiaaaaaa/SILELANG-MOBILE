import 'dart:async';
import 'package:flutter/material.dart';

/// 🔔 Model notifikasi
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

/// 🔔 Service notifikasi singleton
class NotificationService extends ChangeNotifier {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final List<NotificationItem> _notifications = [];

  List<NotificationItem> get notifications => List.unmodifiable(_notifications);

  void addNotification(NotificationItem item) {
    _notifications.insert(0, item);
    notifyListeners();
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clearAll() {
    _notifications.clear();
    notifyListeners();
  }

  int get count => _notifications.length;
  NotificationItem? get latest => _notifications.isNotEmpty ? _notifications.first : null;
}

/// 🔔 Widget notifikasi
class NotificationWidget extends StatelessWidget {
  final String title;
  final String message;
  final IconData? icon;
  final VoidCallback? onTap;
  final VoidCallback? onClose;

  const NotificationWidget({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.notifications,
    this.onTap,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF81D4FA)),
        boxShadow: [
          BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF29B6F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0277BD))),
                      const SizedBox(height: 4),
                      Text(message, style: const TextStyle(color: Color(0xFF0288D1))),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: onClose,
                  child: const Icon(Icons.close, size: 18, color: Color(0xFF0288D1)),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 🔔 Widget notifikasi animasi overlay
class AnimatedNotificationWidget extends StatefulWidget {
  final NotificationItem item;
  final VoidCallback? onClose;
  const AnimatedNotificationWidget({super.key, required this.item, this.onClose});

  @override
  State<AnimatedNotificationWidget> createState() => _AnimatedNotificationWidgetState();
}

class _AnimatedNotificationWidgetState extends State<AnimatedNotificationWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this);

    _slideAnimation = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_controller);

    _controller.forward();

    // Auto dismiss
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) dismiss();
    });
  }

  void dismiss() {
    _controller.reverse().then((_) {
      if (widget.onClose != null) widget.onClose!();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: NotificationWidget(
          title: widget.item.title,
          message: widget.item.message,
          onClose: dismiss,
        ),
      ),
    );
  }
}

/// 🔔 Overlay notifikasi global
class NotificationOverlay extends StatefulWidget {
  const NotificationOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<NotificationOverlay> createState() => _NotificationOverlayState();
}

class _NotificationOverlayState extends State<NotificationOverlay> {
  final List<NotificationItem> _activeNotifications = [];
  final NotificationService _service = NotificationService();

  @override
  void initState() {
    super.initState();
    _service.addListener(_onNotificationChanged);
  }

  void _onNotificationChanged() {
    final latest = _service.latest;
    if (latest != null && !_activeNotifications.contains(latest)) {
      setState(() {
        _activeNotifications.insert(0, latest);
      });
    }
  }

  @override
  void dispose() {
    _service.removeListener(_onNotificationChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 0,
          right: 0,
          child: Column(
            children: _activeNotifications
                .map((notif) => AnimatedNotificationWidget(
                      item: notif,
                      onClose: () {
                        setState(() {
                          _activeNotifications.remove(notif);
                        });
                      },
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

/// 🔔 Halaman daftar notifikasi
class NotifikasiPage extends StatelessWidget {
  const NotifikasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = NotificationService();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifikasi"),
        backgroundColor: const Color(0xFF29B6F6),
      ),
      body: AnimatedBuilder(
        animation: service,
        builder: (context, _) {
          final items = service.notifications;

          if (items.isEmpty) {
            return const Center(child: Text("Belum ada notifikasi", style: TextStyle(color: Colors.grey)));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final notif = items[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF81D4FA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(notif.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0277BD))),
                    const SizedBox(height: 4),
                    Text(notif.message, style: const TextStyle(color: Color(0xFF0288D1))),
                    const SizedBox(height: 4),
                    Text(
                        "${notif.timestamp.hour}:${notif.timestamp.minute.toString().padLeft(2, '0')}",
                        style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
