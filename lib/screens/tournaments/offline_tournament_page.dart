import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chess_battle/screens/home/authenticated_home_page.dart';
import 'package:chess_battle/screens/start%20screen/start_screen.dart';

/// Local-only tournament manager. No Firebase calls are made by this page.
class OfflineTournamentPage extends StatefulWidget {
  const OfflineTournamentPage({super.key});

  @override
  State<OfflineTournamentPage> createState() => _OfflineTournamentPageState();
}

class _OfflineTournamentPageState extends State<OfflineTournamentPage> {
  static const _storageKey = 'chess_battle_offline_tournaments_v1';
  final List<Map<String, dynamic>> _tournaments = [];
  bool _loading = true;

  static const _bg = Color(0xFF090B10);
  static const _panel = Color(0xFF151923);
  static const _gold = Color(0xFFE0B45C);
  static const _muted = Color(0xFF9AA3B2);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List;
        _tournaments
          ..clear()
          ..addAll(decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
      } catch (_) {
        // Ignore a damaged local record rather than crashing the app.
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_tournaments));
  }

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, textAlign: TextAlign.right)),
    );
  }

  Future<void> _tryOnline() async {
    _notice('جاري التحقق من الاتصال بالإنترنت...');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    bool online = false;
    try {
      final request = await client
          .getUrl(Uri.parse('https://www.google.com/generate_204'))
          .timeout(const Duration(seconds: 3));
      request.followRedirects = false;
      final response = await request.close().timeout(const Duration(seconds: 3));
      await response.drain<void>();
      online = response.statusCode == HttpStatus.noContent ||
          response.statusCode == HttpStatus.ok;
    } catch (_) {
      online = false;
    } finally {
      client.close(force: true);
    }
    if (!mounted) return;
    if (!online) {
      _notice('لا يوجد اتصال إنترنت صالح. حاول مرة أخرى.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => user != null
            ? const AuthenticatedHomePage()
            : const StartPage(),
      ),
      (_) => false,
    );
  }

  Future<void> _createTournament() async {
    final name = TextEditingController();
    final rounds = ValueNotifier<int>(5);
    final format = ValueNotifier<String>('السويسري');
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _panel,
          title: const Text('بطولة محلية جديدة'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'اسم البطولة'),
              ),
              const SizedBox(height: 14),
              ValueListenableBuilder<String>(
                valueListenable: format,
                builder: (_, value, __) => DropdownButtonFormField<String>(
                  value: value,
                  decoration: const InputDecoration(labelText: 'نظام البطولة'),
                  items: const [
                    DropdownMenuItem(value: 'السويسري', child: Text('النظام السويسري')),
                    DropdownMenuItem(value: 'الدوري', child: Text('دوري — كل مواجهة مرة واحدة')),
                  ],
                  onChanged: (v) { if (v != null) format.value = v; },
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: rounds,
                builder: (_, value, __) => format.value == 'الدوري'
                    ? const SizedBox.shrink()
                    : DropdownButtonFormField<int>(
                        value: value,
                        decoration: const InputDecoration(labelText: 'عدد الجولات'),
                        items: List.generate(20, (i) => i + 1)
                            .map((n) => DropdownMenuItem(value: n, child: Text('$n جولة')))
                            .toList(),
                        onChanged: (v) { if (v != null) rounds.value = v; },
                      ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء')),
          ],
        ),
      ),
    );
    if (accepted != true) {
      name.dispose(); rounds.dispose(); format.dispose(); return;
    }
    final title = name.text.trim();
    name.dispose();
    if (title.isEmpty) {
      rounds.dispose(); format.dispose();
      _notice('اكتب اسم البطولة أولًا');
      return;
    }
    final chosenFormat = format.value;
    final chosenRounds = rounds.value;
    rounds.dispose(); format.dispose();
    final tournament = <String, dynamic>{
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'name': title,
      'format': chosenFormat,
      'roundLimit': chosenFormat == 'الدوري' ? 0 : chosenRounds,
      'createdAt': DateTime.now().toIso8601String(),
      'players': <Map<String, dynamic>>[],
      'rounds': <Map<String, dynamic>>[],
      'currentRound': 0,
    };
    setState(() => _tournaments.insert(0, tournament));
    await _save();
    if (!mounted) return;
    await _openTournament(tournament);
  }

  Future<void> _openTournament(Map<String, dynamic> tournament) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _OfflineTournamentDetails(
        tournament: tournament,
        onChanged: () async {
          await _save();
          if (mounted) setState(() {});
        },
      ),
    ));
    if (mounted) {
      await _save();
      setState(() {});
    }
  }

  Future<void> _delete(Map<String, dynamic> t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('حذف البطولة؟'),
        content: Text('سيتم حذف "${t['name']}" من هذا الجهاز.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (yes == true) {
      setState(() => _tournaments.removeWhere((x) => x['id'] == t['id']));
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('البطولات المحلية — أوفلاين'),
        actions: [
          IconButton(
            tooltip: 'الدخول إلى الوضع أونلاين',
            onPressed: _tryOnline,
            icon: const Icon(Icons.wifi_rounded),
          ),
          IconButton(tooltip: 'بطولة جديدة', onPressed: _createTournament, icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTournament,
        backgroundColor: _gold,
        foregroundColor: _bg,
        icon: const Icon(Icons.add),
        label: const Text('بطولة جديدة'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tournaments.isEmpty
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: const [
                    Icon(Icons.wifi_off_rounded, size: 58, color: _gold),
                    SizedBox(height: 16),
                    Text('أنشئ بطولة وأدرها بدون إنترنت', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text('تُحفظ الأسماء والتصنيفات والنتائج والترتيب محليًا على هذا الجهاز.', textAlign: TextAlign.center, style: TextStyle(color: _muted)),
                  ]),
                ))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: _tournaments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = _tournaments[i];
                    final players = (t['players'] as List? ?? []).length;
                    final rounds = (t['rounds'] as List? ?? []).length;
                    return Card(
                      color: _panel,
                      child: ListTile(
                        leading: const CircleAvatar(backgroundColor: _gold, child: Icon(Icons.emoji_events, color: _bg)),
                        title: Text('${t['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${t['format']} • $players لاعب • $rounds جولة', style: const TextStyle(color: _muted)),
                        onTap: () => _openTournament(t),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) { if (v == 'delete') _delete(t); },
                          itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('حذف البطولة'))],
                        ),
                      ),
                    );
                  },
                ),
    ),
  );
}

