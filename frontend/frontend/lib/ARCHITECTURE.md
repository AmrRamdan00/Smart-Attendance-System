# Smart Attendance Frontend Architecture

This project uses feature-driven clean architecture and keeps business logic outside UI.

## Folder Tree

```text
lib/
  core/
    theme/
    utils/
    widgets/
  shared/
    di/
      app_providers.dart
    navigation/
  features/
    auth/
      domain/
        entities/
          student.dart
        repositories/
          auth_repository.dart
      data/
        datasources/
          auth_mock_data_source.dart
        models/
          student_model.dart
        repositories/
          auth_repository_impl.dart
      presentation/
        providers/
          auth_provider.dart
        screens/
          login_screen.dart
        widgets/
    attendance/
      domain/
        entities/
          qr_code.dart
          attendance_record.dart
        repositories/
          attendance_repository.dart
      data/
        datasources/
          attendance_mock_data_source.dart
        models/
          qr_code_model.dart
          attendance_record_model.dart
        repositories/
          attendance_repository_impl.dart
      presentation/
        providers/
          attendance_provider.dart
        screens/
        widgets/
  main.dart
```
