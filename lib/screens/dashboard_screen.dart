import 'package:flutter/material.dart';
import '../services/dashboard_service.dart';
import 'auction_detail_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _dashboardService = DashboardService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _allActiveAuctions = [];
  List<Map<String, dynamic>> _activeAuctions = [];
  String _message = '';

  @override
  void initState() {
    super.initState();
    _loadActiveAuctions();
  }

  Future<void> _loadActiveAuctions() async {
    setState(() => _isLoading = true);

    final result = await _dashboardService.getActiveAuctions();

    if (result['success']) {
      setState(() {
        _allActiveAuctions = List<Map<String, dynamic>>.from(result['data']);
        _activeAuctions = _allActiveAuctions;
        _message = '';
      });
    } else {
      setState(() {
        _message = result['message'];
      });
    }

    setState(() => _isLoading = false);
  }

  void _filterByCategory(String category) {
    if (category == 'Semua') {
      setState(() {
        _activeAuctions = _allActiveAuctions;
      });
    } else {
      setState(() {
        _activeAuctions = _allActiveAuctions
            .where((item) => item['kategori'] == category)
            .toList();
      });
    }
  }

  /// Ambil URL gambar pertama dari string atau list
  String getFirstImage(dynamic gambar) {
  if (gambar == null) return '';
  
  if (gambar is String) {
    return gambar.trim();
  }
  
  if (gambar is List && gambar.isNotEmpty) {
    return gambar.first.toString().trim();
  }
  
  return '';
}


  @override
  Widget build(BuildContext context) {
    // Ambil kategori unik dari data asli
    final categories = _allActiveAuctions.isNotEmpty
        ? [
            'Semua',
            ..._allActiveAuctions
                .map((item) => item['kategori'])
                .where((cat) => cat != null)
                .toSet()
                .cast<String>()
                .toList()
          ]
        : [];

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue, Colors.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: const Text(
          "Dashboard Lelang",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _allActiveAuctions.isEmpty
              ? Center(
                  child: Text(
                    _message.isNotEmpty
                        ? _message
                        : 'Tidak ada barang lelang aktif',
                    style: const TextStyle(fontSize: 16),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadActiveAuctions,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      // ===== CARD KATEGORI =====
                      if (categories.isNotEmpty)
                        SizedBox(
                          height: 100,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length,
                            itemBuilder: (context, index) {
                              final category = categories[index];
                              return Container(
                                margin: const EdgeInsets.only(right: 10),
                                child: Card(
                                  color: Colors.blue[50],
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: InkWell(
                                    onTap: () => _filterByCategory(category),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Center(
                                        child: Text(
                                          category,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 16),

                      // ===== LIST BARANG =====
                      ..._activeAuctions.map((item) {
                        final imageUrl = getFirstImage(item['gambar']);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AuctionDetailPage(
                                    auctionId: item['id'],
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (imageUrl.isNotEmpty)
                                  FadeInImage.assetNetwork(
                                    placeholder: 'assets/loading.gif',
                                    image: imageUrl,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    imageErrorBuilder: (_, __, ___) =>
                                        Container(
                                      height: 180,
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.image_not_supported,
                                        size: 50,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    height: 180,
                                    color: Colors.grey[300],
                                    child: const Icon(
                                      Icons.image_not_supported,
                                      size: 50,
                                    ),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['nama_barang'] ??
                                            'Nama barang tidak tersedia',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item['deskripsi'] ?? '-',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            color: Colors.grey[700]),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "Rp ${item['harga_awal'] ?? '0'}",
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green,
                                            ),
                                          ),
                                          Chip(
                                            label: Text(
                                                item['status'] ?? '-'),
                                            backgroundColor:
                                                (item['status'] == 'aktif')
                                                    ? Colors.green[100]
                                                    : Colors.orange[100],
                                            labelStyle: TextStyle(
                                              color: (item['status'] ==
                                                      'aktif')
                                                  ? Colors.green[800]
                                                  : Colors.orange[800],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
    );
  }
}
