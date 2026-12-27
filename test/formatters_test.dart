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

  group('MoneyFormatter.formatDisplay & maskedPlaceholder', () {
    test('maskedPlaceholder uses four bullet characters', () {
      expect(MoneyFormatter.maskedPlaceholder, '••••');
    });

    test('formatDisplay returns formatted money when hideMoney is false', () {
      expect(
        MoneyFormatter.formatDisplay(25000, AppCurrency.iqd),
        '25,000 IQD',
      );
      expect(
        MoneyFormatter.formatDisplay(1250, AppCurrency.usd, hideMoney: false),
        r'$12.50',
      );
      expect(
        MoneyFormatter.formatDisplay(0, AppCurrency.usd, hideMoney: false),
        r'$0.00',
      );
    });

    test('formatDisplay returns maskedPlaceholder when hideMoney is true', () {
      expect(
        MoneyFormatter.formatDisplay(25000, AppCurrency.iqd, hideMoney: true),
        MoneyFormatter.maskedPlaceholder,
      );
      expect(
        MoneyFormatter.formatDisplay(1250, AppCurrency.usd, hideMoney: true),
        MoneyFormatter.maskedPlaceholder,
      );
      expect(
        MoneyFormatter.formatDisplay(0, AppCurrency.iqd, hideMoney: true),
        MoneyFormatter.maskedPlaceholder,
      );
      expect(
        MoneyFormatter.formatDisplay(-500, AppCurrency.usd, hideMoney: true),
        MoneyFormatter.maskedPlaceholder,
      );
    });
  });

  group('MoneyFormatter.parseToMinor additional edge cases', () {
    test('handles currency markers, whitespace, and trailing decimal edge cases', () {
      expect(MoneyFormatter.parseToMinor('  25,000 iqd ', AppCurrency.iqd), 25000);
      expect(MoneyFormatter.parseToMinor('IQD', AppCurrency.iqd), isNull);
      expect(MoneyFormatter.parseToMinor(r'$', AppCurrency.usd), isNull);
      expect(MoneyFormatter.parseToMinor('12.', AppCurrency.usd), 1200);
      expect(MoneyFormatter.parseToMinor('.50', AppCurrency.usd), isNull);
      expect(MoneyFormatter.parseToMinor('0.01', AppCurrency.usd), 1);
    });
  });

  group('DateFormatter', () {
    test('formats shortDate and monthYear consistently', () {
      final date = DateTime(2026, 4, 9);
      expect(DateFormatter.shortDate(date), 'Apr 9, 2026');
      expect(DateFormatter.monthYear(date), 'April 2026');
    });
  });
}
