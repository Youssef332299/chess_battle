import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TournamentService {
  TournamentService._();
  static final TournamentService instance = TournamentService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _rounds(String id) =>
      _db.collection('tournaments').doc(id).collection('rounds');
  CollectionReference<Map<String, dynamic>> _matches(String id, int round) =>
      _rounds(id).doc('round_$round').collection('matches');

  int totalRounds({required String system, required int players}) {
    switch (system) {
      case 'الدوري ذهاب وإياب': return max(1, (players.isOdd ? players : players - 1) * 2);
      case 'دوري كامل': return max(1, players.isOdd ? players : players - 1);
      case 'النظام الإقصائي': return max(1, (log(players) / ln2).ceil());
      default: return max(1, (log(players) / ln2).ceil());
    }
  }

  Future<void> startTournament(String tournamentId) async {
    var didStart = false;
    final ref = _db.collection('tournaments').doc(tournamentId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('البطولة غير موجودة');
      final data = snap.data()!;
      if (data['createdBy'] != _auth.currentUser?.uid) throw Exception('المنظم فقط يمكنه بدء البطولة');
      if (data['status'] == 'active') return;
      final players = (data['participants'] as List? ?? []).whereType<Map>().map((e) => Map<String,dynamic>.from(e)).where((p) => p['status'] != 'removed').toList();
      if (players.length < 4) throw Exception('يجب وجود 4 لاعبين على الأقل');
      final system = (data['system'] ?? 'النظام السويسري').toString();
      tx.update(ref, {'status':'active','currentRound':1,'totalRounds': system == 'النظام السويسري'
          ? ((data['totalRounds'] as num?)?.toInt() ?? totalRounds(system: system, players: players.length))
          : totalRounds(system: system, players: players.length),'startedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
      didStart = true;
    });
    if (!didStart) return;
    final snap = await ref.get();
    final data = snap.data()!;
    final players = (data['participants'] as List? ?? []).whereType<Map>().map((e) => Map<String,dynamic>.from(e)).where((p) => p['status'] != 'removed').toList();
    await _generateRound(tournamentId, 1, players, (data['system'] ?? '').toString(), const []);
  }

  Future<void> _generateRound(String tournamentId, int round, List<Map<String,dynamic>> players, String system, List<String> previousPairs) async {
    final matchesRef = _matches(tournamentId, round);
    final existing = await matchesRef.limit(1).get();
    if (existing.docs.isNotEmpty) return;
    List<Map<String,dynamic>> pairings;
    if (system == 'النظام الإقصائي') {
      pairings = _knockout(players, round);
    } else if (system == 'دوري كامل' || system == 'الدوري ذهاب وإياب') {
      pairings = _roundRobin(players, round, system == 'الدوري ذهاب وإياب');
    } else {
      pairings = _swiss(players, previousPairs, round);
    }
    final batch = _db.batch();
    for (var i=0; i<pairings.length; i++) {
      final p = pairings[i];
      final doc = matchesRef.doc('table_${(i+1).toString().padLeft(3,'0')}');
      batch.set(doc, {
        'matchNumber': i+1, 'round':round,
        'whiteUid':p['whiteUid'], 'whiteName':p['whiteName'], 'whiteUsername':p['whiteUsername'] ?? '',
        'blackUid':p['blackUid'], 'blackName':p['blackName'], 'blackUsername':p['blackUsername'] ?? '',
        'byeUid':p['byeUid'], 'byeName':p['byeName'],
        'whiteColor':'white','blackColor':'black','status':p['byeUid'] != null ? 'confirmed' : 'pending',
        'result':p['byeUid'] != null ? 'bye' : null,
        'whiteScore':p['byeUid'] != null ? 1 : 0, 'blackScore':0,
        'winnerUid':p['byeUid'], 'winnerClaimUid':null,'winnerClaimName':null,
        'drawClaims':[],'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),
      });
    }
    batch.set(_rounds(tournamentId).doc('round_$round'), {'round':round,'status':'active','matchCount':pairings.length,'createdAt':FieldValue.serverTimestamp(),'completedAt':null});
    await batch.commit();
  }

  List<Map<String,dynamic>> _swiss(List<Map<String,dynamic>> input, List<String> previousPairs, int round) {
    final players = [...input]..sort((a,b) => ((b['points'] as num?)?.toDouble() ?? 0).compareTo((a['points'] as num?)?.toDouble() ?? 0));
    Map<String,dynamic>? bye;
    if (players.length.isOdd) {
      var byeIndex = players.lastIndexWhere((p) => p['hadBye'] != true);
      if (byeIndex < 0) byeIndex = players.length - 1;
      bye = players.removeAt(byeIndex);
    }
    final out=<Map<String,dynamic>>[];
    while(players.isNotEmpty) {
      final white=players.removeAt(0);
      var idx=players.indexWhere((p) => !previousPairs.contains(_pairKey(white['uid'].toString(),p['uid'].toString())));
      if(idx<0) idx=0;
      final black=players.removeAt(idx);
      final swap = (round + out.length).isOdd;
      out.add(_pair(swap ? black : white, swap ? white : black));
    }
    if(bye!=null) out.add({'whiteUid':null,'whiteName':null,'blackUid':null,'blackName':null,'byeUid':bye['uid'],'byeName':bye['displayName']});
    return out;
  }

  List<Map<String,dynamic>> _roundRobin(List<Map<String,dynamic>> input, int round, bool doubleRound) {
    final players = [...input];
    if (players.length.isOdd) players.add({'uid':'__BYE__','displayName':'استراحة','username':''});
    final n=players.length; final baseRounds=n-1;
    final cycle=doubleRound && round>baseRounds;
    final r=doubleRound ? ((round-1)%baseRounds)+1 : round;
    final fixed=players.first;
    final rotating=players.sublist(1);
    for(var i=1;i<r;i++){ rotating.insert(0,rotating.removeLast()); }
    final arranged=[fixed,...rotating];
    final out=<Map<String,dynamic>>[];
    for(var i=0;i<n~/2;i++) {
      var a=arranged[i], b=arranged[n-1-i];
      if(a['uid']=='__BYE__'||b['uid']=='__BYE__') { final bye=a['uid']=='__BYE__'?b:a; out.add({'whiteUid':null,'whiteName':null,'blackUid':null,'blackName':null,'byeUid':bye['uid'],'byeName':bye['displayName']}); continue; }
      if(cycle || (round+i).isOdd) { final t=a; a=b; b=t; }
      out.add(_pair(a,b));
    }
    return out;
  }

  List<Map<String,dynamic>> _knockout(List<Map<String,dynamic>> players, int round) {
    final list=[...players];
    final out=<Map<String,dynamic>>[];
    while(list.length>=2) { final a=list.removeAt(0), b=list.removeLast(); out.add(_pair(a,b)); }
    if(list.isNotEmpty) out.add({'whiteUid':null,'whiteName':null,'blackUid':null,'blackName':null,'byeUid':list.first['uid'],'byeName':list.first['displayName']});
    return out;
  }

  Map<String,dynamic> _pair(Map<String,dynamic> a, Map<String,dynamic> b) {
    return {'whiteUid':a['uid'],'whiteName':a['displayName'] ?? a['username'] ?? 'لاعب','whiteUsername':a['username'] ?? '', 'blackUid':b['uid'],'blackName':b['displayName'] ?? b['username'] ?? 'لاعب','blackUsername':b['username'] ?? '', 'byeUid':null,'byeName':null};
  }
  String _pairKey(String a,String b) => ([a,b]..sort()).join('|');

  Future<void> claimWin({required String tournamentId, required int round, required String matchId}) async {
    final uid=_auth.currentUser?.uid; if(uid==null) throw Exception('سجّل الدخول أولًا');
    final ref=_matches(tournamentId,round).doc(matchId);
    await _db.runTransaction((tx) async {
      final s=await tx.get(ref); if(!s.exists) throw Exception('المباراة غير موجودة'); final d=s.data()!;
      if(d['status']=='confirmed') throw Exception('تم اعتماد نتيجة هذه المباراة بالفعل');
      if(uid!=d['whiteUid'] && uid!=d['blackUid']) throw Exception('أنت لست أحد لاعبي هذه المباراة');
      if(d['winnerClaimUid']!=null) throw Exception('تم إرسال طلب نتيجة لهذه المباراة بالفعل، لا يمكن إرسال طلب فوز آخر');
      if((d['drawClaims'] as List? ?? []).isNotEmpty) throw Exception('يوجد طلب تعادل قيد التأكيد');
      tx.update(ref, {'winnerClaimUid':uid,'winnerClaimName':_auth.currentUser?.displayName ?? 'لاعب','status':'win_pending','updatedAt':FieldValue.serverTimestamp()});
    });
  }

  Future<void> claimDraw({required String tournamentId, required int round, required String matchId}) async {
    final uid=_auth.currentUser?.uid; if(uid==null) throw Exception('سجّل الدخول أولًا');
    final ref=_matches(tournamentId,round).doc(matchId);
    await _db.runTransaction((tx) async {
      final s=await tx.get(ref); if(!s.exists) throw Exception('المباراة غير موجودة'); final d=s.data()!;
      if(d['status']=='confirmed') throw Exception('تم اعتماد نتيجة هذه المباراة بالفعل');
      if(uid!=d['whiteUid'] && uid!=d['blackUid']) throw Exception('أنت لست أحد لاعبي هذه المباراة');
      if(d['winnerClaimUid']!=null) throw Exception('تم إرسال طلب فوز بالفعل؛ لا يمكن إرسال تعادل');
      final claims=List<String>.from(d['drawClaims'] ?? []);
      if(claims.contains(uid)) throw Exception('أنت أرسلت طلب التعادل بالفعل');
      claims.add(uid);
      if(claims.length>=2) {
        tx.update(ref, {'drawClaims':claims,'status':'confirmed','result':'draw','whiteScore':0.5,'blackScore':0.5,'winnerUid':null,'confirmedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
      } else {
        tx.update(ref, {'drawClaims':claims,'status':'draw_pending','updatedAt':FieldValue.serverTimestamp()});
      }
    });
  }

  Future<void> organizerApproveWin({required String tournamentId, required int round, required String matchId}) async {
    final uid=_auth.currentUser?.uid; final tRef=_db.collection('tournaments').doc(tournamentId); final mRef=_matches(tournamentId,round).doc(matchId);
    await _db.runTransaction((tx) async {
      final ts=await tx.get(tRef); final ms=await tx.get(mRef);
      if(!ts.exists||!ms.exists) throw Exception('البطولة أو المباراة غير موجودة');
      if(ts.data()!['createdBy']!=uid) throw Exception('المنظم فقط يمكنه اعتماد النتيجة');
      final m=ms.data()!; if(m['status']!='win_pending') throw Exception('لا يوجد طلب فوز بانتظار الاعتماد');
      final winner=m['winnerClaimUid']; final scoreWhite=winner==m['whiteUid']?1.0:0.0; final scoreBlack=winner==m['blackUid']?1.0:0.0;
      tx.update(mRef, {'status':'confirmed','result':winner==m['whiteUid']?'white_win':'black_win','winnerUid':winner,'whiteScore':scoreWhite,'blackScore':scoreBlack,'confirmedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    });
  }

  Future<void> rejectWinClaim({required String tournamentId, required int round, required String matchId}) async {
    final uid=_auth.currentUser?.uid; final tRef=_db.collection('tournaments').doc(tournamentId); final mRef=_matches(tournamentId,round).doc(matchId);
    await _db.runTransaction((tx) async { final ts=await tx.get(tRef); final ms=await tx.get(mRef); if(ts.data()?['createdBy']!=uid) throw Exception('المنظم فقط يمكنه رفض الطلب'); if(ms.data()?['status']!='win_pending') throw Exception('لا يوجد طلب بانتظار المراجعة'); tx.update(mRef, {'status':'pending','winnerClaimUid':null,'winnerClaimName':null,'updatedAt':FieldValue.serverTimestamp()}); });
  }

  Future<void> advanceRound(String tournamentId) async {
    final uid = _auth.currentUser?.uid;
    final tournamentRef = _db.collection('tournaments').doc(tournamentId);
    final tournamentSnap = await tournamentRef.get();
    if (!tournamentSnap.exists) throw Exception('البطولة غير موجودة');
    final data = tournamentSnap.data()!;
    if (data['createdBy'] != uid) throw Exception('المنظم فقط يمكنه الانتقال للجولة التالية');
    if (data['status'] != 'active') throw Exception('البطولة ليست جارية');
    final round = (data['currentRound'] as num?)?.toInt() ?? 1;
    final matches = await _matches(tournamentId, round).get();
    if (matches.docs.isEmpty) throw Exception('لا توجد مواجهات في هذه الجولة');
    if (matches.docs.any((doc) => doc.data()['status'] != 'confirmed')) {
      throw Exception('لا يمكن بدء الجولة التالية قبل اعتماد نتائج كل المباريات');
    }
    await _refreshRoundState(tournamentId, round);
  }

  Future<void> _refreshRoundState(String tournamentId,int round) async {
    final existingRound = await _rounds(tournamentId).doc('round_$round').get();
    if (existingRound.data()?['status'] == 'completed') return;
    final matches=await _matches(tournamentId,round).get();
    if(matches.docs.isEmpty || matches.docs.any((d)=>d.data()['status']!='confirmed')) return;
    final roundRef=_rounds(tournamentId).doc('round_$round');
    await roundRef.set({'status':'completed','completedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
    final tRef=_db.collection('tournaments').doc(tournamentId); final t=await tRef.get(); final d=t.data()??{};
    final total=(d['totalRounds'] as num?)?.toInt()??1;
    if(round>=total) {
      await tRef.update({'status':'completed','completedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
      String? championUid;
      if ((d['system'] ?? '') != 'النظام الإقصائي') {
        final standings = <String,double>{};
        final all=await _rounds(tournamentId).get();
        for(final rd in all.docs) { final allMatches=await rd.reference.collection('matches').get(); for(final doc in allMatches.docs) { final m=doc.data(); final w=m['whiteUid']?.toString(), b=m['blackUid']?.toString(), bye=m['byeUid']?.toString(); if(w!=null) standings[w]=(standings[w]??0)+((m['whiteScore'] as num?)?.toDouble()??0); if(b!=null) standings[b]=(standings[b]??0)+((m['blackScore'] as num?)?.toDouble()??0); if(bye!=null) standings[bye]=(standings[bye]??0)+1; } }
        if (standings.isNotEmpty) championUid=standings.entries.reduce((a,b)=>a.value>=b.value?a:b).key;
      } else if (matches.docs.isNotEmpty) { final winners=matches.docs.map((x)=>x.data()['winnerUid']?.toString()).whereType<String>().where((x)=>x.isNotEmpty).toList(); championUid=winners.isEmpty?null:winners.first; }
      await tRef.update({'winnerUid':championUid,'completedAt':FieldValue.serverTimestamp()});
      return;
    }
    final next=round+1;
    var players=(d['participants'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
    final scores=<String,double>{}; final previous=<String>[]; final byePlayers=<String>{};
    final allRounds=await _rounds(tournamentId).get();
    for(final roundDoc in allRounds.docs) {
      final rnum=(roundDoc.data()['round'] as num?)?.toInt()??0;
      if(rnum>round) continue;
      final priorMatches=await roundDoc.reference.collection('matches').get();
      for(final doc in priorMatches.docs) {
        final m=doc.data(); final w=m['whiteUid']?.toString(), b=m['blackUid']?.toString();
        if(w!=null) scores[w]=(scores[w]??0)+((m['whiteScore'] as num?)?.toDouble()??0);
        if(b!=null) scores[b]=(scores[b]??0)+((m['blackScore'] as num?)?.toDouble()??0);
        final bye=m['byeUid']?.toString(); if(bye!=null&&bye.isNotEmpty){scores[bye]=(scores[bye]??0)+1;byePlayers.add(bye);}
        if(w!=null&&b!=null) previous.add(_pairKey(w,b));
      }
    }
    final system=(d['system']??'').toString();
    if(system=='النظام الإقصائي') {
      final winnerIds=<String>{};
      for(final doc in matches.docs) { final m=doc.data(); final winner=(m['winnerUid']??m['byeUid'])?.toString(); if(winner!=null&&winner.isNotEmpty) winnerIds.add(winner); }
      players=players.where((p)=>winnerIds.contains(p['uid']?.toString())).toList();
    } else {
      for(final p in players) { final id=p['uid']?.toString()??''; p['points']=scores[id]??0; p['hadBye']=byePlayers.contains(id); }
    }
    await tRef.update({'currentRound':next,'updatedAt':FieldValue.serverTimestamp()});
    await _generateRound(tournamentId,next,players,system,previous);
  }

  Future<void> editPreviousRoundResult({required String tournamentId, required int round, required String matchId, required String result}) async {
    final uid=_auth.currentUser?.uid; final tRef=_db.collection('tournaments').doc(tournamentId); final t=await tRef.get(); final d=t.data()??{};
    if(d['createdBy']!=uid) throw Exception('المنظم فقط يمكنه تعديل النتائج');
    final current=(d['currentRound'] as num?)?.toInt()??1;
    if(round != current-1) throw Exception('يمكن تعديل نتائج الجولة السابقة فقط');
    final ref=_matches(tournamentId,round).doc(matchId); final s=await ref.get(); if(!s.exists) throw Exception('المباراة غير موجودة'); final m=s.data()!;
    final w=m['whiteUid'], b=m['blackUid'];
    final Map<String,dynamic> values;
    switch(result) { case 'white_win': values={'result':result,'winnerUid':w,'whiteScore':1.0,'blackScore':0.0}; break; case 'black_win': values={'result':result,'winnerUid':b,'whiteScore':0.0,'blackScore':1.0}; break; default: values={'result':'draw','winnerUid':null,'whiteScore':0.5,'blackScore':0.5}; }
    await ref.update({...values,'status':'confirmed','editedBy':uid,'editedAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    await tRef.collection('auditLog').add({'action':'edit_previous_round_result','round':round,'matchId':matchId,'oldResult':m['result'],'newResult':values['result'],'by':uid,'at':FieldValue.serverTimestamp()});
  }
}
