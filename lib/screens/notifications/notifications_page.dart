import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/screens/friends/friends_page.dart';
import 'package:chess_battle/screens/tournaments/tournament_details_page.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('سجّل الدخول أولًا')));
    }
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications');

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: Text('الإشعارات', style: AppTextStyles.h2),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ref.orderBy('createdAt', descending: true).limit(100).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'تعذر تحميل الإشعارات. تأكد من قواعد Firestore.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.notifications_none_rounded,
                        size: 54, color: AppColors.textMuted),
                    const SizedBox(height: 12),
                    Text('لا توجد إشعارات حتى الآن',
                        style: AppTextStyles.bodyMedium),
                    const SizedBox(height: 6),
                    Text('طلبات الصداقة ودعوات البطولات ستظهر هنا',
                        style: AppTextStyles.caption),
                  ],
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data();
                final unread = data['read'] != true;
                final type = (data['type'] ?? '').toString();
                final isTournamentNotification = type == 'tournament_invite' ||
                    type == 'tournament_joined' ||
                    type == 'tournament_update';
                final icon = type == 'friend_request'
                    ? Icons.person_add_alt_1_rounded
                    : type == 'friend_accepted'
                        ? Icons.people_alt_rounded
                        : isTournamentNotification
                            ? Icons.emoji_events_outlined
                            : Icons.notifications_active_outlined;
                final tournamentId = (data['tournamentId'] ?? '').toString();
                return Material(
                  color: unread ? AppColors.surfacePurple : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppShapes.cardRadius),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppShapes.cardRadius),
                    onTap: () async {
                      await doc.reference.set(
                        {'read': true, 'readAt': FieldValue.serverTimestamp()},
                        SetOptions(merge: true),
                      );
                      if (!context.mounted) return;
                      if (type == 'friend_request' || type == 'friend_accepted') {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const FriendsPage()),
                        );
                      } else if (isTournamentNotification) {
                        if (tournamentId.isNotEmpty) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TournamentDetailsPage(
                                tournamentId: tournamentId,
                              ),
                            ),
                          );
                        }
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primaryDeep,
                            child: Icon(icon, color: AppColors.primaryLighter),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (data['title'] ?? 'إشعار جديد').toString(),
                                  style: AppTextStyles.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  (data['message'] ?? 'لديك تحديث جديد').toString(),
                                  style: AppTextStyles.small.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isTournamentNotification && tournamentId.isNotEmpty)
                            IconButton(
                              tooltip: 'فتح البطولة',
                              onPressed: () async {
                                await doc.reference.set(
                                  {'read': true, 'readAt': FieldValue.serverTimestamp()},
                                  SetOptions(merge: true),
                                );
                                if (!context.mounted) return;
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => TournamentDetailsPage(tournamentId: tournamentId),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.open_in_new_rounded, color: AppColors.primaryLight),
                            )
                          else if (unread)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryLight,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
