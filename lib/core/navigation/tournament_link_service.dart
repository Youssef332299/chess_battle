import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import '../../screens/tournaments/tournament_details_page.dart';
import 'app_navigator.dart';

class TournamentLinkService {
  TournamentLinkService._();
  static final TournamentLinkService instance = TournamentLinkService._();

  final AppLinks _links = AppLinks();
  StreamSubscription<Uri>? _subscription;
  String? _pendingTournamentId;

  Future<void> initialize() async {
    final initial = await _links.getInitialLink();
    if (initial != null) _handle(initial);
    _subscription ??= _links.uriLinkStream.listen(_handle);
  }

  void _handle(Uri uri) {
    if (uri.scheme != 'chessbattle' || uri.host != 'tournament') return;
    if (uri.pathSegments.isEmpty) return;
    _pendingTournamentId = uri.pathSegments.first;
    openPendingIfPossible();
  }

  void openPendingIfPossible() {
    final id = _pendingTournamentId;
    final navigator = appNavigatorKey.currentState;
    if (id == null || navigator == null) return;
    _pendingTournamentId = null;
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => TournamentDetailsPage(tournamentId: id),
    ));
  }

  Future<void> dispose() async => _subscription?.cancel();
}
