import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api.dart'; // TokenExpiredException viene de aquí
import '../widgets/transaction_card.dart';
import 'profile_screen.dart';
import 'transaction_form_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> txs = [];
  List<dynamic> cats = [];
  bool loading = true;
  
  // Variables para el filtro de fecha
  DateTime selectedDate = DateTime.now();
  List<dynamic> filteredTxs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final c = await Api.getCategories();
      final t = await Api.getTransactions();
      if (!mounted) return;
      setState(() {
        cats = c;
        txs = t;
        loading = false;
      });
      _filterTransactions();
    } on TokenExpiredException {
      // TokenExpiredException ahora viene únicamente de api.dart
      if (mounted) {
        await Api.handleTokenExpired(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        
        // Verificar si es error de token expirado por string también
        if (e.toString().contains('401') || 
            e.toString().contains('Unauthorized') || 
            e.toString().contains('Token has expired') || 
            e.toString().contains('Signature has expired')) {
          await Api.handleTokenExpired(context);
          return;
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _filterTransactions() {
    filteredTxs = txs.where((tx) {
      // Asumiendo que las transacciones tienen un campo 'date' o 'created_at'
      // Ajusta el nombre del campo según tu API
      final dateString = tx['date'] ?? tx['created_at'] ?? '';
      if (dateString.isEmpty) return false;
      
      try {
        final txDate = DateTime.parse(dateString);
        return txDate.year == selectedDate.year && 
               txDate.month == selectedDate.month;
      } catch (e) {
        return false;
      }
    }).toList();
  }

  double get balance {
    double inc = 0, exp = 0;
    for (final t in filteredTxs) {
      if (t['type'] == 'income' || t['type'] == 'payroll' || t['type'] == 'other') {
        inc += (t['amount'] as num).toDouble();
      } else {
        exp += (t['amount'] as num).toDouble();
      }
    }
    return inc - exp;
  }

  Map<int, double> get expenseByCategory {
    final map = <int, double>{};
    for (final t in filteredTxs) {
      if (t['type'] == 'expense') {
        final cid = t['category_id'] as int;
        map[cid] = (map[cid] ?? 0) + (t['amount'] as num).toDouble();
      }
    }
    return map;
  }

  List<PieChartSectionData> get pieSections {
    final byCat = expenseByCategory;
    final total = byCat.values.fold<double>(0, (a, b) => a + b);
    if (total == 0) {
      return [PieChartSectionData(
        value: 1,
        title: 'Sin datos',
        color: Colors.grey[300]!,
        radius: 50,
      )];
    }

    final colors = [
      Colors.blue, Colors.red, Colors.green, Colors.orange,
      Colors.purple, Colors.teal, Colors.pink, Colors.indigo,
      Colors.amber, Colors.cyan,
    ];

    return byCat.entries.toList().asMap().entries.map((entry) {
      final index = entry.key;
      final catEntry = entry.value;
      final cat = cats.firstWhere(
        (c) => c['id'] == catEntry.key,
        orElse: () => {'name': 'Cat ${catEntry.key}', 'color': null},
      );
      final pct = ((catEntry.value / total) * 100).toStringAsFixed(1);

      Color sectionColor;
      if (cat['color'] != null && cat['color'].toString().isNotEmpty) {
        try {
          final colorString = cat['color'].toString().replaceAll('#', '');
          sectionColor = Color(int.parse('FF$colorString', radix: 16));
        } catch (e) {
          sectionColor = colors[index % colors.length];
        }
      } else {
        sectionColor = colors[index % colors.length];
      }

      return PieChartSectionData(
        value: catEntry.value,
        title: '$pct%',
        color: sectionColor,
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        badgeWidget: _Badge(cat['name'].toString(), sectionColor),
        badgePositionPercentageOffset: 1.3,
      );
    }).toList();
  }

  Widget _Badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filtrar por mes',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDatePickerMode: DatePickerMode.year,
                        helpText: 'Seleccionar mes y año',
                        fieldLabelText: 'Fecha',
                      );
                      
                      if (picked != null) {
                        setState(() {
                          selectedDate = picked;
                        });
                        _filterTransactions();
                      }
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      '${_getMonthName(selectedDate.month)} ${selectedDate.year}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () {
                    setState(() {
                      selectedDate = selectedDate.subtract(const Duration(days: 30));
                    });
                    _filterTransactions();
                  },
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Mes anterior',
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      selectedDate = selectedDate.add(const Duration(days: 30));
                    });
                    _filterTransactions();
                  },
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Mes siguiente',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Transacciones: ${filteredTxs.length}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gasto360 – Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            tooltip: 'Mi Perfil',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TransactionFormScreen()),
          );
          if (created == true) {
            await _load();
          }
        },
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Selector de fecha
            _buildDateSelector(),
            const SizedBox(height: 16),

            // Balance Card
            Card(
              child: ListTile(
                title: const Text('Balance del mes'),
                subtitle: Text('${_getMonthName(selectedDate.month)} ${selectedDate.year}'),
                trailing: Text(
                  '\$${balance.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 20, 
                    fontWeight: FontWeight.bold,
                    color: balance >= 0 ? Colors.green : Colors.red,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Pie Chart
            Card(
              child: SizedBox(
                height: 220,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: PieChart(PieChartData(sections: pieSections)),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Transacciones de ${_getMonthName(selectedDate.month)} ${selectedDate.year}', 
              style: Theme.of(context).textTheme.titleMedium
            ),
            const SizedBox(height: 8),
            
            // Transacciones filtradas
            if (filteredTxs.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.receipt_long, size: 48, color: Colors.grey),
                        const SizedBox(height: 8),
                        Text(
                          'No hay transacciones en ${_getMonthName(selectedDate.month)} ${selectedDate.year}',
                          style: const TextStyle(color: Colors.grey, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...filteredTxs.take(10).map((t) => TransactionCard(tx: t, onChanged: () {
                _load();
              })),
          ],
        ),
      ),
    );
  }
}