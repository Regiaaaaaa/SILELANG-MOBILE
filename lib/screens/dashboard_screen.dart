import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import '../services/dashboard_service.dart';
import 'auction_detail_page.dart';
import 'profile_page.dart';
import 'tambah_data.dart';
import 'history.dart';
import 'notifikasi.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _dashboardService = DashboardService();
  final TextEditingController _searchController = TextEditingController();
  
  Timer? _refreshTimer;
  bool _isLoading = true;
  List<Map<String, dynamic>> _allActiveAuctions = [];
  List<Map<String, dynamic>> _activeAuctions = [];
  List<String> _categories = ["Semua"];
  int _currentIndex = 0;
  String _selectedCategory = "Semua";
  String? _username;

  static const String BASE_IMAGE_URL = 'http://10.0.2.2:8000/storage/';

  @override
  void initState() {
    super.initState();
    _loadActiveAuctions();
    _loadUser();
    _startRealTimeUpdates();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startRealTimeUpdates() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadActiveAuctions();
      }
    });
  }

  Future<void> _loadActiveAuctions() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final result = await _dashboardService.getActiveAuctions();
      
      if (result['success']) {
        final List<Map<String, dynamic>> auctionData = 
            List<Map<String, dynamic>>.from(result['data']);
            
        if (mounted) {
          setState(() {
            _allActiveAuctions = auctionData;
            _extractCategoriesFromData();
            _applyFilters();
            _isLoading = false;
          });
          _debugImageData(); // Debug image data setelah load
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
        _showErrorSnackbar('Gagal memuat data lelang: ${result['message']}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      _showErrorSnackbar('Terjadi kesalahan: $e');
    }
  }

  void _showErrorSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _debugImageData() {
    print('=== DEBUG IMAGE DATA ===');
    for (var i = 0; i < _allActiveAuctions.length; i++) {
      final auction = _allActiveAuctions[i];
      print('Item $i: ${auction['nama_barang']}');
      print('Raw gambar: ${auction['gambar']}');
      print('Type: ${auction['gambar']?.runtimeType}');
      
      final imageUrls = getImageUrls(auction['gambar']);
      print('Processed URLs: $imageUrls');
      
      for (var url in imageUrls) {
        print('URL valid: ${_isValidUrl(url)} - $url');
      }
      print('---');
    }
  }

  void _extractCategoriesFromData() {
    Set<String> uniqueCategories = {"Semua"};
    
    for (var auction in _allActiveAuctions) {
      String kategori = _getCategoryFromItem(auction);
      if (kategori.isNotEmpty && kategori.toLowerCase() != 'null' && kategori != 'Lainnya') {
        uniqueCategories.add(kategori);
      }
    }
    
    _categories = uniqueCategories.toList();
    List<String> sortedCategories = _categories.where((cat) => cat != "Semua").toList();
    sortedCategories.sort();
    _categories = ["Semua"] + sortedCategories;
    
    if (!_categories.contains(_selectedCategory)) {
      _selectedCategory = "Semua";
    }
  }

  String _getCategoryFromItem(Map<String, dynamic> item) {
    List<String> categoryFields = [
      'kategori_nama', 'nama_kategori', 'category_name', 'kategori', 'category'
    ];
    
    for (String field in categoryFields) {
      if (item.containsKey(field) && item[field] != null) {
        if (item[field] is Map) {
          Map<String, dynamic> kategoriObj = item[field];
          List<String> nameFields = ['nama', 'name', 'title', 'label'];
          for (String nameField in nameFields) {
            if (kategoriObj.containsKey(nameField) && kategoriObj[nameField] != null) {
              String value = kategoriObj[nameField].toString().trim();
              if (value.isNotEmpty && value.toLowerCase() != 'null') {
                return value;
              }
            }
          }
        } else {
          String value = item[field].toString().trim();
          if (value.isNotEmpty && value.toLowerCase() != 'null') {
            return value;
          }
        }
      }
    }
    
    if (item.containsKey('kategori_id')) {
      String kategoriId = item['kategori_id'].toString();
      String categoryName = _mapCategoryIdToName(kategoriId);
      if (categoryName.isNotEmpty) {
        return categoryName;
      }
    }
    
    return 'Lainnya';
  }
  
  String _mapCategoryIdToName(String id) {
    Map<String, String> categoryMap = {
      '1': 'Elektronik', '2': 'Kendaraan', '3': 'Perhiasan', '4': 'Fashion',
      '5': 'Olahraga', '6': 'Furniture', '7': 'Buku', '8': 'Mainan'
    };
    return categoryMap[id] ?? '';
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _username = prefs.getString('username') ?? "Guest";
      });
    }
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    
    final filtered = _allActiveAuctions.where((item) {
      final nama = (item['nama_barang'] ?? '').toString().toLowerCase();
      final itemKategori = _getCategoryFromItem(item);
      final matchKategori = _selectedCategory == "Semua" || itemKategori == _selectedCategory;
      final matchSearch = query.isEmpty || nama.contains(query);
      return matchKategori && matchSearch;
    }).toList();

    if (mounted) {
      setState(() {
        _activeAuctions = filtered;
      });
    }
  }

  void _filterByCategory(String category) {
    setState(() {
      _selectedCategory = category;
    });
    _applyFilters();
  }

  // Enhanced image URL parsing
  List<String> getImageUrls(dynamic gambar) {
    if (gambar == null) return [];
    
    List<String> imageUrls = [];
    
    try {
      if (gambar is String) {
        String gambarStr = gambar.trim();
        if (gambarStr.isEmpty || gambarStr.toLowerCase() == 'null') return [];
        
        if (gambarStr.startsWith('[') && gambarStr.endsWith(']')) {
          try {
            final parsed = json.decode(gambarStr);
            if (parsed is List) {
              imageUrls = _processImageList(parsed);
            }
          } catch (e) {
            imageUrls = _processStringImage(gambarStr);
          }
        } else {
          imageUrls = _processStringImage(gambarStr);
        }
      } else if (gambar is List) {
        imageUrls = _processImageList(gambar);
      } else {
        imageUrls = _processStringImage(gambar.toString());
      }
    } catch (e) {
      print('Error parsing images: $e');
    }
    
    return imageUrls;
  }

  List<String> _processStringImage(String imageStr) {
    List<String> urls = [];
    
    if (imageStr.contains(',')) {
      urls = imageStr.split(',').map((e) => _cleanImageUrl(e.trim())).toList();
    } else {
      urls = [_cleanImageUrl(imageStr)];
    }
    
    return urls.where((url) => url.isNotEmpty).toList();
  }

  List<String> _processImageList(List<dynamic> imageList) {
    return imageList.map((item) {
      if (item is String) {
        return _cleanImageUrl(item);
      } else if (item is Map) {
        if (item.containsKey('url')) return _cleanImageUrl(item['url'].toString());
        if (item.containsKey('path')) return _cleanImageUrl(item['path'].toString());
      }
      return _cleanImageUrl(item.toString());
    }).where((url) => url.isNotEmpty).toList();
  }

  String _cleanImageUrl(String rawUrl) {
    if (rawUrl.isEmpty || rawUrl.toLowerCase() == 'null') return '';
    
    String cleanedUrl = rawUrl
        .replaceAll('"', '').replaceAll("'", "")
        .replaceAll('[', '').replaceAll(']', '')
        .trim();
    
    // Handle berbagai format path
    final prefixesToRemove = [
      'gambar//', 'gambar/', 'storage/gambar/', 
      'storage/', '/storage/', 'public/', 'gambar/'
    ];
    
    for (var prefix in prefixesToRemove) {
      if (cleanedUrl.startsWith(prefix)) {
        cleanedUrl = cleanedUrl.substring(prefix.length);
        break;
      }
    }
    
    // Validasi jika URL sudah lengkap
    if (cleanedUrl.startsWith('http://') || cleanedUrl.startsWith('https://')) {
      return cleanedUrl;
    }
    
    // Validasi jika URL mengandung localhost dengan format salah
    if (cleanedUrl.contains('127.0.0.1-300')) {
      cleanedUrl = cleanedUrl.replaceAll('127.0.0.1-300', '127.0.0.1:8000');
    }
    
    // Tambahkan base URL jika belum ada
    if (!cleanedUrl.startsWith('http')) {
      cleanedUrl = BASE_IMAGE_URL + cleanedUrl;
    }
    
    return cleanedUrl;
  }

  bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.isAbsolute && 
             (uri.scheme == 'http' || uri.scheme == 'https') &&
             uri.host.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  String getFirstImageUrl(dynamic gambar) {
    final imageUrls = getImageUrls(gambar);
    return imageUrls.isNotEmpty ? imageUrls.first : '';
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'semua': return Icons.all_inclusive;
      case 'elektronik': return Icons.devices;
      case 'fashion': return Icons.checkroom;
      case 'antik': return Icons.auto_awesome;
      case 'kendaraan': return Icons.directions_car;
      case 'olahraga': return Icons.sports;
      case 'furniture': return Icons.chair;
      case 'perhiasan': return Icons.diamond;
      case 'buku': return Icons.book;
      case 'mainan': return Icons.toys;
      case 'kesehatan': return Icons.medical_services;
      case 'makanan': return Icons.restaurant;
      default: return Icons.category;
    }
  }

  Widget _buildCategoryItem(String label) {
    final isSelected = _selectedCategory == label;
    final icon = _getCategoryIcon(label);
    
    return GestureDetector(
      onTap: () => _filterByCategory(label),
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.15),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: isSelected ? Colors.blue : Colors.grey),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.blue : Colors.black87,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(Icon icon, String label, int index) {
  return GestureDetector(
    onTap: () {
      setState(() {
        _currentIndex = index;
      });

      switch (index) {
        case 0:
          // Home
          break;
        case 1:
          // Tambah data
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TambahDataPage()),
          ).then((_) {
            setState(() => _currentIndex = 0);
            _loadActiveAuctions();
          });
          break;
        case 2:
          // History
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const HistoryPage()),
          ).then((_) {
            setState(() => _currentIndex = 0);
            _loadActiveAuctions();
          });
          break;
      }
    },
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon.icon,
          color: _currentIndex == index ? Colors.blue : Colors.grey,
          size: 28,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: _currentIndex == index ? Colors.blue : Colors.grey,
          ),
        ),
      ],
    ),
  );
}

  Widget _buildImageWidget(dynamic gambar) {
    final imageUrls = getImageUrls(gambar);
    
    if (imageUrls.isEmpty) {
      return _buildPlaceholderImage();
    }
    
    // Filter hanya URL yang valid
    final validUrls = imageUrls.where((url) => _isValidUrl(url)).toList();
    
    if (validUrls.isEmpty) {
      return _buildPlaceholderImage();
    }
    
    if (validUrls.length == 1) {
      return _buildSingleImage(validUrls.first);
    } else {
      return _buildMultipleImages(validUrls);
    }
  }

  Widget _buildPlaceholderImage() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
          SizedBox(height: 4),
          Text('No Image', style: TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildSingleImage(String imageUrl) {
    // Validasi URL sebelum mencoba load
    if (!_isValidUrl(imageUrl)) {
      return _buildErrorImage(imageUrl, errorType: 'Invalid URL');
    }
    
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Image.network(
        imageUrl,
        height: 120,
        width: double.infinity,
        fit: BoxFit.cover,
        headers: {'Accept': 'image/*'},
        errorBuilder: (context, error, stackTrace) {
          return _buildErrorImage(imageUrl, errorType: 'Load Failed');
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildLoadingIndicator();
        },
      ),
    );
  }

  Widget _buildMultipleImages(List<String> imageUrls) {
    return Stack(
      children: [
        SizedBox(
          height: 120,
          child: PageView.builder(
            itemCount: imageUrls.length,
            itemBuilder: (context, index) => _buildSingleImage(imageUrls[index]),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.photo_library, color: Colors.white, size: 12),
                const SizedBox(width: 4),
                Text('${imageUrls.length}', 
                    style: const TextStyle(color: Colors.white, fontSize: 11)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorImage(String imageUrl, {String errorType = 'Load Error'}) {
    return Container(
      height: 120,
      color: Colors.grey[300],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.broken_image, size: 30, color: Colors.grey),
          const SizedBox(height: 4),
          Text(
            errorType,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
          const SizedBox(height: 2),
          Text(
            'URL: ${_truncateUrl(imageUrl)}',
            style: const TextStyle(fontSize: 8, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _truncateUrl(String url) {
    if (url.length > 25) {
      return '${url.substring(0, 22)}...';
    }
    return url;
  }

  Widget _buildLoadingIndicator() {
    return Container(
      height: 120,
      color: Colors.grey[200],
      child: const Center(
        child: SizedBox(
          width: 25,
          height: 25,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '0';
    
    final number = double.tryParse(price.toString());
    if (number == null) return price.toString();
    
    return number.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  Future<void> _onRefresh() async {
    await _loadActiveAuctions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _onRefresh,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          // Header
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (context) => const ProfilePage()),
                                        ).then((_) => _loadUser());
                                      },
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.grey.withOpacity(0.2),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const CircleAvatar(
                                          backgroundImage: NetworkImage('https://via.placeholder.com/150'),
                                          child: Icon(Icons.person, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Halo, ${_username ?? 'Guest'}',
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          'Selamat datang kembali!',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.refresh),
                                      onPressed: _loadActiveAuctions,
                                      tooltip: 'Refresh Data',
                                    ),
                                    IconButton(
                                      icon: Stack(
                                        children: [
                                          const Icon(Icons.notifications),
                                          Positioned(
                                            right: 0,
                                            top: 0,
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius: BorderRadius.circular(6),
                                              ),   
                                              constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
                                              child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 8)),
                                            ),
                                          ),
                                        ],
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (context) => const NotifikasiPage()),
                                          );
                                          },
                                      tooltip: 'Notifikasi',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Search Bar
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => _applyFilters(),
                              decoration: InputDecoration(
                                hintText: 'Search products',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          _searchController.clear();
                                          _applyFilters();
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: Colors.grey[200],
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),

                          // Banner Promo
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Colors.lightBlueAccent, Colors.lightBlue],
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          'Dapatkan Barang Impian di SI – LELANG',
                                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                        ),
                                        SizedBox(height: 8),
                                        Text('Live Auction Available!', style: TextStyle(color: Colors.white, fontSize: 14)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.gavel, color: Colors.white, size: 32),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Kategori
                          if (_categories.length > 1)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("Kategori", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  Text("${_categories.length - 1} kategori tersedia", 
                                      style: const TextStyle(color: Colors.blue, fontSize: 12)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Horizontal Categories
                    if (_categories.length > 1)
                      SliverToBoxAdapter(
                        child: Container(
                          height: 80,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(left: 16),
                            itemCount: _categories.length,
                            itemBuilder: (context, index) => _buildCategoryItem(_categories[index]),
                          ),
                        ),
                      ),

                    // Auction Count
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Lelang Aktif", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text("${_activeAuctions.length} items ditemukan", 
                                style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),

                    // Grid Items
                    _activeAuctions.isEmpty
                        ? SliverFillRemaining(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                                  const SizedBox(height: 16),
                                  Text('Tidak ada lelang ditemukan', 
                                      style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                                  const SizedBox(height: 8),
                                  Text('Coba ubah filter atau kata kunci pencarian', 
                                      style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                ],
                              ),
                            ),
                          )
                        : SliverPadding(
                            padding: const EdgeInsets.all(16),
                            sliver: SliverGrid(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.7,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final item = _activeAuctions[index];
                                  final kategori = _getCategoryFromItem(item);
                                  
                                  return GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => AuctionDetailPage(auctionId: item['id'])),
                                      );
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.grey.withOpacity(0.2),
                                            blurRadius: 6,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(flex: 3, child: _buildImageWidget(item['gambar'])),
                                          Expanded(
                                            flex: 2,
                                            child: Padding(
                                              padding: const EdgeInsets.all(8.0),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        item['nama_barang'] ?? '-',
                                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                                        maxLines: 2,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      const SizedBox(height: 4),
                                                      if (kategori.isNotEmpty)
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                          decoration: BoxDecoration(
                                                            color: Colors.blue.shade50,
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                          child: Text(
                                                            kategori,
                                                            style: TextStyle(fontSize: 9, color: Colors.blue.shade700),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          'Rp ${_formatPrice(item['harga_awal'])}',
                                                          style: const TextStyle(
                                                            fontWeight: FontWeight.bold,
                                                            color: Color.fromARGB(255, 76, 137, 175),
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: Colors.green.shade100,
                                                          borderRadius: BorderRadius.circular(4),
                                                        ),
                                                        child: Text(
                                                          'AKTIF',
                                                          style: TextStyle(
                                                            fontSize: 8,
                                                            color: Colors.green.shade700,
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                                childCount: _activeAuctions.length,
                              ),
                            ),
                          ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: Container(
        height: 70,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(const Icon(Icons.home), "Home", 0),
            _buildNavItem(const Icon(Icons.add_circle_outline), "Add", 1),
            _buildNavItem(const Icon(Icons.history), "History", 2),
          ],
        ),
      ),
    );
  }
}