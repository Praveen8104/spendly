import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/sync/firebase_bootstrap.dart';
import 'core/sync/sync_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_theme.dart';
import 'domain/repositories/category_repository.dart';
import 'domain/repositories/friend_repository.dart';
import 'domain/repositories/goal_repository.dart';
import 'domain/repositories/transaction_repository.dart';
import 'domain/repositories/user_settings_repository.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';
import 'presentation/state/spendly_cubit.dart';
import 'presentation/state/spendly_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootstrapFirebase();
  await setupServiceLocator();
  runApp(const SpendlyApp());
}

class SpendlyApp extends StatelessWidget {
  const SpendlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SpendlyCubit(
        sl<TransactionRepository>(),
        sl<CategoryRepository>(),
        sl<FriendRepository>(),
        sl<UserSettingsRepository>(),
        sl<GoalRepository>(),
        sync: sl.isRegistered<SyncService>() ? sl<SyncService>() : null,
      )..start(),
      // Rebuilds whenever the user's theme choice changes, so switching
      // light/dark or accent palette in Settings re-themes the whole app live.
      child: BlocBuilder<SpendlyCubit, SpendlyState>(
        buildWhen: (a, b) =>
            a.settings.isDarkMode != b.settings.isDarkMode ||
            a.settings.themePalette != b.settings.themePalette,
        builder: (context, state) {
          // Drive the static palette façade from persisted settings.
          AppColors.palette = AppPalette.resolve(
            state.settings.themePalette,
            state.settings.isDarkMode,
          );
          return MaterialApp(
            title: 'Spendly',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.themeFor(AppColors.palette),
            home: const _Root(),
          );
        },
      ),
    );
  }
}

/// Decides the first screen: onboarding on first launch, else the app shell.
/// Waits for the initial load so existing users don't flash the onboarding.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      buildWhen: (a, b) =>
          a.loading != b.loading ||
          a.settings.onboardingDone != b.settings.onboardingDone,
      builder: (context, state) {
        if (state.loading) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return state.settings.onboardingDone
            ? const HomeShell()
            : const OnboardingScreen();
      },
    );
  }
}
