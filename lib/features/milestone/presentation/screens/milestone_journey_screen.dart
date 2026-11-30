import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/error_state_widget.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../../child_profile/domain/entities/child_entity.dart';
import '../../../child_profile/presentation/providers/child_provider.dart';
import '../../../tracking/presentation/providers/growth_record_provider.dart';
import '../../data/kpsp_question_bank.dart';
import '../../data/milestone_journey_data.dart';
import '../../domain/entities/milestone_entity.dart';
import '../providers/milestone_provider.dart';
import '../widgets/journey_age_card.dart';
import '../widgets/journey_path.dart';

/// Isi tab Milestone: perjalanan perkembangan anak dari umur ke umur.
///
/// Menggabungkan catatan fisik (`growth_records`), hasil skrining KPSP
/// (`milestones`), dan indikator standar KPSP per usia (3–60 bulan).
class MilestoneJourneyScreen extends ConsumerWidget {
  final String childId;

  const MilestoneJourneyScreen({super.key, required this.childId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref
        .watch(childListProvider)
        .where((c) => c.id == childId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        backgroundColor: AppTheme.canvas,
        surfaceTintColor: Colors.transparent,
        title: const Text('Perkembangan Anak'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () =>
              context.canPop() ? context.pop() : context.goNamed('home'),
        ),
      ),
      body: child == null
          ? const Center(child: Text('Data anak tidak ditemukan'))
          : _buildBody(context, ref, child),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, ChildEntity child) {
    final recordsAsync = ref.watch(growthRecordsStreamProvider(childId));
    final historyAsync = ref.watch(milestoneHistoryStreamProvider(childId));

    if (recordsAsync.hasError || historyAsync.hasError) {
      return ErrorStateWidget(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal memuat perjalanan',
        message: 'Data perkembangan belum bisa diambil. Periksa koneksi Anda.',
        actionLabel: 'Coba lagi',
        onRetry: () {
          ref.invalidate(growthRecordsStreamProvider(childId));
          ref.invalidate(milestoneHistoryStreamProvider(childId));
        },
      );
    }

    final records = recordsAsync.valueOrNull;
    final history = historyAsync.valueOrNull;
    if (records == null || history == null) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.paddingM),
        child: DashboardSkeletonLoader(),
      );
    }

    final ages = AppConstants.kpspAgeMonths;
    final journey = buildJourney(
      child: child,
      records: records,
      history: history,
      standardAges: ages,
    );
    final standardPoints = journey.where((p) => p.isStandardAge).toList();
    final screened = standardPoints.where((p) => p.hasKpsp).length;
    final sesuaiAges = {
      for (final point in standardPoints)
        if (point.result?.status == MilestoneStatus.sesuai) point.ageMonth,
    };
    final childAge = child.ageInMonths;
    final currentAge = KpspQuestionBank.getNearestAge(childAge);
    final isEmpty = !journey.any((p) => p.hasKpsp || p.hasRecords);
    final noMotion = MediaQuery.of(context).disableAnimations;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _JourneyHeader(
          child: child,
          screened: screened,
          sesuai: sesuaiAges.length,
          total: ages.length,
        ),
        const SizedBox(height: 12),
        if (isEmpty) ...[
          _EmptyNotice(
            onRecord: () => context.goNamed(
              'tracking',
              pathParameters: {'childId': childId},
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: () => context.goNamed(
              'kpsp',
              pathParameters: {'childId': childId},
            ),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Lakukan skrining KPSP'),
          ),
        ),
        const SizedBox(height: 14),
        const _Legend(),
        const SizedBox(height: 8),
        for (var i = 0; i < journey.length; i++)
          _JourneyRow(
            point: journey[i],
            isCurrent: journey[i].isStandardAge &&
                journey[i].ageMonth == currentAge,
            isLast: i == journey.length - 1,
            animate: !noMotion,
          ),
        const SizedBox(height: 8),
        JourneyPath(
          currentAgeMonth: childAge,
          achievedAges: sesuaiAges,
          ages: ages,
        ),
      ],
    );
  }
}

