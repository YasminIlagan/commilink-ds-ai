import 'package:commilink/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('accepts a normal address', () {
      expect(Validators.email('lea@demo.com'), isNull);
      expect(Validators.email('  josh.reyes@g.batstate-u.edu.ph  '), isNull);
    });

    test('rejects empty and malformed addresses', () {
      expect(Validators.email(null), 'Email is required');
      expect(Validators.email('   '), 'Email is required');
      expect(Validators.email('lea@demo'), 'Enter a valid email address');
      expect(Validators.email('lea demo@x.com'), 'Enter a valid email address');
    });
  });

  group('Validators.password', () {
    test('needs at least 6 characters', () {
      expect(Validators.password(''), 'Password is required');
      expect(Validators.password('12345'),
          'Password must be at least 6 characters');
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.fullName', () {
    test('needs a real name', () {
      expect(Validators.fullName(null), 'Full name is required');
      expect(Validators.fullName(' A '), 'Name is too short');
      expect(Validators.fullName('Lea Garcia'), isNull);
    });
  });
}
