import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/app_data.dart';
import '../providers/data_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // Main Product Controllers
  late TextEditingController _mainNameCtrl;
  late TextEditingController _mainPriceCtrl;
  
  // Sub Product Controllers
  late TextEditingController _subNameCtrl;
  late TextEditingController _subPriceCtrl;

  @override
  void initState() {
    super.initState();
    _mainNameCtrl = TextEditingController();
    _mainPriceCtrl = TextEditingController();
    _subNameCtrl = TextEditingController();
    _subPriceCtrl = TextEditingController();
  }
  
  bool _isInitialized = false;

  @override
  void dispose() {
    _mainNameCtrl.dispose();
    _mainPriceCtrl.dispose();
    _subNameCtrl.dispose();
    _subPriceCtrl.dispose();
    super.dispose();
  }


  void _save(List<Product> products) {

    //プロダクトが既に存在するか確認
    final bool hasMain = products.any((p) => p.isMain);
    final bool hasSub = products.any((p) => !p.isMain);

    // Mainの処理
    if (!(_mainNameCtrl.text.isEmpty || _mainPriceCtrl.text.isEmpty)){
      if(hasMain) {
        //更新
        final mainP = products.firstWhere((p) => p.isMain);
        ref.read(appDataProvider.notifier).updateProduct(mainP.copyWith(
          name: _mainNameCtrl.text,
          price: int.parse(_mainPriceCtrl.text),
        ));
      } 
      else {
        //新規追加
        final newMain = Product(
          id: DateTime.now().toString(), // ユニークなID (簡易的に日時で生成)
          name: _mainNameCtrl.text,
          price: int.parse(_mainPriceCtrl.text),
          isMain: true,
        );
        ref.read(appDataProvider.notifier).addProduct(newMain);
        }
    }
    else {
    print("Main product name or price is empty.");
    }

    // Subの処理
    if (!(_subNameCtrl.text.isEmpty || _subPriceCtrl.text.isEmpty)) {
      if(hasSub) {
        //更新
        final subP = products.firstWhere((p) => !p.isMain);
        ref.read(appDataProvider.notifier).updateProduct(subP.copyWith(
          name: _subNameCtrl.text,
          price: int.parse(_subPriceCtrl.text),
        ));
      } 
      else {
        //新規追加
        
        final newSub = Product(
          id: (DateTime.now().millisecondsSinceEpoch + 1).toString(), // ユニークなID (簡易的に日時で生成)
          name: _subNameCtrl.text,
          price: int.parse(_subPriceCtrl.text),
          isMain: false,
        );
        ref.read(appDataProvider.notifier).addProduct(newSub);
        }
      }
    else {
      print("Sub product name or price is empty.");
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('設定を保存しました'),
        backgroundColor: Color(0xFF13ec37),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _confirmClearData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('データの消去'),
        content: const Text('全ての記録を削除して初期化します。\nこの操作は元に戻せません。本当によろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              ref.read(appDataProvider.notifier).clearAllData();
              Navigator.pop(context);
              // フォームもリセット
              _mainNameCtrl.clear();
              _mainPriceCtrl.clear();
              _subNameCtrl.clear();
              _subPriceCtrl.clear();
              setState(() => _isInitialized = false);
            },
            child: const Text('消去する', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _exportCsv(AppData data) async {
     if (!data.isPro) {
        _showUpgradeDialog();
        return;
     }

     try {
       final StringBuffer csvBuffer = StringBuffer();
       csvBuffer.writeln('ID,Product Name,Price,Date');
       for (final log in data.logs) {
         final date = DateTime.fromMillisecondsSinceEpoch(log.timestamp);
         csvBuffer.writeln('${log.id},${log.productName},${log.priceAtPurchase},$date');
       }

       final directory = await getTemporaryDirectory();
       final path = '${directory.path}/smoke_log_export.csv';
       final file = File(path);
       await file.writeAsString(csvBuffer.toString());

       await Share.shareXFiles([XFile(path)], text: 'Smoke Log Data');
     } catch (e) {
       ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(content: Text('Export failed: $e')),
       );
     }
  }

  void _showUpgradeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Upgrade to PRO'),
        content: const Text('CSV Export is a PRO feature.\nUpgrade now to unlock all features!'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
               ref.read(appDataProvider.notifier).setProStatus(true);
               Navigator.pop(context);
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                 content: Text('Upgraded to PRO!'),
                 backgroundColor: Color(0xFF13ec37),
               ));
            },
            child: const Text('Upgrade (Free for now)'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final products = data.products;

    if (products.isNotEmpty && !_isInitialized) {
      // Main Product
      final mainP = products.where((p) => p.isMain);
      if (mainP.isNotEmpty) {
        _mainNameCtrl.text = mainP.first.name;
        _mainPriceCtrl.text = mainP.first.price.toString();
      }

      // Sub Product
      final subP = products.where((p) => !p.isMain);
      if (subP.isNotEmpty) {
        _subNameCtrl.text = subP.first.name;
        _subPriceCtrl.text = subP.first.price.toString();
      }
      
      _isInitialized = true;
    }

    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
            children: [
              // タイトル
              const Text(
                '設定',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(
                '銘柄や価格の管理',
                style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              ),
              const SizedBox(height: 24),

              // PRO Banner
              if (!data.isPro) 
                Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF13ec37), Color(0xFF0eb62a)]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF13ec37).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                       const Icon(LucideIcons.crown, color: Colors.white, size: 24),
                       const SizedBox(width: 16),
                       Expanded(
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: const [
                             Text('Upgrade to PRO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                             Text('Unlock unlimited history & CSV export', style: TextStyle(color: Colors.white, fontSize: 12)),
                           ],
                         ),
                       ),
                       ElevatedButton(
                         onPressed: _showUpgradeDialog,
                         style: ElevatedButton.styleFrom(
                           backgroundColor: Colors.white, 
                           foregroundColor: const Color(0xFF13ec37),
                           elevation: 0,
                         ),
                         child: const Text('GO', style: TextStyle(fontWeight: FontWeight.bold)),
                       ),
                    ],
                  ),
                ),
              
              // Export CSV Tile
               Container(
                margin: const EdgeInsets.only(bottom: 24),
                child: ListTile(
                  onTap: () => _exportCsv(data),
                  tileColor: Theme.of(context).cardColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  leading: const Icon(LucideIcons.fileSpreadsheet, color: Colors.green),
                  title: const Text('CSVエクスポート', style: TextStyle(fontWeight: FontWeight.bold)),
                  trailing: data.isPro 
                      ? const Icon(LucideIcons.chevronRight, size: 16)
                      : const Icon(LucideIcons.lock, size: 16, color: Colors.grey),
                ),
               ),



              // Main Product Form
              _buildProductForm(
                context: context, 
                title: 'メイン銘柄 (Main)', 
                color: const Color.fromARGB(255, 19, 236, 55), 
                nameCtrl: _mainNameCtrl, 
                priceCtrl: _mainPriceCtrl
              ),
              
              const SizedBox(height: 16),

              // Sub Product Form
              _buildProductForm(
                context: context, 
                title: 'サブ銘柄 (Sub)', 
                color: Colors.grey, 
                nameCtrl: _subNameCtrl, 
                priceCtrl: _subPriceCtrl
              ),

              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _save(products),
                  icon: const Icon(LucideIcons.save, size: 18),
                  label: const Text('設定を保存', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.grey[800],
                    foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                  ),
                ),
              ),

              const SizedBox(height: 32),
              Divider(color: Colors.grey.withOpacity(0.2)),
              const SizedBox(height: 16),

              // Danger Zone
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: _confirmClearData,
                  icon: const Icon(LucideIcons.alertCircle, size: 18, color: Colors.red),
                  label: const Text('データを全て消去して初期化', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.red.withOpacity(0.3))
                    ),
                    backgroundColor: Colors.red.withOpacity(0.05),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  '一度削除したデータは復元できません',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
              
              const SizedBox(height: 48),
              // Debug Area
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("[Debug] PRO Status: ", style: TextStyle(color: Colors.grey)),
                    Switch(
                      value: data.isPro, 
                      onChanged: (val) => ref.read(appDataProvider.notifier).setProStatus(val),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductForm({
    required BuildContext context,
    required String title,
    required Color color,
    required TextEditingController nameCtrl,
    required TextEditingController priceCtrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 16),
          _buildInput(context, '銘柄名', nameCtrl),
          const SizedBox(height: 16),
          _buildInput(context, '金額 (円)', priceCtrl, isNumber: true),
        ],
      ),
    );
  }

  Widget _buildInput(BuildContext context, String label, TextEditingController controller, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[400])),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(context).scaffoldBackgroundColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }
}