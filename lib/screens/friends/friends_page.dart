import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final _search = TextEditingController();
  bool _busy = false;
  String _query = '';
  String _normalizedQuery = '';

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get _friends =>
      FirebaseFirestore.instance.collection('users').doc(_uid).collection(
          'friends');

  CollectionReference<Map<String, dynamic>> get _requests =>
      FirebaseFirestore.instance.collection('friendRequests');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final normalized = value.trim().replaceAll('@', '').toLowerCase();
    setState(() {
      _query = value;
      _normalizedQuery = normalized;
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _suggestionsStream() {
    final q = _normalizedQuery;
    if (q.isEmpty) {
      return FirebaseFirestore.instance
        .collection('usernames')
        .limit(1)
        .snapshots();
    }
    return FirebaseFirestore.instance.collection('usernames')
        .orderBy(FieldPath.documentId)
        .startAt([q]).endAt(['$q\uf8ff']).limit(8).snapshots();
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(text, style: TextStyle(color: Colors.white),textAlign: TextAlign.right),
        backgroundColor: AppColors.surface,
        behavior: SnackBarBehavior.floating));
  }

  Future<void> _sendRequest() async {
    final username = _query.trim().toLowerCase();
    if (username.isEmpty) {
      _message('اكتب اسم المستخدم أولًا');
      return;
    }
    setState(() => _busy = true);
    try {
      final found = await FirebaseFirestore.instance
          .collection('usernames')
          .doc(username)
          .get();
      if (!found.exists) {
        _message('لم يتم العثور على هذا المستخدم');
        return;
      }
      final target = (found.data()?['uid'] ?? '').toString();
      if (target.isEmpty || target == _uid) {
        _message('لا يمكنك إضافة نفسك');
        return;
      }
      final friend = await _friends.doc(target).get();
      if (friend.exists) {
        _message('هذا اللاعب موجود في أصدقائك بالفعل');
        return;
      }
      final requestId = '${_uid}_$target';
      final reverseId = '${target}_$_uid';
      final reverse = await _requests.doc(reverseId).get();
      if (reverse.exists && reverse.data()?['status'] == 'pending') {
        await _accept(reverseId, Map<String, dynamic>.from(reverse.data()!));
        _message('تم قبول طلب الصداقة المتبادل');
        return;
      }
      final me = await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .get();
      await _requests.doc(requestId).set({
        'fromUid': _uid,
        'toUid': target,
        'fromUsername': me.data()?['username'] ?? '',
        'fromName': me.data()?['displayName'] ?? 'لاعب',
        'fromPhotoUrl': me.data()?['photoUrl'] ?? '',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp()
      });
      _message('تم إرسال طلب الصداقة');
    } catch (e) {
      _message('تعذر إرسال الطلب: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept(String id, Map<String, dynamic> request) async {
    final from = (request['fromUid'] ?? '').toString();
    final me = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .get();
    final other = await FirebaseFirestore.instance
        .collection('users')
        .doc(from)
        .get();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(_friends.doc(from), {
      'uid': from,
      'username': other.data()?['username'] ?? request['fromUsername'] ?? '',
      'displayName': other.data()?['displayName'] ?? request['fromName'] ??
          'لاعب',
      'photoUrl': other.data()?['photoUrl'] ?? '',
      'addedAt': FieldValue.serverTimestamp()
    });
    batch.set(
        FirebaseFirestore.instance.collection('users').doc(from).collection(
            'friends').doc(_uid), {
      'uid': _uid,
      'username': me.data()?['username'] ?? '',
      'displayName': me.data()?['displayName'] ?? 'لاعب',
      'photoUrl': me.data()?['photoUrl'] ?? '',
      'addedAt': FieldValue.serverTimestamp()
    });
    batch.update(_requests.doc(id),
        {'status': 'accepted', 'acceptedAt': FieldValue.serverTimestamp()});
    await batch.commit();
  }

  Future<void> _respond(String id, Map<String, dynamic> data,
      bool accept) async {
    try {
      if (accept) {
        await _accept(id, data);
      } else {
        await _requests.doc(id).update({
          'status': 'rejected',
          'respondedAt': FieldValue.serverTimestamp()
        });
      }
      _message(accept ? 'تم قبول طلب الصداقة' : 'تم رفض الطلب');
    } catch (e) {
      _message('تعذر تنفيذ الطلب: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.rtl,
        child: Scaffold(backgroundColor: AppColors.background,
            appBar: AppBar(backgroundColor: AppColors.background,
                title: Text('الأصدقاء', style: AppTextStyles.h2),
                iconTheme: const IconThemeData(color: AppColors.textPrimary)),
            body: ListView(padding: const EdgeInsets.all(16), children: [
              Container(padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppShapes.cardRadius),
                      border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('إضافة صديق باسم المستخدم',
                            style: AppTextStyles.h3),
                        const SizedBox(height: 10),
                        Column(children: [
                          Row(children: [
                            Expanded(child: TextField(controller: _search,
                                onChanged: _onSearchChanged,
                                autocorrect: false,
                                enableSuggestions: false,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (_) => _sendRequest(),
                                decoration: const InputDecoration(
                                    hintText: 'مثال: Ahmed123',
                                    prefixIcon: Icon(Icons.search),
                                    filled: true,
                                    fillColor: AppColors.background,
                                    border: OutlineInputBorder()))),
                            const SizedBox(width: 8),
                            FilledButton(onPressed: _busy ? null : _sendRequest,
                                child: _busy ? const SizedBox(width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)) : const Icon(
                                    Icons.person_add_alt_1))
                          ]),
                          if(_normalizedQuery.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            StreamBuilder<QuerySnapshot<Map<String,
                                dynamic>>>(stream: _suggestionsStream(),
                                builder: (context, snapshot) {
                                  if (snapshot.hasError) return Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Text(
                                          'تعذر تحميل الاقتراحات. تأكد من وجود usernameLower في مستندات users.',
                                          style: AppTextStyles.small));
                                  if (!snapshot.hasData) return const Padding(
                                      padding: EdgeInsets.all(10),
                                      child: Center(child: SizedBox(width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))));
                                  final docs = snapshot.data!
                                      .docs
                                      .where((doc) =>
                                  (doc.data()['uid'] ?? '').toString() != _uid)
                                      .toList();
                                  if (docs.isEmpty) return Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Text('لا توجد اقتراحات مطابقة',
                                          style: AppTextStyles.small,
                                          textAlign: TextAlign.center));
                                  return Container(decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: AppColors.border)),
                                      child: Column(children: docs.map((doc) {
                                        final indexData = doc.data();
                                        final username = (indexData['username'] ??
                                            doc.id).toString();
                                        final uid = (indexData['uid'] ?? '')
                                            .toString();
                                        return FutureBuilder<
                                            DocumentSnapshot<
                                                Map<String, dynamic>>>(
                                            future: FirebaseFirestore.instance
                                                .collection('users')
                                                .doc(uid)
                                                .get(),
                                            builder: (context, profile) {
                                              final d = profile.data?.data() ??
                                                  <String, dynamic>{};
                                              final name = (d['displayName'] ??
                                                  username).toString();
                                              final url = (d['photoUrl'] ?? '')
                                                  .toString();
                                              return Material(color: AppColors
                                                  .background,
                                                  borderRadius: BorderRadius
                                                      .circular(10),
                                                  child: ListTile(dense: true,
                                                      leading: CircleAvatar(
                                                          backgroundColor: AppColors
                                                              .primaryDeep,
                                                          backgroundImage: url
                                                              .isEmpty
                                                              ? null
                                                              : NetworkImage(
                                                              url),
                                                          child: url.isEmpty
                                                              ? Text(name
                                                              .isEmpty
                                                              ? '؟'
                                                              : name.characters
                                                              .first,
                                                              style: AppTextStyles
                                                                  .bodyMedium)
                                                              : null),
                                                      title: Text(name,
                                                          style: AppTextStyles
                                                              .bodyMedium),
                                                      subtitle: Text(
                                                          '@$username',
                                                          style: AppTextStyles
                                                              .caption),
                                                      trailing: const Icon(Icons
                                                          .person_add_alt_1,
                                                          color: AppColors
                                                              .primaryLight),
                                                      onTap: () {
                                                        _search.text = username;
                                                        _onSearchChanged(
                                                            username);
                                                        FocusScope
                                                            .of(context)
                                                            .unfocus();
                                                      }));
                                            });
                                      }).toList()));
                                })
                          ]
                        ])
                      ])),
              const SizedBox(height: 18),
              Text('طلبات الصداقة الواردة', style: AppTextStyles.h3),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _requests.where('toUid', isEqualTo: _uid).snapshots(),
                  builder: (context, s) {
                    if (s.hasError) return Text(
                        'تعذر تحميل الطلبات: ${s.error}',
                        style: AppTextStyles.small);
                    if (!s.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final docs = s.data!.docs.where((doc) =>
                    doc.data()['status'] == 'pending').toList();
                    if (docs.isEmpty) return _empty('لا توجد طلبات جديدة');
                    return Column(children: docs.map((doc) {
                      final d = doc.data();
                      return _requestCard(doc.id, d);
                    }).toList());
                  }),
              const SizedBox(height: 18),
              Text('أصدقائي', style: AppTextStyles.h3),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _friends.snapshots(), builder: (context, s) {
                if (!s.hasData)
                  return const Center(child: CircularProgressIndicator());
                if (s.data!.docs.isEmpty) return _empty('لم تضف أصدقاء بعد');
                return Column(children: s.data!
                    .docs
                    .map((doc) => _friendCard(doc.data()))
                    .toList());
              }),
            ])));
  }

  Widget _requestCard(String id, Map<String, dynamic>d) =>
      Container(margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border)),
          child: Row(children: [
            _avatar(d['fromName']?.toString() ?? 'لاعب',
                d['fromPhotoUrl']?.toString() ?? d['photoUrl']?.toString() ??
                    ''),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d['fromName']?.toString() ?? 'لاعب',
                      style: AppTextStyles.bodyMedium),
                  Text('@${d['fromUsername'] ?? ''}',
                      style: AppTextStyles.caption)
                ])),
            IconButton(onPressed: () => _respond(id, d, false),
                icon: const Icon(Icons.close, color: AppColors.danger)),
            IconButton(onPressed: () => _respond(id, d, true),
                icon: const Icon(Icons.check_circle, color: AppColors.success))
          ]));

  Future<void> _manageFriend(Map<String, dynamic> friend) async {
    final friendUid = (friend['uid'] ?? '').toString();
    if (friendUid.isEmpty) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.person_remove_alt_1_outlined),
            title: const Text('حذف من الأصدقاء'),
            onTap: () => Navigator.pop(ctx, 'remove'),
          ),
          ListTile(
            leading: const Icon(Icons.block, color: AppColors.danger),
            title: const Text('حظر المستخدم'),
            onTap: () => Navigator.pop(ctx, 'block'),
          ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: const Text('الإبلاغ عن المستخدم'),
            onTap: () => Navigator.pop(ctx, 'report'),
          ),
        ]),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'report') {
      final reasonController = TextEditingController();
      final reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('الإبلاغ عن المستخدم'),
          content: TextField(
            controller: reasonController,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'اكتب سبب البلاغ'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, reasonController.text.trim()),
              child: const Text('إرسال البلاغ'),
            ),
          ],
        ),
      );
      reasonController.dispose();
      if (reason == null || reason.isEmpty) return;
      try {
        await FirebaseFirestore.instance.collection('userReports').add({
          'reporterUid': _uid,
          'reportedUid': friendUid,
          'reason': reason,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
        _message('تم إرسال البلاغ للمراجعة');
      } catch (_) {
        _message('تعذر إرسال البلاغ. تحقق من قواعد Firestore.');
      }
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(action == 'remove' ? 'حذف صديق' : 'حظر مستخدم'),
        content: Text(action == 'remove'
            ? 'هل تريد حذف هذا الصديق من قائمتك؟'
            : 'هل تريد حظر هذا المستخدم؟ سيتم حذفه من الأصدقاء أيضًا.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.delete(_friends.doc(friendUid));
      batch.delete(db.collection('users').doc(friendUid)
          .collection('friends').doc(_uid));
      if (action == 'block') {
        batch.set(db.collection('users').doc(_uid)
            .collection('blockedUsers').doc(friendUid), {
          'uid': friendUid,
          'username': friend['username'] ?? '',
          'displayName': friend['displayName'] ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      _message(action == 'remove' ? 'تم حذف الصديق' : 'تم حظر المستخدم');
    } catch (_) {
      _message('تعذر تنفيذ العملية. تحقق من قواعد Firestore.');
    }
  }

  Widget _friendCard(Map<String, dynamic> d) {
    final friendUid = (d['uid'] ?? '').toString();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(friendUid).snapshots(),
      builder: (context, snapshot) {
        final live = snapshot.data?.data() ?? <String, dynamic>{};
        final name = (live['displayName'] ?? d['displayName'] ?? 'لاعب').toString();
        final username = (live['username'] ?? d['username'] ?? '').toString();
        final photo = (live['photoUrl'] ?? d['photoUrl'] ?? '').toString();
        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PlayerProfilePage(uid: friendUid)),
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(children: [
              _avatar(name, photo),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.bodyMedium),
                    Text('@$username', style: AppTextStyles.caption),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'إدارة الصديق',
                onPressed: () => _manageFriend({...d, 'uid': friendUid, 'username': username, 'displayName': name}),
                icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
              ),
              const Icon(Icons.chevron_left, color: AppColors.textMuted),
            ]),
          ),
        );
      },
    );
  }

  Widget _avatar(String name, String url) =>
      CircleAvatar(backgroundColor: AppColors.primaryDeep,
          backgroundImage: url.isEmpty ? null : NetworkImage(url),
          child: url.isEmpty ? Text(name.isEmpty ? '؟' : name.characters.first,
              style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.primaryLighter)) : null);

  Widget _empty(String text) =>
      Container(padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.surface,
              borderRadius: BorderRadius.circular(12)),
          child: Text(
              text, textAlign: TextAlign.center, style: AppTextStyles.small));
}

