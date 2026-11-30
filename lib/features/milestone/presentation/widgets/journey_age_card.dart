import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/animated_entrance.dart';
import '../../../tracking/domain/entities/growth_record_entity.dart';
import '../../data/milestone_journey_data.dart';
import '../../domain/entities/milestone_entity.dart';
import 'journey_illustration.dart';

/// Satu "balok" perjalanan untuk satu titik usia.
///
/// Isi: ilustrasi kemampuan utama, kalimat "Anak Anda sudah bisa …", status
/// KPSP terbaru, catatan BB/TB/LK, tips stimulasi, dan indikator KPSP verbatim.
class JourneyAgeCard extends StatelessWidget {
  final JourneyAgePoint point;
  final bool isCurrent;
  final bool animate;

  const JourneyAgeCard({
    super.key,
    required this.point,
    this.isCurrent = false,
    this.animate = true,
  });

  static const Color _neutral = Color(0xFF6B6D64);

  bool get _isGrowthBand => !point.isStandardAge;
  bool get _isScreened => point.hasKpsp;
  bool get _needsScreening => isCurrent && !_isScreened;
  bool get _isActive =>
      _isGrowthBand || _isScreened || isCurrent || point.hasRecords;

  /// Semua indikator KPSP usia ini dijawab "Ya" (mis. 10/10, atau 9/9).
  bool get _isPerfect {
    final result = point.result;
    if (result == null || result.status != MilestoneStatus.sesuai) {
      return false;
    }
    final total = point.questions.length;
    return total > 0 &&
        point.questions.every((q) => result.answers[q.id] == true);
  }

  /// Berapa kali ilustrasi bergerak saat tampil: hanya untuk hasil sempurna.
  static const int perfectPlayCount = 3;

  String get _ageLabel =>
      _isGrowthBand ? '0–3 bulan (pertumbuhan)' : '${point.ageMonth} bulan';

  String get _chipLabel {
    if (_isGrowthBand) return 'Pertumbuhan';
    final result = point.result;
    if (result == null) {
      return _needsScreening ? 'Saatnya skrining' : 'Belum diskrining';
    }
    return '${_statusLabel(result.status)} · '
        '${yesCount(point)}/${answeredCount(point)}';
  }

  Color get _chipColor {
    if (_isGrowthBand) return AppTheme.statusSesuai;
    final result = point.result;
    if (result == null) return _needsScreening ? AppTheme.coralText : _neutral;
    return _statusColor(result.status);
  }

  Color get _bandColor {
    if (_isGrowthBand) return AppTheme.sageSoft;
    final result = point.result;
    if (result == null) {
      return _needsScreening ? AppTheme.coralSoft : const Color(0xFFECECE5);
    }
    return switch (result.status) {
      MilestoneStatus.sesuai => AppTheme.sageSoft,
      MilestoneStatus.meragukan => const Color(0xFFF6E7CC),
      MilestoneStatus.penyimpangan => const Color(0xFFF7DAD4),
    };
  }

  static String _statusLabel(MilestoneStatus status) => switch (status) {
    MilestoneStatus.sesuai => 'Sesuai',
    MilestoneStatus.meragukan => 'Meragukan',
    MilestoneStatus.penyimpangan => 'Penyimpangan',
  };

  static Color _statusColor(MilestoneStatus status) => switch (status) {
    MilestoneStatus.sesuai => AppTheme.statusSesuai,
    MilestoneStatus.meragukan => AppTheme.statusMeragukan,
    MilestoneStatus.penyimpangan => AppTheme.statusPenyimpangan,
  };

  @override
  Widget build(BuildContext context) {
    final card = _buildCard(context);
    return animate ? AnimatedEntrance(child: card) : card;
  }

