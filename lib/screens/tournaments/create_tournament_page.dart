import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/tournament_service.dart';

class CreateTournamentPage extends StatefulWidget {
  const CreateTournamentPage({super.key});

  @override
  State<CreateTournamentPage> createState() => _CreateTournamentPageState();
}

class _CreateTournamentPageState extends State<CreateTournamentPage> {
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();
  final _inviteController = TextEditingController();
  final _capacityController = TextEditingController();
  int _step = 1;
  int _capacity = 16;
  String _timeControl = 'rapid';
  String _system = 'النظام السويسري';
  String _search = '';
  bool _saving = false;
  final Map<String, Map<String, dynamic>> _selected = {};
  final List<Map<String, dynamic>> _invited = [];

  // نوع اللعب الظاهر للمستخدم؛ التصنيف يُختار حسب النوع المحدد.
  static const Map<String, String> _gameTypes = {
    'bullet': 'طلقة',
    'blitz': 'خاطف',
    'rapid': 'سريع',
    'classical': 'كلاسيك',
  };

  // زمن افتراضي تقني لكل نوع، لا يُعرض بدل اسم النوع في الواجهة.
  static const Map<String, String> _timeControlsByType = {
    'bullet': '1+0',
    'blitz': '3+2',
    'rapid': '10+5',
    'classical': '30+0',
  };
  static const _systems = [
    'النظام السويسري',
    'دوري كامل',
    'الدوري ذهاب وإياب',
    'النظام الإقصائي',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _inviteController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textAlign: TextAlign.right,style: TextStyle(color: Colors.white),),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.surface,
        ),
      );
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step == 1) {
      if (_capacity < 4 || _capacity > 300) {
        _toast('عدد اللاعبين يجب أن يكون من 4 إلى 300 لاعب');
        return;
      }
      if (_nameController.text.trim().isEmpty) {
        _toast('اكتب اسم البطولة أولًا');
        return;
      }
      setState(() => _step = 2);
      return;
    }
    if (_step == 2) {
      if (_selected.length + _invited.length + 1 < 4) {
        _toast('أضف 3 لاعبين على الأقل بالإضافة إليك، ليصبح الإجمالي 4');
        return;
      }
      setState(() => _step = 3);
    }
  }

  void _togglePlayer(String uid, Map<String, dynamic> player) {
    setState(() {
      if (_selected.containsKey(uid)) {
        _selected.remove(uid);
      } else if (_selected.length + _invited.length < _capacity - 1) {
        _selected[uid] = player;
      } else {
        _toast('وصلت للحد الأقصى لعدد اللاعبين');
      }
    });
  }

  Future<void> _addByUid() async {
    final id = _inviteController.text.trim();
    if (id.isEmpty) {
      _toast('اكتب User ID للاعب');
      return;
    }
    if (id == FirebaseAuth.instance.currentUser?.uid) {
      _toast('أنت صاحب البطولة بالفعل');
      return;
    }
    if (_selected.containsKey(id) || _invited.any((p) => p['uid'] == id)) {
      _toast('اللاعب مضاف بالفعل');
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(id)
          .get();
      if (!doc.exists) {
        _toast('لم يتم العثور على لاعب بهذا الـ User ID');
        return;
      }
      if (_selected.length + _invited.length >= _capacity - 1) {
        _toast('وصلت للحد الأقصى لعدد اللاعبين');
        return;
      }
      final data = doc.data() ?? {};
      setState(() {
        _invited.add({
          'uid': id,
          'username': data['username'] ?? 'player',
          'displayName': data['displayName'] ?? data['username'] ?? 'لاعب',
          'photoUrl': data['photoUrl'] ?? '',
          'invitedById': true,
        });
        _inviteController.clear();
      });
      _toast('تمت إضافة اللاعب');
    } catch (_) {
      _toast('تعذر البحث عن اللاعب. تحقق من اتصالك وصلاحيات Firestore.');
    }
  }

  Future<void> _copyInvite() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final text = 'انضم إلى بطولتي في Chess Battle! كود دعوة المنظم: $uid';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _toast('تم نسخ نص الدعوة');
  }

  Future<void> _createTournament() async {
    if (_saving) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _toast('سجّل الدخول أولًا لإنشاء بطولة');
      return;
    }
    if (_capacity < 4 || _capacity > 300) {
      _toast('عدد اللاعبين يجب أن يكون من 4 إلى 300 لاعب');
      setState(() => _step = 1);
      return;
    }
    if (_selected.length + _invited.length + 1 < 4) {
      _toast('أضف 3 لاعبين على الأقل بالإضافة إليك');
      setState(() => _step = 2);
      return;
    }
    setState(() => _saving = true);
    try {
      final profileDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final profile = profileDoc.data() ?? {};
      final creator = <String, dynamic>{
        'uid': user.uid,
        'username':
            profile['username'] ?? user.email?.split('@').first ?? 'organizer',
        'displayName':
            profile['displayName'] ?? user.displayName ?? 'منظم البطولة',
        'photoUrl': profile['photoUrl'] ?? user.photoURL ?? '',
        'isOrganizer': true,
        'status': 'confirmed',
      };
      final participants = <Map<String, dynamic>>[
        creator,
        ..._selected.values.map(
          (p) => <String, dynamic>{
            'uid': p['uid'],
            'username': p['username'] ?? '',
            'displayName': p['displayName'] ?? p['username'] ?? 'لاعب',
            'photoUrl': p['photoUrl'] ?? '',
            'isOrganizer': false,
            'status': 'invited',
          },
        ),
        ..._invited.map(
          (p) => <String, dynamic>{
            'uid': p['uid'],
            'username': p['username'] ?? '',
            'displayName': p['displayName'] ?? 'لاعب',
            'photoUrl': p['photoUrl'] ?? '',
            'isOrganizer': false,
            'status': 'invited',
          },
        ),
      ];
      final ref = await FirebaseFirestore.instance
          .collection('tournaments')
          .add({
            'name': _nameController.text.trim(),
            'timeControl': _timeControlsByType[_timeControl],
            'gameType': _timeControl,
            'gameTypeLabel': _gameTypes[_timeControl],
            'participantLimit': _capacity,
            'participantCountActual': participants.length,
            'system': _system,
            'createdBy': user.uid,
            'creatorName': creator['displayName'],
            'status': 'upcoming',
            'currentRound': 0,
            'totalRounds': TournamentService.instance.totalRounds(
              system: _system,
              players: participants.length,
            ),
            'roundsGenerated': false,
            'scoring': {'win': 1, 'draw': 0.5, 'loss': 0},
            'participantCount': participants.length,
            'participants': participants,
            'participantUids': participants
                .map((p) => p['uid'])
                .whereType<String>()
                .toList(),
            'completedMatches': 0,
            'totalMatches': 0,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
      if (!mounted) return;
      Navigator.of(context).pop(ref.id);
    } catch (e) {
      _toast('تعذر إنشاء البطولة: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  int _swissRounds(int n) {
    var rounds = 0;
    var size = 1;
    while (size < n) {
      size *= 2;
      rounds++;
    }
    return rounds;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _topBar(),
                      const SizedBox(height: 22),
                      _stepper(),
                      const SizedBox(height: 24),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: _step == 1
                            ? _stepOne()
                            : _step == 2
                            ? _stepTwo()
                            : _stepThree(),
                      ),
                    ],
                  ),
                ),
              ),
              _bottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() => Row(
    children: [
      IconButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'بطولة جديدة · الخطوة $_step من 3',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primaryLighter,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _step == 1
                  ? 'ابدأ بطولة تناسب مجموعتك'
                  : _step == 2
                  ? 'من سينضم إلى البطولة؟'
                  : 'راجع تفاصيل البطولة',
              style: AppTextStyles.h2,
            ),
          ],
        ),
      ),
    ],
  );

  Widget _stepper() => Row(
    children: List.generate(3, (index) {
      final n = index + 1;
      final complete = _step > n;
      final active = _step == n;
      return Expanded(
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: complete || active
                    ? AppColors.primary
                    : AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: complete || active
                      ? AppColors.primary
                      : AppColors.border,
                ),
              ),
              child: Icon(
                complete
                    ? Icons.check_rounded
                    : (n == 1
                          ? Icons.tune_rounded
                          : n == 2
                          ? Icons.people_alt_outlined
                          : Icons.emoji_events_outlined),
                size: 14,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              n == 1
                  ? 'الإعداد'
                  : n == 2
                  ? 'اللاعبون'
                  : 'المراجعة',
              style: AppTextStyles.caption.copyWith(
                color: active ? AppColors.primaryLighter : AppColors.textMuted,
              ),
            ),
            if (index < 2)
              Expanded(
                child: Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: _step > n ? AppColors.primary : AppColors.border,
                ),
              ),
          ],
        ),
      );
    }),
  );

  Widget _stepOne() => Column(
    key: const ValueKey('step1'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label('اسم البطولة'),
      _textInput(
        _nameController,
        hint: 'اكتب اسم البطولة',
        icon: Icons.emoji_events_outlined,
      ),
      const SizedBox(height: 18),
      _label('نوع اللعب'),
      _dropdown<String>(
        value: _timeControl,
        items: _gameTypes.keys.toList(),
        label: (v) => _gameTypes[v]!,
        onChanged: (v) => setState(() => _timeControl = v!),
        leading: Icons.timer_outlined,
      ),
      const SizedBox(height: 18),
      _label('عدد اللاعبين'),
      TextField(
        controller: _capacityController,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (value) {
          final n = int.tryParse(value);
          setState(() => _capacity = n ?? 0);
        },
        decoration: InputDecoration(
          labelText: 'عدد اللاعبين (من 4 إلى 300)',
          prefixIcon: const Icon(Icons.groups_2_outlined),
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'يمكن اختيار عدد زوجي أو فردي. في العدد الفردي سيحصل لاعب على استراحة في جولات الدوري.',
        style: AppTextStyles.caption,
      ),
      const SizedBox(height: 18),
      _label('اختر نظام البطولة'),
      ...[
        (
          'النظام السويسري',
          'تواجه لاعبين من نفس مستوى النقاط',
          Icons.hub_outlined,
        ),
        (
          'دوري كامل',
          'كل لاعب يواجه جميع اللاعبين مرة واحدة',
          Icons.grid_view_rounded,
        ),
        (
          'الدوري ذهاب وإياب',
          'كل لاعب يواجه كل منافس مرتين مع تبديل الألوان',
          Icons.sync_alt_rounded,
        ),
        (
          'النظام الإقصائي',
          'الفائز يتأهل والخاسر يخرج',
          Icons.emoji_events_outlined,
        ),
      ].map((item) => _systemCard(item.$1, item.$2, item.$3)),
      const SizedBox(height: 10),
    ],
  );

  Widget _systemCard(String title, String subtitle, IconData icon) {
    final selected = _system == title;
    return GestureDetector(
      onTap: () => setState(() => _system = title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfacePurple : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryLight : AppColors.border,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryLight, size: 23),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryLight,
                size: 19,
              ),
          ],
        ),
      ),
    );
  }

  Widget _stepTwo() => Column(
    key: const ValueKey('step2'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Text('اختر أصدقائك', style: AppTextStyles.h3),
          const Spacer(),
          Text(
            '${_selected.length + _invited.length} من $_capacity',
            style: AppTextStyles.caption,
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        'حدد اللاعبين الذين تريد دعوتهم للبطولة',
        style: AppTextStyles.caption,
      ),
      const SizedBox(height: 14),
      _textInput(
        _searchController,
        hint: 'ابحث بالاسم أو المعرّف',
        icon: Icons.search_rounded,
        onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
      ),
      const SizedBox(height: 10),
      Container(
        constraints: const BoxConstraints(maxHeight: 300),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .limit(100)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text('تعذر تحميل اللاعبين'),
              );
            if (!snapshot.hasData)
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            final currentUid = FirebaseAuth.instance.currentUser?.uid;
            final docs = snapshot.data!.docs.where((doc) {
              if (doc.id == currentUid) return false;
              final data = doc.data();
              final name =
                  '${data['displayName'] ?? ''} ${data['username'] ?? ''} ${doc.id}'
                      .toLowerCase();
              return name.contains(_search);
            }).toList();
            if (docs.isEmpty)
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'لا يوجد لاعبون مطابقون حاليًا',
                  textAlign: TextAlign.center,
                ),
              );
            return ListView.separated(
              shrinkWrap: true,
              itemCount: docs.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data();
                final isSelected = _selected.containsKey(doc.id);
                final name = (data['displayName'] ?? data['username'] ?? 'لاعب')
                    .toString();
                final username = (data['username'] ?? doc.id).toString();
                return ListTile(
                  dense: true,
                  leading: _avatar(name, data['photoUrl']?.toString() ?? ''),
                  title: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium,
                  ),
                  subtitle: Text(
                    '@$username',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
                  trailing: IconButton(
                    onPressed: () => _togglePlayer(doc.id, {
                      'uid': doc.id,
                      'username': username,
                      'displayName': name,
                      'photoUrl': data['photoUrl'] ?? '',
                    }),
                    icon: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.add_circle_outline,
                      color: isSelected
                          ? AppColors.success
                          : AppColors.primaryLight,
                    ),
                  ),
                  onTap: () => _togglePlayer(doc.id, {
                    'uid': doc.id,
                    'username': username,
                    'displayName': name,
                    'photoUrl': data['photoUrl'] ?? '',
                  }),
                );
              },
            );
          },
        ),
      ),
      const SizedBox(height: 14),
      Center(
        child: Text('أو ادعُ لاعبًا جديدًا', style: AppTextStyles.caption),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('دعوة عبر User ID', style: AppTextStyles.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _textInput(
                    _inviteController,
                    hint: 'مثال: Ab12CD34',
                    icon: Icons.badge_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 84,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _addByUid,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size(84, 48),
                      maximumSize: const Size(84, 48),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('إضافة'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _copyInvite,
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('نسخ نص الدعوة'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryLighter,
                side: const BorderSide(color: AppColors.borderFocused),
              ),
            ),
          ],
        ),
      ),
      if (_selected.isNotEmpty || _invited.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text('اللاعبون المختارون', style: AppTextStyles.bodyMedium),
        const SizedBox(height: 8),
        ..._selected.entries.map(
          (e) => _selectedPlayerRow(e.key, e.value, false),
        ),
        ..._invited.map(
          (p) => _selectedPlayerRow(p['uid'].toString(), p, true),
        ),
      ],
    ],
  );

  Widget _selectedPlayerRow(String uid, Map<String, dynamic> p, bool invited) =>
      Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            _avatar(
              (p['displayName'] ?? 'لاعب').toString(),
              (p['photoUrl'] ?? '').toString(),
              size: 32,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                (p['displayName'] ?? 'لاعب').toString(),
                style: AppTextStyles.small,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              invited ? 'دعوة' : 'محدد',
              style: AppTextStyles.caption.copyWith(
                color: invited ? AppColors.warning : AppColors.success,
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() {
                _selected.remove(uid);
                _invited.removeWhere((p) => p['uid'] == uid);
              }),
              icon: const Icon(
                Icons.close_rounded,
                size: 17,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );

  Widget _stepThree() {
    final totalPlayers = _selected.length + _invited.length + 1;
    final rounds = TournamentService.instance.totalRounds(
      system: _system,
      players: _selected.length + _invited.length + 1,
    );
    return Column(
      key: const ValueKey('step3'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.surfacePurple, AppColors.surface],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderFocused),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryDeep,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.primaryLighter,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ملخص البطولة',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryLighter,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(_nameController.text.trim(), style: AppTextStyles.h3),
                    const SizedBox(height: 4),
                    Text(
                      'النظام: $_system · نوع اللعب: ${_gameTypes[_timeControl]}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _summaryRow(
          'اللاعبون المختارون',
          '${_selected.length + _invited.length}',
        ),
        _summaryRow('عدد المقاعد المحدد', '$_capacity'),
        _summaryRow(
          'عدد اللاعبين المضافين حاليًا',
          '${_selected.length + _invited.length + 1}',
        ),
        _summaryRow('عدد الجولات المتوقع', '$rounds'),
        _summaryRow(
          'المنظم',
          FirebaseAuth.instance.currentUser?.displayName ?? 'أنت',
        ),
        const SizedBox(height: 16),
        Text('قائمة المشاركين', style: AppTextStyles.h3),
        const SizedBox(height: 8),
        ..._selected.values.map((p) => _participantRow(p)),
        ..._invited.map((p) => _participantRow(p)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfacePurple,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.primaryLight,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'سيتم حفظ البطولة في حسابك، وستظهر الدعوات للمشاركين بعد تفعيل نظام الإشعارات.',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _participantRow(Map<String, dynamic> p) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    margin: const EdgeInsets.only(bottom: 6),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        _avatar(
          (p['displayName'] ?? 'لاعب').toString(),
          (p['photoUrl'] ?? '').toString(),
          size: 32,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            (p['displayName'] ?? 'لاعب').toString(),
            style: AppTextStyles.bodyMedium,
          ),
        ),
        Text(
          'مدعو',
          style: AppTextStyles.caption.copyWith(color: AppColors.success),
        ),
      ],
    ),
  );

  Widget _summaryRow(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    margin: const EdgeInsets.only(bottom: 7),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppTextStyles.small)),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.primaryLighter,
          ),
        ),
      ],
    ),
  );

  Widget _bottomActions() => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: Row(
      children: [
        if (_step > 1)
          OutlinedButton(
            onPressed: _saving ? null : () => setState(() => _step--),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            child: const Text('السابق'),
          ),
        if (_step > 1) const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _saving
                  ? null
                  : (_step < 3 ? _next : _createTournament),
              icon: _saving
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _step < 3
                          ? Icons.chevron_left_rounded
                          : Icons.check_rounded,
                      size: 18,
                    ),
              label: Text(
                _saving
                    ? 'جاري إنشاء البطولة...'
                    : _step == 1
                    ? 'التالي: اختيار اللاعبين'
                    : _step == 2
                    ? 'التالي: المراجعة'
                    : 'إنشاء البطولة وإرسال الدعوات',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTextStyles.label.copyWith(color: AppColors.textSecondary),
    ),
  );

  Widget _textInput(
    TextEditingController controller, {
    required String hint,
    required IconData icon,
    ValueChanged<String>? onChanged,
  }) => SizedBox(
    height: 48,
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTextStyles.bodyMedium,
      textDirection: TextDirection.rtl,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.small.copyWith(color: AppColors.textMuted),
        prefixIcon: Icon(icon, size: 19, color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surfaceDark,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.inputRadius),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.inputRadius),
          borderSide: const BorderSide(color: AppColors.primaryLight),
        ),
      ),
    ),
  );

  Widget _dropdown<T>({
    required T value,
    required List<T> items,
    required String Function(T) label,
    required ValueChanged<T?> onChanged,
    required IconData leading,
  }) => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: AppColors.surfaceDark,
      borderRadius: BorderRadius.circular(AppShapes.inputRadius),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Icon(leading, color: AppColors.textMuted, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              style: AppTextStyles.bodyMedium,
              items: items
                  .map(
                    (v) => DropdownMenuItem<T>(value: v, child: Text(label(v))),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _avatar(String name, String url, {double size = 38}) {
    final child = url.isNotEmpty
        ? null
        : Text(
            name.isNotEmpty ? name.characters.first : '؟',
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
          );
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.primaryDeep,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: child,
    );
  }
}
