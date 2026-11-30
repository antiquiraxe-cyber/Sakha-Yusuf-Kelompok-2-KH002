import 'package:flutter_test/flutter_test.dart';
import 'package:langkahawal/core/constants/app_constants.dart';
import 'package:langkahawal/features/child_profile/domain/entities/child_entity.dart';
import 'package:langkahawal/features/milestone/data/kpsp_question_bank.dart';
import 'package:langkahawal/features/milestone/data/milestone_journey_data.dart';
import 'package:langkahawal/features/milestone/domain/entities/milestone_entity.dart';
import 'package:langkahawal/features/tracking/domain/entities/growth_record_entity.dart';

final _birth = DateTime(2024, 1, 15);

final _child = ChildEntity(
  id: 'child-1',
  parentId: 'parent-1',
  name: 'Budi',
  birthDate: _birth,
  gender: Gender.male,
  createdAt: _birth,
);

GrowthRecordEntity _record(String id, DateTime date) => GrowthRecordEntity(
      id: id,
      childId: _child.id,
      recordDate: date,
      weightKg: 8,
      heightCm: 70,
      createdAt: date,
    );

MilestoneResultEntity _result(
  String id,
  int age,
  DateTime at, {
  MilestoneStatus status = MilestoneStatus.sesuai,
  Map<String, bool> answers = const {},
}) =>
    MilestoneResultEntity(
      id: id,
      childId: _child.id,
      ageMonthEvaluated: age,
      answers: answers,
      totalYes: answers.isEmpty ? 10 : answers.values.where((v) => v).length,
      status: status,
      evaluatedAt: at,
    );

List<JourneyAgePoint> _build({
  List<GrowthRecordEntity> records = const [],
  List<MilestoneResultEntity> history = const [],
}) =>
    buildJourney(
      child: _child,
      records: records,
      history: history,
      standardAges: AppConstants.kpspAgeMonths,
    );

