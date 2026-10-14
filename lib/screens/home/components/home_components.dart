import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';

/// Small square action button used by the top bar.
/// This component replaces the missing _squareAction method.
class HomeSquareAction extends StatelessWidget {
  const HomeSquareAction({
    super.key,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: isPrimary ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppShapes.inputRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppShapes.inputRadius),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 21,
            color: isPrimary ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.displayName,
    required this.photoUrl,
    required this.onCreateTournament,
    required this.onNotifications,
    required this.onFriends,
    required this.onMenu,
    this.hasUnreadTournamentNotification = false,
  });

  final String displayName;
  final String photoUrl;
  final VoidCallback onCreateTournament;
  final VoidCallback onNotifications;
  final VoidCallback onFriends;
  final VoidCallback onMenu;
  final bool hasUnreadTournamentNotification;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          HomeSquareAction(
            icon: Icons.add_rounded,
            onTap: onCreateTournament,
            isPrimary: true,
            tooltip: 'إنشاء بطولة',
          ),
          const SizedBox(width: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              HomeSquareAction(
                icon: Icons.notifications_none_rounded,
                onTap: onNotifications,
                tooltip: 'الإشعارات',
              ),
              if (hasUnreadTournamentNotification)
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.background, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
          HomeSquareAction(
            icon: Icons.people_alt_outlined,
            onTap: onFriends,
            tooltip: 'الأصدقاء',
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _arabicDate(DateTime.now()),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'مرحبًا $displayName، جاهز للعب الشطرنج؟',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          HomeSquareAction(
            icon: Icons.menu_rounded,
            onTap: onMenu,
            tooltip: 'القائمة',
          ),
        ],
      ),
    );
  }

  String _arabicDate(DateTime date) {
    const weekdays = [
      'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس',
      'الجمعة', 'السبت', 'الأحد',
    ];
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }
}

class FeaturedTournamentCard extends StatelessWidget {
  const FeaturedTournamentCard({
    super.key,
    required this.data,
    required this.tournamentId,
    required this.onOpen,
  });

