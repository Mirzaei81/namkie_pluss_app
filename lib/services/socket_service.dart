// ============================================================
// SocketService — realtime via Socket.IO
// Streams:
//   chatStream         — 'chat:new'      (incoming chat messages)
//   typingStream       — 'chat:typing'
//   readStream         — 'chat:read'
//   notificationStream — 'notification'
//   trackStream        — 'request:track' (live location of partner)
//   requestStream      — 'request:new' / 'request:update'
//   walletStream       — 'wallet:update'
//   connectionStream   — bool connected state
// Outgoing (snake_case payload keys to match backend):
//   chat:join, chat:leave, chat:send, chat:typing, chat:read,
//   request:track, location:update
// ============================================================
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../config/api_config.dart';
import 'api_client.dart';
import 'error_reporter.dart';

class SocketService {
  SocketService._();
  static final SocketService instance = SocketService._();

  IO.Socket? _socket;
  bool _connected = false;

  // Broadcast streams so multiple screens can listen independently.
  final StreamController<Map<String, dynamic>> _chatCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _typingCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _readCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _notifCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _trackCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _requestCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _walletCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<bool> _connCtrl =
      StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get chatStream => _chatCtrl.stream;
  Stream<Map<String, dynamic>> get typingStream => _typingCtrl.stream;
  Stream<Map<String, dynamic>> get readStream => _readCtrl.stream;
  Stream<Map<String, dynamic>> get notificationStream => _notifCtrl.stream;
  Stream<Map<String, dynamic>> get trackStream => _trackCtrl.stream;
  Stream<Map<String, dynamic>> get requestStream => _requestCtrl.stream;
  Stream<Map<String, dynamic>> get walletStream => _walletCtrl.stream;
  Stream<bool> get connectionStream => _connCtrl.stream;

  bool get isConnected => _connected;

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{'data': data};
  }

  void connect() {
    if (_socket != null) {
      // already created — ensure connected
      if (!_connected) _socket!.connect();
      return;
    }
    final token = ApiClient.instance.token ?? '';
    _socket = IO.io(
      ApiConfig.wsUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .setReconnectionAttempts(0) // infinite
          .setReconnectionDelay(1000)
          .setReconnectionDelayMax(8000)
          .build(),
    );

    _socket!
      ..onConnect((_) {
        _connected = true;
        _connCtrl.add(true);
      })
      ..onDisconnect((_) {
        _connected = false;
        _connCtrl.add(false);
      })
      ..onConnectError((e) {
        // ignore: avoid_print
        print('socket connect error: $e');
      })
      ..onError((e) {
        // ignore: avoid_print
        print('socket error: $e');
      });

    // Wire listeners
    _socket!.on('chat:new', (data) => _chatCtrl.add(_asMap(data)));
    _socket!.on('chat:typing', (data) => _typingCtrl.add(_asMap(data)));
    _socket!.on('chat:read', (data) => _readCtrl.add(_asMap(data)));
    _socket!.on('notification', (data) => _notifCtrl.add(_asMap(data)));
    _socket!.on('request:track', (data) => _trackCtrl.add(_asMap(data)));
    _socket!.on('request:new', (data) => _requestCtrl.add(_asMap(data)));
    _socket!.on('request:update', (data) => _requestCtrl.add(_asMap(data)));
    _socket!.on('wallet:update', (data) => _walletCtrl.add(_asMap(data)));

    _socket!.connect();
  }

  /// Reconnect with a fresh token (call after login).
  void reconnectWithToken() {
    disconnect();
    connect();
  }

  void disconnect() {
    try {
      _socket?.dispose();
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'SocketService.disconnect',
      );
    }
    _socket = null;
    _connected = false;
    _connCtrl.add(false);
  }

  void on(String event, Function(dynamic) handler) {
    _socket?.on(event, handler);
  }

  void off(String event) {
    _socket?.off(event);
  }

  void emit(String event, dynamic data) {
    _socket?.emit(event, data);
  }

  /// Join chat room for a request.
  void joinChat(String requestId, {Function(dynamic)? ack}) {
    if (ack != null) {
      _socket?.emitWithAck('chat:join', {'request_id': requestId}, ack: ack);
    } else {
      emit('chat:join', {'request_id': requestId});
    }
  }

  /// Leave chat room.
  void leaveChat(String requestId) {
    emit('chat:leave', {'request_id': requestId});
  }

  /// Send chat message. Optional `ack` receives server confirmation.
  void sendChat(String requestId, String text, {Function(dynamic)? ack}) {
    final payload = {'request_id': requestId, 'text': text};
    if (ack != null) {
      _socket?.emitWithAck('chat:send', payload, ack: ack);
    } else {
      emit('chat:send', payload);
    }
  }

  /// Notify other party that we're typing.
  void sendTyping(String requestId, {bool typing = true}) {
    emit('chat:typing', {'request_id': requestId, 'typing': typing});
  }

  /// Mark messages as read.
  void markChatRead(String requestId) {
    emit('chat:read', {'request_id': requestId});
  }

  /// Push live location for delivery tracking.
  void trackLocation(String requestId, double lat, double lng) {
    emit('request:track', {
      'request_id': requestId,
      'lat': lat,
      'lng': lng,
    });
  }

  /// Generic background location update.
  void updateLocation(double lat, double lng) {
    emit('location:update', {'lat': lat, 'lng': lng});
  }

  Future<void> dispose() async {
    disconnect();
    await _chatCtrl.close();
    await _typingCtrl.close();
    await _readCtrl.close();
    await _notifCtrl.close();
    await _trackCtrl.close();
    await _requestCtrl.close();
    await _walletCtrl.close();
    await _connCtrl.close();
  }
}
