import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class FeedItem {
  final String message;
  final String timestamp;
  final bool isError;

  FeedItem({required this.message, required this.timestamp, this.isError = false});
}

class LiveFeedProvider extends ChangeNotifier {
  static final LiveFeedProvider _instance = LiveFeedProvider._internal();
  factory LiveFeedProvider() => _instance;
  LiveFeedProvider._internal();

  final List<FeedItem> _items = [];
  List<FeedItem> get items => _items.reversed.toList();

  void log(String message, {bool isError = false}) {
    final time = DateFormat('hh:mm:ss a').format(DateTime.now());
    _items.add(FeedItem(message: message, timestamp: time, isError: isError));
    if (_items.length > 50) _items.removeAt(0);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
