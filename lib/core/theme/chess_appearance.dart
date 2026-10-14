import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChessAppearance {
  ChessAppearance._();
  static final ChessAppearance instance = ChessAppearance._();

  static const pieceStyles = <String, String>{
    'classic': 'كلاسيكي',
    'modern': 'عصري',
    'neo': 'نيو',
    'alpha': 'ألفا',
    'glass': 'زجاجي',
    'cartoon': 'كرتوني',
    'outline': 'محدد',
    'minimal': 'مبسط',
  };

  static const boardStyles = <String, List<Color>>{
    'classic': [Color(0xFFE8E4D8), Color(0xFF779568), Color(0xFFB8C96A)],
    'blue': [Color(0xFFE4EAF1), Color(0xFF718AA6), Color(0xFFB5C9E1)],
    'wood': [Color(0xFFF0D9B5), Color(0xFFB58863), Color(0xFFE7C887)],
    'purple': [Color(0xFFE8DFF2), Color(0xFF9278AD), Color(0xFFC6A7E2)],
    'mono': [Color(0xFFE8E8E8), Color(0xFF777777), Color(0xFFB5B5B5)],
  };

  static const boardNames = <String, String>{
    'classic': 'كلاسيكي أخضر',
    'blue': 'أزرق',
    'wood': 'خشبي',
    'purple': 'بنفسجي',
    'mono': 'رمادي',
  };

  String pieceStyle = 'classic';
  String boardStyle = 'classic';
  int whitePieceColor = 0xFFFDFDFD;
  int blackPieceColor = 0xFF17191E;
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    pieceStyle = prefs.getString('chess_piece_style') ?? 'classic';
    boardStyle = prefs.getString('chess_board_style') ?? 'classic';
    whitePieceColor = prefs.getInt('chess_white_piece_color') ?? 0xFFFDFDFD;
    blackPieceColor = prefs.getInt('chess_black_piece_color') ?? 0xFF17191E;
    if (!pieceStyles.containsKey(pieceStyle)) pieceStyle = 'classic';
    if (!boardStyles.containsKey(boardStyle)) boardStyle = 'classic';
    _loaded = true;
  }

  Future<void> setPieceStyle(String value) async {
    pieceStyle = pieceStyles.containsKey(value) ? value : 'classic';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chess_piece_style', pieceStyle);
  }

  Future<void> setBoardStyle(String value) async {
    boardStyle = boardStyles.containsKey(value) ? value : 'classic';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chess_board_style', boardStyle);
  }

  Future<void> setPieceColors({required int white, required int black}) async {
    whitePieceColor = white;
    blackPieceColor = black;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('chess_white_piece_color', white);
    await prefs.setInt('chess_black_piece_color', black);
  }

  Future<void> reset() async {
    pieceStyle = 'classic';
    boardStyle = 'classic';
    whitePieceColor = 0xFFFDFDFD;
    blackPieceColor = 0xFF17191E;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chess_piece_style', pieceStyle);
    await prefs.setString('chess_board_style', boardStyle);
    await prefs.setInt('chess_white_piece_color', whitePieceColor);
    await prefs.setInt('chess_black_piece_color', blackPieceColor);
  }
}
