class MarketCoin {
  final String symbol;
  final String baseAsset;
  final double price;
  final double changePct;
  final double volume;
  final double high;
  final double low;

  const MarketCoin({
    required this.symbol,
    required this.baseAsset,
    required this.price,
    required this.changePct,
    required this.volume,
    required this.high,
    required this.low,
  });

  factory MarketCoin.fromJson(Map<String, dynamic> json) {
    return MarketCoin(
      symbol: json['symbol'] as String,
      baseAsset: json['baseAsset'] as String,
      price: (json['price'] as num).toDouble(),
      changePct: (json['changePct'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
    );
  }
}
