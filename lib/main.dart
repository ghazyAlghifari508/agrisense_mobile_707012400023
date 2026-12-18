import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/laporan_cubit.dart';
import 'cubits/sensor_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'pages/login_page.dart';
import 'pages/main_shell.dart';
import 'pages/splash_page.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';
import 'widgets/app_feedback.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await LocalDb.instance();
  final initialTheme = await db.getThemeMode();
  final api = ApiService(db);
  final connectivity = ConnectivityCubit();

  runApp(
    AgriSenseApp(
      db: db,
      api: api,
      connectivityCubit: connectivity,
      initialTheme: initialTheme,
    ),
  );
}

/// Root aplikasi AgriSense Mobile (Ghazy Nabil Alghfari - 707012400023).
class AgriSenseApp extends StatelessWidget {
  const AgriSenseApp({
    super.key,
    required this.db,
    required this.api,
    required this.connectivityCubit,
    this.initialTheme = ThemeMode.light,
    this.showSplashDelay = true,
  });

  final LocalDb db;
  final ApiService api;
  final ConnectivityCubit connectivityCubit;
  final ThemeMode initialTheme;
  final bool showSplashDelay;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ThemeCubit(db, initialMode: initialTheme),
        ),
        BlocProvider.value(value: connectivityCubit),
        BlocProvider(
          create: (_) => AuthCubit(api, db)..checkSession(showSplashDelay: showSplashDelay),
        ),
        BlocProvider(create: (_) => SensorCubit(api, db)),
        BlocProvider(create: (_) => LaporanCubit(api, db)),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'AgriSense',
            scaffoldMessengerKey: rootScaffoldMessengerKey,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: BlocListener<AuthCubit, AuthState>(
              listenWhen: (prev, curr) =>
                  curr.status == AuthStatus.unauthenticated &&
                  prev.status == AuthStatus.authenticated &&
                  curr.feedbackMessage != null &&
                  curr.isError,
              listener: (context, state) {
                if (state.feedbackMessage != null) {
                  showAppSnackBar(context, state.feedbackMessage!, isError: true);
                }
              },
              child: BlocBuilder<AuthCubit, AuthState>(
                builder: (context, authState) {
                  switch (authState.status) {
                    case AuthStatus.checking:
                      return const SplashPage();
                    case AuthStatus.unauthenticated:
                      return const LoginPage();
                    case AuthStatus.authenticated:
                      return const MainShell();
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
