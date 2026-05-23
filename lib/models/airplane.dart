class Airplane {
  final int? id;
  final String model;
  final int passengerCapacity;
  final double maxFuel;
  double currentFuel;
  final double maxFlightRange;
  double totalKmFlown;
  final int manufacturerId;

  // Optionally populated when joined with manufacturer table
  String? manufacturerName;
  String? manufacturerCountry;

  Airplane({
    this.id,
    required this.model,
    required this.passengerCapacity,
    this.maxFuel = 10000,
    double? currentFuel,
    this.maxFlightRange = 5000.0,
    this.totalKmFlown = 0.0,
    required this.manufacturerId,
    this.manufacturerName,
    this.manufacturerCountry,
  }) : currentFuel = currentFuel ?? maxFuel;

  /// Deduct fuel proportionally and accumulate km flown.
  /// Mirrors the Java `Airplane.fly(double km)` logic.
  void fly(double km) {
    if (km < 0) {
      throw ArgumentError('Cannot fly negative kilometers.');
    }
    final needed = km * (maxFuel / maxFlightRange);
    if (currentFuel < needed) {
      throw ArgumentError(
        'Not enough fuel in $model. '
        'Need ${needed.toStringAsFixed(2)} but only have ${currentFuel.toStringAsFixed(2)}',
      );
    }
    currentFuel -= needed;
    totalKmFlown += km;
  }

  /// Add fuel, throwing if the amount exceeds remaining capacity.
  /// Mirrors the Java `Airplane.refuel(double amount)` logic.
  void refuel(double amount) {
    if (amount < 0) {
      throw ArgumentError('Cannot refuel negative amount.');
    }
    final remaining = maxFuel - currentFuel;
    if (amount > remaining) {
      throw ArgumentError(
        'Too much fuel! Tank can only hold '
        '${remaining.toStringAsFixed(1)} L more '
        '(capacity: ${maxFuel.toStringAsFixed(0)} L).',
      );
    }
    currentFuel += amount;
  }

  /// Fill the tank to maximum capacity.
  void refuelToFull() {
    currentFuel = maxFuel;
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'model': model,
      'passengerCapacity': passengerCapacity,
      'maxFuel': maxFuel,
      'currentFuel': currentFuel,
      'maxFlightRange': maxFlightRange,
      'totalKmFlown': totalKmFlown,
      'manufacturer_id': manufacturerId,
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory Airplane.fromMap(Map<String, dynamic> map) {
    return Airplane(
      id: map['id'] as int?,
      model: map['model'] as String,
      passengerCapacity: map['passengerCapacity'] as int,
      maxFuel: (map['maxFuel'] as num).toDouble(),
      currentFuel: (map['currentFuel'] as num).toDouble(),
      maxFlightRange: (map['maxFlightRange'] as num).toDouble(),
      totalKmFlown: (map['totalKmFlown'] as num).toDouble(),
      manufacturerId: map['manufacturer_id'] as int,
      manufacturerName: map['manufacturer_name'] as String?,
      manufacturerCountry: map['manufacturer_country'] as String?,
    );
  }

  Airplane copyWith({
    int? id,
    String? model,
    int? passengerCapacity,
    double? maxFuel,
    double? currentFuel,
    double? maxFlightRange,
    double? totalKmFlown,
    int? manufacturerId,
  }) {
    return Airplane(
      id: id ?? this.id,
      model: model ?? this.model,
      passengerCapacity: passengerCapacity ?? this.passengerCapacity,
      maxFuel: maxFuel ?? this.maxFuel,
      currentFuel: currentFuel ?? this.currentFuel,
      maxFlightRange: maxFlightRange ?? this.maxFlightRange,
      totalKmFlown: totalKmFlown ?? this.totalKmFlown,
      manufacturerId: manufacturerId ?? this.manufacturerId,
    );
  }
}
