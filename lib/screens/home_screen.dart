import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vibration/vibration.dart';
import '../models/app_data.dart';
import '../providers/data_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback toSettings;
  const HomeScreen({super.key, required this.toSettings});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _justAddedId;

  void _handleAdd(Product product, WidgetRef ref) async {
    if (_justAddedId != null) return;

    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 50);
    }
    
    ref.read(appDataProvider.notifier).addLog(product);

    setState(() => _justAddedId = product.id);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _justAddedId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final products = data.products;
    // 【修正案】データが空なら、設定へ誘導するボタンを表示
  if (products.isEmpty) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.cigarette, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            "商品が登録されていません",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: widget.toSettings,
            icon: const Icon(LucideIcons.settings),
            label: const Text("設定画面で商品を登録する"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
          ),
        ],
      ),
    );
  }

    final mainProduct = products.firstWhere((p) => p.isMain, orElse: () => products[0]);
    final subProduct = products.cast<Product?>().firstWhere(
      (p) => !p!.isMain, 
      orElse: () => null
    );

    // 今月の出費計算
    final now = DateTime.now();
    final currentMonthTotal = data.logs
        .where((l) {
          final d = DateTime.fromMillisecondsSinceEpoch(l.timestamp);
          return d.month == now.month && d.year == now.year;
        })
        .fold(0, (sum, l) => sum + l.priceAtPurchase);

    return Column(
      children: [
        // ヘッダー: 今月の出費
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(top: 60, bottom: 24),
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.trendingUp, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text('今月の出費', style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('¥', style: TextStyle(color: Colors.grey[500], fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 4),
                  Text(
                    NumberFormat("#,###").format(currentMonthTotal),
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, height: 1),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ボタンエリア
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildProductButton(context, mainProduct, true),
                const SizedBox(width: 16),
                _buildProductButton(context, subProduct, false),
              ],
            ),
          ),
        ),

        // 履歴リストエリア
        Container(
          height: MediaQuery.of(context).size.height * 0.35,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(0.5),
            border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.1))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  children: [
                    Text('最近の記録', style: TextStyle(color: Colors.grey[400], fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  itemCount: data.logs.length > 20 ? 20 : data.logs.length,
                  itemBuilder: (context, index) {
                    // 新しい順に表示 (reversed logs)
                    final sortedLogs = List.of(data.logs)..sort((a, b) => b.timestamp.compareTo(a.timestamp));
                    final log = sortedLogs[index];
                    return _buildLogItem(context, log, ref);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductButton(BuildContext context, Product? product, bool isPrimary) {
    if (product == null) {
      return Expanded(
        child: GestureDetector(
          onTap: widget.toSettings,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor.withOpacity(0.5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.grey.withOpacity(0.2), style: BorderStyle.solid),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.plus, size: 32, color: Colors.grey[400]),
                const SizedBox(height: 8),
                Text(
                  "未設定",
                  style: TextStyle(
                    fontSize: 16, 
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[400],
                  ),
                ),
                Text(
                  "設定から追加",
                  style: TextStyle(
                    fontSize: 10, 
                    color: Colors.grey[400],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isJustAdded = _justAddedId == product.id;
    final primaryColor = const Color(0xFF13ec37);

    return Expanded(
      child: GestureDetector(
        onTap: () => _handleAdd(product, ref),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isJustAdded
                ? (isPrimary ? primaryColor : Colors.grey[700])
                : (isPrimary ? primaryColor : Theme.of(context).cardColor),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isPrimary ? Colors.transparent : Colors.grey.withOpacity(0.2),
              width: 2,
            ),
            boxShadow: [
               BoxShadow(
                color: (isPrimary ? primaryColor : Colors.black).withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isJustAdded)
                const Icon(LucideIcons.check, size: 48, color: Colors.white)
              else ...[
                 Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isPrimary ? Colors.white.withOpacity(0.2) : Colors.grey.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.cigarette, 
                    size: 32, 
                    color: isPrimary ? Colors.white : Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  product.name,
                  style: TextStyle(
                    fontSize: 20, 
                    fontWeight: FontWeight.bold,
                    color: isPrimary ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                ),
                Text(
                  "¥${product.price}",
                  style: TextStyle(
                    fontSize: 14, 
                    fontWeight: FontWeight.w500,
                    color: isPrimary ? Colors.white.withOpacity(0.8) : Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPrimary ? Colors.white.withOpacity(0.2) : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isPrimary ? 'MAIN' : 'SUB',
                    style: TextStyle(
                      fontSize: 10, 
                      fontWeight: FontWeight.bold,
                      color: isPrimary ? Colors.white : Colors.grey,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogItem(BuildContext context, PurchaseLog log, WidgetRef ref) {
    final date = DateTime.fromMillisecondsSinceEpoch(log.timestamp);
    final dateStr = DateFormat('MM/dd HH:mm').format(date);

    return Dismissible(
      key: Key(log.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        ref.read(appDataProvider.notifier).removeLog(log.id);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red[100],
        child: const Icon(LucideIcons.trash2, color: Colors.red),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(LucideIcons.cigarette, size: 14, color: Colors.grey),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(log.productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text(dateStr, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                  ],
                ),
              ],
            ),
            Row(
              children: [
                Text('¥${log.priceAtPurchase}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => ref.read(appDataProvider.notifier).removeLog(log.id),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.trash2, size: 16, color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}