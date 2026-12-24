/// A minute range [start, end) within the clinic day.
class MinuteSpan {
  const MinuteSpan(this.start, this.end);
  final int start;
  final int end;

  bool overlaps(MinuteSpan other) => start < other.end && other.start < end;
  bool contains(MinuteSpan other) => start <= other.start && other.end <= end;

  /// The part of this span inside [other]; empty (start == end) when they
  /// do not meet.
  MinuteSpan within(MinuteSpan other) {
    final int from = start > other.start ? start : other.start;
    final int to = end < other.end ? end : other.end;
    return MinuteSpan(from, to < from ? from : to);
  }

  bool get isEmpty => end <= start;

  @override
  bool operator ==(Object other) => other is MinuteSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
