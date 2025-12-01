import 'package:silelang/models/history_item.dart';
import 'package:silelang/screens/history.dart';

class HistoryService {
  static final HistoryService _instance = HistoryService._internal();
  factory HistoryService() => _instance;
  HistoryService._internal();

  final List<HistoryItem> _items = [];
  List<HistoryItem> get items => List.unmodifiable(_items);

  void addHistory(HistoryItem item) {
    _items.insert(0, item); // biar item terbaru di atas
  }
}
