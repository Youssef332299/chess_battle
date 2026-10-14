import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/screens/tournaments/game_review_page.dart';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'game_review_page.dart';

import 'services/tournament_service.dart';
import 'tournament_standings_page.dart';

class TournamentDetailsPage extends StatelessWidget {
  final String tournamentId;

  const TournamentDetailsPage({super.key, required this.tournamentId});

  CollectionReference<Map<String, dynamic>> get _rounds => FirebaseFirestore
      .instance
      .collection('tournaments')
      .doc(tournamentId)
      .collection('rounds');

  bool _isOrganizer(Map<String, dynamic> d) =>
      d['createdBy'] == FirebaseAuth.instance.currentUser?.uid;

  void _toast(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(text, style: TextStyle(color: Colors.white), textAlign: TextAlign.right),
          backgroundColor: AppColors.surface,
          behavior: SnackBarBehavior.floating,
        ),
      );

  Future<void> _confirmDeleteTournament(
    BuildContext context,
    Map<String, dynamic> tournament,
  ) async {
    if (!_isOrganizer(tournament)) {
      _toast(context, 'حذف البطولة متاح لمنشئها فقط');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('حذف البطولة'),
        content: const Text(
          'هل أنت متأكد من حذف البطولة وكل الجولات والمباريات والنتائج التابعة لها؟ لا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final db = FirebaseFirestore.instance;
      final tournamentRef = db.collection('tournaments').doc(tournamentId);
      final rounds = await tournamentRef.collection('rounds').get();
      for (final round in rounds.docs) {
        final matches = await round.reference.collection('matches').get();
        for (final match in matches.docs) {
          await match.reference.delete();
        }
        await round.reference.delete();
      }
      await tournamentRef.delete();
      if (!context.mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف البطولة')),
      );
    } catch (e) {
      if (!context.mounted) return;
      _toast(context, 'تعذر حذف البطولة: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('إدارة البطولة', style: AppTextStyles.h2),
        actions: [
          IconButton(
            tooltip: 'مشاركة رابط البطولة',
            icon: const Icon(Icons.share_rounded),
            onPressed: () async {
              final snap = await FirebaseFirestore.instance
                  .collection('tournaments')
                  .doc(tournamentId)
                  .get();
              final name = (snap.data()?['name'] ?? 'بطولة شطرنج').toString();
              // Custom scheme; add the matching intent-filter to AndroidManifest.xml.
              final link = 'chessbattle://tournament/$tournamentId';
              await Share.share('انضم إلى بطولة $name على Chess Battle:\n$link');
            },
          ),
          IconButton(
            tooltip: 'مشاهدة مباراة وتحليل PGN',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GameReviewPage()),
            ),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('tournaments')
            .doc(tournamentId)
            .snapshots(),
        builder: (context, ts) {
          if (!ts.hasData)
            return const Center(child: CircularProgressIndicator());
          if (!ts.data!.exists)
            return const Center(child: Text('البطولة غير موجودة'));
          final t = ts.data!.data()!;
          final organizer = _isOrganizer(t);
          final current = (t['currentRound'] as num?)?.toInt() ?? 0;
          final status = (t['status'] ?? 'upcoming').toString();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF29203F), Color(0xFF12151C)],
                  ),
                  borderRadius: BorderRadius.circular(AppShapes.cardRadius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t['name']?.toString() ?? 'بطولة شطرنج',
                      style: AppTextStyles.h1,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${t['system'] ?? 'النظام السويسري'} · ${t['timeControl'] ?? '5+10'}',
                      style: AppTextStyles.small,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'الحالة: ${_status(status)} · الجولة $current من ${t['totalRounds'] ?? 1}',
                      style: AppTextStyles.body,
                    ),
                    if (organizer && status == 'upcoming')
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: FilledButton.icon(
                          onPressed: () => _run(
                            context,
                            () => TournamentService.instance.startTournament(
                              tournamentId,
                            ),
                            'بدأت البطولة وتم إنشاء الجولة الأولى',
                          ),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('بدء البطولة'),
                        ),
                      ),
                    if (organizer)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(color: AppColors.danger.withValues(alpha: 0.7)),
                          ),
                          onPressed: () => _confirmDeleteTournament(context, t),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('حذف البطولة'),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TournamentStandingsPage(
                        tournamentId: tournamentId,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.leaderboard_rounded),
                  label: const Text('جدول الترتيب والنتائج'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('الجولات والمواجهات', style: AppTextStyles.h2),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _rounds.orderBy('round').snapshots(),
                builder: (context, rs) {
                  if (!rs.hasData)
                    return const Center(child: CircularProgressIndicator());
                  if (rs.data!.docs.isEmpty)
                    return _empty(
                      'لم تبدأ البطولة بعد. عند بدء البطولة ستظهر الجولة الأولى هنا.',
                    );
                  return Column(
                    children: rs.data!.docs
                        .map(
                          (rd) => _roundCard(
                            context,
                            rd.id,
                            rd.data(),
                            organizer,
                            current,
                            status == 'active',
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _roundCard(
    BuildContext context,
    String roundId,
    Map<String, dynamic> round,
    bool organizer,
    int current,
    bool tournamentActive,
  ) {
    final number = (round['round'] as num?)?.toInt() ?? 1;
    final isPrevious = number == current - 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('الجولة $number', style: AppTextStyles.h3)),
              Text(
                round['status'] == 'completed' ? 'مكتملة' : 'جارية',
                style: AppTextStyles.caption.copyWith(
                  color: round['status'] == 'completed'
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _rounds
                .doc(roundId)
                .collection('matches')
                .orderBy('matchNumber')
                .snapshots(),
            builder: (context, ms) {
              if (!ms.hasData) return const LinearProgressIndicator();
              final allConfirmed =
                  ms.data!.docs.isNotEmpty &&
                  ms.data!.docs.every(
                    (doc) => doc.data()['status'] == 'confirmed',
                  );
              return Column(
                children: [
                  ...ms.data!.docs.map(
                    (doc) => _matchCard(
                      context,
                      number,
                      doc.id,
                      doc.data(),
                      organizer,
                      isPrevious,
                    ),
                  ),
                  if (organizer &&
                      tournamentActive &&
                      number == current &&
                      allConfirmed)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FilledButton.icon(
                        onPressed: () => _run(
                          context,
                          () => TournamentService.instance.advanceRound(
                            tournamentId,
                          ),
                          'تم اعتماد الجولة وتجهيز الجولة التالية',
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text(
                          'اعتماد نتائج الجولة والانتقال للتالية',
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _matchCard(
    BuildContext context,
    int round,
    String matchId,
    Map<String, dynamic> m,
    bool organizer,
    bool isPrevious,
  ) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final white = (m['whiteUid'] ?? '').toString();
    final black = (m['blackUid'] ?? '').toString();
    final isPlayer = uid == white || uid == black;
    final status = (m['status'] ?? 'pending').toString();
    final isWinPending = status == 'win_pending';
    final claimUid = (m['winnerClaimUid'] ?? '').toString();
    final drawClaims = List<String>.from(m['drawClaims'] ?? []);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryDeep,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${m['matchNumber'] ?? ''}',
                  style: AppTextStyles.labelActive,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m['whiteUid'] == null
                          ? 'استراحة — ${m['byeName'] ?? 'لاعب'}'
                          : '♔ ${m['whiteName'] ?? 'الأبيض'}',
                      style: AppTextStyles.bodyMedium,
                    ),
                    Text(
                      m['whiteUid'] == null
                          ? 'يحصل على نقطة راحة'
                          : 'اللون: أبيض',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              if (m['blackUid'] != null)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '♚ ${m['blackName'] ?? 'الأسود'}',
                        style: AppTextStyles.bodyMedium,
                      ),
                      Text('اللون: أسود', style: AppTextStyles.caption),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _matchStatus(m),
            style: AppTextStyles.caption.copyWith(
              color: status == 'confirmed'
                  ? AppColors.success
                  : AppColors.warning,
            ),
          ),
          if (isWinPending && organizer)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _run(
                        context,
                        () => TournamentService.instance.organizerApproveWin(
                          tournamentId: tournamentId,
                          round: round,
                          matchId: matchId,
                        ),
                        'تم اعتماد الفوز',
                      ),
                      child: const Text('اعتماد الفوز'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _run(
                        context,
                        () => TournamentService.instance.rejectWinClaim(
                          tournamentId: tournamentId,
                          round: round,
                          matchId: matchId,
                        ),
                        'تم رفض طلب الفوز',
                      ),
                      child: const Text('رفض الطلب'),
                    ),
                  ),
                ],
              ),
            ),
          if (isPlayer && status == 'pending')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _run(
                      context,
                      () => TournamentService.instance.claimWin(
                        tournamentId: tournamentId,
                        round: round,
                        matchId: matchId,
                      ),
                      'تم إرسال طلب الفوز للمنظم',
                    ),
                    icon: const Icon(Icons.emoji_events_outlined, size: 16),
                    label: const Text('طلب اعتماد الفوز'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _run(
                      context,
                      () => TournamentService.instance.claimDraw(
                        tournamentId: tournamentId,
                        round: round,
                        matchId: matchId,
                      ),
                      'تم تسجيل طلب التعادل؛ يلزم تأكيد الخصم',
                    ),
                    icon: const Icon(Icons.handshake_outlined, size: 16),
                    label: const Text('طلب تعادل'),
                  ),
                ],
              ),
            ),
          if (isPlayer && status == 'draw_pending' && !drawClaims.contains(uid))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                onPressed: () => _run(
                  context,
                  () => TournamentService.instance.claimDraw(
                    tournamentId: tournamentId,
                    round: round,
                    matchId: matchId,
                  ),
                  'تم تأكيد التعادل',
                ),
                child: const Text('تأكيد التعادل'),
              ),
            ),
          if (organizer &&
              isPrevious &&
              status == 'confirmed' &&
              m['byeUid'] == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                children: [
                  TextButton(
                    onPressed: () =>
                        _editResult(context, round, matchId, 'white_win'),
                    child: Text('فوز الأبيض'),
                  ),
                  TextButton(
                    onPressed: () =>
                        _editResult(context, round, matchId, 'draw'),
                    child: Text('تعادل'),
                  ),
                  TextButton(
                    onPressed: () =>
                        _editResult(context, round, matchId, 'black_win'),
                    child: Text('فوز الأسود'),
                  ),
                ],
              ),
            ),
          if (isPlayer && status == 'confirmed' && m['byeUid'] == null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _attachPgn(context, round, matchId),
                  icon: const Icon(Icons.attach_file, size: 17),
                  label: Text((m['pgn'] ?? '').toString().isEmpty
                      ? 'إرفاق PGN بالمباراة'
                      : 'تغيير ملف PGN'),
                ),
                if ((m['pgn'] ?? '').toString().isNotEmpty)
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GameReviewPage(
                          pgn: (m['pgn'] ?? '').toString(),
                          whiteName: (m['whiteName'] ?? 'الأبيض').toString(),
                          blackName: (m['blackName'] ?? 'الأسود').toString(),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('مشاهدة المباراة'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }


  Future<void> _attachPgn(
    BuildContext context,
    int round,
    String matchId,
  ) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pgn', 'txt'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _toast(context, 'الملف فارغ');
        return;
      }
      final pgn = utf8.decode(bytes, allowMalformed: true).trim();
      if (pgn.isEmpty) {
        _toast(context, 'ملف PGN لا يحتوي على نقلات');
        return;
      }
      if (pgn.length > 700000) {
        _toast(context, 'حجم نص PGN كبير جدًا لتخزينه مع النتيجة');
        return;
      }
      await FirebaseFirestore.instance
          .collection('tournaments')
          .doc(tournamentId)
          .collection('rounds')
          .doc('round_$round')
          .collection('matches')
          .doc(matchId)
          .update({
        'pgn': pgn,
        'pgnAttachedBy': FirebaseAuth.instance.currentUser?.uid,
        'pgnUpdatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) _toast(context, 'تم إرفاق PGN بنتيجة المباراة');
    } catch (e) {
      if (context.mounted) _toast(context, 'تعذر إرفاق الملف: $e');
    }
  }

  Future<void> _editResult(
    BuildContext context,
    int round,
    String matchId,
    String result,
  ) async {
    await _run(
      context,
      () => TournamentService.instance.editPreviousRoundResult(
        tournamentId: tournamentId,
        round: round,
        matchId: matchId,
        result: result,
      ),
      'تم تعديل نتيجة الجولة السابقة',
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String success,
  ) async {
    try {
      await action();
      if (context.mounted) _toast(context, success);
    } catch (e) {
      if (context.mounted)
        _toast(context, e.toString().replaceFirst('Exception:', '').trim());
    }
  }

  String _status(String s) => switch (s) {
    'active' => 'جارية',
    'completed' => 'مكتملة',
    'upcoming' => 'لم تبدأ',
    'registration' => 'التسجيل مفتوح',
    _ => s,
  };

  String _matchStatus(Map<String, dynamic> m) {
    final s = m['status'];
    if (s == 'confirmed') {
      if (m['result'] == 'draw') return 'تعادل معتمد';
      if (m['result'] == 'bye') return 'استراحة';
      return 'نتيجة معتمدة: ${m['result'] == 'white_win' ? 'فوز الأبيض' : 'فوز الأسود'}';
    }
    if (s == 'win_pending')
      return 'طلب فوز بانتظار اعتماد المنظم (${m['winnerClaimName'] ?? 'لاعب'})';
    if (s == 'draw_pending') return 'طلب تعادل — ننتظر تأكيد الطرف الآخر';
    return 'بانتظار انتهاء المباراة';
  }

  Widget _empty(String text) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: AppTextStyles.body, textAlign: TextAlign.center),
  );
}
