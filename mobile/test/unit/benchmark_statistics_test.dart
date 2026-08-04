import 'package:flutter_test/flutter_test.dart';
import 'package:street/features/routing/engine/benchmark/benchmark_statistics.dart';

void main() {
  test('median handles odd and even sample counts without mutating input', () {
    final odd = [9, 1, 5];
    final even = [9, 1, 5, 7];

    expect(BenchmarkStatistics.medianMicroseconds(odd), 5);
    expect(BenchmarkStatistics.medianMicroseconds(even), 6);
    expect(odd, [9, 1, 5]);
    expect(even, [9, 1, 5, 7]);
  });

  test('p95 uses nearest-rank percentile', () {
    expect(BenchmarkStatistics.p95Microseconds([10, 20, 30, 40, 50]), 50);
  });
}
