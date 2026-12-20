class Candle {
  final int time;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final bool closed;

  const Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.closed,
  });

  bool get isBull => close >= open;

  factory Candle.fromJson(Map<String, dynamic> json) {
    return Candle(
      time: json['time'] as int,
      open: (json['open'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      close: (json['close'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
      closed: (json['closed'] as bool?) ?? true,
    );
  }
}
