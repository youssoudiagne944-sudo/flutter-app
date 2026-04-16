import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/onboarding_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/collaborations/screens/collaborations_screen.dart';
import '../features/qr_scanner/screens/qr_screen.dart';
import '../features/questionnaire/screens/questionnaire_screen.dart';
import '../features/questionnaire/screens/activity_questionnaire_screen.dart';
import '../features/dashboard/screens/activity_dashboard.dart';
import '../features/dashboard/screens/recommender_dashboard.dart';

// Chiavi globali per navigazione nested
final _rootNavigatorKey = GlobalKey<NavigatorState>();

// Tutte le route dell'app centralizzate qui.
// Aggiungere nuove route in questo file, mai usare Navigator.push direttamente
// (eccezione: il questionario first-session viene pushato da HomeScreen
//  come fullscreenDialog per sovrapposi alla shell senza cambiare URL).
final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (_, __) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (_, __) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/home/:role',
      builder: (_, state) {
        final role = state.pathParameters['role'] ?? 'cliente';
        return HomeScreen(role: role);
      },
    ),
    GoRoute(
      path: '/dashboard/activity',
      builder: (_, __) => const ActivityDashboard(),
    ),
    GoRoute(
      path: '/dashboard/recommender',
      builder: (_, __) => const RecommenderDashboard(),
    ),
    GoRoute(
      path: '/collaborations',
      builder: (_, __) => const CollaborationsScreen(),
    ),
    GoRoute(
      path: '/qr',
      builder: (_, __) => const QrScreen(),
    ),
    // Questionario IA per il ruolo Raccomandante
    GoRoute(
      path: '/questionnaire',
      builder: (_, __) => const QuestionnaireScreen(),
    ),
    // Questionario first-session per il ruolo Attività
    // Mostra le domande sulla struttura e i raccomandanti abbinati
    GoRoute(
      path: '/questionnaire/activity',
      builder: (_, __) => const ActivityQuestionnaireScreen(),
    ),
  ],
);