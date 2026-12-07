import 'package:flutter/material.dart';

/// Maps persisted icon identifiers to Material icons across all platforms.
class IconMapper {
  const IconMapper._();

  static const Map<String, IconData> _icons = <String, IconData>{
    'restaurant': Icons.restaurant_rounded,
    'local_grocery_store': Icons.local_grocery_store_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'movie': Icons.movie_rounded,
    'medical_services': Icons.medical_services_rounded,
    'school': Icons.school_rounded,
    'flight': Icons.flight_rounded,
    'category': Icons.category_rounded,
    'home': Icons.home_rounded,
    'bolt': Icons.bolt_rounded,
    'wifi': Icons.wifi_rounded,
    'phone_android': Icons.phone_android_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'pets': Icons.pets_rounded,
    'coffee': Icons.coffee_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'shield': Icons.shield_rounded,
    'savings': Icons.savings_rounded,
  };

  static List<String> get availableKeys => _icons.keys.toList(growable: false);

  static IconData fromKey(String key) {
    return _icons[key] ?? Icons.category_rounded;
  }
}
