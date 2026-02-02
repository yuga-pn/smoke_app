import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_data.freezed.dart';
part 'app_data.g.dart';

@freezed
class Product with _$Product {
  const factory Product({
    required String id,
    required String name,
    required int price,
    required bool isMain,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) => _$ProductFromJson(json);
}

@freezed
class PurchaseLog with _$PurchaseLog {
  const factory PurchaseLog({
    required String id,
    required String productId,
    required String productName,
    required int priceAtPurchase,
    required int timestamp,
  }) = _PurchaseLog;

  factory PurchaseLog.fromJson(Map<String, dynamic> json) => _$PurchaseLogFromJson(json);
}

@freezed
class AppData with _$AppData {
  const factory AppData({
    required List<Product> products,
    required List<PurchaseLog> logs,
    @Default(false) bool isPro,
  }) = _AppData;

  factory AppData.fromJson(Map<String, dynamic> json) => _$AppDataFromJson(json);
}