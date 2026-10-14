Chess Battle update package
===========================

Contents:
- lib/: updated app source, including screens/tournaments/offline_tournament_page.dart
- assets/: 2D chess piece PNGs in assets/pieces/{classic,modern,neo,outline}/ and sound effect assets/sounds/move.mp3
- pubspec.yaml: adds audioplayers and shared_preferences and registers assets/pieces.

Install:
1. Back up your current lib and assets directories.
2. Replace them with the included lib/ and assets/ directories.
3. Merge the dependencies and assets entries from the included pubspec.yaml into your existing pubspec.yaml (do not overwrite Firebase or app-specific config blindly).
4. Run flutter pub get, flutter analyze, flutter run.

The game-review page uses image assets for all 12 chess pieces, a single audio play call per navigation action, and an AnimatedPositioned overlay for the moving piece. It does not use Stockfish.
