/// Application-level permission status independent of Android/Windows constants.
enum PermissionStatus {
  granted,
  denied,
  permanentlyDeniedOrRestricted,
  notRequired,
  unknown;

  bool get allowsMonitoring =>
      this == PermissionStatus.granted || this == PermissionStatus.notRequired;

  String get displayLabel => switch (this) {
    PermissionStatus.granted => 'Granted',
    PermissionStatus.denied => 'Not granted',
    PermissionStatus.permanentlyDeniedOrRestricted => 'Restricted',
    PermissionStatus.notRequired => 'Not required',
    PermissionStatus.unknown => 'Unknown',
  };
}
