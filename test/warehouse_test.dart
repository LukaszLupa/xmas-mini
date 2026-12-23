import 'package:flutter_test/flutter_test.dart';
import 'package:swiateczna_przygoda/art.dart';
import 'package:swiateczna_przygoda/warehouse.dart';

void run(BeltLine line, double seconds) {
  for (var t = 0.0; t < seconds; t += .05) {
    line.update(.05);
  }
}

void main() {
  test('a full zone holds ten and stops only its belt', () {
    final line = BeltLine(blue, first: 40), other = BeltLine(red, first: 150);
    expect(line.gifts, hasLength(1));
    run(line, 90);
    run(other, 20);
    expect(line.count, 10);
    expect(line.gifts.map((g) => g.slot).nonNulls.toSet(), hasLength(10));
    final moved = line.moved, others = other.moved;
    run(line, 20);
    run(other, 5);
    expect(line.moved, moved);
    expect(other.moved, greaterThan(others));
    final gift = line.gifts.firstWhere((g) => g.slot == 3);
    line.take(gift);
    expect(line.full, isTrue);
    line.deliver(gift);
    expect(line.count, 9);
    run(line, 20);
    expect(line.count, 10);
    expect(line.moved, greaterThan(moved));
  });

  test('the lamp warns from five gifts', () {
    final line = BeltLine(blue, first: 40);
    while (line.count < 5) {
      expect(line.warning, isFalse);
      line.update(.05);
    }
    expect(line.warning, isTrue);
    line.deliver(line.gifts.firstWhere((g) => g.slot != null));
    expect(line.warning, isFalse);
  });

  test('a gift taken from the belt goes to the zone when missed', () {
    final line = BeltLine(blue, first: 40);
    final gift = line.gifts.single;
    line.take(gift);
    expect(gift.slot, isNotNull);
    line.giveBack(gift);
    expect(gift.held, isFalse);
    expect(line.count, 1);
  });

  test('with a full zone it goes back to the belt', () {
    final line = BeltLine(blue, first: 40);
    run(line, 90);
    final gift = line.gifts.firstWhere((g) => g.slot == null);
    final at = gift.at;
    line.take(gift);
    line.giveBack(gift);
    expect((gift.slot, gift.at), (null, at));
    expect(line.count, 10);
  });
}
