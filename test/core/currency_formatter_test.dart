import 'package:flutter_test/flutter_test.dart';
import 'package:whatsmybudget/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats integer paise without floating-point errors', () {
      expect(CurrencyFormatter.formatPaise(5000), '₹50');
      expect(CurrencyFormatter.formatPaise(100000), '₹1,000');
      expect(CurrencyFormatter.formatPaise(125050), '₹1,250.50');
      expect(CurrencyFormatter.formatPaise(25005), '₹250.05');
      expect(CurrencyFormatter.formatPaise(-5000), '-₹50');
    });

    test('parses major currency strings into exact integer paise', () {
      expect(CurrencyFormatter.parseMajorToPaise('50'), 5000);
      expect(CurrencyFormatter.parseMajorToPaise('1,250.50'), 125050);
      expect(CurrencyFormatter.parseMajorToPaise('19.99'), 1999);
      expect(CurrencyFormatter.parseMajorToPaise('12.5'), 1250);
      expect(CurrencyFormatter.parseMajorToPaise('0'), isNull);
      expect(CurrencyFormatter.parseMajorToPaise('0', allowZero: true), 0);
      expect(CurrencyFormatter.parseMajorToPaise('-10'), isNull);
      expect(CurrencyFormatter.parseMajorToPaise('abc'), isNull);
      expect(CurrencyFormatter.parseMajorToPaise('12.345'), isNull);
    });

    test('formats compact amounts for chart labels', () {
      expect(CurrencyFormatter.formatCompactPaise(50000), '₹500');
      expect(CurrencyFormatter.formatCompactPaise(150000), '₹1.5k');
      expect(CurrencyFormatter.formatCompactPaise(15000000), '₹1.5L');
    });
  });
}
