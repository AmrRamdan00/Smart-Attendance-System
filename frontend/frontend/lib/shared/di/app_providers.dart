import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:http/http.dart' as http;

import '../../shared/network/api_client.dart';
import '../../shared/network/api_config.dart';
import '../../features/attendance/data/datasources/attendance_api_data_source.dart';
import '../../features/attendance/data/repositories/attendance_repository_impl.dart';
import '../../features/attendance/domain/repositories/attendance_repository.dart';
import '../../features/attendance/presentation/providers/attendance_provider.dart';
import '../../features/auth/data/datasources/auth_api_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/instructor/data/datasources/instructor_api_data_source.dart';
import '../../features/instructor/data/repositories/instructor_repository_impl.dart';
import '../../features/instructor/domain/repositories/instructor_repository.dart';
import '../../features/instructor/presentation/providers/dashboard_provider.dart';
import '../theme/app_theme_controller.dart';

class AppProviders {
  static List<SingleChildWidget> all = <SingleChildWidget>[
    ChangeNotifierProvider<AppThemeController>(
      create: (_) => AppThemeController(),
    ),
    Provider<http.Client>(create: (_) => http.Client()),
    Provider<ApiClient>(
      create: (context) => ApiClient(
        httpClient: context.read<http.Client>(),
        baseUrl: ApiConfig.baseUrl,
      ),
    ),
    Provider<AuthApiDataSource>(
        create: (context) => AuthApiDataSource(context.read<ApiClient>())),
    Provider<AttendanceApiDataSource>(
      create: (context) => AttendanceApiDataSource(context.read<ApiClient>()),
    ),
    Provider<InstructorApiDataSource>(
      create: (context) => InstructorApiDataSource(context.read<ApiClient>()),
    ),
    Provider<AuthRepository>(
      create: (context) =>
          AuthRepositoryImpl(context.read<AuthApiDataSource>()),
    ),
    Provider<AttendanceRepository>(
      create: (context) =>
          AttendanceRepositoryImpl(context.read<AttendanceApiDataSource>()),
    ),
    Provider<InstructorRepository>(
      create: (context) =>
          InstructorRepositoryImpl(context.read<InstructorApiDataSource>()),
    ),
    ChangeNotifierProvider<AuthProvider>(
      create: (context) => AuthProvider(context.read<AuthRepository>()),
    ),
    ChangeNotifierProvider<AttendanceProvider>(
      create: (context) =>
          AttendanceProvider(context.read<AttendanceRepository>()),
    ),
    ChangeNotifierProvider<DashboardProvider>(
      create: (context) =>
          DashboardProvider(context.read<InstructorRepository>()),
    ),
  ];
}
