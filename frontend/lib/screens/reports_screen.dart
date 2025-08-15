import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<dynamic> txs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await Api.getTransactions();
    setState(() { txs = t; loading = false; });
  }

  // Suma por mes (YYYY-MM)
  Map<String, double> get monthlyExpense {
    final map = <String, double>{};
    for (final t in txs) {
      if (t['type'] != 'expense') continue;
      final month = (t['date'] as String).substring(0,7);
      map[month] = (map[month] ?? 0) + (t['amount'] as num).toDouble();
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final entries = monthlyExpense.entries.toList()..sort((a,b)=>a.key.compareTo(b.key));
    final bars = entries.asMap().entries.map((e) {
      final i = e.key;
      final v = e.value.value;
      return BarChartGroupData(x: i, barRods: [BarChartRodData(toY: v)]);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: SizedBox(
            height: 260,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: BarChart(BarChartData(
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= entries.length) return const SizedBox();
                      return Text(entries[idx].key.substring(5)); // MM
                    },
                  )),
                ),
                barGroups: bars,
              )),
            ),
          ),
        ),
      ),
    );
  }
}