class _OfflineTournamentDetails extends StatefulWidget {
  final Map<String, dynamic> tournament;
  final Future<void> Function() onChanged;
  const _OfflineTournamentDetails({required this.tournament, required this.onChanged});

  @override
  State<_OfflineTournamentDetails> createState() => _OfflineTournamentDetailsState();
}

class _OfflineTournamentDetailsState extends State<_OfflineTournamentDetails> {
  static const _panel = Color(0xFF151923);
  static const _gold = Color(0xFFE0B45C);
  static const _muted = Color(0xFF9AA3B2);
  List<Map<String, dynamic>> get players => (widget.tournament['players'] as List? ?? [])
      .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  List<Map<String, dynamic>> get rounds => (widget.tournament['rounds'] as List? ?? [])
      .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  Future<void> _refreshSave() async {
    widget.tournament['players'] = players;
    widget.tournament['rounds'] = rounds;
    await widget.onChanged();
    if (mounted) setState(() {});
  }

  Future<void> _addPlayer() async {
    final name = TextEditingController();
    final rating = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _panel,
          title: const Text('إضافة لاعب'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم اللاعب')),
            TextField(controller: rating, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'التصنيف')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      final p = players;
      p.add({
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': name.text.trim(),
        'rating': int.tryParse(rating.text.trim()),
      });
      widget.tournament['players'] = p;
      await _refreshSave();
    }
    name.dispose(); rating.dispose();
  }

  Map<String, Map<String, dynamic>> _standings() {
    final stats = <String, Map<String, dynamic>>{};
    for (final p in players) {
      stats[p['id'].toString()] = {
        ...p, 'points': 0.0, 'played': 0, 'wins': 0, 'draws': 0, 'losses': 0,
      };
    }
    for (final r in rounds) {
      for (final m0 in (r['matches'] as List? ?? [])) {
        final m = Map<String, dynamic>.from(m0 as Map);
        final a = stats[m['a'].toString()];
        final b = stats[m['b'].toString()];
        final result = m['result']?.toString() ?? '';
        if (a != null && m['b'].toString().isEmpty && result == 'BYE') {
          a['points'] = (a['points'] as double) + 1;
          continue;
        }
        if (a == null || b == null || result.isEmpty) continue;
        a['played'] = (a['played'] as int) + 1;
        b['played'] = (b['played'] as int) + 1;
        if (result == '1-0') {
          a['points'] = (a['points'] as double) + 1; a['wins']++; b['losses']++;
        } else if (result == '0-1') {
          b['points'] = (b['points'] as double) + 1; b['wins']++; a['losses']++;
        } else if (result == '½-½') {
          a['points'] = (a['points'] as double) + .5; b['points'] = (b['points'] as double) + .5;
          a['draws']++; b['draws']++;
        }
      }
    }
    return stats;
  }

