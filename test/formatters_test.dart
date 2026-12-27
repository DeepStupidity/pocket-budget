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
      expect(
        MoneyFormatter.format(5000000000, AppCurrency.iqd),
        '5,000,000,000 IQD',
      );
      expect(
        MoneyFormatter.format(12345678900, AppCurrency.iqd),
        '12,345,678,900 IQD',
      );
    });

    test('formats USD from integer cents without floating-point rounding', () {
      expect(MoneyFormatter.format(0, AppCurrency.usd), r'$0.00');
      expect(MoneyFormatter.format(5, AppCurrency.usd), r'$0.05');
      expect(MoneyFormatter.format(1250, AppCurrency.usd), r'$12.50');
      expect(MoneyFormatter.format(123456, AppCurrency.usd), r'$1,234.56');
      expect(MoneyFormatter.format(-99, AppCurrency.usd), r'-$0.99');
      expect(MoneyFormatter.format(500000000, AppCurrency.usd), r'$5,000,000.00');
      expect(
        MoneyFormatter.format(1234567890, AppCurrency.usd),
        r'$12,345,678.90',
      );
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

  group('Per-expense cap, validation, and overflow handling', () {
    test('AppCurrency defines exact per-expense maximum minor units', () {
      expect(AppCurrency.iqd.maxExpenseMinor, 1000000000);
      expect(AppCurrency.usd.maxExpenseMinor, 100000000);
    });

    test('isWithinExpenseCap enforces (0, maxExpenseMinor] bounds', () {
      expect(MoneyFormatter.isWithinExpenseCap(0, AppCurrency.iqd), isFalse);
      expect(MoneyFormatter.isWithinExpenseCap(-1, AppCurrency.iqd), isFalse);
      expect(MoneyFormatter.isWithinExpenseCap(1, AppCurrency.iqd), isTrue);
      expect(
        MoneyFormatter.isWithinExpenseCap(1000000000, AppCurrency.iqd),
        isTrue,
      );
      expect(
        MoneyFormatter.isWithinExpenseCap(1000000001, AppCurrency.iqd),
        isFalse,
      );

      expect(MoneyFormatter.isWithinExpenseCap(0, AppCurrency.usd), isFalse);
      expect(MoneyFormatter.isWithinExpenseCap(-1, AppCurrency.usd), isFalse);
      expect(MoneyFormatter.isWithinExpenseCap(1, AppCurrency.usd), isTrue);
      expect(
        MoneyFormatter.isWithinExpenseCap(100000000, AppCurrency.usd),
        isTrue,
      );
      expect(
        MoneyFormatter.isWithinExpenseCap(100000001, AppCurrency.usd),
        isFalse,
      );
    });

    test('maxExpenseError formats exact user-facing cap messages', () {
      expect(
        MoneyFormatter.maxExpenseError(AppCurrency.iqd),
        'Maximum amount is 1,000,000,000 IQD',
      );
      expect(
        MoneyFormatter.maxExpenseError(AppCurrency.usd),
        r'Maximum amount is $1,000,000.00',
      );
    });

    test('validateExpenseInput and parseValidExpenseMinor enforce IQD cap boundaries', () {
      const validCases = <(String, int)>[
        ('1', 1),
        ('1000000000', 1000000000),
        ('1,000,000,000', 1000000000),
        ('1,000,000,000 IQD', 1000000000),
      ];
      for (final (input, expectedMinor) in validCases) {
        expect(
          MoneyFormatter.validateExpenseInput(input, AppCurrency.iqd),
          isNull,
          reason: 'Expected valid IQD input "$input"',
        );
        expect(
          MoneyFormatter.parseValidExpenseMinor(input, AppCurrency.iqd),
          expectedMinor,
        );
      }

      const overCapCases = <String>[
        '1000000001',
        '1,000,000,001',
        '1,000,000,001 IQD',
        '999999999999999999999',
      ];
      for (final input in overCapCases) {
        expect(
          MoneyFormatter.validateExpenseInput(input, AppCurrency.iqd),
          'Maximum amount is 1,000,000,000 IQD',
          reason: 'Expected max error for IQD input "$input"',
        );
        expect(
          MoneyFormatter.parseValidExpenseMinor(input, AppCurrency.iqd),
          isNull,
        );
      }
    });

    test('validateExpenseInput and parseValidExpenseMinor enforce USD cap boundaries', () {
      const validCases = <(String, int)>[
        ('0.01', 1),
        ('1000000', 100000000),
        ('1000000.00', 100000000),
        (r'$1,000,000.00', 100000000),
      ];
      for (final (input, expectedMinor) in validCases) {
        expect(
          MoneyFormatter.validateExpenseInput(input, AppCurrency.usd),
          isNull,
          reason: 'Expected valid USD input "$input"',
        );
        expect(
          MoneyFormatter.parseValidExpenseMinor(input, AppCurrency.usd),
          expectedMinor,
        );
      }

      const overCapCases = <String>[
        '1000000.01',
        r'$1,000,000.01',
        '92233720368547758.08',
        '99999999999999999.00',
        '999999999999999999999',
      ];
      for (final input in overCapCases) {
        expect(
          MoneyFormatter.validateExpenseInput(input, AppCurrency.usd),
          r'Maximum amount is $1,000,000.00',
          reason: 'Expected max error for USD input "$input"',
        );
        expect(
          MoneyFormatter.parseValidExpenseMinor(input, AppCurrency.usd),
          isNull,
        );
      }
    });

    test('validateExpenseInput rejects empty, zero, and malformed inputs', () {
      const invalidIqd = <String>[
        '',
        '   ',
        '0',
        '000000000000000000000',
        '-500',
        '10.5',
        'abc',
        'IQD',
      ];
      for (final input in invalidIqd) {
        expect(
          MoneyFormatter.validateExpenseInput(input, AppCurrency.iqd),
          MoneyFormatter.invalidExpenseError(AppCurrency.iqd),
          reason: 'Expected invalid IQD error for "$input"',
        );
        expect(
          MoneyFormatter.parseValidExpenseMinor(input, AppCurrency.iqd),
          isNull,
        );
      }

      const invalidUsd = <String>[
        '',
        '   ',
        '0',
        '0.00',
        '00000000000000000.00',
        '-1.00',
        '12.345',
        '.50',
        'abc',
        r'$',
      ];
      for (final input in invalidUsd) {
        expect(
          MoneyFormatter.validateExpenseInput(input, AppCurrency.usd),
          MoneyFormatter.invalidExpenseError(AppCurrency.usd),
          reason: 'Expected invalid USD error for "$input"',
        );
        expect(
          MoneyFormatter.parseValidExpenseMinor(input, AppCurrency.usd),
          isNull,
        );
      }
    });

    test('parseToMinor guards 64-bit overflow while preserving large valid values', () {
      expect(
        MoneyFormatter.parseToMinor('12,345,678,900', AppCurrency.iqd),
        12345678900,
      );
      expect(
        MoneyFormatter.parseToMinor(r'$12,345,678.90', AppCurrency.usd),
        1234567890,
      );
      expect(
        MoneyFormatter.parseToMinor('999999999999999999999', AppCurrency.iqd),
        isNull,
      );
      expect(
        MoneyFormatter.parseToMinor('99999999999999999.00', AppCurrency.usd),
        isNull,
      );
      expect(
        MoneyFormatter.parseToMinor('92233720368547758.08', AppCurrency.usd),
        isNull,
      );
      expect(
        MoneyFormatter.parseToMinor('999999999999999999999', AppCurrency.usd),
        isNull,
      );
    });
  });
}
