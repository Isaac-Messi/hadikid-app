import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

import '../core/app_storage.dart';
import '../core/deep_link_helper.dart';
import '../routes/app_routes.dart';

class DeepLinkService {
  DeepLinkService._();

  static final DeepLinkService instance = DeepLinkService._();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  GoRouter? _router;
  String? _lastHandledUri;
  bool _initialLinkChecked = false;

  Future<void> init(GoRouter router) async {
    _router = router;

    _linkSubscription ??= _appLinks.uriLinkStream.listen(_handleUri);

    if (_initialLinkChecked) return;
    _initialLinkChecked = true;

    final initialUri = await _appLinks.getInitialLink();
    if (initialUri != null) {
      _handleUri(initialUri);
    }
  }

  void _handleUri(Uri uri) {
    final carpoolId = DeepLinkHelper.parseCarpoolId(uri);
    if (carpoolId == null || carpoolId.isEmpty) return;

    final uriKey = uri.toString();
    if (_lastHandledUri == uriKey) return;
    _lastHandledUri = uriKey;

    SchedulerBinding.instance.addPostFrameCallback((_) {
      unawaited(_openCarpoolFromDeepLink(carpoolId));
    });
  }

  Future<void> _openCarpoolFromDeepLink(String carpoolId) async {
    final router = _router;
    if (router == null) return;

    final token = await AppStorage.getAccessToken();
    final loggedIn = token != null && token.isNotEmpty;

    if (!loggedIn) {
      await AppStorage.savePendingCarpoolId(carpoolId);
      router.go(AppRoutes.welcome);
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 100));
    router.push(AppRoutes.carpoolDetailPath(carpoolId));
  }

  void dispose() {
    _router = null;
  }
}