  List<Map<String, dynamic>> _makePairings() {
    final ps = players;
    if (ps.length < 2) return [];
    final stats = _standings().values.toList()
      ..sort((a, b) {
        final points = (b['points'] as double).compareTo(a['points'] as double);
        if (points != 0) return points;
        return (b['rating'] as int).compareTo(a['rating'] as int);
      });
    final already = <String>{};
    for (final r in rounds) {
      for (final m in (r['matches'] as List? ?? [])) {
        already.add('${m['a']}_${m['b']}');
        already.add('${m['b']}_${m['a']}');
      }
    }
    final unused = stats.map((p) => p['id'].toString()).toList();
    final matches = <Map<String, dynamic>>[];
    while (unused.length >= 2) {
      final a = unused.removeAt(0);
      var index = unused.indexWhere((b) => !already.contains('${a}_$b'));
      if (index < 0) index = 0;
      final b = unused.removeAt(index);
      matches.add({'a': a, 'b': b, 'result': ''});
    }
    if (unused.length == 1) matches.add({'a': unused.removeAt(0), 'b': '', 'result': 'BYE'});
    return matches;
  }

  List<Map<String, dynamic>> _roundRobinPairings() {
    final ps = players;
    if (ps.length < 2) return [];
    final rotation = ps.map((p) => p['id'].toString()).toList();
    if (rotation.length.isOdd) rotation.add('__BYE__');
    final totalRounds = rotation.length - 1;
    final roundIndex = rounds.length;
    if (roundIndex >= totalRounds) return [];

    final firstSchedule = List<String>.from(rotation);
    for (var r = 0; r < roundIndex; r++) {
      final last = firstSchedule.removeLast();
      firstSchedule.insert(1, last);
    }

    final matches = <Map<String, dynamic>>[];
    for (var i = 0; i < firstSchedule.length ~/ 2; i++) {
      var a = firstSchedule[i];
      var b = firstSchedule[firstSchedule.length - 1 - i];
      if (a == '__BYE__' || b == '__BYE__') {
        final playerId = a == '__BYE__' ? b : a;
        matches.add({'a': playerId, 'b': '', 'result': 'BYE'});
      } else {
        matches.add({'a': a, 'b': b, 'result': ''});
      }
    }
    return matches;
  }