  final Map<String, dynamic>? data;
  final String? tournamentId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final name = (data?['name'] ?? 'لا توجد بطولة بعد').toString();
    final status = (data?['status'] ?? 'upcoming').toString();
    final system = (data?['system'] ?? 'النظام السويسري').toString();
    final time = (data?['timeControl'] ?? '5+10').toString();
    final isActive = status == 'active';

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppShapes.largeCardRadius),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF29203F),
            Color(0xFF17151F),
            AppColors.surface,
          ],
        ),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.successDark
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppShapes.pillRadius),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isActive ? 'جارية الآن' : 'بطولة قادمة',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'بطولة مميزة',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            name,
            style: AppTextStyles.h2.copyWith(fontSize: 20),
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 7),
          Text(
            '$system · توقيت $time',
            style: AppTextStyles.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _dateRange(data),
                  style: AppTextStyles.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(
                Icons.access_time_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'الجولة ${data?['currentRound'] ?? 0} من ${data?['totalRounds'] ?? 0}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: onOpen,
              icon: Icon(
                tournamentId == null
                    ? Icons.add_rounded
                    : Icons.open_in_new_rounded,
                size: 16,
              ),
              label: Text(
                tournamentId == null
                    ? 'إنشاء أول بطولة'
                    : 'فتح البطولة',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _dateRange(Map<String, dynamic>? data) {
    final start = data?['startDate'];
    if (start is Timestamp) {
      final date = start.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }
    return 'موعد البطولة غير محدد';
  }
}

class HomeStatCard extends StatelessWidget {
  const HomeStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.footnote,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String footnote;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppShapes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(.12),
              borderRadius: BorderRadius.circular(AppShapes.iconRadius),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.caption),
                const SizedBox(height: 3),
                Text(value, style: AppTextStyles.numberMedium),
                const SizedBox(height: 2),
                Text(
                  footnote,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TournamentLeaderCard extends StatelessWidget {
  const TournamentLeaderCard({
    super.key,
    required this.tournament,
    required this.displayName,
    required this.profile,
  });

  final Map<String, dynamic>? tournament;
  final String displayName;
  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final participants = tournament?['participants'] is List
        ? List<dynamic>.from(tournament!['participants'] as List)
        : <dynamic>[];
    final leader = participants.isNotEmpty && participants.first is Map
        ? Map<String, dynamic>.from(participants.first as Map)
        : <String, dynamic>{};
    final leaderName = (leader['displayName'] ?? displayName).toString();
    final rating = (
      profile['rapidRating'] ??
      profile['classicRating'] ??
      1200
    ).toString();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppShapes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(.13),
              borderRadius: BorderRadius.circular(AppShapes.iconRadius),
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('متصدر البطولة', style: AppTextStyles.caption),
                const SizedBox(height: 3),
                Text(leaderName, style: AppTextStyles.h3),
                Text(
                  'التقييم: $rating',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TournamentMatchesPanel extends StatelessWidget {
  const TournamentMatchesPanel({
    super.key,
    required this.tournament,
    required this.participants,
    required this.onOpen,
  });

  final Map<String, dynamic>? tournament;
  final List<dynamic> participants;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final currentRound =
        (tournament?['currentRound'] as num?)?.toInt() ?? 0;
    final status = (tournament?['status'] ?? 'upcoming').toString();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppShapes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'مواجهات البطولة',
                style: AppTextStyles.labelActive,
              ),
              const Spacer(),
              Text(
                '${participants.length} لاعب',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 22),
          Text(
            status == 'active'
                ? 'الجولة الحالية: $currentRound'
                : status == 'completed'
                    ? 'اكتملت البطولة'
                    : 'البطولة لم تبدأ بعد',
            style: AppTextStyles.h3,
          ),
          const SizedBox(height: 6),
          Text(
            'تُعرض المواجهات والألوان والنتائج المعتمدة داخل صفحة إدارة البطولة.',
            style: AppTextStyles.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('فتح جدول الجولات'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class RatingStrip extends StatelessWidget {
  const RatingStrip({
    super.key,
    required this.profile,
  });

  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final ratings = <(String, dynamic)>[
      ('Bullet', profile['bulletRating'] ?? '—'),
      ('Blitz', profile['blitzRating'] ?? '—'),
      ('Rapid', profile['rapidRating'] ?? '—'),
      ('Classic', profile['classicRating'] ?? '—'),
    ];

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppShapes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.insights_rounded,
            color: AppColors.primaryLight,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'تقييماتك',
              style: AppTextStyles.bodyMedium,
            ),
          ),
          ...ratings.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Column(
                children: [
                  Text(entry.$1, style: AppTextStyles.caption),
                  Text(
                    '${entry.$2}',
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.primaryLighter,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyTournamentsCard extends StatelessWidget {
  const EmptyTournamentsCard({
    super.key,
    required this.onCreate,
  });

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppShapes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            color: AppColors.primaryLight,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text('لسه ما أنشأتش بطولة', style: AppTextStyles.h3),
          const SizedBox(height: 6),
          Text(
            'ابدأ بطولة وادعُ أصحابك للمنافسة',
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('إنشاء بطولة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class TournamentListCard extends StatelessWidget {
  const TournamentListCard({
    super.key,
    required this.data,
    required this.onTap,
  });

  final Map<String, dynamic> data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = (data['status'] ?? 'upcoming').toString();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppShapes.cardRadius),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppShapes.cardRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.emoji_events_outlined,
              color: AppColors.primaryLight,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (data['name'] ?? 'بطولة جديدة').toString(),
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${data['system'] ?? 'النظام السويسري'} · ${data['participantCount'] ?? (data['participants'] is List ? (data['participants'] as List).length : 0)} لاعب',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            Text(
              status == 'active'
                  ? 'جارية'
                  : status == 'completed'
                      ? 'مكتملة'
                      : 'قادمة',
              style: AppTextStyles.caption.copyWith(
                color: status == 'completed'
                    ? AppColors.textMuted
                    : AppColors.success,
              ),
            ),
            const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileSummaryCard extends StatelessWidget {
  const ProfileSummaryCard({
    super.key,
    required this.displayName,
    required this.username,
    required this.photoUrl,
    required this.totalTournamentsWon,
    required this.tournamentsPlayed,
    required this.wins,
    required this.onLogout,
  });

  final String displayName;
  final String username;
  final String photoUrl;
  final String totalTournamentsWon;
  final String tournamentsPlayed;
  final String wins;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppShapes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.primaryDeep,
            backgroundImage: photoUrl.isNotEmpty
                ? NetworkImage(photoUrl)
                : null,
            child: photoUrl.isEmpty
                ? const Icon(
                    Icons.person,
                    size: 36,
                    color: AppColors.primaryLighter,
                  )
                : null,
          ),
          const SizedBox(height: 12),
          Text(displayName, style: AppTextStyles.h2),
          Text(
            '@$username',
            style: AppTextStyles.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _summaryRow('البطولات التي فزت بها', totalTournamentsWon),
          _summaryRow('البطولات التي شاركت بها', tournamentsPlayed),
          _summaryRow('الانتصارات', wins),
          const SizedBox(height: 12),
          // OutlinedButton.icon(
          //   onPressed: onLogout,
          //   icon: const Icon(Icons.logout_rounded),
          //   label: const Text('تسجيل الخروج'),
          //   style: OutlinedButton.styleFrom(
          //     foregroundColor: AppColors.danger,
          //     side: const BorderSide(color: AppColors.border),
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.small,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.primaryLighter,
            ),
          ),
        ],
      ),
    );
  }
}
