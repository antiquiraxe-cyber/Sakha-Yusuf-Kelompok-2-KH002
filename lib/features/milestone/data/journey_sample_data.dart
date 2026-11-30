import '../../../core/constants/app_constants.dart';
import '../../child_profile/domain/entities/child_entity.dart';
import '../../tracking/domain/entities/growth_record_entity.dart';
import 'kpsp_question_bank.dart';
import '../domain/entities/milestone_entity.dart';

/// Data contoh untuk demo layar journey tanpa Firestore.
///
/// Dipakai oleh `main_journey_preview.dart` (demo ke dosen) dan widget test.
/// Isinya bukan data asli: satu anak berumur 30 bulan dengan catatan
/// pertumbuhan sejak lahir dan hasil KPSP di setiap usia standar.
class JourneySampleData {
  JourneySampleData._();

  static const String childId = 'demo-child';

  static ChildEntity child({DateTime? now}) {
    final today = now ?? DateTime.now();
    return ChildEntity(
      id: childId,
      parentId: 'demo-parent',
      name: 'Budi',
      birthDate: DateTime(today.year - 2, today.month - 6, today.day),
      gender: Gender.male,
      createdAt: today,
    );
  }

  /// Catatan BB/TB: lahir, 1, 2, 6, 12, 18, dan 24 bulan.
  /// Nilai mendekati median WHO laki-laki supaya grafik tetap wajar.
  static List<GrowthRecordEntity> records(ChildEntity child) {
    const points = <({int month, double weight, double height})>[
      (month: 0, weight: 3.2, height: 49),
      (month: 1, weight: 4.4, height: 54),
      (month: 2, weight: 5.6, height: 58),
      (month: 6, weight: 7.9, height: 67),
      (month: 12, weight: 9.6, height: 75),
      (month: 18, weight: 10.9, height: 82),
      (month: 24, weight: 12.2, height: 87),
    ];

    return [
      for (var i = 0; i < points.length; i++)
        GrowthRecordEntity(
          id: 'record-$i',
          childId: child.id,
          recordDate: _addMonths(child.birthDate, points[i].month),
          weightKg: points[i].weight,
          heightCm: points[i].height,
          createdAt: _addMonths(child.birthDate, points[i].month),
        ),
    ];
  }

  /// Hasil KPSP untuk setiap usia yang sudah dilalui anak ini.
  ///
  /// Usia 9 bulan sengaja dibuat "Meragukan" (kemampuan merangkak belum) supaya
  /// contoh punya satu kartu yang menampilkan tips stimulasi.
  static List<MilestoneResultEntity> history(ChildEntity child) {
    final currentAge = child.ageInMonths;
    final ages = AppConstants.kpspAgeMonths.where((a) => a <= currentAge);
    final results = <MilestoneResultEntity>[];

    for (final age in ages) {
      final questions = KpspQuestionBank.getQuestions(age);
      final answers = <String, bool>{};
      for (final question in questions) {
        final text = question.question.toLowerCase();
        final isCrawling = text.contains('dapat merangkak');
        final isHoldingBottle = age == 9 && text.contains('memegang botol');
        // 24 bulan: Sesuai 9/10, supaya ada contoh "Sesuai" yang tidak 10/10.
        final isUndressing = age == 24 && text.contains('melepas pakaian');
        answers[question.id] = !(isCrawling || isHoldingBottle || isUndressing);
      }
      final totalYes = answers.values.where((v) => v).length;

      results.add(
        MilestoneResultEntity(
          id: 'history-$age',
          childId: child.id,
          ageMonthEvaluated: age,
          answers: answers,
          totalYes: totalYes,
          status: MilestoneResultEntity.calculateStatus(
            totalYes,
            questions.length,
          ),
          evaluatedAt: _addMonths(child.birthDate, age),
        ),
      );
    }

    // Riwayat dari yang terbaru, seperti keluaran repository.
    return results.reversed.toList();
  }

  static DateTime _addMonths(DateTime date, int months) {
    final rawMonth = date.month + months;
    final year = date.year + (rawMonth - 1) ~/ 12;
    final month = (rawMonth - 1) % 12 + 1;
    final day = date.day;
    return DateTime(year, month, day);
  }
}
