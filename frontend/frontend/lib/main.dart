import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'features/auth/presentation/login_screen.dart';
import 'shared/di/app_providers.dart';
import 'shared/theme/app_theme_controller.dart';

void main() {
  runApp(const SmartAttendanceApp());
}

class SmartAttendanceApp extends StatelessWidget {
  const SmartAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: AppProviders.all,
      child: Consumer<AppThemeController>(
        builder: (BuildContext context, AppThemeController themeController, _) {
          return MaterialApp(
            title: 'Smart Attendance System',
            debugShowCheckedModeBanner: false,
            themeMode: themeController.themeMode,
            theme: _buildTheme(Brightness.light),
            darkTheme: _buildTheme(Brightness.dark),
            builder: (BuildContext context, Widget? child) {
              return Stack(
                children: <Widget>[
                  if (child != null) child,
                  const _GlobalThemeToggle(),
                ],
              );
            },
            home: const LoginScreen(),
          );
        },
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1D4ED8),
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          brightness == Brightness.light ? const Color(0xFFF5F8FF) : null,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light ? Colors.white : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _GlobalThemeToggle extends StatelessWidget {
  const _GlobalThemeToggle();

  @override
  Widget build(BuildContext context) {
    final AppThemeController controller = context.watch<AppThemeController>();
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Material(
            color: theme.colorScheme.surface,
            elevation: 1,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              onPressed: controller.toggleThemeMode,
              icon: Icon(
                controller.isDarkMode
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
