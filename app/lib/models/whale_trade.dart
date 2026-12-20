class WhaleTrade {
  final String symbol;
  final String side;
  final double price;
  final double qty;
  final double usdValue;
  final int time;

  const WhaleTrade({
    required this.symbol,
    required this.side,
    required this.price,
    required this.qty,
    required this.usdValue,
    required this.time,
  });

  bool get isBuy => side == 'BUY';

  String get displayPair =>
      symbol.endsWith('USDT') ? '${symbol.substring(0, symbol.length - 4)}/USDT' : symbol;

  factory WhaleTrade.fromJson(Map<String, dynamic> json) {
    return WhaleTrade(
      symbol: json['symbol'] as String,
      side: json['side'] as String,
      price: (json['price'] as num).toDouble(),
      qty: (json['qty'] as num).toDouble(),
      usdValue: (json['usdValue'] as num).toDouble(),
      time: json['time'] as int,
    );
  }
}
