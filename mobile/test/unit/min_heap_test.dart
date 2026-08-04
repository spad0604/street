import 'package:flutter_test/flutter_test.dart';
import 'package:street/features/routing/engine/heap/heap_entry.dart';
import 'package:street/features/routing/engine/heap/min_heap.dart';

void main() {
  test('popMin returns entries in ascending priority order', () {
    final heap = MinHeap()
      ..push(const HeapEntry(nodeId: 1, priority: 4))
      ..push(const HeapEntry(nodeId: 2, priority: 1))
      ..push(const HeapEntry(nodeId: 3, priority: 3))
      ..push(const HeapEntry(nodeId: 4, priority: 1));

    expect(heap.popMin().priority, 1);
    expect(heap.popMin().priority, 1);
    expect(heap.popMin().priority, 3);
    expect(heap.popMin().priority, 4);
    expect(heap.isEmpty, isTrue);
  });
}
