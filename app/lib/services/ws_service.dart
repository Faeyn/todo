import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config.dart';

/// Maintains a WebSocket connection to the server and calls [onUpdated]
/// whenever the server broadcasts an "updated" event.
class WsService {
  final String token;
  final VoidCallback onUpdated;

  WsService({required this.token, required this.onUpdated});

  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  bool _disposed = false;
  int _retryDelay = 2; // seconds, doubles on each failure up to 30s

  void connect() {
    if (_disposed) return;
    final wsBase = kBaseUrl
        .replaceFirst('http://', 'ws://')
        .replaceFirst('https://', 'wss://');
    final uri = Uri.parse('$wsBase/ws?token=$token');

    _channel = WebSocketChannel.connect(uri);
    _sub = _channel!.stream.listen(
      _onMessage,
      onDone: _onDisconnect,
      onError: (_) => _onDisconnect(),
      cancelOnError: true,
    );
    _retryDelay = 2; // reset on successful connect
  }

  void _onMessage(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      if (data['event'] == 'updated') onUpdated();
    } catch (_) {
      // ignore malformed messages
    }
  }

  void _onDisconnect() {
    if (_disposed) return;
    _sub?.cancel();
    _channel = null;
    Future.delayed(Duration(seconds: _retryDelay), () {
      if (!_disposed) connect();
    });
    if (_retryDelay < 30) _retryDelay *= 2;
  }

  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _channel?.sink.close();
  }
}