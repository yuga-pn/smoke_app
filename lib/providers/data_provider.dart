import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/app_data.dart';

// Riverpodのプロバイダー定義
final appDataProvider = StateNotifierProvider<AppDataNotifier, AppData>((ref) {
  return AppDataNotifier();
});

class AppDataNotifier extends StateNotifier<AppData> {
  AppDataNotifier() : super(const AppData(products: [], logs: [])) {
    _loadData();
  }

  static const _storageKey = 'smoke_app_data';

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      if (jsonString != null) {
        final Map<String, dynamic> jsonMap = json.decode(jsonString);
        state = AppData.fromJson(jsonMap);
      }
    } catch (e) {
      // エラーハンドリング (ログ出力など)
      print('Failed to load data: $e');
    }
  }

  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = json.encode(state.toJson());
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      print('Failed to save data: $e');
    }
  }

  // ログを追加する
  void addLog(Product product) {
    final newLog = PurchaseLog(
      id: const Uuid().v4(),
      productId: product.id,
      productName: product.name,
      priceAtPurchase: product.price,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    
    state = state.copyWith(
      logs: [...state.logs, newLog],
    );
    _saveData();
  }

  // ログを削除する
  void removeLog(String logId) {
    state = state.copyWith(
      logs: state.logs.where((log) => log.id != logId).toList(),
    );
    _saveData();
  }

  // 新規商品をリストに追加する
  void addProduct(Product product) {
    final currentProducts = state.products;
    state = state.copyWith(
      products: [...currentProducts, product],
    );
    _saveData();
  }

  // 商品情報を更新する
  void updateProduct(Product updatedProduct) {
    state = state.copyWith(
      products: state.products.map((p) {
        return p.id == updatedProduct.id ? updatedProduct : p;
      }).toList(),
    );
    _saveData();
  }

  // PROステータスを変更する
  void setProStatus(bool isPro) {
    state = state.copyWith(isPro: isPro);
    _saveData();
  }

  // 全データを消去する（設定画面用）
  void clearAllData() {
    state = const AppData(products: [], logs: []);
    _saveData();
  }
}