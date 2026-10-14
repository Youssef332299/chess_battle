import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:chess_battle/core/auth/secure_session_service.dart';
import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/screens/friends/friends_page.dart';
import 'package:chess_battle/screens/notifications/notifications_page.dart';
import 'package:chess_battle/screens/start screen/widgets/register/components/cloudinary_service.dart';
import 'package:chess_battle/screens/start screen/start_screen.dart';
import 'package:chess_battle/screens/tournaments/create_tournament_page.dart';
import 'package:chess_battle/screens/tournaments/offline_tournament_page.dart';
import 'package:chess_battle/screens/tournaments/tournament_details_page.dart';
import 'components/home_components.dart';

class AuthenticatedHomePage extends StatefulWidget {
  const AuthenticatedHomePage({super.key});

  @override
  State<AuthenticatedHomePage> createState() =>
      _AuthenticatedHomePageState();
}

class _AuthenticatedHomePageState extends State<AuthenticatedHomePage> {
  int _tab = 0;

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('تأكيد تسجيل الخروج'),
        content: const Text('هل أنت متأكد أنك تريد تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _logout();
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    await SecureSessionService.instance.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const StartPage()),
      (route) => false,
    );
  }

  Future<void> _openCreateTournament() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CreateTournamentPage()),
    );
    if (id != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.black54,
          content: Text('تم إنشاء البطولة بنجاح',style: TextStyle(color: Colors.white),),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.black54,
          content: Text(message, textAlign: TextAlign.right,style: TextStyle(color: Colors.white),),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text('ملفي الشخصي'),
              onTap: () {
                Navigator.pop(sheetContext);
                setState(() => _tab = 2);
              },
            ),
            ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: const Text('بطولاتي'),
              onTap: () {
                Navigator.pop(sheetContext);
                setState(() => _tab = 1);
              },
            ),

            ListTile(
              leading: const Icon(Icons.wifi_off_rounded),
              title: const Text('البطولات المحلية بدون إنترنت'),
              subtitle: const Text('تنظيم وإدخال النتائج محليًا على الجهاز'),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OfflineTournamentPage(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.people_alt_outlined),
              title: const Text('الأصدقاء'),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FriendsPage(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.logout_rounded,
                color: AppColors.danger,
              ),
              title: const Text('تسجيل الخروج'),
              onTap: () {
                // Navigator.pop(sheetContext);
                _confirmLogout();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, profileSnapshot) {
              final profile =
                  profileSnapshot.data?.data() ?? <String, dynamic>{};
              final displayName = (
                profile['displayName'] ??
                user.displayName ??
                user.email?.split('@').first ??
                'لاعب الشطرنج'
              ).toString();
              final photoUrl = (
                profile['photoUrl'] ??
                user.photoURL ??
                ''
              ).toString();

              return Column(
                children: [
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('notifications')
                        .snapshots(),
                    builder: (context, notificationSnapshot) {
                      final hasUnreadTournamentNotification =
                          notificationSnapshot.data?.docs.any((doc) {
                            final data = doc.data();
                            final type = (data['type'] ?? '').toString();
                            return data['read'] != true &&
                                (type == 'tournament_invite' ||
                                 type == 'tournament_joined' ||
                                 type == 'tournament_update');
                          }) ?? false;
                      return HomeTopBar(
                        displayName: displayName,
                        photoUrl: photoUrl,
                        hasUnreadTournamentNotification:
                            hasUnreadTournamentNotification,
                        onCreateTournament: _openCreateTournament,
                        onNotifications: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationsPage(),
                            ),
                          );
                        },
                        onFriends: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const FriendsPage(),
                            ),
                          );
                        },
                        onMenu: _showMenu,
                      );
                    },
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _tab,
                      children: [
                        _dashboard(user, profile, displayName),
                        _myTournaments(user),
                        _profile(user, profile, displayName),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _dashboard(
    User user,
    Map<String, dynamic> profile,
    String displayName,
  ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .where('participantUids', arrayContains: user.uid)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        final tournaments = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
          snapshot.data?.docs ?? const [],
        );
        DateTime tournamentDate(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          final value = doc.data()['createdAt'] ?? doc.data()['updatedAt'];
          if (value is Timestamp) return value.toDate();
          if (value is DateTime) return value;
          return DateTime.fromMillisecondsSinceEpoch(0);
        }
        tournaments.sort((a, b) => tournamentDate(b).compareTo(tournamentDate(a)));
        final active = tournaments
            .where((doc) => (doc.data()['status'] ?? 'upcoming') == 'active')
            .toList();
        final featured = active.isNotEmpty
            ? active.first
            : tournaments.isNotEmpty
                ? tournaments.first
                : null;
        final tournament = featured?.data();
        final participants = tournament?['participants'] is List
            ? List<dynamic>.from(tournament!['participants'] as List)
            : <dynamic>[];
        final completed =
            (tournament?['completedMatches'] as num?)?.toInt() ?? 0;
        final totalMatches =
            (tournament?['totalMatches'] as num?)?.toInt() ?? 0;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            FeaturedTournamentCard(
              data: tournament,
              tournamentId: featured?.id,
              onOpen: featured == null
                  ? _openCreateTournament
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TournamentDetailsPage(
                            tournamentId: featured.id,
                          ),
                        ),
                      ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: HomeStatCard(
                    title: 'عدد اللاعبين',
                    value: '${participants.length}',
                    icon: Icons.people_alt_outlined,
                    color: AppColors.primaryLight,
                    footnote: 'المشاركون في البطولة',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HomeStatCard(
                    title: 'المباريات المكتملة',
                    value: '$completed / $totalMatches',
                    icon: Icons.check_rounded,
                    color: AppColors.success,
                    footnote: 'حسب النتائج المسجلة',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TournamentLeaderCard(
              tournament: tournament,
              displayName: displayName,
              profile: profile,
            ),
            const SizedBox(height: 14),
            TournamentMatchesPanel(
              tournament: tournament,
              participants: participants,
              onOpen: featured == null
                  ? _openCreateTournament
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TournamentDetailsPage(
                            tournamentId: featured.id,
                          ),
                        ),
                      ),
            ),
            const SizedBox(height: 14),
            RatingStrip(profile: profile),
            if (snapshot.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'تعذر تحميل البطولات: ${snapshot.error}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _myTournaments(User user) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .where('participantUids', arrayContains: user.uid)
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
          snapshot.data?.docs ?? const [],
        );
        DateTime dateOf(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          final data = doc.data();
          final value = data['createdAt'] ?? data['updatedAt'];
          if (value is Timestamp) return value.toDate();
          if (value is DateTime) return value;
          return DateTime.fromMillisecondsSinceEpoch(0);
        }

        docs.sort((a, b) => dateOf(b).compareTo(dateOf(a)));
        final completed = docs.where((doc) {
          final status = (doc.data()['status'] ?? 'upcoming').toString();
          return status == 'completed' || status == 'finished' || status == 'ended';
        }).toList();
        final ongoing = docs.where((doc) => !completed.contains(doc)).toList();

        Widget tournamentCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          return TournamentListCard(
            data: doc.data(),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TournamentDetailsPage(tournamentId: doc.id),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('بطولاتي', style: AppTextStyles.h1),
                ),
                IconButton(
                  onPressed: _openCreateTournament,
                  icon: const Icon(Icons.add_circle, color: AppColors.primaryLight),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (snapshot.hasError)
              Text(
                'تعذر تحميل البطولات: ${snapshot.error}',
                style: AppTextStyles.body.copyWith(color: AppColors.danger),
              )
            else if (docs.isEmpty)
              EmptyTournamentsCard(onCreate: _openCreateTournament)
            else ...[
              Text('البطولات الحالية والقادمة', style: AppTextStyles.h2),
              const SizedBox(height: 8),
              if (ongoing.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('لا توجد بطولات حالية أو قادمة'),
                )
              else
                ...ongoing.map(tournamentCard),
              const SizedBox(height: 20),
              Text('البطولات المنتهية', style: AppTextStyles.h2),
              const SizedBox(height: 8),
              if (completed.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('لا توجد بطولات منتهية حتى الآن'),
                )
              else
                ...completed.map(tournamentCard),
            ],
          ],
        );
      },
    );
  }

  Future<void> _editProfile(User user, Map<String, dynamic> profile) async {
    final nameController = TextEditingController(
      text: (profile['displayName'] ?? user.displayName ?? '').toString(),
    );
    final ratingControllers = <String, TextEditingController>{
      'blitzRating': TextEditingController(text: '${profile['blitzRating'] ?? ''}'),
      'bulletRating': TextEditingController(text: '${profile['bulletRating'] ?? ''}'),
      'rapidRating': TextEditingController(text: '${profile['rapidRating'] ?? ''}'),
      'classicRating': TextEditingController(text: '${profile['classicRating'] ?? ''}'),
    };
    XFile? pickedImage;
    bool saving = false;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !saving,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text('تعديل الملف الشخصي'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 440,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: AppColors.primaryDeep,
                        backgroundImage: pickedImage != null
                            ? FileImage(File(pickedImage!.path))
                            : ((profile['photoUrl'] ?? user.photoURL ?? '')
                                    .toString()
                                    .isNotEmpty
                                ? NetworkImage(
                                    (profile['photoUrl'] ?? user.photoURL).toString(),
                                  )
                                : null) as ImageProvider<Object>?,
                        child: pickedImage == null &&
                                (profile['photoUrl'] ?? user.photoURL ?? '')
                                    .toString()
                                    .isEmpty
                            ? const Icon(Icons.person, size: 42)
                            : null,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final image = await ImagePicker().pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 85,
                                  maxWidth: 1200,
                                );
                                if (image != null) {
                                  setDialogState(() => pickedImage = image);
                                }
                              },
                        icon: const Icon(Icons.photo_camera_back_outlined),
                        label: Text(pickedImage == null
                            ? 'تغيير صورة البروفايل'
                            : 'معاينة الصورة المختارة'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        maxLength: 40,
                        decoration: const InputDecoration(
                          labelText: 'الاسم الظاهر',
                          helperText: 'اسم المستخدم وUser ID لن يتغيرا',
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final entry in const [
                        ('blitzRating', 'تصنيف Blitz'),
                        ('bulletRating', 'تصنيف Bullet'),
                        ('rapidRating', 'تصنيف Rapid'),
                        ('classicRating', 'التصنيف الكلاسيكي'),
                      ]) ...[
                        TextField(
                          controller: ratingControllers[entry.$1],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: entry.$2),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final newName = nameController.text.trim();
                          if (newName.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('اكتب الاسم الظاهر')),
                            );
                            return;
                          }
                          final ratings = <String, int>{};
                          for (final entry in ratingControllers.entries) {
                            final value = int.tryParse(entry.value.text.trim());
                            if (value == null || value < 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تأكد من صحة أرقام التصنيف')),
                              );
                              return;
                            }
                            ratings[entry.key] = value;
                          }
                          setDialogState(() => saving = true);
                          try {
                            var photoUrl = (profile['photoUrl'] ?? user.photoURL ?? '').toString();
                            if (pickedImage != null) {
                              photoUrl = await CloudinaryService.instance.uploadProfileImage(
                                image: File(pickedImage!.path),
                              );
                            }

                            final db = FirebaseFirestore.instance;
                            final userRef = db.collection('users').doc(user.uid);
                            await userRef.update({
                              'displayName': newName,
                              'photoUrl': photoUrl,
                              ...ratings,
                              'updatedAt': FieldValue.serverTimestamp(),
                            });
                            await user.updateDisplayName(newName);
                            if (photoUrl.isNotEmpty) await user.updatePhotoURL(photoUrl);

                            // Keep denormalized friend cards in sync.
                            final friends = await userRef.collection('friends').get();
                            for (final friend in friends.docs) {
                              await db.collection('users').doc(friend.id)
                                  .collection('friends').doc(user.uid).set({
                                'displayName': newName,
                                'photoUrl': photoUrl,
                              }, SetOptions(merge: true));
                              await friend.reference.set({
                                'displayName': newName,
                                'photoUrl': photoUrl,
                              }, SetOptions(merge: true));
                            }

                            // Keep names/photos stored in tournament participant snapshots in sync.
                            final tournaments = await db.collection('tournaments')
                                .where('participantUids', arrayContains: user.uid)
                                .get();
                            for (final tournament in tournaments.docs) {
                              final data = tournament.data();
                              final participants = (data['participants'] as List? ?? [])
                                  .whereType<Map>()
                                  .map((item) => Map<String, dynamic>.from(item))
                                  .map((item) => item['uid'] == user.uid
                                      ? {...item, 'displayName': newName, 'photoUrl': photoUrl}
                                      : item)
                                  .toList();
                              await tournament.reference.update({
                                'participants': participants,
                                if (data['createdBy'] == user.uid) 'creatorName': newName,
                                'updatedAt': FieldValue.serverTimestamp(),
                              });
                            }
                            if (dialogContext.mounted) Navigator.pop(dialogContext);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(content: Text('تم تحديث الملف الشخصي')),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => saving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('تعذر حفظ التعديلات: $e')),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('حفظ التعديلات'),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      nameController.dispose();
      for (final controller in ratingControllers.values) {
        controller.dispose();
      }
    }
  }

  Widget _profile(
    User user,
    Map<String, dynamic> profile,
    String displayName,
  ) {
    final photoUrl = (
      profile['photoUrl'] ??
      user.photoURL ??
      ''
    ).toString();
    final username = (
      profile['username'] ??
      user.email?.split('@').first ??
      ''
    ).toString();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('ملفي الشخصي', style: AppTextStyles.h1),
        const SizedBox(height: 18),
        ProfileSummaryCard(
          displayName: displayName,
          username: username,
          photoUrl: photoUrl,
          totalTournamentsWon:
              '${profile['totalTournamentsWon'] ?? 0}',
          tournamentsPlayed:
              '${profile['tournamentsPlayed'] ?? 0}',
          wins: '${profile['wins'] ?? 0}',
          onLogout: _logout,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('تصنيفاتك', style: AppTextStyles.h3),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ratingChip('Blitz', profile['blitzRating']),
                  _ratingChip('Bullet', profile['bulletRating']),
                  _ratingChip('Rapid', profile['rapidRating']),
                  _ratingChip('كلاسيكي', profile['classicRating']),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _editProfile(user, profile),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('تعديل الاسم والصورة والتصنيفات'),
              ),
              const SizedBox(height: 4),
              Text('User ID واسم المستخدم يظلان ثابتين.', style: AppTextStyles.caption),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ratingChip(String label, dynamic value) => Chip(
    avatar: const Icon(Icons.show_chart_rounded, size: 17),
    label: Text('$label: ${value ?? '—'}'),
    backgroundColor: AppColors.surfacePurple,
    side: BorderSide(color: AppColors.border),
  );

}
