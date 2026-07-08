// ============================================================
// Category model (recyclable types)
// ============================================================
class SubCategory {
  final Category category;
  final String name;
  final String slug;
  final String description;
  final String? icon;
  final String unit;
  final num basePrice;
  final bool isActive;

  SubCategory({
    required this.category,
    required this.name,
    required this.slug,
    required this.description,
    this.icon,
    required this.unit,
    required this.basePrice,
    required this.isActive,
  });
  factory SubCategory.fromJson(Map<String, dynamic> j, Category cat) =>
      SubCategory(
        category: cat,
        name: (j['name'] ?? '').toString(),
        slug: (j['slug'] ?? '').toString(),
        icon: j['icon']?.toString(),
        unit: (j['unit'] ?? 'kg').toString(),
        basePrice: (j['base_price'] ?? 0) as num,
        isActive: (j['is_active'] ?? 1) == 1 || j['is_active'] == true,
        description: '',
      );

  Map<String, dynamic> toJson() => {
    'category': category.id,
    'name': name,
    'slug': slug,
    'icon': icon,
    'unit': unit,
    'base_price': basePrice,
    'is_active': isActive,
  };
}

class Category {
  final String id;
  final String name;
  final String slug;
  final String unit; // kg | piece
  final num basePrice;
  final int sortOrder;
  final bool isActive;
  final List<SubCategory> subcats = [];
  final String icon;

  Category({
    required this.id,
    required this.name,
    required this.slug,
    this.icon = " ",
    required this.unit,
    required this.basePrice,
    required this.sortOrder,
    required this.isActive,
  });

  factory Category.fromJson(
    Map<String, dynamic> j,
    List<Map<String, dynamic>> subj,
  ) {
    var cat = Category(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      slug: (j['slug'] ?? '').toString(),
      icon: j['icon']?.toString() ?? " ",
      unit: (j['unit'] ?? 'kg').toString(),
      basePrice: (j['base_price'] ?? 0) as num,
      sortOrder: (j['sort_order'] ?? 0) as int,
      isActive: (j['is_active'] ?? 1) == 1 || j['is_active'] == true,
    );
    subj.map((e) {
      if (e['category_id'] == cat.id) {
        cat.subcats.add(SubCategory.fromJson(e, cat));
      }
    });
    return cat;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slug': slug,
    'icon': icon,
    'unit': unit,
    'base_price': basePrice,
    'sort_order': sortOrder,
    'is_active': isActive,
    'subcats': subcats.map((s) => s.toJson()).toList(),
  };
}
