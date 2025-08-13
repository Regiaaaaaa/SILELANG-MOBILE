import 'package:flutter/material.dart';

class AuctionFormatter {
  // Format currency dengan titik sebagai thousand separator
  static String formatCurrency(dynamic amount) {
    if (amount == null) return '0';
    final int value = int.tryParse(amount.toString()) ?? 0;
    return value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  // Format datetime dengan format DD/MM/YYYY HH:MM
  static String formatDateTime(dynamic dateTime) {
    if (dateTime == null) return 'Belum ditentukan';
    
    try {
      DateTime date;
      if (dateTime is String) {
        date = DateTime.parse(dateTime);
      } else if (dateTime is DateTime) {
        date = dateTime;
      } else {
        return dateTime.toString();
      }
      
      return '${date.day}/${date.month}/${date.year}\n${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateTime.toString();
    }
  }

  // Format date only tanpa jam
  static String formatDateOnly(dynamic dateTime) {
    if (dateTime == null) return 'Belum ditentukan';
    
    try {
      DateTime date;
      if (dateTime is String) {
        date = DateTime.parse(dateTime);
      } else if (dateTime is DateTime) {
        date = dateTime;
      } else {
        return dateTime.toString();
      }
      
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateTime.toString();
    }
  }

  // Format time only tanpa tanggal
  static String formatTimeOnly(dynamic dateTime) {
    if (dateTime == null) return 'Belum ditentukan';
    
    try {
      DateTime date;
      if (dateTime is String) {
        date = DateTime.parse(dateTime);
      } else if (dateTime is DateTime) {
        date = dateTime;
      } else {
        return dateTime.toString();
      }
      
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateTime.toString();
    }
  }

  // Parse string input currency jadi integer
  static int parseCurrency(String input) {
    if (input.isEmpty) return 0;
    final cleanInput = input.replaceAll('.', '').replaceAll(',', '');
    return int.tryParse(cleanInput) ?? 0;
  }

  // Format input real-time untuk TextField
  static String formatCurrencyInput(String input) {
    if (input.isEmpty) return '';
    final cleanInput = input.replaceAll('.', '');
    return formatCurrency(cleanInput);
  }

  // Check apakah waktu sudah expired
  static bool isExpired(dynamic endTime) {
    if (endTime == null) return false;
    
    try {
      DateTime date;
      if (endTime is String) {
        date = DateTime.parse(endTime);
      } else if (endTime is DateTime) {
        date = endTime;
      } else {
        return false;
      }
      
      return DateTime.now().isAfter(date);
    } catch (e) {
      return false;
    }
  }

  // Get remaining time string
  static String getRemainingTime(dynamic endTime) {
    if (endTime == null) return 'Waktu tidak diketahui';
    
    try {
      DateTime date;
      if (endTime is String) {
        date = DateTime.parse(endTime);
      } else if (endTime is DateTime) {
        date = endTime;
      } else {
        return 'Format waktu tidak valid';
      }
      
      final now = DateTime.now();
      if (now.isAfter(date)) {
        return 'Sudah berakhir';
      }
      
      final difference = date.difference(now);
      
      if (difference.inDays > 0) {
        return '${difference.inDays} hari lagi';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} jam lagi';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} menit lagi';
      } else {
        return 'Kurang dari 1 menit';
      }
    } catch (e) {
      return 'Error menghitung waktu';
    }
  }
}

// Helper class untuk status styling
class StatusHelper {
  static Color getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'aktif':
      case 'active':
        return Colors.green;
      case 'berakhir':
      case 'expired':
        return Colors.red;
      case 'menunggu':
      case 'pending':
        return Colors.orange;
      case 'draft':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  static IconData getStatusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'aktif':
      case 'active':
        return Icons.play_circle_filled;
      case 'berakhir':
      case 'expired':
        return Icons.stop_circle;
      case 'menunggu':
      case 'pending':
        return Icons.schedule;
      case 'draft':
        return Icons.edit;
      default:
        return Icons.help_outline;
    }
  }

  static String getStatusText(String? status) {
    switch (status?.toLowerCase()) {
      case 'aktif':
      case 'active':
        return 'Aktif';
      case 'berakhir':
      case 'expired':
        return 'Berakhir';
      case 'menunggu':
      case 'pending':
        return 'Menunggu';
      case 'draft':
        return 'Draft';
      default:
        return status ?? 'Tidak diketahui';
    }
  }
}