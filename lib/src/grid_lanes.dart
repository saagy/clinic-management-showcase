/// Side-by-side lanes for blocks that share time in one day-grid column,
/// so no booking hides another. Pure Dart.
library;

import 'minute_span.dart';

/// A block's lane, counted from the left, of [count] lanes beside it.
class GridLane {
  const GridLane(this.index, this.count);
  final int index;
  final int count;
}

/// The lane of each span in [spans] (same order). Spans that overlap, or
/// are linked through ones that do, share a lane count; each takes the
/// first lane free at its start.
List<GridLane> gridLanes(List<MinuteSpan> spans) {
  final List<int> order = List<int>.generate(spans.length, (i) => i)
    ..sort((a, b) {
      final int byStart = spans[a].start.compareTo(spans[b].start);
      return byStart != 0 ? byStart : spans[b].end.compareTo(spans[a].end);
    });
  final List<GridLane> lanes = List<GridLane>.filled(spans.length, const GridLane(0, 1));
  int i = 0;
  while (i < order.length) {
    // One group: spans linked by overlaps.
    int end = spans[order[i]].end;
    int j = i + 1;
    while (j < order.length && spans[order[j]].start < end) {
      if (spans[order[j]].end > end) end = spans[order[j]].end;
      j++;
    }
    final List<int> laneEnds = [];
    final List<int> laneOf = [];
    for (int k = i; k < j; k++) {
      final MinuteSpan s = spans[order[k]];
      int lane = laneEnds.indexWhere((e) => e <= s.start);
      if (lane == -1) {
        lane = laneEnds.length;
        laneEnds.add(s.end);
      } else {
        laneEnds[lane] = s.end;
      }
      laneOf.add(lane);
    }
    for (int k = i; k < j; k++) {
      lanes[order[k]] = GridLane(laneOf[k - i], laneEnds.length);
    }
    i = j;
  }
  return lanes;
}