class _JourneyHeader extends StatelessWidget {
  final ChildEntity child;
  final int screened;
  final int sesuai;
  final int total;

  const _JourneyHeader({
    required this.child,
    required this.screened,
    required this.sesuai,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final noMotion = MediaQuery.of(context).disableAnimations;
    final percent = total == 0 ? 0.0 : screened / total * 100;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.ink,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  child.ageFormatted,
                  style: const TextStyle(color: Color(0xFFD5D6CE), fontSize: 13),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _HeaderStat(value: '$screened', label: 'usia diskrining'),
                    _HeaderStat(value: '$sesuai', label: 'sesuai usia'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 84,
            height: 84,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: percent),
              duration: noMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, value, _) => Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: value / 100,
                      strokeWidth: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      valueColor: const AlwaysStoppedAnimation(AppTheme.cyan),
                    ),
                  ),
                  Text(
                    '${value.round()}%',
                    textScaler: TextScaler.noScaling,
                    semanticsLabel:
                        '${value.round()} persen usia sudah diskrining',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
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

class _HeaderStat extends StatelessWidget {
  final String value;
  final String label;

  const _HeaderStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFD5D6CE), fontSize: 11),
        ),
      ],
    );
  }
}

class _EmptyNotice extends StatelessWidget {
  final VoidCallback onRecord;

  const _EmptyNotice({required this.onRecord});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cyan,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Perjalanan belum dimulai',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Catat berat dan tinggi anak, lalu isi skrining KPSP. '
            'Hasilnya akan muncul di balok usia di bawah.',
            style: TextStyle(fontSize: 12.5, height: 1.5),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onRecord,
            icon: const Icon(Icons.note_add_outlined),
            label: const Text('Catat pertumbuhan'),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _LegendItem(color: AppTheme.statusSesuai, label: 'Sesuai'),
        _LegendItem(color: AppTheme.statusMeragukan, label: 'Meragukan'),
        _LegendItem(color: AppTheme.statusPenyimpangan, label: 'Penyimpangan'),
        _LegendItem(color: AppTheme.coral, label: 'Usia sekarang'),
        _LegendItem(color: Color(0xFFA9AA9F), label: 'Belum diskrining'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
      ],
    );
  }
}

/// Satu titik perjalanan: simpul + garis jalur di kiri, balok usia di kanan.
class _JourneyRow extends StatelessWidget {
  final JourneyAgePoint point;
  final bool isCurrent;
  final bool isLast;
  final bool animate;

  const _JourneyRow({
    required this.point,
    required this.isCurrent,
    required this.isLast,
    required this.animate,
  });

  Color get _nodeColor {
    if (!point.isStandardAge) return AppTheme.statusSesuai;
    final result = point.result;
    if (result == null) {
      return isCurrent ? AppTheme.coral : const Color(0xFFA9AA9F);
    }
    return switch (result.status) {
      MilestoneStatus.sesuai => AppTheme.statusSesuai,
      MilestoneStatus.meragukan => AppTheme.statusMeragukan,
      MilestoneStatus.penyimpangan => AppTheme.statusPenyimpangan,
    };
  }

  @override
  Widget build(BuildContext context) {
    final done = !point.isStandardAge || point.hasKpsp;
    final line = Container(
      width: 4,
      color: done ? AppTheme.sageSoft : const Color(0xFFDDDDD4),
    );

    return Stack(
      children: [
        if (isLast)
          Positioned(left: 8, top: 0, height: 26, child: line)
        else
          Positioned(left: 8, top: 0, bottom: 0, child: line),
        Positioned(
          left: 1,
          top: 18,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: _nodeColor,
              shape: BoxShape.circle,
              border: isCurrent
                  ? Border.all(color: AppTheme.coral, width: 3)
                  : null,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 30, bottom: 14),
          child: JourneyAgeCard(
            point: point,
            isCurrent: isCurrent,
            animate: animate,
          ),
        ),
      ],
    );
  }
}
