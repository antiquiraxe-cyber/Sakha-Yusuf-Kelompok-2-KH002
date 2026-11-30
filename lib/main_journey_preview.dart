import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'features/child_profile/presentation/providers/child_provider.dart';
import 'features/milestone/data/journey_sample_data.dart';
import 'features/milestone/presentation/providers/milestone_provider.dart';
import 'features/milestone/presentation/screens/milestone_journey_screen.dart';
import 'features/tracking/presentation/providers/growth_record_provider.dart';

/// Demo layar Milestone Journey dengan data contoh (tanpa Firebase/login).
///
/// Jalankan dengan:
///   flutter run -t lib/main_journey_preview.dart -d chrome
void main() {
  final child = JourneySampleData.child();
  final records = JourneySampleData.records(child);
  final history = JourneySampleData.history(child);

  Widget placeholder(String title) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Layar ini hanya tersedia di aplikasi utama (butuh login).',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  final router = GoRouter(
    initialLocation: '/milestone/${child.id}',
    routes: [
      GoRoute(
        path: '/home',
        name: 'home',
        redirect: (_, _) => '/milestone/${child.id}',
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
        builder: (_, _) => placeholder('Evaluasi KPSP'),
      ),
      GoRoute(
        path: '/tracking/:childId',
        name: 'tracking',
        builder: (_, _) => placeholder('Catatan'),
      ),
    ],
  );

  runApp(
    ProviderScope(
      overrides: [
        childListProvider.overrideWithValue([child]),
        growthRecordsStreamProvider.overrideWith(
          (_, _) => Stream.value(records),
        ),
        milestoneHistoryStreamProvider.overrideWith(
          (_, _) => Stream.value(history),
        ),
      ],
      child: MaterialApp.router(
        title: 'LangkahAwal — Journey (demo)',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );
}
