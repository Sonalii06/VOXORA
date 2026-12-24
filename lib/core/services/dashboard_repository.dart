import 'interview_models.dart';

/// Contract for loading the candidate context shown on the dashboard.
///
/// Presentation layers depend only on this interface so a live backend
/// can replace the mock implementation without changing widgets.
abstract interface class DashboardRepository {
  /// Fetches the candidate's resume status and notifications.
  /// Session metrics come from session records instead.
  Future<DashboardSnapshot> fetchOverview();
}
