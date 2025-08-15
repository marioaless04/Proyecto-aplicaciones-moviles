class Tx {
  final int id;
  final double amount;
  final String date; // YYYY-MM-DD
  final String type; // income | expense
  final String? description;
  final int categoryId;
  final int userId;

  Tx({
    required this.id,
    required this.amount,
    required this.date,
    required this.type,
    this.description,
    required this.categoryId,
    required this.userId,
  });

  factory Tx.fromJson(Map<String, dynamic> j) => Tx(
        id: j['id'],
        amount: (j['amount'] as num).toDouble(),
        date: j['date'],
        type: j['type'],
        description: j['description'],
        categoryId: j['category_id'],
        userId: j['user_id'],
      );
}
