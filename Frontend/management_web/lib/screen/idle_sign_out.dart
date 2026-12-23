import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';

/// Signs out after the time set on the Security page. While someone is busy on a page that
/// does not call the server, such as a long form, it also keeps their session alive.
class IdleSignOut extends StatefulWidget {
  final VoidCallback onIdle;
  final Widget child;

  const IdleSignOut({super.key, required this.onIdle, required this.child});

  @override
  State<IdleSignOut> createState() => _IdleSignOutState();
}

class _IdleSignOutState extends State<IdleSignOut> {
  late final Timer _timer;
  DateTime _lastActivity = clock.now();
  DateTime _lastPing = clock.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _check());
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    _timer.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent _) {
    _touch();
    return false; // leave the key for the field that has focus
  }

  void _touch([PointerEvent? _]) => _lastActivity = clock.now();

  void _check() {
    final api = ApiService.instance;
    final minutes = api.autoSignOutMinutes;
    final now = clock.now();
    if (!api.isAuthenticated || minutes <= 0) {
      _lastActivity = _lastPing = now;
      return;
    }
    if (now.difference(_lastActivity) >= Duration(minutes: minutes)) {
      _lastActivity = now;
      widget.onIdle();
    } else if (_lastActivity.isAfter(_lastPing) && now.difference(_lastPing) >= Duration(minutes: minutes) ~/ 3) {
      _lastPing = now;
      api.me().ignore(); // also picks up changed permissions
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _touch,
        onPointerHover: _touch,
        onPointerMove: _touch,
        onPointerSignal: _touch,
        child: widget.child,
      );
}
