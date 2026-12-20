import 'package:flutter_test/flutter_test.dart';

import 'package:coindits/models/candle.dart';
import 'package:coindits/models/market_coin.dart';
import 'package:coindits/models/whale_trade.dart';
import 'package:coindits/utils/formatters.dart';

void main() {
  test('parses market coin and formats values', () {
    final coin = MarketCoin.fromJson({
      'symbol': 'BTCUSDT',
      'baseAsset': 'BTC',
      'price': 44659.19,
      'changePct': 2.45,
      'volume': 1250000000,
      'high': 45100,
      'low': 43200,
    });

    expect(coin.baseAsset, 'BTC');
    expect(formatVolume(coin.volume), '\$1.25B');
    expect(formatPrice(coin.price), '44,659.19');
  });

  test('parses candle bull/bear state', () {
    final candle = Candle.fromJson({
      'time': 1700000000000,
      'open': 100.0,
      'high': 110.0,
      'low': 95.0,
      'close': 108.0,
      'volume': 50.0,
      'closed': false,
    });

    expect(candle.isBull, isTrue);
  });

  test('parses whale trade display pair and side', () {
    final trade = WhaleTrade.fromJson({
      'symbol': 'ETHUSDT',
      'side': 'SELL',
      'price': 2500.0,
      'qty': 60.0,
      'usdValue': 150000.0,
      'time': 1700000000000,
    });

    expect(trade.displayPair, 'ETH/USDT');
    expect(trade.isBuy, isFalse);
    expect(formatUsd(trade.usdValue), '\$150,000');
  });
}
