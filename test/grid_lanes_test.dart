import 'package:clinic_showcase/clinic_showcase.dart';
import 'package:test/test.dart';

List<(int, int)> lanesOf(List<MinuteSpan> spans) => [
  for (final GridLane lane in gridLanes(spans)) (lane.index, lane.count),
];

void main() {
  test('overlapping blocks sit side by side; separate ones keep the full width', () {
    expect(lanesOf(const [MinuteSpan(900, 960), MinuteSpan(930, 960), MinuteSpan(1020, 1050)]), [
      (0, 2),
      (1, 2),
      (0, 1),
    ]);
  });

  test('a lane frees up once its block ends', () {
    expect(lanesOf(const [MinuteSpan(900, 990), MinuteSpan(900, 930), MinuteSpan(930, 960)]), [
      (0, 2),
      (1, 2),
      (1, 2),
    ]);
  });

  test('blocks that only touch do not share the width', () {
    expect(lanesOf(const [MinuteSpan(900, 930), MinuteSpan(930, 960)]), [(0, 1), (0, 1)]);
  });

  test('lanes follow the order given, whatever the start times', () {
    expect(lanesOf(const [MinuteSpan(930, 960), MinuteSpan(900, 960)]), [(1, 2), (0, 2)]);
  });

  test('an empty day has no lanes', () {
    expect(lanesOf(const []), isEmpty);
  });
}
