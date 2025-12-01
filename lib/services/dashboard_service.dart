import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class DashboardService {
  // Base URL API - sesuaikan dengan server Anda
  static const String baseUrl = 'http://127.0.0.1:8000';

  /// Get semua barang lelang aktif
  Future<Map<String, dynamic>> getActiveAuctions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$baseUrl/api/barang-lelang'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Pastikan data dalam format yang benar
        final rawData = data['data'] ?? data;
        List<Map<String, dynamic>> allItems = [];
        
        if (rawData is List) {
          allItems = List<Map<String, dynamic>>.from(rawData);
        } else if (rawData is Map) {
          // Jika data berupa object, ambil nilai yang berupa list
          for (var value in rawData.values) {
            if (value is List) {
              allItems = List<Map<String, dynamic>>.from(value);
              break;
            }
          }
        }

        // Filter hanya barang dengan status 'aktif' atau 'disetujui'
        List<Map<String, dynamic>> activeItems = allItems.where((item) {
          if (item == null) return false;
          String status = (item['status'] ?? '').toString().toLowerCase();
          return status == 'aktif' || 
                 status == 'disetujui' || 
                 status == 'active' || 
                 status == 'approved';
        }).toList();

        // Process gambar URLs
        for (var item in activeItems) {
          item['gambar'] = _processImageUrls(item['gambar']);
          
          // Debug print untuk melihat data gambar
          print('Item: ${item['nama_barang'] ?? 'Unknown'}');
          print('Gambar: ${item['gambar']}');
        }

        return {
          'success': true,
          'data': activeItems,
          'message': 'Data berhasil dimuat'
        };
      } else {
        return {
          'success': false,
          'data': [],
          'message': 'Failed to load auction items: ${response.statusCode}'
        };
      }
    } catch (e) {
      print('Error in getActiveAuctions: $e');
      return {
        'success': false,
        'data': [],
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  /// Process image URLs dari berbagai format
  dynamic _processImageUrls(dynamic gambar) {
    if (gambar == null) return null;

    try {
      if (gambar is List) {
        // Gambar berupa array
        return gambar.map((g) {
          if (g == null) return null;
          String imageUrl = g.toString();
          return _buildFullImageUrl(imageUrl);
        }).where((url) => url != null).toList();
      } else if (gambar is String) {
        // Gambar berupa string
        if (gambar.isEmpty || gambar.toLowerCase() == 'null') {
          return null;
        }
        
        // Cek jika string berupa JSON array
        if (gambar.startsWith('[') && gambar.endsWith(']')) {
          try {
            List<dynamic> parsed = json.decode(gambar);
            return parsed.map((g) => _buildFullImageUrl(g.toString()))
                        .where((url) => url != null)
                        .toList();
          } catch (e) {
            // Jika gagal parse sebagai JSON, treat sebagai string biasa
            return _buildFullImageUrl(gambar);
          }
        } else {
          return _buildFullImageUrl(gambar);
        }
      }
    } catch (e) {
      print('Error processing image URLs: $e');
    }
    
    return gambar; // Return original jika tidak bisa diprocess
  }

  /// Build full image URL
  String? _buildFullImageUrl(String imageUrl) {
    if (imageUrl.isEmpty || imageUrl.toLowerCase() == 'null') {
      return null;
    }

    // Jika sudah full URL, return as is
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }

    // Clean up the path
    String cleanPath = imageUrl
        .replaceAll(RegExp(r'^[/\\]*'), '') // Remove leading slashes
        .replaceAll('\\', '/'); // Replace backslashes with forward slashes

    // Build full URL
    return '$baseUrl/storage/$cleanPath';
  }

  /// Get detail barang lelang
  Future<Map<String, dynamic>> getAuctionDetail(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$baseUrl/api/barang-lelang/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        var itemData = data['data'] ?? data;
        if (itemData != null && itemData is Map<String, dynamic>) {
          itemData['gambar'] = _processImageUrls(itemData['gambar']);
        }
        
        return {
          'success': true,
          'data': itemData,
          'message': 'Data berhasil dimuat'
        };
      } else {
        return {
          'success': false,
          'data': null,
          'message': 'Failed to load auction detail: ${response.statusCode}'
        };
      }
    } catch (e) {
      print('Error in getAuctionDetail: $e');
      return {
        'success': false,
        'data': null,
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  /// Get highest bid untuk barang tertentu
  Future<Map<String, dynamic>> getHighestBid(int barangLelangId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/penawaran/$barangLelangId/highest'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': 'Data berhasil dimuat'
        };
      } else {
        return {
          'success': false,
          'data': null,
          'message': 'Failed to load highest bid: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  /// Get bid history untuk barang tertentu
  Future<Map<String, dynamic>> getBidHistory(int barangLelangId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/penawaran/$barangLelangId/history'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': 'Data berhasil dimuat'
        };
      } else {
        return {
          'success': false,
          'data': [],
          'message': 'Failed to load bid history: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': [],
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  /// Place bid (untuk user yang sudah login)
  Future<Map<String, dynamic>> placeBid({
    required int barangLelangId,
    required int jumlahTawaran,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {
          'success': false,
          'data': null,
          'message': 'User not authenticated'
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/user/penawaran'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'barang_lelang_id': barangLelangId,
          'jumlah_penawaran': jumlahTawaran,
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'data': responseData['data'] ?? responseData,
          'message': responseData['message'] ?? 'Bid berhasil ditempatkan'
        };
      } else {
        return {
          'success': false,
          'data': null,
          'message': responseData['message'] ?? 'Failed to place bid: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  /// Get user's bidded items (dashboard user)
  Future<Map<String, dynamic>> getUserBiddedItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {
          'success': false,
          'data': [],
          'message': 'User not authenticated'
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/user/penawaran/my-bidded-items'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': 'Data berhasil dimuat'
        };
      } else {
        return {
          'success': false,
          'data': [],
          'message': 'Failed to load bidded items: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': [],
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  /// Get user's own bids
  Future<Map<String, dynamic>> getUserBids() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return {
          'success': false,
          'data': [],
          'message': 'User not authenticated'
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/user/penawaran'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': 'Data berhasil dimuat'
        };
      } else {
        return {
          'success': false,
          'data': [],
          'message': 'Failed to load user bids: ${response.statusCode}'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': [],
        'message': 'Error: ${e.toString()}'
      };
    }
  }
}