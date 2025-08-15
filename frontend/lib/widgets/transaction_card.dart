import 'package:flutter/material.dart';
import '../services/api.dart';
import '../screens/transaction_form_screen.dart';

class TransactionCard extends StatelessWidget {
  final Map<String, dynamic> tx;
  final VoidCallback? onChanged; // Callback cuando se actualiza/elimina

  const TransactionCard({
    super.key,
    required this.tx,
    this.onChanged,
  });

  String get typeLabel {
    switch (tx['type']) {
      case 'income':
      case 'payroll': // Mapear nómina a ingreso
      case 'other':   // Mapear otros a ingreso (si era tipo, ahora es categoría)
        return 'Ingreso';
      case 'expense':
        return 'Gasto';
      default:
        return tx['type'].toString();
    }
  }

  Color get typeColor {
    switch (tx['type']) {
      case 'income':
      case 'payroll':
      case 'other':
        return Colors.green;
      case 'expense':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon() {
    switch (tx['type']) {
      case 'income':
      case 'payroll':
      case 'other':
        return Icons.arrow_upward;
      case 'expense':
        return Icons.arrow_downward;
      default:
        return Icons.help;
    }
  }

  Future<void> _editTransaction(BuildContext context) async {
    // CORRECCIÓN: Pasar la transacción como parámetro nombrado
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(transaction: tx), // ✅ Ahora coincide con el constructor
      ),
    );
    if (updated == true && onChanged != null) {
      onChanged!();
    }
  }

  Future<void> _deleteTransaction(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar transacción'),
        content: const Text('¿Estás seguro de que quieres eliminar esta transacción?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final success = await Api.deleteTransaction(tx['id']);
        if (success) {
          if (onChanged != null) onChanged!();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transacción eliminada')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error al eliminar')),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasDescription = tx['description'] != null && tx['description'].toString().isNotEmpty;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: typeColor.withOpacity(0.2),
          child: Icon(_getTypeIcon(), color: typeColor),
        ),
        title: Text('\$${tx['amount'].toString()}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(typeLabel),
            if (hasDescription)
              Text(tx['description'], style: const TextStyle(fontSize: 12)),
            Text(tx['date'], style: const TextStyle(fontSize: 12)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              onPressed: () => _editTransaction(context),
              tooltip: 'Editar',
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
              onPressed: () => _deleteTransaction(context),
              tooltip: 'Eliminar',
            ),
          ],
        ),
        isThreeLine: hasDescription,
      ),
    );
  }
}