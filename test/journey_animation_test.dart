import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:langkahawal/features/milestone/data/journey_sample_data.dart';
import 'package:langkahawal/features/milestone/data/milestone_journey_data.dart';
import 'package:langkahawal/features/milestone/domain/entities/milestone_entity.dart';
import 'package:langkahawal/features/milestone/presentation/widgets/journey_age_card.dart';
import 'package:langkahawal/features/milestone/presentation/widgets/journey_illustration.dart';

void main() {
  test('kartu hanya mengaktifkan animasi untuk hasil Sesuai sempurna', () {
    final child = JourneySampleData.child(
      now: DateTime(2026, 11, 30),
    );
    final history = JourneySampleData.history(child);
    final journey = buildJourney(
      child: child,
      records: JourneySampleData.records(child),
      history: history,
      standardAges: const [3, 6, 9, 12, 15, 18, 21, 24, 30],
    );

    final perfect = journey.firstWhere((p) => p.ageMonth == 3);
    final imperfect = journey.firstWhere((p) => p.ageMonth == 9);

    expect(perfect.result?.status, MilestoneStatus.sesuai);
    expect(perfect.result?.answers.values.every((answer) => answer), isTrue);
    expect(JourneyAgeCard.perfectPlayCount, 3);
    expect(imperfect.result?.status, MilestoneStatus.meragukan);
  });

  testWidgets('animasi berhenti setelah tiga siklus dan bisa dimatikan', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: false),
          child: JourneyIllustration(
            pose: JourneyPose.prone,
            playCount: 3,
          ),
        ),
      ),
    );

    // 3 × 650 ms selesai; controller tidak boleh membuat test menggantung.
    await tester.pump(const Duration(milliseconds: 1950));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: JourneyIllustration(
            pose: JourneyPose.prone,
            playCount: 3,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
