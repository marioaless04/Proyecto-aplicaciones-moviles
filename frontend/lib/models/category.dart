class Category {
  final int id;
  final String name;
  final String? color;
  final String? icon;

  Category({required this.id, required this.name, this.color, this.icon});

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'],
        name: j['name'],
        color: j['color'],
        icon: j['icon'],
      );
}
