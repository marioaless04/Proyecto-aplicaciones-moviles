import 'package:flutter/material.dart';
import '../services/api.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<dynamic> cats = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => loading = true);

    try {
      final categories = await Api.getCategories();
      if (!mounted) return;
      setState(() {
        cats = categories;
        loading = false;
      });
    } on TokenExpiredException {
      if (mounted) {
        await Api.handleTokenExpired(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar categorías: $e')),
        );
      }
    }
  }

  Color? _getColorFromString(String? colorString) {
    if (colorString == null || colorString.isEmpty) return null;
    
    try {
      final cleanColor = colorString.replaceAll('#', '');
      return Color(int.parse('FF$cleanColor', radix: 16));
    } catch (e) {
      return null;
    }
  }

  Widget _buildColorIndicator(String? colorString) {
    final color = _getColorFromString(colorString);
    
    if (color == null) {
      return const Icon(Icons.label_outline, color: Colors.grey);
    }
    
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Categorías')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Categorías')),
      body: RefreshIndicator(
        onRefresh: _loadCategories,
        child: cats.isEmpty 
          ? ListView(
              children: const [
                SizedBox(height: 100),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.label_outline, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No hay categorías disponibles',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: cats.length,
              itemBuilder: (context, index) {
                final category = cats[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: _buildColorIndicator(category['color']),
                    title: Text(
                      category['name'] ?? 'Sin nombre',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      category['color'] != null && category['color'].toString().isNotEmpty
                        ? 'Color: ${category['color']}'
                        : 'Sin color asignado',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () {
                      // Aquí podrías agregar navegación a una pantalla de detalle/edición
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Categoría: ${category['name']}'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      ),
    );
  }
}