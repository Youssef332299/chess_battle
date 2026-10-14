import 'dart:convert';

import 'package:chess/chess.dart' as chess;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';

/// PGN game viewer. Import PGN exported from Lichess or Chess.com.
/// PGN viewer without engine analysis.
class GameReviewPage extends StatefulWidget {
  final String? pgn;
  final String? whiteName;
  final String? blackName;

  const GameReviewPage({super.key, this.pgn, this.whiteName, this.blackName});

  @override
  State<GameReviewPage> createState() => _GameReviewPageState();
}

class _GameReviewPageState extends State<GameReviewPage> {
  static const _initialFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
  final List<String> _sans = [];
  final List<String> _fens = [_initialFen];
  final Map<String, String> _headers = {};
  int _ply = 0;
  String? _error;
  String _opening = 'الافتتاح غير معروف';

  @override
  void initState() {
    super.initState();
    if ((widget.pgn ?? '').trim().isNotEmpty) _loadPgn(widget.pgn!);
  }

  @override
  void dispose() {
    super.dispose();
  }


  Future<void> _importPgn() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pgn', 'txt'],
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        _showMessage('الملف فارغ.');
        return;
      }

      final pgn = utf8.decode(bytes, allowMalformed: true).trim();

      if (pgn.isEmpty) {
        _showMessage('ملف PGN لا يحتوي على بيانات.');
        return;
      }

      _loadPgn(pgn);
    } catch (e) {
      _showMessage('تعذر فتح الملف: $e');
    }
  }


  Future<void> _pastePgn() async {
    final controller = TextEditingController();
    final pgn = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('لصق PGN المباراة'),
          content: SizedBox(
            width: 520,
            child: TextField(
              controller: controller,
              minLines: 8,
              maxLines: 14,
              decoration: const InputDecoration(hintText: 'الصق محتوى PGN هنا'),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('فتح المباراة')),
          ],
        ),
      ),
    );
    // Let the dialog finish its reverse animation before disposing the controller.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();

    if (pgn != null && pgn.trim().isNotEmpty && mounted) {
      _loadPgn(pgn);
    }
  }

  void _loadPgn(String raw) {
    final headers = <String, String>{};
    for (final line in raw.split(RegExp(r'\r?\n'))) {
      final m = RegExp(r'^\s*\[([A-Za-z0-9_]+)\s+"(.*)"\]\s*$').firstMatch(line);
      if (m != null) headers[m.group(1)!] = m.group(2)!;
    }
    var body = raw.replaceAll(RegExp(r'^\s*\[[^\]]+\]\s*$', multiLine: true), ' ');
    body = body.replaceAll(RegExp(r'\{[^}]*\}'), ' ');
    body = body.replaceAll(RegExp(r';[^\r\n]*'), ' ');
    // Remove nested parenthesized variations.
    for (var i = 0; i < 8 && body.contains('('); i++) {
      body = body.replaceAll(RegExp(r'\([^()]*\)'), ' ');
    }
    body = body.replaceAll(RegExp(r'\$\d+'), ' ');
    final tokens = body.split(RegExp(r'\s+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final moves = <String>[];
    for (var token in tokens) {
      if (RegExp(r'^\d+\.{1,3}$').hasMatch(token)) continue;
      token = token.replaceFirst(RegExp(r'^\d+\.(\.\.)?'), '');
      if (token.isEmpty || const ['1-0', '0-1', '1/2-1/2', '*'].contains(token)) continue;
      token = token.replaceAll(RegExp(r'[!?]+$'), '');
      if (token.isNotEmpty) moves.add(token);
    }

    final game = chess.Chess();
    final fens = <String>[_initialFen];
    final validMoves = <String>[];
    for (final san in moves) {
      try {
        final result = game.move(san);
        if (result == null || result == false) break;
        validMoves.add(san);
        fens.add(game.fen);
      } catch (_) {
        break;
      }
    }
    if (validMoves.isEmpty) {
      setState(() => _error = 'ملف PGN غير صالح أو لا يحتوي على نقلات مفهومة.');
      return;
    }
    setState(() {
      _headers
        ..clear()
        ..addAll(headers);
      _sans
        ..clear()
        ..addAll(validMoves);
      _fens
        ..clear()
        ..addAll(fens);
      _ply = 0;
      _opening = _detectOpening(validMoves);
      _error = validMoves.length < moves.length
          ? 'تم تحميل ${validMoves.length} نقلة. توقف الاستيراد عند أول نقلة غير مفهومة.'
          : null;
    });
  }

  String _detectOpening(List<String> moves) {
    final first = moves.take(8).map((m) => m.replaceAll(RegExp(r'[+#]'), '')).join(' ');
    if (first.startsWith('e4 e5 Nf3 Nc6 Bb5')) return 'الافتتاح الإسباني (Ruy Lopez)';
    if (first.startsWith('e4 e5 Nf3 Nc6 Bc4')) return 'الافتتاح الإيطالي';
    if (first.startsWith('e4 c5')) return 'دفاع صقلية';
    if (first.startsWith('e4 e6')) return 'الدفاع الفرنسي';
    if (first.startsWith('e4 c6')) return 'دفاع كاروكان';
    if (first.startsWith('d4 d5 c4')) return 'جامبيت الملكة';
    if (first.startsWith('d4 Nf6 c4 g6')) return 'دفاع الملك الهندي';
    if (first.startsWith('e4 e5')) return 'لعبة مفتوحة: 1.e4 e5';
    if (first.startsWith('e4')) return 'افتتاح بيدق الملك';
    if (first.startsWith('d4')) return 'افتتاح بيدق الملكة';
    return 'افتتاح غير معروف';
  }

  Future<void> _copyPgn() async {
    await Clipboard.setData(ClipboardData(text: widget.pgn ?? _rebuildPgn()));
    _showMessage('تم نسخ PGN. يمكنك إرفاقه مع نتيجة المباراة.');
  }

  String _rebuildPgn() {
    final buffer = StringBuffer();
    for (final e in _headers.entries) { buffer.writeln('[${e.key} "${e.value}"]'); }
    buffer.writeln();
    for (var i = 0; i < _sans.length; i++) {
      if (i.isEven) buffer.write('${(i ~/ 2) + 1}. ');
      buffer.write('${_sans[i]} ');
    }
    buffer.write(_headers['Result'] ?? '*');
    return buffer.toString();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message, textAlign: TextAlign.right), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final white = widget.whiteName ?? _headers['White'] ?? 'الأبيض';
    final black = widget.blackName ?? _headers['Black'] ?? 'الأسود';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: Text('مشاهدة المباراة', style: AppTextStyles.h2),
          actions: [IconButton(tooltip: 'استيراد PGN', onPressed: _importPgn, icon: const Icon(Icons.file_open)), IconButton(tooltip: 'لصق PGN', onPressed: _pastePgn, icon: const Icon(Icons.content_paste))],
        ),
        body: SafeArea(child: _sans.isEmpty ? _emptyState() : LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 780;
          final board = _boardSection(white, black);
          return SingleChildScrollView(padding: const EdgeInsets.all(14), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: board)));
        })),
      ),
    );
  }

  Widget _emptyState() => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.grid_on_rounded, size: 64, color: AppColors.primaryLight),
    const SizedBox(height: 12), Text('شاهد المباراة نقلة بنقلة', style: AppTextStyles.h2, textAlign: TextAlign.center),
    const SizedBox(height: 8), Text('استورد ملف PGN من Chess.com أو Lichess أو الصق محتواه هنا لمشاهدة النقلات.', style: AppTextStyles.body, textAlign: TextAlign.center),
    const SizedBox(height: 18), Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [FilledButton.icon(onPressed: _importPgn, icon: const Icon(Icons.upload_file), label: const Text('استيراد ملف PGN')), OutlinedButton.icon(onPressed: _pastePgn, icon: const Icon(Icons.content_paste), label: const Text('لصق PGN'))]),
    if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: AppColors.danger))),
  ])));

  Widget _boardSection(String white, String black) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Container(padding: const EdgeInsets.all(12), decoration: _cardDecoration(), child: Row(children: [const Icon(Icons.person, color: AppColors.textSecondary), const SizedBox(width: 8), Expanded(child: Text(black, style: AppTextStyles.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)), Text('الأسود', style: AppTextStyles.caption)])),
    const SizedBox(height: 8),
    AspectRatio(aspectRatio: 1, child: _buildBoard(_fens[_ply])),
    const SizedBox(height: 8),
    Container(padding: const EdgeInsets.all(12), decoration: _cardDecoration(), child: Row(children: [const Icon(Icons.person, color: AppColors.textSecondary), const SizedBox(width: 8), Expanded(child: Text(white, style: AppTextStyles.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)), Text('الأبيض', style: AppTextStyles.caption)])),
    const SizedBox(height: 10),
    Row(children: [Expanded(child: _navButton(Icons.first_page, 'البداية', _ply == 0 ? null : () => _go(0))), const SizedBox(width: 5), Expanded(child: _navButton(Icons.chevron_left, 'السابقة', _ply == 0 ? null : () => _go(_ply - 1))), const SizedBox(width: 5), Expanded(child: _navButton(Icons.chevron_right, 'القادمة', _ply >= _sans.length ? null : () => _go(_ply + 1))), const SizedBox(width: 5), Expanded(child: _navButton(Icons.last_page, 'النهاية', _ply >= _sans.length ? null : () => _go(_sans.length)))]),
    const SizedBox(height: 8),
    Text('النقلة ${_ply} / ${_sans.length}', textAlign: TextAlign.center, style: AppTextStyles.caption),
    if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: AppColors.warning))),
  ]);

  Widget _buildBoard(String fen) {
    final ranks = fen.split(' ').first.split('/');
    final cells = <String>[];
    for (final rank in ranks) {
      for (final char in rank.split('')) {
        final empty = int.tryParse(char);
        if (empty != null) { cells.addAll(List.filled(empty, '')); } else { cells.add(char); }
      }
    }
    while (cells.length < 64) { cells.add(''); }
    final lastMove = _ply > 0 && _ply - 1 < _sans.length ? _sans[_ply - 1] : '';
    return Directionality(textDirection: TextDirection.ltr, child: ClipRRect(borderRadius: BorderRadius.circular(10), child: GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
      itemCount: 64,
      itemBuilder: (context, index) {
        final row = index ~/ 8; final col = index % 8;
        final light = (row + col).isEven;
        final piece = cells[index];
        final highlighted = lastMove.contains(_squareName(row, col));
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          color: highlighted ? const Color(0xFFB8C96A) : light ? const Color(0xFFE8E4D8) : const Color(0xFF779568),
          child: Stack(children: [
            if (col == 0) Positioned(left: 2, top: 1, child: Text('${8 - row}', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: light ? const Color(0xFF779568) : const Color(0xFFE8E4D8)))),
            if (row == 7) Positioned(right: 2, bottom: 0, child: Text(String.fromCharCode(97 + col), style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: light ? const Color(0xFF779568) : const Color(0xFFE8E4D8)))),
            Center(child: AnimatedSwitcher(duration: const Duration(milliseconds: 180), transitionBuilder: (child, animation) => ScaleTransition(scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack), child: FadeTransition(opacity: animation, child: child)), child: Text(_pieceGlyph(piece), key: ValueKey('$index-$piece-$_ply'), style: TextStyle(fontSize: 43, height: 1.0, color: piece == piece.toUpperCase() && piece.isNotEmpty ? const Color(0xFFFDFDFD) : const Color(0xFF17191E), shadows: const [Shadow(color: Color(0x88000000), blurRadius: 2, offset: Offset(1, 2))]))),
            )]),
        );
      },
    )));
  }

  String _squareName(int row, int col) => '${String.fromCharCode(97 + col)}${8 - row}';
  String _pieceGlyph(String p) => const {'K':'♔','Q':'♕','R':'♖','B':'♗','N':'♘','P':'♙','k':'♚','q':'♛','r':'♜','b':'♝','n':'♞','p':'♟'}[p] ?? '';
  void _go(int ply) {
    final next = ply.clamp(0, _sans.length);
    if (next == _ply) return;
    SystemSound.play(SystemSoundType.click);
    setState(() {
      _ply = next;
    });
  }


  Widget _navButton(IconData icon, String label, VoidCallback? onPressed) => OutlinedButton(onPressed: onPressed, style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10), foregroundColor: AppColors.primaryLighter, side: const BorderSide(color: AppColors.border)), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 20), Text(label, style: const TextStyle(fontSize: 10))]));
  BoxDecoration _cardDecoration() => BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border));
}
