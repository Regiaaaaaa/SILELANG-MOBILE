import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:silelang/models/history_item.dart';
import 'package:silelang/services/notification_service.dart';
import '../services/dashboard_service.dart';
import '../models/auction_item.dart';
import '../utils/auction_formatter.dart';
import '../widgets/auction_detail_widgets.dart';
import 'package:silelang/screens/history.dart'; // <-- biar HistoryItem dikenali

class AuctionDetailPage extends StatefulWidget {
  final int auctionId;

  const AuctionDetailPage({Key? key, required this.auctionId}) : super(key: key);

  @override
  State<AuctionDetailPage> createState() => _AuctionDetailPageState();
}

class _AuctionDetailPageState extends State<AuctionDetailPage>
    with TickerProviderStateMixin {
  final DashboardService _dashboardService = DashboardService();
  final TextEditingController _bidController = TextEditingController();
  
  bool _isLoading = true;
  bool _isBidding = false;
  AuctionItem? _auctionData;
  String _message = '';

  late AnimationController _slideAnimationController;
  late AnimationController _pulseAnimationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadAuctionDetail();
  }

  void _initializeAnimations() {
    _slideAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _pulseAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideAnimationController,
      curve: Curves.easeOutBack,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseAnimationController,
      curve: Curves.elasticOut,
    ));
  }

  @override
  void dispose() {
    _slideAnimationController.dispose();
    _pulseAnimationController.dispose();
    _bidController.dispose();
    super.dispose();
  }

  Future<void> _loadAuctionDetail() async {
    setState(() => _isLoading = true);

    final result = await _dashboardService.getAuctionDetail(widget.auctionId);

    if (result['success']) {
      setState(() {
        _auctionData = AuctionItem.fromJson(result['data']);
        _message = '';
      });
      _slideAnimationController.forward();
    } else {
      setState(() {
        _message = result['message'];
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _placeBid() async {
    if (_bidController.text.isEmpty) {
      _showSnackBar("Masukkan jumlah tawaran", isError: true);
      return;
    }

    final int bidAmount = AuctionFormatter.parseCurrency(_bidController.text);
    if (bidAmount <= 0) {
      _showSnackBar("Jumlah tawaran harus lebih dari 0", isError: true);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isBidding = true);
    _pulseAnimationController.repeat(reverse: true);

    final result = await _dashboardService.placeBid(
      barangLelangId: widget.auctionId,
      jumlahTawaran: bidAmount,
    );

    setState(() => _isBidding = false);
    _pulseAnimationController.stop();
    _pulseAnimationController.reset();

    _showSnackBar(result['message'] ?? '', isError: !result['success']);

    if (result['success']) {
      _bidController.clear();
      _loadAuctionDetail();
      HapticFeedback.heavyImpact();

      // ✅ Buat HistoryItem baru
      final newHistory = HistoryItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: "Tawaran Barang: ${_auctionData?.namaBarang ?? ''}",
        subtitle: "Tawaran anda berhasil",
        amount: "-Rp $bidAmount",
        timestamp: DateTime.now(),
        type: HistoryType.purchase,
        status: HistoryStatus.success,
        referenceId: "BID-${widget.auctionId}-${DateTime.now().millisecondsSinceEpoch}",
      );

      // ✅ Tambahkan Notifikasi
      NotificationService().addNotification(
        NotificationItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: "Tawaran Berhasil",
          message: "Anda berhasil menawar ${_auctionData?.namaBarang ?? ''} dengan Rp $bidAmount",
          timestamp: DateTime.now(),
        ),
      );

      // ✅ Tampilkan SnackBar Pop-up juga
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Notifikasi: Anda berhasil menawar ${_auctionData?.namaBarang ?? ''}"),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
  
      // ✅ Kembalikan data ke halaman sebelumnya
      Navigator.pop(context, newHistory);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[600] : Colors.green[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: _isLoading
          ? const AuctionLoadingState()
          : _auctionData == null
              ? AuctionErrorState(
                  message: _message,
                  onRetry: _loadAuctionDetail,
                )
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      slivers: [
        AuctionImageHeader(
          imageUrl: _auctionData!.imageUrl,
          auctionId: widget.auctionId,
        ),
        SliverToBoxAdapter(
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHandle(),
                    const SizedBox(height: 20),
                    _buildTitle(),
                    const SizedBox(height: 12),
                    StatusBadge(status: _auctionData!.status),
                    const SizedBox(height: 20),
                    _buildInfoCards(),
                    const SizedBox(height: 16),
                    TimeCard(
                      startTime: _auctionData!.waktuMulai,
                      endTime: _auctionData!.waktuSelesai,
                    ),
                    const SizedBox(height: 16),
                    DescriptionCard(description: _auctionData!.deskripsi),
                    const SizedBox(height: 20),
                    PriceCard(price: _auctionData!.hargaAwal),
                    const SizedBox(height: 24),
                    BiddingSection(
                      controller: _bidController,
                      isBidding: _isBidding,
                      onBid: _placeBid,
                      pulseAnimation: _pulseAnimation,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      _auctionData!.namaBarang ?? 'Tidak ada nama',
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        height: 1.3,
      ),
    );
  }

  Widget _buildInfoCards() {
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 12),
            Expanded(
              child: InfoCard(
                title: 'Kondisi',
                value: _auctionData!.kondisi ?? 'Tidak diketahui',
                icon: Icons.verified,
                color: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InfoCard(
                title: 'Merek',
                value: _auctionData!.merek ?? 'Tidak ada merek',
                icon: Icons.branding_watermark,
                color: Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InfoCard(
                title: 'Lokasi',
                value: _auctionData!.lokasi ?? 'Tidak ada lokasi',
                icon: Icons.location_on,
                color: Colors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
