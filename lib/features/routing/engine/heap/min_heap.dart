import 'heap_entry.dart';

final class MinHeap {
  final List<HeapEntry> _items = <HeapEntry>[];

  bool get isEmpty => _items.isEmpty;
  double get minPriority => _items.first.priority;

  void clear() => _items.clear();

  void push(HeapEntry entry) {
    _items.add(entry);
    _bubbleUp(_items.length - 1);
  }

  HeapEntry popMin() {
    if (_items.isEmpty) {
      throw StateError('Cannot pop from an empty heap.');
    }
    final result = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      _bubbleDown(0);
    }
    return result;
  }

  void _bubbleUp(int index) {
    var child = index;
    while (child > 0) {
      final parent = (child - 1) >> 1;
      if (_items[parent].priority <= _items[child].priority) {
        break;
      }
      _swap(parent, child);
      child = parent;
    }
  }

  void _bubbleDown(int index) {
    var parent = index;
    while (true) {
      final left = parent * 2 + 1;
      final right = left + 1;
      var smallest = parent;
      if (left < _items.length &&
          _items[left].priority < _items[smallest].priority) {
        smallest = left;
      }
      if (right < _items.length &&
          _items[right].priority < _items[smallest].priority) {
        smallest = right;
      }
      if (smallest == parent) {
        break;
      }
      _swap(parent, smallest);
      parent = smallest;
    }
  }

  void _swap(int a, int b) {
    final temp = _items[a];
    _items[a] = _items[b];
    _items[b] = temp;
  }
}
