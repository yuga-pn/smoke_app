// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_data.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ProductImpl _$$ProductImplFromJson(Map<String, dynamic> json) =>
    _$ProductImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      isMain: json['isMain'] as bool,
    );

Map<String, dynamic> _$$ProductImplToJson(_$ProductImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'isMain': instance.isMain,
    };

_$PurchaseLogImpl _$$PurchaseLogImplFromJson(Map<String, dynamic> json) =>
    _$PurchaseLogImpl(
      id: json['id'] as String,
      productId: json['productId'] as String,
      productName: json['productName'] as String,
      priceAtPurchase: (json['priceAtPurchase'] as num).toInt(),
      timestamp: (json['timestamp'] as num).toInt(),
    );

Map<String, dynamic> _$$PurchaseLogImplToJson(_$PurchaseLogImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'productId': instance.productId,
      'productName': instance.productName,
      'priceAtPurchase': instance.priceAtPurchase,
      'timestamp': instance.timestamp,
    };

_$AppDataImpl _$$AppDataImplFromJson(Map<String, dynamic> json) =>
    _$AppDataImpl(
      products: (json['products'] as List<dynamic>)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList(),
      logs: (json['logs'] as List<dynamic>)
          .map((e) => PurchaseLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      isPro: json['isPro'] as bool? ?? false,
    );

Map<String, dynamic> _$$AppDataImplToJson(_$AppDataImpl instance) =>
    <String, dynamic>{
      'products': instance.products,
      'logs': instance.logs,
      'isPro': instance.isPro,
    };
