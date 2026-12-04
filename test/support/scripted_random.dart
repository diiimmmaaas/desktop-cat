import 'dart:collection';
import 'dart:math';

class ScriptedRandom implements Random {
  ScriptedRandom({Iterable<double> doubles = const [], Iterable<bool> bools = const [], this.fallback = 0.5})
    : _doubles = Queue.of(doubles),
      _bools = Queue.of(bools);

  final Queue<double> _doubles;
  final Queue<bool> _bools;
  final double fallback;

  void queueDoubles(Iterable<double> values) => _doubles.addAll(values);

  @override
  double nextDouble() => _doubles.isEmpty ? fallback : _doubles.removeFirst();

  @override
  bool nextBool() => _bools.isEmpty ? false : _bools.removeFirst();

  @override
  int nextInt(int max) => (nextDouble() * max).floor().clamp(0, max - 1);
}
