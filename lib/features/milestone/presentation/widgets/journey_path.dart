import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Widget jalur perjalanan (milestone journey path).
/// Menampilkan garis vertikal dengan simpul per usia standar KPSP.
/// Simpul terisi warna statusSesuai jika tercapai, menyala + border pada usia sekarang,
/// dan penanda usia bergeser dengan AnimatedAlign dan AnimatedContainer.
class JourneyPath extends StatelessWidget {
  final int currentAgeMonth;
  final Set<int> achievedAges;
  final List<int> ages;

  const JourneyPath({
    super.key,
    required this.currentAgeMonth,
    required this.achievedAges,
    required this.ages,
  });

  static const double _stepHeight = 48.0;

  int _resolveTargetAge(List<int> sortedAges, int childAge) {
    if (sortedAges.isEmpty) return childAge;
    if (sortedAges.contains(childAge)) return childAge;

    int? candidate;
    for (final age in sortedAges) {
      if (childAge >= age) {
        candidate = age;
      } else {
        break;
      }
    }
    return candidate ?? sortedAges.first;
  }

  @override
  Widget build(BuildContext context) {
    if (ages.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animationDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 500);

    final targetAge = _resolveTargetAge(ages, currentAgeMonth);
    final targetIndex = ages.indexOf(targetAge);
    final validIndex = targetIndex >= 0 ? targetIndex : 0;
    final yAlignment = ages.length > 1
        ? -1.0 + (validIndex / (ages.length - 1)) * 2.0
        : 0.0;

    return Card(
      color: AppTheme.surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        side: const BorderSide(color: Color(0xFFDFE0D6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header ringkasan perjalanan
            // Wrap: lencana turun ke baris berikutnya di layar sempit/teks besar.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.cyan,
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      ),
                      child: const Icon(
                        Icons.route_rounded,
                        size: 20,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Jalur Perkembangan',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.sageSoft,
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Text(
                    '${achievedAges.length}/${ages.length} Tercapai',
                    style: const TextStyle(
                      color: AppTheme.statusSesuai,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Track vertikal simpul usia + penanda geser
            Stack(
              children: [
                Column(
                  children: [
                    for (int i = 0; i < ages.length; i++)
                      _buildPathStep(
                        context: context,
                        index: i,
                        age: ages[i],
                        isFirst: i == 0,
                        isLast: i == ages.length - 1,
                        isAchieved: achievedAges.contains(ages[i]),
                        isCurrent: ages[i] == targetAge,
                        animationDuration: animationDuration,
                      ),
                  ],
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedAlign(
                      alignment: Alignment(1.0, yAlignment),
                      duration: animationDuration,
                      curve: Curves.easeInOut,
                      child: _buildCurrentAgeMarker(
                        animationDuration: animationDuration,
                        currentAgeMonth: currentAgeMonth,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPathStep({
    required BuildContext context,
    required int index,
    required int age,
    required bool isFirst,
    required bool isLast,
    required bool isAchieved,
    required bool isCurrent,
    required Duration animationDuration,
  }) {
    final theme = Theme.of(context);
    final ageLabel = age == 0 ? '0–3 bln (awal)' : '$age bulan';

    final isPrevAchieved =
        index > 0 && achievedAges.contains(ages[index - 1]);
    final isNextAchieved =
        !isLast && achievedAges.contains(ages[index + 1]);

    final topSegmentActive =
        isPrevAchieved && (isAchieved || isCurrent);
    final bottomSegmentActive =
        isAchieved && (isNextAchieved || (!isLast && ages[index + 1] == _resolveTargetAge(ages, currentAgeMonth)));

    return SizedBox(
      height: _stepHeight,
      child: Row(
        children: [
          // Kolom garis vertikal & simpul
          SizedBox(
            width: 36,
            height: _stepHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Garis atas
                if (!isFirst)
                  Positioned(
                    top: 0,
                    height: _stepHeight / 2,
                    child: Container(
                      width: 3,
                      color: topSegmentActive
                          ? AppTheme.statusSesuai
                          : const Color(0xFFDFE0D6),
                    ),
                  ),
                // Garis bawah
                if (!isLast)
                  Positioned(
                    bottom: 0,
                    height: _stepHeight / 2,
                    child: Container(
                      width: 3,
                      color: bottomSegmentActive
                          ? AppTheme.statusSesuai
                          : const Color(0xFFDFE0D6),
                    ),
                  ),
                // Simpul lingkaran
                AnimatedContainer(
                  duration: animationDuration,
                  curve: Curves.easeInOut,
                  width: isCurrent ? 26.0 : (isAchieved ? 20.0 : 16.0),
                  height: isCurrent ? 26.0 : (isAchieved ? 20.0 : 16.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCurrent
                        ? AppTheme.cyan
                        : (isAchieved
                            ? AppTheme.statusSesuai
                            : Colors.white),
                    border: Border.all(
                      color: isCurrent
                          ? AppTheme.coral
                          : (isAchieved
                              ? AppTheme.statusSesuai
                              : const Color(0xFFDFE0D6)),
                      width: isCurrent ? 3.0 : 2.0,
                    ),
                    boxShadow: isCurrent
                        ? [
                            BoxShadow(
                              color: AppTheme.coral.withValues(alpha: 0.38),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: isCurrent
                      ? Center(
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.coral,
                            ),
                          ),
                        )
                      : (isAchieved
                          ? const Center(
                              child: Icon(
                                Icons.check,
                                size: 12,
                                color: Colors.white,
                              ),
                            )
                          : null),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Label usia
          Expanded(
            child: Text(
              ageLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isCurrent
                    ? FontWeight.w700
                    : (isAchieved ? FontWeight.w600 : FontWeight.w400),
                color: isCurrent
                    ? AppTheme.ink
                    : (isAchieved ? AppTheme.ink : AppTheme.muted),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Lencana status jika tercapai (dan bukan usia sekarang yang punya penanda melayang)
          if (isAchieved && !isCurrent)
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.sageSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Tercapai',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.statusSesuai,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          // Ruang untuk penanda melayang, yang hanya sejajar dengan usia sekarang.
          if (isCurrent) const SizedBox(width: 130),
        ],
      ),
    );
  }

  Widget _buildCurrentAgeMarker({
    required Duration animationDuration,
    required int currentAgeMonth,
  }) {
    return AnimatedContainer(
      duration: animationDuration,
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.coral,
        borderRadius: BorderRadius.circular(AppTheme.radiusS),
        boxShadow: [
          BoxShadow(
            color: AppTheme.coral.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.place_rounded,
            size: 13,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              'Usia $currentAgeMonth bln',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
