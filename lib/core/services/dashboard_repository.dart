import 'interview_models.dart';

/// Contract for loading aggregated dashboard overview data.
///
/// Presentation layers depend only on this interface so a live backend
/// can replace the mock implementation without changing widgets.
abstract interface class DashboardRepository {
  /// Fetches the current candidate's overview telemetry, recent sessions,
  /// resume status, readiness trend series, and notifications.
  Future<DashboardSnapshot> fetchOverview();
}
