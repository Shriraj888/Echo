import '../models/activity_observation.dart';
import '../models/classification_result.dart';

/// Classifies a normalized activity observation relative to a user's task.
abstract interface class ActivityClassifier {
  Future<ClassificationResult> classify({
    required String task,
    required ActivityObservation activity,
  });
}
