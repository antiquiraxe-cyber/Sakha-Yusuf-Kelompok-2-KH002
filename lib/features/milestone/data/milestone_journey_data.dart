import 'package:langkahawal/features/child_profile/domain/entities/child_entity.dart';
import 'package:langkahawal/features/milestone/data/kpsp_question_bank.dart';
import 'package:langkahawal/features/milestone/domain/entities/milestone_entity.dart';
import 'package:langkahawal/features/tracking/domain/entities/growth_record_entity.dart';

/// Satu titik pada perjalanan perkembangan anak.
///
/// [ageMonth] = usia standar KPSP (3..60), atau 0 untuk pita awal 0–3 bulan
/// yang hanya berisi catatan pertumbuhan (tanpa status KPSP).
class JourneyAgePoint {
  final int ageMonth;
  final List<MilestoneQuestionEntity> questions;
  final MilestoneResultEntity? result;
  final List<GrowthRecordEntity> records;

  const JourneyAgePoint({
    required this.ageMonth,
    required this.questions,
    required this.result,
    required this.records,
  });

  bool get isStandardAge => ageMonth > 0;
  bool get hasKpsp => result != null;
  bool get hasRecords => records.isNotEmpty;
}

/// Menyusun catatan fisik + hasil KPSP menjadi titik-titik perjalanan.
///
/// Aturan (docs/TUGAS-MILESTONE-JOURNEY.md bagian 7):
/// - Satu titik untuk setiap usia di [standardAges] (urut naik).
/// - Catatan fisik saat usia < 3 bulan masuk pita `ageMonth: 0`, yang hanya
///   ditambahkan bila ada catatan di rentang itu.
/// - Catatan usia >= 3 bulan masuk ke usia standar terdekat ke bawah.
/// - [result] = hasil KPSP terbaru per usia; usia di luar [standardAges]
///   (mis. 66/72) diabaikan.
List<JourneyAgePoint> buildJourney({
  required ChildEntity child,
  required List<GrowthRecordEntity> records,
  required List<MilestoneResultEntity> history,
  required List<int> standardAges,
}) {
  final ages = standardAges.where((a) => a > 0).toSet().toList()..sort();
  if (ages.isEmpty) return const [];

  final recordsByAge = <int, List<GrowthRecordEntity>>{};
  for (final record in records) {
    final ageAtRecord = child.ageInMonthsAt(record.recordDate);
    // Sama dengan KpspQuestionBank.getNearestAge, tapi mengikuti standardAges.
    final pointAge =
        ageAtRecord < ages.first ? 0 : _nearestAgeBelow(ageAtRecord, ages);
    recordsByAge.putIfAbsent(pointAge, () => []).add(record);
  }
  for (final list in recordsByAge.values) {
    list.sort((a, b) => a.recordDate.compareTo(b.recordDate));
  }

  // Hasil terbaru per usia (tidak bergantung pada urutan history).
  final latestByAge = <int, MilestoneResultEntity>{};
  for (final result in history) {
    final age = result.ageMonthEvaluated;
    if (!ages.contains(age)) continue;
    final current = latestByAge[age];
    if (current == null || result.evaluatedAt.isAfter(current.evaluatedAt)) {
      latestByAge[age] = result;
    }
  }

  final earlyRecords = recordsByAge[0];
  return [
    if (earlyRecords != null && earlyRecords.isNotEmpty)
      JourneyAgePoint(
        ageMonth: 0,
        questions: const [],
        result: null,
        records: List.unmodifiable(earlyRecords),
      ),
    for (final age in ages)
      JourneyAgePoint(
        ageMonth: age,
        questions: KpspQuestionBank.getQuestions(age),
        result: latestByAge[age],
        records: List.unmodifiable(recordsByAge[age] ?? const []),
      ),
  ];
}

int _nearestAgeBelow(int ageMonths, List<int> sortedAges) {
  var selected = sortedAges.first;
  for (final age in sortedAges) {
    if (ageMonths >= age) {
      selected = age;
    } else {
      break;
    }
  }
  return selected;
}

/// Ilustrasi yang digambar kode (bukan aset gambar) untuk satu titik usia.
enum JourneyPose {
  newborn,
  prone,
  sit,
  crawl,
  stand,
  walk,
  kick,
  stairs,
  trike,
  onefoot,
  draw,
  jump,
  hop,
}

/// Kemampuan utama sebuah titik usia: satu indikator KPSP yang mewakili usia itu.
class JourneyAbility {
  final String title;
  final String questionId;
  final JourneyPose pose;

