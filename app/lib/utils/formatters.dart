import 'package:intl/intl.dart';

final _priceLarge = NumberFormat('#,##0.00');
final _usdWhole = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
final _timeFmt = DateFormat('HH:mm:ss');

String formatPrice(double price) {
  if (price >= 1000) {
    return _priceLarge.format(price);
  }
  if (price >= 1) {
    return price.toStringAsFixed(4);
  }
  if (price >= 0.01) {
    return price.toStringAsFixed(5);
  }
  return price.toStringAsFixed(6);
}

String formatVolume(double vol) {
  if (vol >= 1e9) return '\$${(vol / 1e9).toStringAsFixed(2)}B';
  if (vol >= 1e6) return '\$${(vol / 1e6).toStringAsFixed(2)}M';
  if (vol >= 1e3) return '\$${(vol / 1e3).toStringAsFixed(1)}K';
  return '\$${vol.toStringAsFixed(0)}';
}

String formatUsd(double amount) => _usdWhole.format(amount);

String formatTradeTime(int millis) {
  final dt = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
  return _timeFmt.format(dt);
}
