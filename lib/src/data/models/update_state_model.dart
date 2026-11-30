import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/domain/domain.dart';

/// The [UpdateState] as it is kept in a JSON file.
class UpdateStateModel extends UpdateState {
  /// Creates an [UpdateStateModel].
  const UpdateStateModel({
    required super.updateCheckedAt,
    required super.latestVersion,
    required super.lastUpdateAlertAt,
  });

  /// The model of [state].
  UpdateStateModel.of(UpdateState state)
      : this(
          updateCheckedAt: state.updateCheckedAt,
          latestVersion: state.latestVersion,
          lastUpdateAlertAt: state.lastUpdateAlertAt,
        );

  /// Reads the model from a JSON map.
  factory UpdateStateModel.fromJson(Map<String, dynamic> json) {
    return UpdateStateModel(
      updateCheckedAt: json['updateCheckedAt'] != null
          ? DateTime.parse(json['updateCheckedAt'])
          : null,
      latestVersion: json['latestVersion'] != null
          ? Version.parse(json['latestVersion'])
          : null,
      lastUpdateAlertAt: json['lastUpdateAlertAt'] != null
          ? DateTime.parse(json['lastUpdateAlertAt'])
          : null,
    );
  }

  /// The JSON form.
  Map<String, dynamic> toJson() {
    return {
      'updateCheckedAt': updateCheckedAt?.toUtc().toIso8601String(),
      'lastUpdateAlertAt': lastUpdateAlertAt?.toUtc().toIso8601String(),
      'latestVersion': latestVersion?.toString(),
    };
  }
}
