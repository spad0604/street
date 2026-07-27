abstract final class RouteLabFormatters {
  static String computationTime(int microseconds) {
    if (microseconds < 1000) {
      return '$microseconds µs';
    }
    final milliseconds = microseconds / 1000;
    if (milliseconds < 1000) {
      return '${milliseconds.toStringAsFixed(1)} ms';
    }
    return '${(milliseconds / 1000).toStringAsFixed(2)} s';
  }

  static String distance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  static String eta(double seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) {
      return '$minutes phút';
    }
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return '${hours}g ${remaining}p';
  }
}
