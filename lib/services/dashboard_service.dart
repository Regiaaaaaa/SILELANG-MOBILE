import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class DashboardService {
  // Ganti dengan base URL API Anda
  static const String baseUrl = 'http://127.0.0.1:8000';

  /// Get semua barang lelang aktif
  Future<Map<String, dynamic>> getActiveAuctions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$baseUrl/api/barang-lelang'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Filter hanya barang dengan status 'aktif' atau 'disetujui'
        List<Map<String, dynamic>> allItems = List<Map<String, dynamic>>.from(data['data'] ?? data);
        List<Map<String, dynamic>> activeItems = allItems.where((item) {
          String status = (item['status'] ?? '').toLowerCase();
          return status == 'aktif' || status == 'disetujui' || status == 'active';
        }).toList();

        // Tambahin full URL untuk gambar - handle array gambar
        for (var item in activeItems) {
          if (item['gambar'] != null) {
            if (item['gambar'] is List) {
              // Gambar berupa array (sesuai Laravel validation)
              item['gambar'] = (item['gambar'] as List)
                  .map((g) => "$baseUrl/public/storage/gambar/$g")
                  .toList();
            } else if (item['gambar'] is String) {
              // Fallback jika masih ada yang berupa string
              String gambarString = item['gambar'] as String;
              if (gambarString.isNotEmpty && !gambarString.startsWith('http')) {
                item['gambar'] = "$baseUrl/public/storage/gambar/$gambarString";
              }
            }
          }
          
          // Debug print untuk melihat data gambar
          print('Item: ${item['nama_barang']}');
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
      return {
        'success': false,
        'data': [],
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  // Get detail barang lelang
  Future<Map<String, dynamic>> getAuctionDetail(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$baseUrl/api/barang-lelang/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Fix gambar URL untuk detail juga
        var itemData = data['data'] ?? data;
        if (itemData['gambar'] != null) {
          if (itemData['gambar'] is List) {
            itemData['gambar'] = (itemData['gambar'] as List)
                .map((g) => "$baseUrl/public/storage/gambar/$g")
                .toList();
          } else if (itemData['gambar'] is String) {
            String gambarString = itemData['gambar'] as String;
            if (gambarString.isNotEmpty && !gambarString.startsWith('http')) {
              itemData['gambar'] = "$baseUrl/public/storage/gambar/$gambarString";
            }
          }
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
      return {
        'success': false,
        'data': null,
        'message': 'Error: ${e.toString()}'
      };
    }
  }

  // Get highest bid untuk barang tertentu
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

  // Get bid history untuk barang tertentu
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

  // Place bid (untuk user yang sudah login)
  Future<Map<String, dynamic>> placeBid({
    required int barangLelangId,
    required int jumlahTawaran,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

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

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': data['message'] ?? 'Bid berhasil ditempatkan'
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'data': null,
          'message': errorData['message'] ?? 'Failed to place bid: ${response.statusCode}'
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

  // Get user's bidded items (dashboard user)
  Future<Map<String, dynamic>> getUserBiddedItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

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

  // Get user's own bids
  Future<Map<String, dynamic>> getUserBids() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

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