import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/app_data.dart';

const STORAGE_KEY = 'onetap_smoker_data_v1';

final appDataProvider = StateNotifierProvider<AppDataNotifier, AppData>((ref) {
  return AppDataNotifier();
});

class AppDataNotifier extends StateNotifier<AppData> {
  AppDataNotifier() : super(const AppData(products: [], logs: [])) {
    _loadData();
  }

  static const _uuid = Uuid();

  final _defaultProducts = [
    const Product(id: 'prod_main', name: 'メビウス', price: 580, isMain: true),
    const Product(id: 'prod_sub', name: 'キャメル', price: 430, isMain: false),
  ];

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(STORAGE_KEY);
    
    if (jsonStr != null) {
      try {
        state = AppData.fromJson(jsonDecode(jsonStr));
        return;
      } catch (e) {
        print("Load error: $e");
      }
    }
    
    // 初期データ
    state = AppData(products: _defaultProducts, logs: []);
  }

  Future<void> _saveData(AppData newData) async {
    state = newData;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(STORAGE_KEY, jsonEncode(newData.toJson()));
  }

  void addLog(Product product) {
    final newLog = PurchaseLog(
      id: _uuid.v4(),
      productId: product.id,
      productName: product.name,
      priceAtPurchase: product.price,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );

    _saveData(state.copyWith(logs: [newLog, ...state.logs]));
  }

  void removeLog(String id) {
    _saveData(state.copyWith(
      logs: state.logs.where((l) => l.id != id).toList(),
    ));
  }

  void updateProduct(Product updatedProduct) {
    _saveData(state.copyWith(
      products: state.products.map(
        (p) => p.id == updatedProduct.id ? updatedProduct : p
      ).toList(),
    ));
  }

  void clearAllData() {
    _saveData(AppData(products: _defaultProducts, logs: []));
  }
}