  Widget _buildCard(BuildContext context) {
    final ability = abilityOf(point);
    final tip = _tipText();
    final result = point.result;

    return Container(
      decoration: BoxDecoration(
        color: _isActive ? AppTheme.surfaceColor : const Color(0xFFF7F7F2),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: isCurrent ? AppTheme.coral : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: _bandColor,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _Pill(
                      label: _ageLabel,
                      background: AppTheme.surfaceColor,
                      foreground: AppTheme.ink,
                    ),
                    _Pill(
                      label: _chipLabel,
                      background: _chipColor,
                      foreground: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Center(
                  child: JourneyIllustration(
                    pose: ability?.pose ?? JourneyPose.newborn,
                    height: 108,
                    dimmed: !_isActive,
                    playCount: animate && _isPerfect ? perfectPlayCount : 0,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ability != null) ...[
                  if (ability.hasIndicator)
                    const Text(
                      'KEMAMPUAN UTAMA',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 0.5,
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    ability.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  _sayText(ability),
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: AppTheme.ink,
                  ),
                ),
                if (result != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Diskrining ${_formatDate(result.evaluatedAt)}',
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                ],
                if (point.hasRecords) ...[
                  const SizedBox(height: 8),
                  _RecordChips(records: point.records),
                ],
                if (tip != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.cyan,
                      borderRadius: BorderRadius.circular(AppTheme.radiusS),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tips stimulasi',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          tip,
                          style: const TextStyle(fontSize: 12, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
                if (point.questions.isNotEmpty) _IndicatorExpansion(point: point),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _sayText(JourneyAbility? ability) {
    if (_isGrowthBand) {
      return 'Skrining KPSP baru dimulai di usia 3 bulan. '
          'Pada masa ini yang dipantau berat dan tinggi badan.';
    }
    final age = point.ageMonth;
    if (ability == null) {
      return _needsScreening
          ? 'Saatnya skrining KPSP usia $age bulan.'
          : 'Indikator perkembangan usia $age bulan.';
    }
    final title = ability.title[0].toLowerCase() + ability.title.substring(1);
    final result = point.result;
    if (result == null) {
      return _needsScreening
          ? 'Saatnya skrining. Umumnya di usia $age bulan anak mulai $title.'
          : 'Umumnya di usia $age bulan anak mulai $title.';
    }
    if (abilityAchieved(point)) return 'Anak Anda sudah bisa $title.';
    if (result.status == MilestoneStatus.sesuai) {
      return 'Anak Anda belum terlihat $title, tapi hasil skrining '
          '$age bulan tetap Sesuai.';
    }
    return 'Anak Anda belum terlihat $title. '
        'Tidak apa-apa, coba stimulasi di rumah.';
  }

  /// Tips stimulasi dari soal KPSP pertama yang dijawab "Tidak".
  String? _tipText() {
    final result = point.result;
    if (result == null || abilityAchieved(point)) return null;
    for (final question in point.questions) {
      if (result.answers[question.id] == false) {
        final tip = question.stimulationTip;
        if (tip != null && tip.trim().isNotEmpty) return tip;
      }
    }
    return null;
  }
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Ags',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _formatNumber(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');

class _Pill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RecordChips extends StatelessWidget {
  final List<GrowthRecordEntity> records;

  const _RecordChips({required this.records});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final record in records)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.canvas,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _label(record),
              style: const TextStyle(fontSize: 11, color: AppTheme.ink),
            ),
          ),
      ],
    );
  }

  static String _label(GrowthRecordEntity record) {
    final head = record.headCircumferenceCm;
    return '${_formatDate(record.recordDate)} · '
        'BB ${_formatNumber(record.weightKg)} kg · '
        'TB ${_formatNumber(record.heightCm)} cm'
        '${head == null ? '' : ' · LK ${_formatNumber(head)} cm'}';
  }
}

class _IndicatorExpansion extends StatelessWidget {
  final JourneyAgePoint point;

  const _IndicatorExpansion({required this.point});

  @override
  Widget build(BuildContext context) {
    final answers = point.result?.answers;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 4),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          'Lihat ${point.questions.length} indikator KPSP',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        children: [
          for (final question in point.questions)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AnswerMark(answered: answers?[question.id]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Teks indikator KPSP ditampilkan apa adanya.
                        Text(
                          question.question,
                          style: const TextStyle(fontSize: 11.5, height: 1.5),
                        ),
                        Text(
                          _aspectLabel(question.aspect),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _aspectLabel(MilestoneAspect aspect) => switch (aspect) {
    MilestoneAspect.grossMotor => 'Motorik kasar',
    MilestoneAspect.fineMotor => 'Motorik halus',
    MilestoneAspect.speech => 'Bicara & bahasa',
    MilestoneAspect.social => 'Sosialisasi & kemandirian',
  };
}

class _AnswerMark extends StatelessWidget {
  final bool? answered;

  const _AnswerMark({required this.answered});

  @override
  Widget build(BuildContext context) {
    final (color, symbol) = switch (answered) {
      true => (AppTheme.statusSesuai, '✓'),
      false => (AppTheme.statusMeragukan, '!'),
      null => (const Color(0xFFA9AA9F), '·'),
    };

    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        symbol,
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