class PlayerProfilePage extends StatelessWidget {
  final String uid;

  const PlayerProfilePage({super.key, required this.uid});

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.rtl,
          child: Scaffold(backgroundColor: AppColors.background,
              appBar: AppBar(backgroundColor: AppColors.background,
                  title: Text('ملف اللاعب', style: AppTextStyles.h2)),
              body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  future: FirebaseFirestore.instance.collection('users').doc(
                      uid).get(), builder: (context, s) {
                if (!s.hasData)
                  return const Center(child: CircularProgressIndicator());
                if (!s.data!.exists)
                  return const Center(child: Text('اللاعب غير موجود'));
                final d = s.data!.data()!;
                final ratings = [
                  ('Bullet', 'bulletRating'),
                  ('Blitz', 'blitzRating'),
                  ('Rapid', 'rapidRating'),
                  ('Classic', 'classicRating')
                ];
                return ListView(padding: const EdgeInsets.all(20),
                    children: [
                      Center(child: CircleAvatar(radius: 46,
                          backgroundColor: AppColors.primaryDeep,
                          backgroundImage: (d['photoUrl'] ?? '')
                              .toString()
                              .isEmpty ? null : NetworkImage(d['photoUrl']),
                          child: (d['photoUrl'] ?? '')
                              .toString()
                              .isEmpty ? const Icon(Icons.person, size: 42,
                              color: AppColors.primaryLight) : null)),
                      const SizedBox(height: 12),
                      Text(d['displayName']?.toString() ?? 'لاعب',
                          style: AppTextStyles.h1, textAlign: TextAlign.center),
                      Text('@${d['username'] ?? ''}', style: AppTextStyles.body,
                          textAlign: TextAlign.center),
                      const SizedBox(height: 20),
                      ...ratings.map((r) =>
                          _rating(r.$1, (d[r.$2] ?? '—').toString())),
                      _rating('البطولات التي فاز بها',
                          (d['totalTournamentsWon'] ?? 0).toString()),
                      _rating('البطولات التي شارك بها',
                          (d['tournamentsPlayed'] ?? 0).toString())
                    ]);
              })));

  Widget _rating(String label, String value) =>
      Container(margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border)),
          child: Row(children: [
            Expanded(child: Text(label, style: AppTextStyles.body)),
            Text(value,
                style: AppTextStyles.h3.copyWith(color: AppColors.primaryLight))
          ]));
}
