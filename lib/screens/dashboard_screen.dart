import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async'; // For real-time updates
import '../services/dashboard_service.dart';
import 'auction_detail_page.dart';
import 'profile_page.dart'; // Import ProfilePage

class DashboardPage extends StatefulWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _dashboardService = DashboardService();
  final TextEditingController _searchController = TextEditingController();
  
  // Timer for real-time updates
  Timer? _refreshTimer;

  bool _isLoading = true;
  List<Map<String, dynamic>> _allActiveAuctions = [];
  List<Map<String, dynamic>> _activeAuctions = [];
  List<String> _categories = ["Semua"];
  int _currentIndex = 0;
  String _selectedCategory = "Semua";
  String? _username;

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

  // Start real-time updates every 30 seconds
  void _startRealTimeUpdates() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadActiveAuctions();
      }
    });
  }

  Future<void> _loadActiveAuctions() async {
    try {
      final result = await _dashboardService.getActiveAuctions();
      print('=== API RESPONSE ===');
      print('Success: ${result['success']}');
      
      if (result['success']) {
        final List<Map<String, dynamic>> auctionData = 
            List<Map<String, dynamic>>.from(result['data']);
            
        print('Total auctions loaded: ${auctionData.length}');
        
        if (mounted) {
          setState(() {
            _allActiveAuctions = auctionData;
            _extractCategoriesFromData();
            _applyFilters();
            _isLoading = false;
          });
        }
      } else {
        print('API Error: ${result['message'] ?? 'Unknown error'}');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Exception loading auctions: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
    // Try different possible category field names
    List<String> categoryFields = [
      'kategori_nama',
      'nama_kategori', 
      'category_name',
      'kategori',
      'category'
    ];
    
    for (String field in categoryFields) {
      if (item.containsKey(field) && item[field] != null) {
        if (item[field] is Map) {
          // If it's a nested object, try to find name field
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
    
    // Fallback to ID mapping if available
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
      '1': 'Elektronik',
      '2': 'Kendaraan', 
      '3': 'Perhiasan',
      '4': 'Fashion',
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

  // Enhanced image URL parsing and construction
  List<String> getImageUrls(dynamic gambar) {
    if (gambar == null) return [];
    
    List<String> imageUrls = [];
    
    try {
      List<dynamic> imageList = [];
      
      if (gambar is String) {
        if (gambar.trim().isEmpty) return [];
        
        // Try to parse as JSON array first
        if (gambar.trim().startsWith('[') && gambar.trim().endsWith(']')) {
          try {
            imageList = json.decode(gambar);
          } catch (e) {
            // If JSON parsing fails, treat as single image
            imageList = [gambar];
          }
        } else {
          // Single image as string
          imageList = [gambar];
        }
      } else if (gambar is List) {
        imageList = gambar;
      }
      
      // Process each image URL
      for (var imageItem in imageList) {
        String imageUrl = imageItem.toString().trim();
        
        if (imageUrl.isEmpty) continue;
        
        // Clean the URL
        imageUrl = imageUrl.replaceAll('"', '').replaceAll("'", "");
        
        // Handle different URL formats from database
        if (imageUrl.startsWith('gambar//')) {
          imageUrl = imageUrl.substring(8);
        } else if (imageUrl.startsWith('gambar/')) {
          imageUrl = imageUrl.substring(7);
        } else if (imageUrl.startsWith('storage/')) {
          imageUrl = imageUrl.substring(8);
        }
        
        // Construct full URL
        if (!imageUrl.startsWith('http')) {
          // Adjust this base URL according to your server configuration
          imageUrl = 'http://127.0.0.1:8000/storage/gambar/$imageUrl';
        }
        
        imageUrls.add(imageUrl);
      }
    } catch (e) {
      print('Error parsing images: $e');
      print('Raw gambar value: $gambar');
    }
    
    return imageUrls;
  }

  String getFirstImageUrl(dynamic gambar) {
    final imageUrls = getImageUrls(gambar);
    return imageUrls.isNotEmpty ? imageUrls.first : '';
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'semua':
        return Icons.all_inclusive;
      case 'elektronik':
        return Icons.devices;
      case 'fashion':
        return Icons.checkroom;
      case 'antik':
        return Icons.auto_awesome;
      case 'kendaraan':
        return Icons.directions_car;
      case 'olahraga':
        return Icons.sports;
      case 'furniture':
        return Icons.chair;
      case 'perhiasan':
        return Icons.diamond;
      case 'buku':
        return Icons.book;
      case 'mainan':
        return Icons.toys;
      case 'kesehatan':
        return Icons.medical_services;
      case 'makanan':
        return Icons.restaurant;
      default:
        return Icons.category;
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

  Widget _buildNavItem(String symbol, String label, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
        
        // Handle navigation based on index
        switch (index) {
          case 0:
            // Home - already on dashboard
            break;
          case 1:
            // Add - navigate to add auction page
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur Add Auction akan segera tersedia'),
              ),
            );
            break;
          case 2:
            // Deals - navigate to deals page
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur Deals akan segera tersedia'),
              ),
            );
            break;
          case 3:
            // History - navigate to history page
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur History akan segera tersedia'),
              ),
            );
            break;
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            symbol,
            style: TextStyle(
              fontSize: 24,
              color: _currentIndex == index ? Colors.blue : Colors.grey,
            ),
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

  // Enhanced image widget with better error handling and caching
  Widget _buildImageWidget(dynamic gambar) {
    final imageUrls = getImageUrls(gambar);
    
    if (imageUrls.isEmpty) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported,
              size: 40,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 4),
            Text(
              'No Image',
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }
    
    if (imageUrls.length == 1) {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: Image.network(
          imageUrls.first,
          height: 120,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            print('Image error for URL: ${imageUrls.first}');
            return Container(
              height: 120,
              color: Colors.grey[300],
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image,
                    size: 40,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Load Error',
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: 120,
              color: Colors.grey[200],
              child: Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                ),
              ),
            );
          },
        ),
      );
    } else {
      // Multiple images with PageView
      return Stack(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: SizedBox(
              height: 120,
              child: PageView.builder(
                itemCount: imageUrls.length,
                itemBuilder: (context, index) {
                  return Image.network(
                    imageUrls[index],
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        color: Colors.grey[300],
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              size: 40,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Error ${index + 1}',
                              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 120,
                        color: Colors.grey[200],
                        child: Center(
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          // Image counter badge
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${imageUrls.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      );
    }
  }

  // Pull to refresh functionality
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
                child: Column(
                  children: [
                    // ===== HEADER WITH PROFILE INTEGRATION =====
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  // Navigate to profile page
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const ProfilePage(),
                                    ),
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.blue.withOpacity(0.3), 
                                      width: 2
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.grey.withOpacity(0.2),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const CircleAvatar(
                                    backgroundImage: NetworkImage(
                                        'https://via.placeholder.com/150'),
                                    child: Icon(
                                      Icons.person,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Halo, ${_username ?? 'Guest'}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Selamat datang kembali!',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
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
                                    // Optional: notification badge
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 12,
                                          minHeight: 12,
                                        ),
                                        child: const Text(
                                          '3', // Example notification count
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                onPressed: () {
                                  // Handle notifications
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Fitur notifikasi akan segera tersedia'),
                                    ),
                                  );
                                },
                                tooltip: 'Notifikasi',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ===== SEARCH BAR =====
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

                    // ===== BANNER PROMO =====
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
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 8),
                                  Text('Live Auction Available!',
                                      style: TextStyle(color: Colors.white, fontSize: 14)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.gavel,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ===== KATEGORI =====
                    if (_categories.length > 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Kategori",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              "${_categories.length - 1} kategori tersedia",
                              style: const TextStyle(color: Colors.blue, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    if (_categories.length > 1)
                      Container(
                        height: 80,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.only(left: 16),
                          itemCount: _categories.length,
                          itemBuilder: (context, index) {
                            return _buildCategoryItem(_categories[index]);
                          },
                        ),
                      ),

                    // ===== AUCTION COUNT =====
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Lelang Aktif",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            "${_activeAuctions.length} items ditemukan",
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),

                    // ===== GRID BARANG =====
                    Expanded(
                      child: _activeAuctions.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.search_off,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Tidak ada lelang ditemukan',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Coba ubah filter atau kata kunci pencarian',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.7,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: _activeAuctions.length,
                              itemBuilder: (context, index) {
                                final item = _activeAuctions[index];
                                final kategori = _getCategoryFromItem(item);
                                
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AuctionDetailPage(auctionId: item['id']),
                                      ),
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
                                            offset: const Offset(0, 4))
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: _buildImageWidget(item['gambar']),
                                        ),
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
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 13,
                                                      ),
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    if (kategori.isNotEmpty)
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: Colors.blue.shade50,
                                                          borderRadius: BorderRadius.circular(8),
                                                        ),
                                                        child: Text(
                                                          kategori,
                                                          style: TextStyle(
                                                            fontSize: 9,
                                                            color: Colors.blue.shade700,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                Text(
                                                  'Rp ${item['harga_awal'] ?? '0'}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color.fromARGB(255, 76, 137, 175),
                                                    fontSize: 14,
                                                  ),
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
            _buildNavItem("🏠", "Home", 0),
            _buildNavItem("➕", "Add", 1),
            _buildNavItem("🔥", "Deals", 2),
            _buildNavItem("📜", "History", 3),
          ],
        ),
      ),
    );
  }
}