/// Centralized, URI-encoded route builders and path patterns for PhotoGrade.
class AppRoutes {
  const AppRoutes._();

  // Bottom shell branch paths
  static const String homeRoot = '/home';
  static const String homeClasses = '/home/classes';
  static const String homeQuickScan = '/home/quick-scan';
  static const String homeTemplates = '/home/templates';

  // Route path patterns for GoRouter registration
  static const String classDetailPattern = '/classes/:classId';
  static const String examNewPattern = '/classes/:classId/exams/new';
  static const String examEditPattern = '/classes/:classId/exams/:examId/edit';
  static const String examDashboardPattern = '/exams/:examId';
  static const String answerKeyPattern = '/exams/:examId/key';
  static const String scanPattern = '/exams/:examId/scan';
  static const String calibratePattern = '/exams/:examId/calibrate';
  static const String reviewPattern = '/exams/:examId/review';
  static const String templatesPattern = '/templates';

  static String home({int tab = 0}) => switch (tab) {
    1 => homeQuickScan,
    2 => homeTemplates,
    _ => homeClasses,
  };

  static String classDetail(String classId) =>
      Uri(path: '/classes/${Uri.encodeComponent(classId)}').toString();

  static String examNew(String classId) =>
      Uri(path: '/classes/${Uri.encodeComponent(classId)}/exams/new').toString();

  static String examEdit(String classId, String examId) => Uri(
    path:
        '/classes/${Uri.encodeComponent(classId)}/exams/${Uri.encodeComponent(examId)}/edit',
  ).toString();

  static String examDashboard(String examId) =>
      Uri(path: '/exams/${Uri.encodeComponent(examId)}').toString();

  static String answerKey(String examId, {bool fromCreate = false}) => Uri(
    path: '/exams/${Uri.encodeComponent(examId)}/key',
    queryParameters: fromCreate ? const {'fromCreate': 'true'} : null,
  ).toString();

  static String scan(String examId) =>
      Uri(path: '/exams/${Uri.encodeComponent(examId)}/scan').toString();

  static String calibrate(String examId, {String? imagePath}) => Uri(
    path: '/exams/${Uri.encodeComponent(examId)}/calibrate',
    queryParameters: imagePath == null ? null : {'imagePath': imagePath},
  ).toString();

  static String review(String examId, {String? submissionId}) => Uri(
    path: '/exams/${Uri.encodeComponent(examId)}/review',
    queryParameters: submissionId == null ? null : {'submissionId': submissionId},
  ).toString();

  static String templates({String? examId}) => Uri(
    path: templatesPattern,
    queryParameters: examId == null ? null : {'examId': examId},
  ).toString();
}
