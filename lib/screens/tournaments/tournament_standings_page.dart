import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/screens/tournaments/game_review_page.dart';

class TournamentStandingsPage extends StatefulWidget {
  final String tournamentId;

  const TournamentStandingsPage({
    super.key,
    required this.tournamentId,
  });

  @override
  State<TournamentStandingsPage> createState() =>
      _TournamentStandingsPageState();
}

class _TournamentStandingsPageState extends State<TournamentStandingsPage> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<Map<String, dynamic>> _load() async {
    final db = FirebaseFirestore.instance;
    final tournament = await db.collection('tournaments').doc(widget.tournamentId).get();
    if (!tournament.exists) throw Exception('البطولة غير موجودة');
    final data = tournament.data() ?? <String, dynamic>{};
    final participants = (data['participants'] as List? ?? [])
        .whereType<Map>()
        .map((p) => Map<String, dynamic>.from(p))
        .where((p) => p['status'] != 'removed')
        .toList();

    final records = <String, Map<String, dynamic>>{};
    for (final p in participants) {
      final uid = (p['uid'] ?? p['userId'] ?? p['playerUid'] ?? '').toString();
      if (uid.isEmpty) continue;
      var enriched = Map<String, dynamic>.from(p);
      final currentPhoto = (enriched['photoUrl'] ?? enriched['photoURL'] ?? '').toString();
      final currentName = (enriched['displayName'] ?? enriched['name'] ?? enriched['username'] ?? '').toString();
      if (currentPhoto.isEmpty || currentName.isEmpty) {
        try {
          final userSnap = await db.collection('users').doc(uid).get();
          final userData = userSnap.data() ?? <String, dynamic>{};
          enriched = {
            ...userData,
            ...enriched,
            'displayName': currentName.isNotEmpty
                ? currentName
                : (userData['displayName'] ?? userData['username'] ?? 'لاعب'),
            'photoUrl': currentPhoto.isNotEmpty
                ? currentPhoto
                : (userData['photoUrl'] ?? userData['photoURL'] ?? ''),
          };
        } catch (_) {
          // Keep tournament snapshot if user document cannot be read.
        }
      }
      records[uid] = {
        ...enriched,
        'uid': uid,
        'points': 0.0,
        'played': 0,
        'wins': 0,
        'draws': 0,
        'losses': 0,
        'byes': 0,
        'opponents': <String>[],
        'direct': <String, double>{},
      };
    }

    final rounds = await db
        .collection('tournaments')
        .doc(widget.tournamentId)
        .collection('rounds')
        .orderBy('round')
        .get();
    final matchHistory = <Map<String, dynamic>>[];

    for (final roundDoc in rounds.docs) {
      final matches = await roundDoc.reference
          .collection('matches')
          .orderBy('matchNumber')
          .get();
      for (final matchDoc in matches.docs) {
        final m = matchDoc.data();
        final white = (m['whiteUid'] ?? '').toString();
        final black = (m['blackUid'] ?? '').toString();
        final bye = (m['byeUid'] ?? '').toString();
        final result = (m['result'] ?? '').toString();
        final confirmed = m['status'] == 'confirmed';
        matchHistory.add({
          ...m,
          'round': m['round'] ?? roundDoc.data()['round'] ?? 0,
        });
        if (!confirmed) continue;

        if (bye.isNotEmpty && records.containsKey(bye)) {
          records[bye]!['points'] =
              (records[bye]!['points'] as double) + 1.0;
          records[bye]!['byes'] = (records[bye]!['byes'] as int) + 1;
          continue;
        }
        if (!records.containsKey(white) || !records.containsKey(black)) continue;

        records[white]!['played'] = (records[white]!['played'] as int) + 1;
        records[black]!['played'] = (records[black]!['played'] as int) + 1;
        (records[white]!['opponents'] as List<String>).add(black);
        (records[black]!['opponents'] as List<String>).add(white);

        if (result == 'white_win') {
          records[white]!['points'] = (records[white]!['points'] as double) + 1;
          records[white]!['wins'] = (records[white]!['wins'] as int) + 1;
          records[black]!['losses'] = (records[black]!['losses'] as int) + 1;
          records[white]!['direct'][black] =
              ((records[white]!['direct'][black] as double?) ?? 0) + 1;
        } else if (result == 'black_win') {
          records[black]!['points'] = (records[black]!['points'] as double) + 1;
          records[black]!['wins'] = (records[black]!['wins'] as int) + 1;
          records[white]!['losses'] = (records[white]!['losses'] as int) + 1;
          records[black]!['direct'][white] =
              ((records[black]!['direct'][white] as double?) ?? 0) + 1;
        } else if (result == 'draw') {
          records[white]!['points'] =
              (records[white]!['points'] as double) + 0.5;
          records[black]!['points'] =
              (records[black]!['points'] as double) + 0.5;
          records[white]!['draws'] = (records[white]!['draws'] as int) + 1;
          records[black]!['draws'] = (records[black]!['draws'] as int) + 1;
          records[white]!['direct'][black] =
              ((records[white]!['direct'][black] as double?) ?? 0) + 0.5;
          records[black]!['direct'][white] =
              ((records[black]!['direct'][white] as double?) ?? 0) + 0.5;
        }
      }
    }

