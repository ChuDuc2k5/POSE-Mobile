import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/network/token_provider.dart';

part 'messages_realtime_screen.dart';

abstract interface class MessagesRealtime {
  bool get connected;
  Stream<Map<String, dynamic>> get events;
  Future<void> connect();
  void disconnect();
  void typing(String conversationId);
}

class SocketMessagesRealtime implements MessagesRealtime {
  SocketMessagesRealtime(this.url, this.tokens);

  final String url;
  final TokenProvider tokens;
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();
  io.Socket? _socket;
  bool _wanted = false;
  bool _refreshed = false;

  @override
  bool get connected => _socket?.connected == true;
  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Future<void> connect() async {
    _wanted = true;
    _socket?.dispose();
    _refreshed = false;
    _open();
  }

  void _open() {
    if (!_wanted || tokens.accessToken == null) {
      _events.add(<String, dynamic>{'event': 'connect_error'});
      return;
    }
    final io.Socket socket = io.io(url, <String, dynamic>{
      'path': '/socket.io',
      'transports': <String>['websocket'],
      'auth': (dynamic Function(dynamic) callback) {
        callback(<String, String>{'token': tokens.accessToken ?? ''});
      },
      'forceNew': true,
      'autoConnect': false,
    });
    _socket = socket;
    socket.onConnect((_) => _emit(socket, 'connect'));
    socket.onDisconnect((_) => _emit(socket, 'disconnect'));
    for (final String event in <String>[
      'message:new',
      'conversation:read',
      'typing',
    ]) {
      socket.on(event, (dynamic data) {
        if (data is Map) {
          _emit(socket, event, Map<String, dynamic>.from(data));
        }
      });
    }
    socket.onConnectError((dynamic data) async {
      if (!identical(_socket, socket) || !_wanted) return;
      _emit(socket, 'connect_error');
      final String detail = data.toString().toLowerCase();
      if (!_refreshed &&
          (detail.contains('token') ||
              detail.contains('unauthorized') ||
              detail.contains('401') ||
              detail.contains('jwt') ||
              detail.contains('auth') ||
              detail.contains('credential'))) {
        _refreshed = true;
        bool refreshed = false;
        try {
          refreshed = await tokens.refreshToken();
        } catch (_) {}
        if (_wanted && identical(_socket, socket) && refreshed) {
          socket.dispose();
          _open();
        }
      }
    });
    socket.connect();
  }

  void _emit(io.Socket socket, String event, [Map<String, dynamic>? data]) {
    if (!identical(_socket, socket) || !_wanted) return;
    _events.add(<String, dynamic>{'event': event, ...?data});
  }

  @override
  void disconnect() {
    _wanted = false;
    _socket?.dispose();
    _socket = null;
  }

  @override
  void typing(String conversationId) {
    if (connected) {
      _socket?.emit('typing', <String, String>{
        'conversationId': conversationId,
      });
    }
  }
}

class OfflineMessagesRealtime implements MessagesRealtime {
  @override
  bool get connected => false;
  @override
  Stream<Map<String, dynamic>> get events =>
      const Stream<Map<String, dynamic>>.empty();
  @override
  Future<void> connect() async {}
  @override
  void disconnect() {}
  @override
  void typing(String conversationId) {}
}

class MessagesRealtimeOwner {
  MessagesRealtimeOwner(
    this.realtime, {
    Timer Function(Duration, void Function(Timer))? timerFactory,
  }) : _timerFactory = timerFactory ?? Timer.periodic {
    _subscription = realtime.events.listen(_onEvent);
  }

  final MessagesRealtime realtime;
  final Timer Function(Duration, void Function(Timer)) _timerFactory;
  final Map<Object, _Screen> _screens = <Object, _Screen>{};
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();
  late final StreamSubscription<Map<String, dynamic>> _subscription;
  Timer? _poll;
  bool foreground = true;
  bool selectedTab = false;
  bool signedIn = true;
  bool _connecting = false;
  bool _connectionRequested = false;
  bool _active = false;
  int _epoch = 0;

  Stream<Map<String, dynamic>> get events => _events.stream;
  bool get isActive => _active;
  bool isConversationVisible(String id) => _screens.values.any(
    (_Screen screen) => screen.conversationId == id && _eligible(screen),
  );

  void enter(
    Object key, {
    required Future<void> Function() reload,
    String? conversationId,
  }) {
    _screens[key] = _Screen(reload, conversationId);
    _sync();
  }

  void setVisible(Object key, bool visible) {
    final _Screen? screen = _screens[key];
    if (screen == null || screen.visible == visible) return;
    screen.visible = visible;
    _sync();
  }

  void leave(Object key) {
    _screens.remove(key);
    _sync();
  }

  void setForeground(bool value) {
    if (foreground == value) return;
    foreground = value;
    _sync();
  }

  void setSelected(bool value) {
    if (selectedTab == value) return;
    selectedTab = value;
    _sync();
  }

  void signIn() {
    signedIn = true;
    _sync();
  }

  void signOut() {
    signedIn = false;
    _screens.clear();
    _sync();
  }

  bool _eligible(_Screen screen) =>
      foreground &&
      signedIn &&
      screen.visible &&
      (screen.conversationId != null || selectedTab);

  void _sync() {
    final List<_Screen> appeared = <_Screen>[];
    for (final _Screen screen in _screens.values) {
      final bool shown = _eligible(screen);
      if (shown && !screen.shown) appeared.add(screen);
      screen.shown = shown;
    }
    final bool shouldConnect = _screens.values.any(_eligible);
    if (!shouldConnect) {
      _epoch++;
      _active = false;
      _connecting = false;
      _connectionRequested = false;
      _poll?.cancel();
      _poll = null;
      realtime.disconnect();
      return;
    }
    _active = true;
    if (appeared.isNotEmpty) _reload(appeared);
    if (!realtime.connected && !_connecting && !_connectionRequested) {
      _connecting = true;
      _connectionRequested = true;
      unawaited(_connect(_epoch));
      _startPolling();
    }
  }

  Future<void> _connect(int epoch) async {
    try {
      await realtime.connect();
    } catch (_) {
      if (_active && epoch == _epoch) _startPolling();
    } finally {
      if (epoch != _epoch && !_active) {
        realtime.disconnect();
      } else if (epoch == _epoch) {
        _connecting = false;
      }
    }
  }

  // A screen may enter while the widget tree is being built, so the reload
  // waits until the current build has finished.
  void _reload(Iterable<_Screen> screens) {
    final List<_Screen> targets = screens.toList();
    final int epoch = _epoch;
    scheduleMicrotask(() {
      if (!_active || epoch != _epoch) return;
      for (final _Screen screen in targets) {
        if (_screens.containsValue(screen) && _eligible(screen)) {
          unawaited(screen.reload());
        }
      }
    });
  }

  void _startPolling() {
    if (realtime.connected) return;
    _poll ??= _timerFactory(const Duration(seconds: 10), (_) {
      if (!_active) return;
      if (realtime.connected) {
        _poll?.cancel();
        _poll = null;
      } else {
        _reload(_screens.values);
      }
    });
  }

  void _onEvent(Map<String, dynamic> event) {
    if (!_active) return;
    switch (event['event']) {
      case 'connect':
        _poll?.cancel();
        _poll = null;
        _reload(_screens.values);
      case 'disconnect':
      case 'connect_error':
        _startPolling();
    }
    _events.add(event);
  }

  void dispose() {
    signOut();
    unawaited(_subscription.cancel());
    _events.close();
  }
}
