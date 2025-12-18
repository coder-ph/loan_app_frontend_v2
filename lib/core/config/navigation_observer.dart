
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:loan_app/core/services/session_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionNavigationObserver extends NavigatorObserver {
  final Ref ref;

  SessionNavigationObserver(this.ref);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _recordInteraction();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _recordInteraction();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _recordInteraction();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _recordInteraction();
  }

  void _recordInteraction() {
    final sessionService = ref.read(sessionServiceProvider);
    sessionService.recordUserInteraction();
  }
}
