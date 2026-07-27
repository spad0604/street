abstract final class BenchmarkStatistics {
  static int medianMicroseconds(List<int> values) {
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) {
      return sorted[middle];
    }
    return ((sorted[middle - 1] + sorted[middle]) / 2).round();
  }

  static int p95Microseconds(List<int> values) {
    final sorted = [...values]..sort();
    final rank = (sorted.length * 0.95).ceil() - 1;
    return sorted[rank.clamp(0, sorted.length - 1)];
  }
}
