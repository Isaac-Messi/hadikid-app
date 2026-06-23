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
          .build(),
    );

    final eventName = '$carpoolId:vehicle-location';

    _socket!
      ..onConnect((_) => print('SOCKET CONNECTED'))
      ..on(eventName, (data) {
        if (data is Map) {
          onLocationUpdated(Map<String, dynamic>.from(data));
        }
      })
      ..on('onVehicleLocationUpdated', (data) {
        if (data is Map) {
          onLocationUpdated(Map<String, dynamic>.from(data));
        }
      })
      ..connect();
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}