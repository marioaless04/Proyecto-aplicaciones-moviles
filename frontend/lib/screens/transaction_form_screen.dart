import 'package:flutter/material.dart';
import '../services/api.dart';

// Eliminar esta definición duplicada - debe estar solo en api.dart
// class TokenExpiredException implements Exception {
//   final String message = 'Token has expired';
// }

class TransactionFormScreen extends StatefulWidget {
  final Map<String, dynamic>? transaction; // Parámetro opcional para edición

  const TransactionFormScreen({super.key, this.transaction});

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final amountCtrl = TextEditingController();
  final dateCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  String type = 'expense';
  int? categoryId;
  List<dynamic> cats = [];
  bool saving = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    // Si hay una transacción para editar, cargar sus datos
    if (widget.transaction != null) {
      _loadTransactionData();
    } else {
      // Si es nueva, usar fecha actual
      dateCtrl.text = DateTime.now().toIso8601String().substring(0, 10);
    }

    _initCategories();
  }

  void _loadTransactionData() {
    final tx = widget.transaction;
    if (tx == null) return;
    
    amountCtrl.text = tx['amount']?.toString() ?? '0';
    dateCtrl.text = tx['date']?.toString() ?? DateTime.now().toIso8601String().substring(0, 10);
    descCtrl.text = tx['description']?.toString() ?? '';

    // Mapear tipos antiguos al nuevo sistema
    String txType = tx['type']?.toString() ?? 'expense';
    if (txType == 'payroll' || txType == 'other') {
      type = 'income'; // Nómina y Otros ahora son ingresos
    } else {
      type = txType;
    }

    categoryId = tx['category_id'] as int?;
  }

  List<dynamic> _getFilteredCategories() {
    if (type == 'income') {
      return cats.where((c) =>
        c['name'].toString().toLowerCase() == 'nómina' ||
        c['name'].toString().toLowerCase() == 'nomina' ||
        c['name'].toString().toLowerCase() == 'otros' ||
        c['name'].toString().toLowerCase() == 'other'
      ).toList();
    } else {
      return cats.where((c) =>
        c['name'].toString().toLowerCase() != 'nómina' &&
        c['name'].toString().toLowerCase() != 'nomina'
      ).toList();
    }
  }

  void _validateCategoryForType() {
    if (categoryId != null) {
      final filteredCats = _getFilteredCategories();
      final categoryExists = filteredCats.any((c) => c['id'] == categoryId);

      if (!categoryExists) {
        categoryId = filteredCats.isNotEmpty ? (filteredCats.first['id'] as int?) : null;
      }
    }
  }

  Future<void> _initCategories() async {
    setState(() => _isLoading = true);
    try {
      final categories = await Api.getCategories();
      if (!mounted) return;
      setState(() {
        cats = categories;
        _validateCategoryForType();

        if (categoryId == null) {
          final filteredCats = _getFilteredCategories();
          if (filteredCats.isNotEmpty) {
            categoryId = filteredCats.first['id'] as int?;
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      
      // Verificar si es error de token expirado
      if (e is TokenExpiredException || 
          e.toString().contains('401') || 
          e.toString().contains('Unauthorized') || 
          e.toString().contains('Token has expired') || 
          e.toString().contains('Signature has expired')) {
        // Manejar token expirado
        _handleTokenExpired();
        return;
      }
      
      // Otros errores
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar categorías: $e')),
      );
    }
  }

  void _handleTokenExpired() {
    // Navegar al login sin await para evitar problemas de contexto
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/login',
          (Route<dynamic> route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sesión expirada. Por favor, inicia sesión nuevamente.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    });
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(dateCtrl.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        dateCtrl.text = picked.toIso8601String().substring(0, 10);
      });
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || categoryId == null) {
      if (categoryId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Por favor selecciona una categoría')),
        );
      }
      return;
    }

    setState(() => saving = true);

    final transactionData = {
      'amount': double.tryParse(amountCtrl.text) ?? 0,
      'date': dateCtrl.text,
      'type': type,
      'description': descCtrl.text.isEmpty ? null : descCtrl.text,
      'category_id': categoryId,
    };

    bool success = false;

    try {
      if (widget.transaction != null) {
        final txId = widget.transaction?['id'] as int?;
        if (txId != null) {
          success = await Api.updateTransaction(txId, transactionData);
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Transacción actualizada exitosamente')),
            );
          }
        }
      } else {
        success = await Api.createTransaction(transactionData);
        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transacción creada exitosamente')),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      
      // Verificar si es error de token expirado
      if (e is TokenExpiredException || 
          e.toString().contains('401') || 
          e.toString().contains('Unauthorized') || 
          e.toString().contains('Token has expired') || 
          e.toString().contains('Signature has expired')) {
        _handleTokenExpired();
        return;
      }
      
      // Otros errores
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }

    if (mounted) {
      setState(() => saving = false);

      if (success) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar la transacción')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.transaction != null ? 'Editar transacción' : 'Nueva transacción'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final filteredCategories = _getFilteredCategories();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction != null ? 'Editar transacción' : 'Nueva transacción'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Monto
              TextFormField(
                controller: amountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'El monto es requerido';
                  final amount = double.tryParse(v);
                  if (amount == null || amount <= 0) return 'Ingresa un monto válido mayor a 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Fecha
              TextFormField(
                controller: dateCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fecha',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                readOnly: true,
                onTap: _selectDate,
                validator: (v) => (v == null || v.isEmpty) ? 'La fecha es requerida' : null,
              ),
              const SizedBox(height: 16),

              // Tipo
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'income', child: Text('💰 Ingreso')),
                  DropdownMenuItem(value: 'expense', child: Text('💸 Gasto')),
                ],
                onChanged: (v) => setState(() {
                  type = v ?? 'expense';
                  _validateCategoryForType();
                }),
              ),
              const SizedBox(height: 16),

              // Categoría - SECCIÓN ARREGLADA
              DropdownButtonFormField<int>(
                value: categoryId,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                items: filteredCategories.map<DropdownMenuItem<int>>((c) {
                  return DropdownMenuItem(
                    value: c['id'] as int?,
                    child: IntrinsicWidth(
                      child: Row(
                        mainAxisSize: MainAxisSize.min, // Cambio clave aquí
                        children: [
                          if (c['color'] != null && c['color'].toString().isNotEmpty)
                            Container(
                              width: 16,
                              height: 16,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: _getColorFromString(c['color']?.toString()),
                                shape: BoxShape.circle,
                              ),
                            )
                          else
                            const SizedBox(width: 24),
                          Flexible( // Cambiar de Expanded a Flexible
                            child: Text(
                              c['name']?.toString() ?? 'Sin nombre',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (v) => setState(() => categoryId = v),
                validator: (v) => v == null ? 'Selecciona una categoría' : null,
              ),
              const SizedBox(height: 16),

              // Descripción
              TextFormField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                  border: OutlineInputBorder(),
                  hintText: 'Añade una descripción...',
                ),
                maxLines: 3,
                maxLength: 200,
              ),
              const SizedBox(height: 24),

              // Botón guardar
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        widget.transaction != null ? 'Actualizar Transacción' : 'Guardar Transacción',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                ),
              ),

              // Información adicional
              if (filteredCategories.isEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, color: Colors.orange.shade600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No hay categorías disponibles para el tipo seleccionado.',
                          style: TextStyle(color: Colors.orange.shade700),
                        ),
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

  Color? _getColorFromString(String? colorString) {
    if (colorString == null || colorString.isEmpty) return null;
    
    try {
      final cleanColor = colorString.replaceAll('#', '');
      return Color(int.parse('FF$cleanColor', radix: 16));
    } catch (e) {
      return null;
    }
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    dateCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }
}