import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:langkahawal/core/constants/app_constants.dart';
import 'package:langkahawal/core/theme/app_theme.dart';
import 'package:langkahawal/features/child_profile/domain/entities/child_entity.dart';
import 'package:langkahawal/features/child_profile/presentation/providers/child_provider.dart';
import 'package:langkahawal/features/milestone/data/journey_sample_data.dart';
import 'package:langkahawal/features/milestone/domain/entities/milestone_entity.dart';
import 'package:langkahawal/features/milestone/presentation/providers/milestone_provider.dart';
import 'package:langkahawal/features/milestone/presentation/screens/milestone_journey_screen.dart';
import 'package:langkahawal/features/milestone/presentation/widgets/journey_path.dart';
import 'package:langkahawal/features/tracking/domain/entities/growth_record_entity.dart';
import 'package:langkahawal/features/tracking/presentation/providers/growth_record_provider.dart';

final _child = JourneySampleData.child();

/// Layar journey di 360×720, text scale 1.5 — sama dengan helper `phone()`.
Future<void> _pumpJourney(
  WidgetTester tester, {
  ChildEntity? child,
  List<GrowthRecordEntity>? records,
  List<MilestoneResultEntity>? history,
  bool disableAnimations = false,
}) async {
  final target = child ?? _child;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 720);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/milestone/${target.id}',
    routes: [
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (_, _) => const Scaffold(body: Text('Layar beranda')),
      ),
      GoRoute(
        path: '/milestone/:childId',
        name: 'milestone',
        builder: (_, state) => MilestoneJourneyScreen(
          childId: state.pathParameters['childId']!,
        ),
      ),
      GoRoute(
        path: '/kpsp/:childId',
        name: 'kpsp',
        builder: (_, _) => const Scaffold(body: Text('Layar kuesioner KPSP')),
      ),
      GoRoute(
        path: '/tracking/:childId',
        name: 'tracking',
        builder: (_, _) => const Scaffold(body: Text('Layar catatan')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        childListProvider.overrideWithValue([target]),
        growthRecordsStreamProvider.overrideWith(
          (_, _) => Stream.value(records ?? JourneySampleData.records(target)),
        ),
        milestoneHistoryStreamProvider.overrideWith(
          (_, _) => Stream.value(history ?? JourneySampleData.history(target)),
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
            disableAnimations: disableAnimations,
          ),
          child: page!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Gulir daftar sampai habis sambil mengumpulkan semua teks yang pernah tampil.
Future<Set<String>> _collectTexts(WidgetTester tester) async {
  final seen = <String>{};
  for (var i = 0; i < 80; i++) {
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      final data = text.data;
      if (data != null) seen.add(data);
    }
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    if (position.pixels >= position.maxScrollExtent) break;
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
  return seen;
}

void main() {
  group('MilestoneJourneyScreen', () {
    testWidgets('hanya menampilkan usia standar 3..60, tanpa 66/72', (
      tester,
    ) async {
      await _pumpJourney(tester);
      final texts = await _collectTexts(tester);

      for (final age in AppConstants.kpspAgeMonths) {
        expect(texts, contains('$age bulan'), reason: 'usia $age harus ada');
      }
      expect(texts, isNot(contains('66 bulan')));
      expect(texts, isNot(contains('72 bulan')));
      expect(find.byType(JourneyPath), findsOneWidget);
    });

    testWidgets('catatan fisik muncul di titik usia yang benar', (tester) async {
      await _pumpJourney(tester);

      // Catatan < 3 bulan masuk pita awal, tanpa status KPSP.
      expect(find.text('0–3 bulan (pertumbuhan)'), findsOneWidget);
      expect(find.text('Pertumbuhan'), findsOneWidget);
      expect(find.textContaining('BB 3,2 kg · TB 49,0 cm'), findsOneWidget);

      // Catatan usia 6 bulan (7,9 kg) ada di balok 6 bulan.
      await tester.scrollUntilVisible(
        find.textContaining('BB 7,9 kg'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('6 bulan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('status KPSP dan kalimat kemampuan utama muncul', (
      tester,
    ) async {
      await _pumpJourney(tester);
      final texts = await _collectTexts(tester);

      expect(texts.any((t) => t.startsWith('Sesuai · ')), isTrue);
      expect(texts.any((t) => t.startsWith('Meragukan · ')), isTrue);
      expect(texts, contains('Belum diskrining'));
      expect(
        texts,
        contains('Anak Anda sudah bisa mengangkat kepala saat telungkup.'),
      );
      // Usia 9 bulan pada data contoh: merangkak belum, jadi ada tips.
      expect(texts.any((t) => t.startsWith('Anak Anda belum terlihat')), isTrue);
      expect(texts, contains('Tips stimulasi'));
    });

    testWidgets('indikator KPSP tampil verbatim saat dibuka', (tester) async {
      await _pumpJourney(tester);

      final opener = find.text('Lihat 10 indikator KPSP');
      await tester.scrollUntilVisible(
        opener,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      // Taruh pembuka di tengah layar supaya tidak tertutup AppBar.
      await Scrollable.ensureVisible(
        tester.element(opener.first),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(opener.first);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Pada waktu bayi telentang, apakah masing-masing lengan dan '
          'tungkai bergerak dengan mudah?',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('tanpa data menampilkan empty state ramah, bukan crash', (
      tester,
    ) async {
      await _pumpJourney(tester, records: const [], history: const []);

      expect(find.text('Perjalanan belum dimulai'), findsOneWidget);
      expect(find.text('Catat pertumbuhan'), findsOneWidget);
      expect(find.text('0–3 bulan (pertumbuhan)'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Catat pertumbuhan'));
      await tester.pumpAndSettle();
      expect(find.text('Layar catatan'), findsOneWidget);
    });

    testWidgets('tombol "Lakukan skrining KPSP" membuka kuesioner', (
      tester,
    ) async {
      await _pumpJourney(tester);

      await tester.tap(find.text('Lakukan skrining KPSP'));
      await tester.pumpAndSettle();

      expect(find.text('Layar kuesioner KPSP'), findsOneWidget);
    });

    testWidgets('tombol kembali tanpa riwayat menuju beranda', (tester) async {
      await _pumpJourney(tester);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(find.text('Layar beranda'), findsOneWidget);
    });

    testWidgets('animasi sistem mati: tampil penuh tanpa overflow', (
      tester,
    ) async {
      await _pumpJourney(tester, disableAnimations: true);
      final texts = await _collectTexts(tester);

      expect(texts, contains('60 bulan'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('anak di bawah 3 bulan tidak punya usia sekarang', (
      tester,
    ) async {
      final now = DateTime.now();
      final baby = ChildEntity(
        id: 'bayi',
        parentId: 'p',
        name: 'Citra',
        birthDate: now.subtract(const Duration(days: 20)),
        gender: Gender.female,
        createdAt: now,
      );
      await _pumpJourney(
        tester,
        child: baby,
        records: [
          GrowthRecordEntity(
            id: 'r',
            childId: baby.id,
            recordDate: now.subtract(const Duration(days: 5)),
            weightKg: 3.6,
            heightCm: 51,
            headCircumferenceCm: 35,
            createdAt: now,
          ),
        ],
        history: const [],
      );
      final texts = await _collectTexts(tester);

      expect(texts, contains('0–3 bulan (pertumbuhan)'));
      expect(texts.any((t) => t.contains('LK 35,0 cm')), isTrue);
      expect(texts, isNot(contains('Saatnya skrining')));
    });
  });
}
