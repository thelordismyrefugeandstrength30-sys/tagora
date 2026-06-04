import 'package:flutter_test/flutter_test.dart';
import 'package:tagora/services/phone_normalizer.dart';

void main() {
  group('PhoneNormalizer Tests', () {
    test('should return empty string if input is empty', () {
      expect(PhoneNormalizer.normalize('', '+234'), '');
      expect(PhoneNormalizer.normalize('   ', '+234'), '');
    });

    test('should format local Nigerian numbers with country code', () {
      expect(PhoneNormalizer.normalize('08031234567', '+234'), '+2348031234567');
      expect(PhoneNormalizer.normalize('09099887766', '+234'), '+2349099887766');
    });

    test('should format local Nigerian numbers containing spaces/special characters', () {
      expect(PhoneNormalizer.normalize('0803-123-4567', '+234'), '+2348031234567');
      expect(PhoneNormalizer.normalize('0803 123 4567', '+234'), '+2348031234567');
      expect(PhoneNormalizer.normalize('(0803) 123 4567', '+234'), '+2348031234567');
    });

    test('should preserve international numbers already containing plus prefix', () {
      expect(PhoneNormalizer.normalize('+2348031234567', '+234'), '+2348031234567');
      expect(PhoneNormalizer.normalize('+14155552671', '+234'), '+14155552671');
      expect(PhoneNormalizer.normalize('+447911123456', '+234'), '+447911123456');
    });

    test('should correctly handle numbers that already contain prefix without plus', () {
      expect(PhoneNormalizer.normalize('2348031234567', '+234'), '+2348031234567');
      expect(PhoneNormalizer.normalize('14155552671', '+1'), '+14155552671');
    });

    test('should prefix raw local numbers without leading zero or plus', () {
      expect(PhoneNormalizer.normalize('8031234567', '+234'), '+2348031234567');
      expect(PhoneNormalizer.normalize('4155552671', '+1'), '+14155552671');
    });

    test('should normalise and preserve non-plus defaultPrefix properly', () {
      expect(PhoneNormalizer.normalize('8031234567', '234'), '+2348031234567');
    });
  });
}