void main() {
  group('KpspQuestionBank.availableAges', () {
    test('memakai AppConstants.kpspAgeMonths sebagai satu-satunya sumber', () {
      expect(KpspQuestionBank.availableAges, AppConstants.kpspAgeMonths);
    });
  });

  group('buildJourney', () {
    test('tanpa data mengembalikan 14 titik usia standar 3..60', () {
      final journey = _build();

      expect(journey.map((p) => p.ageMonth).toList(),
          [3, 6, 9, 12, 15, 18, 21, 24, 30, 36, 42, 48, 54, 60]);
      expect(journey.every((p) => p.isStandardAge), isTrue);
      expect(journey.every((p) => !p.hasKpsp && !p.hasRecords), isTrue);
    });

    test('setiap titik membawa soal KPSP usia itu', () {
      for (final point in _build()) {
        expect(point.questions, KpspQuestionBank.getQuestions(point.ageMonth));
        expect(point.questions, isNotEmpty);
      }
    });

    test('tidak pernah memuat usia 66 atau 72', () {
      final journey = _build(
        records: [_record('r-old', DateTime(2030, 1, 20))], // ~72 bulan
        history: [
          _result('k-66', 66, DateTime(2029, 7, 20)),
          _result('k-72', 72, DateTime(2030, 1, 20)),
        ],
      );
      final ages = journey.map((p) => p.ageMonth);

      expect(ages, isNot(contains(66)));
      expect(ages, isNot(contains(72)));
      expect(journey.where((p) => p.hasKpsp), isEmpty);
      // Catatan di atas 60 bulan tetap tercatat di titik terakhir (60).
      expect(journey.last.ageMonth, 60);
      expect(journey.last.records.single.id, 'r-old');
    });

    test('catatan < 3 bulan masuk pita awal 0 tanpa status KPSP', () {
      final journey = _build(records: [
        _record('r-1bln', DateTime(2024, 2, 20)),
        _record('r-2bln', DateTime(2024, 3, 20)),
      ]);

      expect(journey.length, 15);
      final early = journey.first;
      expect(early.ageMonth, 0);
      expect(early.isStandardAge, isFalse);
      expect(early.hasKpsp, isFalse);
      expect(early.questions, isEmpty);
      expect(early.records.map((r) => r.id), ['r-1bln', 'r-2bln']);
      expect(journey[1].ageMonth, 3);
      expect(journey[1].hasRecords, isFalse);
    });

    test('pita awal tidak ditambahkan bila tidak ada catatan < 3 bulan', () {
      final journey = _build(records: [_record('r', DateTime(2024, 5, 20))]);

      expect(journey.length, 14);
      expect(journey.first.ageMonth, 3);
    });

    test('catatan >= 3 bulan masuk usia standar terdekat ke bawah', () {
      final journey = _build(records: [
        _record('r-3', DateTime(2024, 4, 15)), // tepat 3 bulan
        _record('r-5', DateTime(2024, 6, 20)), // 5 bulan -> 3
        _record('r-11', DateTime(2024, 12, 20)), // 11 bulan -> 9
        _record('r-27', DateTime(2026, 4, 20)), // 27 bulan -> 24
      ]);

      JourneyAgePoint at(int age) =>
          journey.firstWhere((p) => p.ageMonth == age);

      expect(at(3).records.map((r) => r.id), ['r-3', 'r-5']);
      expect(at(9).records.map((r) => r.id), ['r-11']);
      expect(at(24).records.map((r) => r.id), ['r-27']);
      expect(at(6).hasRecords, isFalse);
    });

    test('hasil KPSP terbaru per usia yang dipakai', () {
      final journey = _build(history: [
        _result('lama', 9, DateTime(2024, 10, 20),
            status: MilestoneStatus.meragukan),
        _result('baru', 9, DateTime(2024, 11, 10)),
        _result('usia-12', 12, DateTime(2025, 1, 20)),
      ]);

      JourneyAgePoint at(int age) =>
          journey.firstWhere((p) => p.ageMonth == age);

      expect(at(9).result?.id, 'baru');
      expect(at(9).result?.status, MilestoneStatus.sesuai);
      expect(at(12).result?.id, 'usia-12');
      expect(at(6).hasKpsp, isFalse);
    });

    test('hasil terbaru menang walau history tidak terurut', () {
      final journey = _build(history: [
        _result('baru', 6, DateTime(2024, 8, 1)),
        _result('lama', 6, DateTime(2024, 7, 20)),
      ]);

      expect(journey.firstWhere((p) => p.ageMonth == 6).result?.id, 'baru');
    });
  });

  group('abilityOf', () {
    test('setiap usia standar punya kemampuan utama dengan indikator KPSP', () {
      for (final point in _build()) {
        final ability = abilityOf(point);
        expect(ability, isNotNull, reason: 'usia ${point.ageMonth}');
        expect(ability!.hasIndicator, isTrue, reason: 'usia ${point.ageMonth}');
        expect(
          point.questions.any((q) => q.id == ability.questionId),
          isTrue,
          reason: 'indikator usia ${point.ageMonth} harus berasal dari soal usia itu',
        );
        expect(ability.title.trim(), isNotEmpty);
      }
    });

    test('pita 0–3 bulan memakai ilustrasi bayi baru lahir tanpa indikator', () {
      final journey = _build(records: [_record('r-awal', DateTime(2024, 2, 20))]);
      final ability = abilityOf(journey.first)!;

      expect(ability.title, 'Awal kehidupan');
      expect(ability.pose, JourneyPose.newborn);
      expect(ability.hasIndicator, isFalse);
      expect(abilityAchieved(journey.first), isFalse);
    });

    test('abilityAchieved mengikuti jawaban pada hasil terbaru', () {
      final point = _build(history: [
        _result('k-9', 9, DateTime(2024, 10, 20)),
      ]).firstWhere((p) => p.ageMonth == 9);
      final ability = abilityOf(point)!;

      expect(abilityAchieved(point), isFalse, reason: 'jawaban belum diisi');

      final answered = _build(history: [
        _result(
          'k-9',
          9,
          DateTime(2024, 10, 20),
          answers: {ability.questionId: true},
        ),
      ]).firstWhere((p) => p.ageMonth == 9);

      expect(abilityAchieved(answered), isTrue);
      expect(yesCount(answered), 1);
      expect(answeredCount(answered), 1);
    });

    test('hitungan jawaban kosong saat belum diskrining', () {
      final point = _build().firstWhere((p) => p.ageMonth == 3);

      expect(point.hasKpsp, isFalse);
      expect(yesCount(point), 0);
      expect(answeredCount(point), 0);
      expect(abilityAchieved(point), isFalse);
    });
  });
}
