import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_budget/models/app_settings.dart';
import 'package:pocket_budget/utils/formatters.dart';

void main() {
  group('MoneyFormatter.format', () {
    test('formats IQD as whole dinars with grouping', () {
      expect(MoneyFormatter.format(0, AppCurrency.iqd), '0 IQD');
      expect(MoneyFormatter.format(25000, AppCurrency.iqd), '25,000 IQD');
      expect(MoneyFormatter.format(1500000, AppCurrency.iqd), '1,500,000 IQD');
      expect(MoneyFormatter.format(-5000, AppCurrency.iqd), '-5,000 IQD');
    });

    test('formats USD from integer cents without floating-point rounding', () {
      expect(MoneyFormatter.format(0, AppCurrency.usd), r'$0.00');
      expect(MoneyFormatter.format(5, AppCurrency.usd), r'$0.05');
      expect(MoneyFormatter.format(1250, AppCurrency.usd), r'$12.50');
      expect(MoneyFormatter.format(123456, AppCurrency.usd), r'$1,234.56');
      expect(MoneyFormatter.format(-99, AppCurrency.usd), r'-$0.99');
    });
  });

  group('MoneyFormatter.parseToMinor', () {
    test('parses valid IQD whole-dinar strings', () {
      expect(MoneyFormatter.parseToMinor('25000', AppCurrency.iqd), 25000);
      expect(MoneyFormatter.parseToMinor('25,000', AppCurrency.iqd), 25000);
      expect(MoneyFormatter.parseToMinor('25,000 IQD', AppCurrency.iqd), 25000);
    });

    test('rejects decimals, zero, and invalid inputs for IQD', () {
      expect(MoneyFormatter.parseToMinor('10.5', AppCurrency.iqd), isNull);
      expect(MoneyFormatter.parseToMinor('0', AppCurrency.iqd), isNull);
      expect(MoneyFormatter.parseToMinor('-500', AppCurrency.iqd), isNull);
      expect(MoneyFormatter.parseToMinor('abc', AppCurrency.iqd), isNull);
      expect(MoneyFormatter.parseToMinor('', AppCurrency.iqd), isNull);
    });

    test('parses valid USD strings into integer cents', () {
      expect(MoneyFormatter.parseToMinor('12', AppCurrency.usd), 1200);
      expect(MoneyFormatter.parseToMinor('12.5', AppCurrency.usd), 1250);
      expect(MoneyFormatter.parseToMinor('12.50', AppCurrency.usd), 1250);
      expect(MoneyFormatter.parseToMinor(r'$1,234.05', AppCurrency.usd), 123405);
      expect(MoneyFormatter.parseToMinor('0.05', AppCurrency.usd), 5);
    });

    test('rejects invalid USD inputs', () {
      expect(MoneyFormatter.parseToMinor('12.345', AppCurrency.usd), isNull);
      expect(MoneyFormatter.parseToMinor('0', AppCurrency.usd), isNull);
      expect(MoneyFormatter.parseToMinor('0.00', AppCurrency.usd), isNull);
      expect(MoneyFormatter.parseToMinor('-10.00', AppCurrency.usd), isNull);
      expect(MoneyFormatter.parseToMinor('', AppCurrency.usd), isNull);
    });
  });

  group('MoneyFormatter.formatForInput', () {
    test('formats minor units back into editable strings', () {
      expect(MoneyFormatter.formatForInput(25000, AppCurrency.iqd), '25000');
      expect(MoneyFormatter.formatForInput(1250, AppCurrency.usd), '12.50');
      expect(MoneyFormatter.formatForInput(5, AppCurrency.usd), '0.05');
    });
  });
}