  const JourneyAbility({
    required this.title,
    required this.questionId,
    required this.pose,
  });

  bool get hasIndicator => questionId.isNotEmpty;
}

/// Kemampuan utama per usia KPSP, diambil dari indikator Kemenkes (SDIDTK).
/// [keyword] harus muncul di salah satu soal usia itu pada `KpspQuestionBank`.
const Map<int, ({String title, String keyword, JourneyPose pose})>
    _abilityTable = {
  3: (
    title: 'Mengangkat kepala saat telungkup',
    keyword: 'dagunya terangkat',
    pose: JourneyPose.prone,
  ),
  6: (
    title: 'Duduk sendiri beberapa detik',
    keyword: 'duduk sendiri tanpa bantuan selama',
    pose: JourneyPose.sit,
  ),
  9: (
    title: 'Merangkak',
    keyword: 'dapat merangkak',
    pose: JourneyPose.crawl,
  ),
  12: (
    title: 'Berdiri sendiri tanpa pegangan',
    keyword: 'berdiri sendiri tanpa berpegangan',
    pose: JourneyPose.stand,
  ),
  15: (
    title: 'Mulai berjalan',
    keyword: 'jalan sendiri atau jalan',
    pose: JourneyPose.walk,
  ),
  18: (
    title: 'Berjalan tanpa terhuyung',
    keyword: 'berjalan tanpa terhuyung',
    pose: JourneyPose.walk,
  ),
  21: (
    title: 'Berjalan mundur',
    keyword: 'berjalan mundur',
    pose: JourneyPose.walk,
  ),
  24: (
    title: 'Menendang bola',
    keyword: 'menendangnya',
    pose: JourneyPose.kick,
  ),
  30: (
    title: 'Naik tangga sendiri',
    keyword: 'naik tangga',
    pose: JourneyPose.stairs,
  ),
  36: (
    title: 'Mengayuh sepeda roda tiga',
    keyword: 'sepeda roda tiga',
    pose: JourneyPose.trike,
  ),
  42: (
    title: 'Berdiri satu kaki',
    keyword: 'berdiri satu kaki',
    pose: JourneyPose.onefoot,
  ),
  48: (
    title: 'Menggambar lingkaran',
    keyword: 'menggambar lingkaran',
    pose: JourneyPose.draw,
  ),
  54: (
    title: 'Melompati kertas',
    keyword: 'melompati panjang kertas',
    pose: JourneyPose.jump,
  ),
  60: (
    title: 'Melompat dengan satu kaki',
    keyword: 'melompat dengan satu kaki',
    pose: JourneyPose.hop,
  ),
};

/// Kemampuan utama untuk [point].
///
/// Pita awal (`ageMonth == 0`) memakai ilustrasi bayi baru lahir tanpa
/// indikator KPSP. Usia yang tidak ada di tabel mengembalikan `null`.
JourneyAbility? abilityOf(JourneyAgePoint point) {
  if (point.ageMonth <= 0) {
    return const JourneyAbility(
      title: 'Awal kehidupan',
      questionId: '',
      pose: JourneyPose.newborn,
    );
  }
  final entry = _abilityTable[point.ageMonth];
  if (entry == null) return null;

  final keyword = entry.keyword.toLowerCase();
  MilestoneQuestionEntity? match;
  for (final q in point.questions) {
    if (q.question.toLowerCase().contains(keyword)) {
      match = q;
      break;
    }
  }

  return JourneyAbility(
    title: entry.title,
    questionId: match?.id ?? '',
    pose: entry.pose,
  );
}

/// `true` bila indikator kemampuan utama dijawab "Ya" pada hasil KPSP terbaru.
bool abilityAchieved(JourneyAgePoint point) {
  final ability = abilityOf(point);
  final result = point.result;
  if (ability == null || result == null || !ability.hasIndicator) return false;
  return result.answers[ability.questionId] ?? false;
}

/// Jumlah jawaban "Ya" pada hasil KPSP titik ini (0 bila belum diskrining).
int yesCount(JourneyAgePoint point) {
  final result = point.result;
  if (result == null) return 0;
  return result.answers.values.where((v) => v).length;
}

/// Jumlah soal yang dijawab pada hasil KPSP titik ini (0 bila belum diskrining).
int answeredCount(JourneyAgePoint point) {
  return point.result?.answers.length ?? 0;
}
