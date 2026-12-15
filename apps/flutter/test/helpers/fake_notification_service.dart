import 'dart:async';

import 'package:kinlines/core/notifications/notification_service.dart';

/// Records what would be scheduled; simulates permission and taps.
class FakeNotificationService implements NotificationService {
  new({this.permitted = false, this.grantOnRequest = true});

  bool permitted;
  bool grantOnRequest;
  int permissionRequests = 0;
  List<ScheduledNotification> scheduled = const [];
  int replaceCalls = 0;
  String? launch;
  final _taps = StreamController<String>.broadcast();

  void tap(String personId) => _taps.add(personId);

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> isPermitted() async => permitted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permitted = grantOnRequest;
  }

  @override
  Future<void> replaceAll(List<ScheduledNotification> notifications) async {
    replaceCalls++;
    scheduled = List.unmodifiable(notifications);
  }
}
