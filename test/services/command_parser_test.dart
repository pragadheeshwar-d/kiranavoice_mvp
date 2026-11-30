import 'package:flutter_test/flutter_test.dart';
import 'package:kiranavoice/services/command_parser.dart';

void main() {
  group('CommandParser', () {
    final parser = CommandParser();

    test('parses Tanglish udhaar command', () {
      final result = parser.parse('Ramesh ku 240 rooba udhaar add pannu');
      expect(result.kind, CommandKind.addCredit);
      expect(result.amount, 240);
      expect(result.entityName, 'ramesh');
    });

    test('parses balance command', () {
      final result = parser.parse('Ramesh balance evlo');
      expect(result.kind, CommandKind.checkBalance);
      expect(result.entityName, 'ramesh');
    });

    test('parses restock command', () {
      final result = parser.parse('Tata salt restock add pannu');
      expect(result.kind, CommandKind.addRestock);
      expect(result.entityName, 'tata salt');
    });
  });
}
