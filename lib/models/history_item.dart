import 'package:flutter/material.dart';

/// Model untuk 1 item riwayat transaksi
class HistoryItem {
  final String id;
  final String title;
  final String subtitle;
  final String amount;
  final DateTime timestamp;
  final HistoryType type;
  final HistoryStatus status;
  final String? referenceId;

  HistoryItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.timestamp,
    required this.type,
    required this.status,
    this.referenceId,
  });

  /// Convert ke Map (untuk simpan di SharedPreferences / API)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'amount': amount,
      'timestamp': timestamp.toIso8601String(),
      'type': type.name,
      'status': status.name,
      'referenceId': referenceId,
    };
  }

  /// Convert dari Map (misalnya data API / local storage)
  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id'],
      title: json['title'],
      subtitle: json['subtitle'],
      amount: json['amount'],
      timestamp: DateTime.parse(json['timestamp']),
      type: HistoryType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => HistoryType.purchase,
      ),
      status: HistoryStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => HistoryStatus.success,
      ),
      referenceId: json['referenceId'],
    );
  }

  /// Copy with (bisa update sebagian data tanpa bikin object baru dari 0)
  HistoryItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? amount,
    DateTime? timestamp,
    HistoryType? type,
    HistoryStatus? status,
    String? referenceId,
  }) {
    return HistoryItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      amount: amount ?? this.amount,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      status: status ?? this.status,
      referenceId: referenceId ?? this.referenceId,
    );
  }
}

/// Jenis transaksi
enum HistoryType {
  payment,
  transfer,
  topup,
  withdrawal,
  purchase,
  refund,
  cashback,
}

/// Status transaksi
enum HistoryStatus {
  success,
  pending,
  failed,
  cancelled,
  processing,
}
