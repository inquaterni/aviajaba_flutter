class Manufacturer {
  final int? id;
  final String name;
  final String country;

  Manufacturer({
    this.id,
    required this.name,
    required this.country,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'country': country,
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory Manufacturer.fromMap(Map<String, dynamic> map) {
    return Manufacturer(
      id: map['id'] as int?,
      name: map['name'] as String,
      country: map['country'] as String,
    );
  }

  @override
  String toString() =>
      'Manufacturer{id: $id, name: $name, country: $country}';
}