    final list = records.values.toList()
      ..sort((a, b) {
        final pointCompare =
            (b['points'] as double).compareTo(a['points'] as double);
        if (pointCompare != 0) return pointCompare;
        final winCompare = (b['wins'] as int).compareTo(a['wins'] as int);
        if (winCompare != 0) return winCompare;
        return (a['displayName'] ?? a['username'] ?? '')
            .toString()
            .compareTo((b['displayName'] ?? b['username'] ?? '').toString());
      });

    return {
      'name': data['name'] ?? 'بطولة شطرنج',
      'system': data['system'] ?? 'النظام السويسري',
      'status': data['status'] ?? 'upcoming',
      'standings': list,
      'matches': matchHistory.reversed.toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: Text('الترتيب وسجل النتائج', style: AppTextStyles.h2),
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'تعذر تحميل جدول البطولة: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            final standings =
                List<Map<String, dynamic>>.from(data['standings'] as List);
            final matches =
                List<Map<String, dynamic>>.from(data['matches'] as List);
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.surfacePurple, AppColors.surface],
                      ),
                      borderRadius:
                          BorderRadius.circular(AppShapes.largeCardRadius),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['name'].toString(),
                            style: AppTextStyles.h2),
                        const SizedBox(height: 6),
                        Text(
                          '${data['system']} · ${_status(data['status'].toString())}',
                          style: AppTextStyles.small,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('جدول المراكز والنقاط', style: AppTextStyles.h2),
                  const SizedBox(height: 8),
                  if (standings.isEmpty)
                    _empty('لا يوجد لاعبون في جدول البطولة')
                  else
                    ...List.generate(standings.length, (index) {
                      final p = standings[index];
                      final photo = (p['photoUrl'] ?? '').toString();
                      final name =
                          (p['displayName'] ?? p['username'] ?? 'لاعب')
                              .toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: index == 0
                                    ? AppColors.warning.withValues(alpha: 0.18)
                                    : AppColors.surfacePurple,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text('${index + 1}',
                                  style: AppTextStyles.bodyMedium),
                            ),
                            const SizedBox(width: 9),
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.primaryDeep,
                              backgroundImage:
                                  photo.isNotEmpty ? NetworkImage(photo) : null,
                              child: photo.isEmpty
                                  ? Text(
                                      name.isEmpty ? '؟' : name.characters.first,
                                      style: AppTextStyles.small,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 158,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'لعب ${p['played']}  ·  ف ${p['wins']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.35,
                                      color: Color(0xFFD5D7E0),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'ت ${p['draws']}  ·  خ ${p['losses']}  ·  استراحة ${p['byes']}',
                                    maxLines: 2,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: Color(0xFFB8BBC7),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _points(p['points'] as double),
                                        style: AppTextStyles.h3.copyWith(
                                          color: AppColors.primaryLighter,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Text(
                                        'نقطة',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFFD5D7E0),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 20),
                  Text('المواجهات المباشرة وسجل النتائج',
                      style: AppTextStyles.h2),
                  const SizedBox(height: 8),
                  if (matches.isEmpty)
                    _empty('لم يتم إنشاء مواجهات حتى الآن')
                  else
                    ...matches.map((m) {
                      final result = (m['result'] ?? '').toString();
                      final white = (m['whiteName'] ?? m['whiteDisplayName'] ?? 'الأبيض').toString();
                      final black = (m['blackName'] ?? m['blackDisplayName'] ?? 'الأسود').toString();
                      final bye = (m['byeName'] ?? '').toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 7),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Text('ج${m['round'] ?? '-'}',
                                style: AppTextStyles.caption),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                bye.isNotEmpty
                                    ? '$bye — استراحة'
                                    : '$white  vs  $black',
                                style: AppTextStyles.small,
                              ),
                            ),
                            Text(
                              result.isEmpty ? 'بانتظار النتيجة' : _result(result),
                              style: AppTextStyles.caption.copyWith(
                                color: result.isEmpty
                                    ? AppColors.warning
                                    : AppColors.success,
                              ),
                            ),
                            if ((m['pgn'] ?? '').toString().isNotEmpty)
                              IconButton(
                                tooltip: 'مشاهدة المباراة',
                                icon: const Icon(Icons.play_circle_outline),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => GameReviewPage(
                                      pgn: (m['pgn'] ?? '').toString(),
                                      whiteName: white,
                                      blackName: black,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _points(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : value.toString();

  String _status(String status) => switch (status) {
        'active' => 'جارية',
        'completed' => 'مكتملة',
        _ => 'قادمة',
      };

  String _result(String result) => switch (result) {
        'white_win' => 'فوز الأبيض',
        'black_win' => 'فوز الأسود',
        'draw' => 'تعادل',
        'bye' => 'استراحة',
        _ => result,
      };

  Widget _empty(String text) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text,
            textAlign: TextAlign.center, style: AppTextStyles.body),
      );
}