  Future<void> _generateRound() async {
    final ps = players;
    if (ps.length < 2) { _notice('أضف لاعبين اثنين على الأقل'); return; }
    final isSwiss = widget.tournament['format'] == 'السويسري';
    final limit = (widget.tournament['roundLimit'] as num?)?.toInt() ?? 0;
    if (isSwiss && rounds.length >= limit) { _notice('وصلت للحد المحدد من الجولات'); return; }
    final matches = isSwiss ? _makePairings() : _roundRobinPairings();
    if (matches.isEmpty) { _notice('اكتملت مواجهات هذه البطولة'); return; }
    final rs = rounds;
    rs.add({
      'number': rs.length + 1,
      'createdAt': DateTime.now().toIso8601String(),
      'matches': matches,
    });
    widget.tournament['rounds'] = rs;
    widget.tournament['currentRound'] = rs.length;
    await _refreshSave();
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message,style: TextStyle(color: Colors.white),)));
  }

  Future<void> _setResult(Map<String, dynamic> match, String result) async {
    match['result'] = result;
    await _refreshSave();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _standings().values.toList()
      ..sort((a, b) {
        final c = (b['points'] as double).compareTo(a['points'] as double);
        return c != 0 ? c : (b['rating'] as int).compareTo(a['rating'] as int);
      });
    final ps = players;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF090B10),
        appBar: AppBar(
          backgroundColor: const Color(0xFF090B10),
          title: Text('${widget.tournament['name']}'),
          actions: [IconButton(onPressed: _addPlayer, icon: const Icon(Icons.person_add_alt_1), tooltip: 'إضافة لاعب')],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _gold, foregroundColor: const Color(0xFF090B10),
          onPressed: _generateRound, icon: const Icon(Icons.autorenew), label: const Text('إنشاء جولة'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 92),
          children: [
            Card(color: _panel, child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const Icon(Icons.wifi_off, color: _gold),
                const SizedBox(width: 10),
                Expanded(child: Text('${widget.tournament['format']} • ${ps.length} لاعب • ${rounds.length} جولة', style: const TextStyle(color: _muted))),
              ]),
            )),
            _section('اللاعبون', trailing: TextButton.icon(onPressed: _addPlayer, icon: const Icon(Icons.add), label: const Text('إضافة'))),
            if (ps.isEmpty) const Text('أضف اللاعبين يدويًا لتبدأ.', style: TextStyle(color: _muted)),
            ...ps.map((p) => Card(
              color: _panel,
              child: ListTile(
                leading: CircleAvatar(backgroundColor: _gold, foregroundColor: Colors.black, child: Text((p['name'] as String).isNotEmpty ? (p['name'] as String).characters.first : '?')),
                title: Text('${p['name']}'),
                subtitle: Text('التصنيف: ${p['rating']}'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async {
                  final next = players..removeWhere((x) => x['id'] == p['id']);
                  widget.tournament['players'] = next;
                  await _refreshSave();
                }),
              ),
            )),
            _section('الجولات والنتائج'),
            if (rounds.isEmpty) const Text('لم تُنشأ جولات بعد.', style: TextStyle(color: _muted)),
            ...rounds.map((r) {
              final matches = (r['matches'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
              return Card(
                color: _panel,
                child: ExpansionTile(
                  title: Text('الجولة ${r['number']}'),
                  children: matches.map((m) {
                    final aMatches = ps.where((p) => p['id'] == m['a']);
                    final bMatches = ps.where((p) => p['id'] == m['b']);
                    final a = aMatches.isEmpty ? null : aMatches.first;
                    final b = bMatches.isEmpty ? null : bMatches.first;
                    final bye = m['b'] == '';
                    return ListTile(
                      title: Text('${a?['name'] ?? 'لاعب محذوف'}  ${bye ? '— راحة' : '× ${b?['name'] ?? 'لاعب محذوف'}'}'),
                      subtitle: Text(bye ? 'نقطة راحة' : 'النتيجة: ${m['result'].toString().isEmpty ? 'لم تُسجل' : m['result']}'),
                      trailing: bye ? const Icon(Icons.check_circle_outline, color: _gold) : DropdownButton<String>(
                        value: (m['result']?.toString().isNotEmpty == true && ['1-0','½-½','0-1'].contains(m['result'])) ? m['result'] as String : '',
                        hint: const Text('النتيجة'),
                        items: const [
                          DropdownMenuItem(value: '', child: Text('لم تُسجل')),
                          DropdownMenuItem(value: '1-0', child: Text('فوز الأبيض')),
                          DropdownMenuItem(value: '½-½', child: Text('تعادل')),
                          DropdownMenuItem(value: '0-1', child: Text('فوز الأسود')),
                        ],
                        onChanged: (v) { if (v != null) _setResult(m, v); },
                      ),
                    );
                  }).toList(),
                ),
              );
            }),
            _section('الترتيب والإحصائيات'),
            Card(
              color: _panel,
              child: Column(children: [
                const ListTile(title: Text('الترتيب'), subtitle: Text('النقاط • لعب • فوز • تعادل • خسارة', style: TextStyle(color: _muted))),
                const Divider(height: 1),
                ...stats.asMap().entries.map((entry) {
                  final s = entry.value;
                  return ListTile(
                    leading: CircleAvatar(backgroundColor: entry.key == 0 ? _gold : Colors.white12, child: Text('${entry.key + 1}', style: TextStyle(color: entry.key == 0 ? Colors.black : Colors.white))),
                    title: Text('${s['name']}'),
                    subtitle: Text('${s['points']} نقطة • ${s['played']} لعب • ${s['wins']} فوز • ${s['draws']} تعادل • ${s['losses']} خسارة'),
                    trailing: Text('${s['rating']}', style: const TextStyle(color: _muted)),
                  );
                }),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
      if (trailing != null) trailing,
    ]),
  );
}
