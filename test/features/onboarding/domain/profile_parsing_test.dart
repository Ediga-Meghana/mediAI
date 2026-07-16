import 'package:flutter_test/flutter_test.dart';
import 'package:mediai/core/utils/time_parser.dart';

void main() {
  group('TimeParser Testing', () {
    test('parse standard 12-hour AM format', () {
      expect(TimeParser.parseTime('07:00 AM'), '07:00');
      expect(TimeParser.parseTime('7:30 am'), '07:30');
      expect(TimeParser.parseTime('11:15 AM'), '11:15');
    });

    test('parse standard 12-hour PM format', () {
      expect(TimeParser.parseTime('12:00 PM'), '12:00');
      expect(TimeParser.parseTime('01:00 PM'), '13:00');
      expect(TimeParser.parseTime('9:45 pm'), '21:45');
      expect(TimeParser.parseTime('11:59 pm'), '23:59');
    });

    test('parse 12-hour AM midnight format', () {
      expect(TimeParser.parseTime('12:30 AM'), '00:30');
      expect(TimeParser.parseTime('12:00 am'), '00:00');
    });

    test('parse 24-hour military format', () {
      expect(TimeParser.parseTime('22:15'), '22:15');
      expect(TimeParser.parseTime('08:30'), '08:30');
      expect(TimeParser.parseTime('00:00'), '00:00');
    });

    test('parse single hour input', () {
      expect(TimeParser.parseTime('7'), '07:00');
      expect(TimeParser.parseTime('7 am'), '07:00');
      expect(TimeParser.parseTime('10 PM'), '22:00');
      expect(TimeParser.parseTime('22'), '22:00');
    });

    test('invalid time bounds', () {
      expect(TimeParser.parseTime('25:00'), null);
      expect(TimeParser.parseTime('12:60'), null);
      expect(TimeParser.parseTime('24:00'), null);
      expect(TimeParser.parseTime('-1:30'), null);
    });

    test('garbage text inputs', () {
      expect(TimeParser.parseTime('morning'), null);
      expect(TimeParser.parseTime('sometime in the evening'), null);
      expect(TimeParser.parseTime(''), null);
      expect(TimeParser.parseTime('   '), null);
    });
  });
}
