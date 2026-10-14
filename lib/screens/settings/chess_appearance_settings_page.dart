import 'package:flutter/material.dart';
import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/core/theme/chess_appearance.dart';

class ChessAppearanceSettingsPage extends StatefulWidget {
  const ChessAppearanceSettingsPage({super.key});

  @override
  State<ChessAppearanceSettingsPage> createState() => _ChessAppearanceSettingsPageState();
}

class _ChessAppearanceSettingsPageState extends State<ChessAppearanceSettingsPage> {
  final ChessAppearance _appearance = ChessAppearance.instance;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _appearance.load();
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _pieceStyle(String value) async {
    await _appearance.setPieceStyle(value);
    if (mounted) setState(() {});
  }

  Future<void> _boardStyle(String value) async {
    await _appearance.setBoardStyle(value);
    if (mounted) setState(() {});
  }

  Future<void> _pieceColor({required bool white, required int color}) async {
    await _appearance.setPieceColors(
      white: white ? color : _appearance.whitePieceColor,
      black: white ? _appearance.blackPieceColor : color,
    );
    if (mounted) setState(() {});
  }

  String _glyph(String piece) => const {
    'K':'♔','Q':'♕','R':'♖','B':'♗','N':'♘','P':'♙',
    'k':'♚','q':'♛','r':'♜','b':'♝','n':'♞','p':'♟',
  }[piece] ?? '';

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final board = ChessAppearance.boardStyles[_appearance.boardStyle]!;
    final font = switch (_appearance.pieceStyle) {
      'modern' || 'glass' => 'sans-serif',
      'neo' || 'alpha' || 'outline' => 'serif',
      'cartoon' => 'sans-serif-rounded',
      'minimal' => 'sans-serif-light',
      _ => 'serif',
    };
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('مظهر رقعة الشطرنج', style: AppTextStyles.h2),
          backgroundColor: AppColors.background,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('معاينة مباشرة', style: AppTextStyles.h2),
            const SizedBox(height: 10),
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
                  itemCount: 64,
                  itemBuilder: (context, i) {
                    final row = i ~/ 8, col = i % 8;
                    String piece = '';
                    const back = ['r','n','b','q','k','b','n','r'];
                    if (row == 0) piece = back[col];
                    if (row == 1) piece = 'p';
                    if (row == 6) piece = 'P';
                    if (row == 7) piece = back[col].toUpperCase();
                    final white = piece.isNotEmpty && piece == piece.toUpperCase();
                    return Container(
                      color: board[(row + col).isEven ? 0 : 1],
                      child: Center(
                        child: Text(
                          _glyph(piece),
                          style: TextStyle(
                            fontFamily: font,
                            fontSize: 32,
                            height: 1,
                            fontWeight: _appearance.pieceStyle == 'minimal' || _appearance.pieceStyle == 'glass' ? FontWeight.normal : FontWeight.w600,
                            color: Color(white ? _appearance.whitePieceColor : _appearance.blackPieceColor),
                            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 1, offset: Offset(0.5, 1))],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text('شكل القطع', style: AppTextStyles.h2),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ChessAppearance.pieceStyles.entries.map((e) => ChoiceChip(
                label: Text(e.value),
                selected: _appearance.pieceStyle == e.key,
                onSelected: (_) => _pieceStyle(e.key),
              )).toList(),
            ),
            const SizedBox(height: 22),
            Text('ألوان الرقعة', style: AppTextStyles.h2),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ChessAppearance.boardNames.entries.map((e) => ChoiceChip(
                label: Text(e.value),
                selected: _appearance.boardStyle == e.key,
                onSelected: (_) => _boardStyle(e.key),
              )).toList(),
            ),
            const SizedBox(height: 22),
            Text('لون القطع', style: AppTextStyles.h2),
            const SizedBox(height: 8),
            _colorRow('القطع البيضاء', _appearance.whitePieceColor,
              const [0xFFFDFDFD, 0xFFFFD166, 0xFF8BD3FF, 0xFFB8F2A1],
              (value) => _pieceColor(white: true, color: value)),
            const SizedBox(height: 12),
            _colorRow('القطع السوداء', _appearance.blackPieceColor,
              const [0xFF17191E, 0xFF40251B, 0xFF12253D, 0xFF4A285F],
              (value) => _pieceColor(white: false, color: value)),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () async {
                await _appearance.reset();
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.restart_alt),
              label: const Text('استعادة الإعدادات الافتراضية'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorRow(String title, int selected, List<int> colors, ValueChanged<int> onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.body),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: colors.map((value) => InkWell(
            onTap: () => onTap(value),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Color(value),
                shape: BoxShape.circle,
                border: Border.all(color: value == selected ? AppColors.primary : AppColors.border, width: value == selected ? 3 : 1),
              ),
              child: value == selected ? const Icon(Icons.check, size: 17, color: Colors.black) : null,
            ),
          )).toList(),
        ),
      ],
    );
  }
}
