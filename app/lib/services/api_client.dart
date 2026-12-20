import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/candle.dart';
import '../models/market_coin.dart';
import '../models/whale_trade.dart';

class ApiClient {
  final http.Client _http;
  final String _baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
      : _http = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.baseUrl;

  Future<List<MarketCoin>> getMarkets() async {
    final res = await _http
        .get(Uri.parse('$_baseUrl/api/markets'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Failed to load markets (${res.statusCode})');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (body['markets'] as List<dynamic>?) ?? [];
    return list
        .map((e) => MarketCoin.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Candle>> getKlines(
    String symbol,
    String interval, {
    int limit = 100,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/klines').replace(queryParameters: {
      'symbol': symbol,
      'interval': interval,
      'limit': '$limit',
    });
    final res = await _http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Failed to load candles (${res.statusCode})');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (body['candles'] as List<dynamic>?) ?? [];
    return list
        .map((e) => Candle.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<WhaleTrade>> getWhales() async {
    final res = await _http
        .get(Uri.parse('$_baseUrl/api/whales'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Failed to load whale trades (${res.statusCode})');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (body['trades'] as List<dynamic>?) ?? [];
    return list
        .map((e) => WhaleTrade.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> getSecret() async {
    final res = await _http
        .get(Uri.parse('$_baseUrl/secret'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Failed to load secret (${res.statusCode})');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  void dispose() {
    _http.close();
  }
}
