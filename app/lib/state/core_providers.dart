import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';
import '../services/market_socket.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.dispose);
  return client;
});

final marketSocketProvider = Provider<MarketSocket>((ref) {
  final socket = MarketSocket()..connect();
  ref.onDispose(socket.dispose);
  return socket;
});

final socketStatusProvider = StreamProvider<SocketStatus>((ref) async* {
  final socket = ref.watch(marketSocketProvider);
  yield socket.status;
  yield* socket.statusStream;
});
