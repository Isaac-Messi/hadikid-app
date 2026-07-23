import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../core/app_credentials.dart';
import '../core/app_storage.dart';

typedef VehicleLocationCallback = void Function(Map<String, dynamic> data);

class VehicleLocationSocketService {
  IO.Socket? _socket;

  Future<void> connectAndListen({
    required String carpoolId,
    required VehicleLocationCallback onLocationUpdated,
  }) async {
    final token = await AppStorage.getAccessToken();
    if (token == null || token.isEmpty) return;

    _socket?.dispose();

    _socket = IO.io(
      AppCredentials.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setExtraHeaders({'Authorization': 'Bearer $token'})
          .enableForceNew()
          .build(),
    );

    void handle(dynamic data) {
      final map = _asMap(data);
      if (map == null) return;
      onLocationUpdated(map);
    }

    final eventName = '$carpoolId:vehicle-location';

    _socket!
      ..onConnect((_) {
        // Common backend room-join patterns (harmless if unused).
        _socket!.emit('join', carpoolId);
        _socket!.emit('joinCarpool', {'carpoolId': carpoolId});
        _socket!.emit('subscribe', {'carpoolId': carpoolId});
        _socket!.emit('carpool:join', {'carpoolId': carpoolId});
      })
      ..on(eventName, handle)
      ..on('onVehicleLocationUpdated', handle)
      ..on('vehicle-location', handle)
      ..on('vehicleLocationUpdated', handle)
      ..connect();
  }

  static Map<String, dynamic>? _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is List && data.isNotEmpty && data.first is Map) {
      return Map<String, dynamic>.from(data.first as Map);
    }
    return null;
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}
