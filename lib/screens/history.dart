import 'package:flutter/material.dart';
import '../models/history_item.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const HistoryScreen();
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  String selectedPeriod = 'September'; // default bulan ini
  final List<String> periods = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember'
  ];

  /// Contoh data dummy
  final List<HistoryItem> historyItems = [
    HistoryItem(
      id: '1',
      title: 'Transfer ke Maya Bank',
      subtitle: 'ke 1234**5678 • Berhasil',
      amount: '-Rp 2.500.000',
      timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
      type: HistoryType.transfer,
      status: HistoryStatus.success,
      referenceId: 'TRF2024090700123',
    ),
    HistoryItem(
      id: '2',
      title: 'Top Up Saldo',
      subtitle: 'via BCA Virtual Account',
      amount: '+Rp 1.000.000',
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      type: HistoryType.topup,
      status: HistoryStatus.success,
    ),
    HistoryItem(
      id: '3',
      title: 'Pembelian Pulsa',
      subtitle: 'Telkomsel • Pending',
      amount: '-Rp 50.000',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      type: HistoryType.purchase,
      status: HistoryStatus.pending,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Helper warna & ikon
  Color _getTypeColor(HistoryType type) {
    switch (type) {
      case HistoryType.payment:
        return const Color(0xFF8B5CF6);
      case HistoryType.transfer:
        return const Color(0xFF3B82F6);
      case HistoryType.topup:
        return const Color(0xFF10B981);
      case HistoryType.withdrawal:
        return const Color(0xFFF59E0B);
      case HistoryType.purchase:
        return const Color(0xFFEF4444);
      case HistoryType.refund:
        return const Color(0xFF06B6D4);
      case HistoryType.cashback:
        return const Color(0xFF84CC16);
    }
  }

  IconData _getTypeIcon(HistoryType type) {
    switch (type) {
      case HistoryType.payment:
        return Icons.credit_card;
      case HistoryType.transfer:
        return Icons.swap_horizontal_circle;
      case HistoryType.topup:
        return Icons.add_circle_outline;
      case HistoryType.withdrawal:
        return Icons.remove_circle_outline;
      case HistoryType.purchase:
        return Icons.shopping_bag_outlined;
      case HistoryType.refund:
        return Icons.refresh;
      case HistoryType.cashback:
        return Icons.stars;
    }
  }

  Color _getStatusColor(HistoryStatus status) {
    switch (status) {
      case HistoryStatus.success:
        return const Color(0xFF10B981);
      case HistoryStatus.pending:
        return const Color(0xFFF59E0B);
      case HistoryStatus.failed:
        return const Color(0xFFEF4444);
      case HistoryStatus.cancelled:
        return const Color(0xFF6B7280);
      case HistoryStatus.processing:
        return const Color(0xFF3B82F6);
    }
  }

  String _getStatusText(HistoryStatus status) {
    switch (status) {
      case HistoryStatus.success:
        return 'Berhasil';
      case HistoryStatus.pending:
        return 'Pending';
      case HistoryStatus.failed:
        return 'Gagal';
      case HistoryStatus.cancelled:
        return 'Dibatalkan';
      case HistoryStatus.processing:
        return 'Diproses';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Baru saja';
    if (difference.inMinutes < 60) return '${difference.inMinutes} menit lalu';
    if (difference.inHours < 24) return '${difference.inHours} jam lalu';
    if (difference.inDays < 7) return '${difference.inDays} hari lalu';

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, 50 * (1 - _animationController.value)),
            child: Opacity(
              opacity: _animationController.value,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  _buildSliverAppBar(),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPeriodFilter(),
                          const SizedBox(height: 24),
                          _buildHistoryList(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const FlexibleSpaceBar(
          title: Text(
            'Riwayat Transaksi',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          titlePadding: EdgeInsets.only(left: 56, bottom: 16),
        ),
      ),
    );
  }

  Widget _buildPeriodFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Filter Bulan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: periods
                .map((period) => _buildFilterChip(
                      period,
                      selectedPeriod == period,
                      (selected) => setState(() => selectedPeriod = period),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, Function(bool) onSelected) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: onSelected,
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF6366F1).withOpacity(0.15),
        checkmarkColor: const Color(0xFF6366F1),
        labelStyle: TextStyle(
          color: isSelected ? const Color(0xFF6366F1) : const Color(0xFF6B7280),
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
          side: BorderSide(
            color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFE5E7EB),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildHistoryList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transaksi Terbaru',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 16),
        if (historyItems.isEmpty)
          const Text(
            "Belum ada transaksi",
            style: TextStyle(color: Colors.grey),
          )
        else
          ...historyItems.map((item) => _buildHistoryCard(item)),
      ],
    );
  }

  Widget _buildHistoryCard(HistoryItem item) {
    final typeColor = _getTypeColor(item.type);
    final statusColor = _getStatusColor(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: typeColor.withOpacity(0.1),
          child: Icon(_getTypeIcon(item.type), color: typeColor),
        ),
        title: Text(
          item.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        subtitle: Text(
          '${item.subtitle}\n${_formatDateTime(item.timestamp)}',
          style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
        ),
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              item.amount,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: item.amount.startsWith('+')
                    ? const Color(0xFF10B981)
                    : const Color(0xFFEF4444),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _getStatusText(item.status),
              style: TextStyle(fontSize: 12, color: statusColor),
            ),
          ],
        ),
      ),
    );
  } 
}
