import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../providers/data_provider.dart';

enum Period { week, month, year }

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  Period _period = Period.week;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final now = DateTime.now();

    // --- 集計ロジック (ReactのuseMemo部分) ---
    DateTime startDate;
    if (_period == Period.week) {
      // Calculate start of week (Monday) using isoWeekday (or subtract weekday - 1)
      final int daysToSubtract = now.weekday - 1;
      startDate = now.subtract(Duration(days: daysToSubtract));
      startDate = DateTime(startDate.year, startDate.month, startDate.day);
    } else if (_period == Period.month) {
      startDate = DateTime(now.year, now.month, 1);
    } else {
      startDate = DateTime(now.year, 1, 1);
    }

    final filteredLogs = data.logs.where((l) {
      // PRO版でない場合は3ヶ月 (90日) 制限
      if (!data.isPro) {
        final limitDate = now.subtract(const Duration(days: 90));
        if (l.timestamp < limitDate.millisecondsSinceEpoch) {
          return false;
        }
      }
      return l.timestamp >= startDate.millisecondsSinceEpoch;
    }).toList();

    final totalCost = filteredLogs.fold(0, (sum, l) => sum + l.priceAtPurchase);
    final totalPacks = filteredLogs.length; // 1回記録=1箱と仮定

    // 経過日数の計算
    // 経過日数の計算 (PRO版でない場合のデータ保持期間を考慮)
    DateTime effectiveStartDate = startDate;
    if (!data.isPro) {
      final limitDate = now.subtract(const Duration(days: 90));
      // limitDateを0時0分0秒に正規化（日数計算の整合性のため）
      final limitDay = DateTime(limitDate.year, limitDate.month, limitDate.day);
      
      if (limitDay.isAfter(startDate)) {
        effectiveStartDate = limitDay;
      }
    }

    final diff = now.difference(effectiveStartDate).inDays + 1;
    final daysDiff = diff < 1 ? 1 : diff;

    // 1日平均本数 (1箱20本換算)
    final avgCigarettes = (totalPacks / daysDiff) * 20;

    // グラフデータの生成
    List<BarChartGroupData> barGroups = [];
    double maxValue = 0;

    if (_period == Period.week) {
      for (int i = 0; i < 7; i++) {
        final d = startDate.add(Duration(days: i));
        final sum = filteredLogs.where((l) {
          final date = DateTime.fromMillisecondsSinceEpoch(l.timestamp);
          return date.year == d.year && date.month == d.month && date.day == d.day;
        }).fold(0, (prev, curr) => prev + curr.priceAtPurchase);
        
        if (sum > maxValue) maxValue = sum.toDouble();

        barGroups.add(
          _makeBarData(i, sum.toDouble(), d.day == now.day),
        );
      }
    } else if (_period == Period.month) {
       final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
       for (int i = 1; i <= daysInMonth; i++) {
         final sum = filteredLogs.where((l) {
           final date = DateTime.fromMillisecondsSinceEpoch(l.timestamp);
           return date.day == i;
         }).fold(0, (prev, curr) => prev + curr.priceAtPurchase);

         if (sum > maxValue) maxValue = sum.toDouble();
         
         barGroups.add(
           _makeBarData(i - 1, sum.toDouble(), i == now.day),
         );
       }
    } else {
      // Year
      for (int i = 1; i <= 12; i++) {
        final sum = filteredLogs.where((l) {
          final date = DateTime.fromMillisecondsSinceEpoch(l.timestamp);
          return date.month == i;
        }).fold(0, (prev, curr) => prev + curr.priceAtPurchase);

        if (sum > maxValue) maxValue = sum.toDouble();

        barGroups.add(
          _makeBarData(i - 1, sum.toDouble(), i == now.month),
        );
      }
    }

    if (maxValue < 1000) maxValue = 1000;

    // --- UI構築 ---
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
          children: [
            // タイトル
            const Text(
              'レポート',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              '期間ごとの喫煙状況を分析',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
            const SizedBox(height: 24),

            // 期間切り替え
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _buildPeriodTab(Period.week, '週'),
                  _buildPeriodTab(Period.month, '月'),
                  _buildPeriodTab(Period.year, '年'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // サマリーカード
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    context,
                    LucideIcons.wallet,
                    '合計金額',
                    '¥${NumberFormat("#,###").format(totalCost)}',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSummaryCard(
                    context,
                    LucideIcons.package,
                    '合計箱数',
                    '$totalPacks',
                    unit: '箱',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSummaryCard(
              context,
              LucideIcons.cigarette,
              '1日平均本数',
              avgCigarettes.toStringAsFixed(1),
              unit: '本',
              isFullWidth: true,
            ),
            const SizedBox(height: 24),

            // グラフ
            Container(
              height: 350,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.barChart3, size: 16, color: Colors.grey[500]),
                      const SizedBox(width: 8),
                      Text('推移グラフ', style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: BarChart(
                      BarChartData(
                        maxY: maxValue * 1.1,
                        titlesData: FlTitlesData(
                          show: true,
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (double value, TitleMeta meta) {
                                int index = value.toInt();
                                String text = '';
                                if (_period == Period.week) {
                                  final d = startDate.add(Duration(days: index));
                                  text = DateFormat('E', 'ja').format(d);
                                } else if (_period == Period.month) {
                                   // 間引き表示
                                   int day = index + 1;
                                   if (day == 1 || day % 5 == 0) {
                                     text = day.toString();
                                   }
                                } else {
                                  text = '${index + 1}月';
                                }
                                return SideTitleWidget(
                                  axisSide: meta.axisSide,
                                  child: Text(text, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                                );
                              },
                              reservedSize: 30,
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) {
                                if (value == 0) return const SizedBox.shrink();
                                if (value > maxValue) return const SizedBox.shrink();
                                return Text(
                                  '¥${value.toInt()}',
                                  style: const TextStyle(color: Colors.grey, fontSize: 10),
                                  textAlign: TextAlign.right,
                                );
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.withOpacity(0.1),
                            strokeWidth: 1,
                            dashArray: [5, 5],
                          ),
                        ),
                        barGroups: barGroups,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            tooltipBgColor: Colors.blueGrey,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                '¥${rod.toY.toInt()}',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _makeBarData(int x, double y, bool isToday) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: isToday ? const Color(0xFF13ec37) : (Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey[300]),
          width: _period == Period.month ? 6 : 12,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ],
    );
  }

  Widget _buildPeriodTab(Period p, String label) {
    final isSelected = _period == p;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _period = p),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).scaffoldBackgroundColor : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2)] : [],
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected 
                  ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF13ec37) : Colors.black) 
                  : Colors.grey,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, IconData icon, String label, String value, {String? unit, bool isFullWidth = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: isFullWidth ? CrossAxisAlignment.start : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isFullWidth ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: Colors.grey[400]),
                  const SizedBox(width: 8),
                  Text(label, style: TextStyle(color: Colors.grey[400], fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
              if (isFullWidth)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Theme.of(context).textTheme.bodyLarge?.color)),
                    if (unit != null) ...[
                      const SizedBox(width: 4),
                      Text(unit, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[400])),
                    ],
                  ],
                ),
            ],
          ),
          if (!isFullWidth) ...[
             const SizedBox(height: 8),
             Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Theme.of(context).textTheme.bodyLarge?.color)),
                  if (unit != null) ...[
                    const SizedBox(width: 4),
                    Text(unit, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[400])),
                  ],
                ],
              ),
          ],
        ],
      ),
    );
  }
}