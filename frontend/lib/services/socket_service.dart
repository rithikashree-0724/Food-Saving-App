import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../blocs/food/food_bloc.dart';
import '../blocs/food/food_event.dart';
import '../config/app_config.dart';

class SocketService {
  late IO.Socket socket;
  final FoodBloc? foodBloc;
  bool _isInitialized = false;

  SocketService({this.foodBloc});

  void init() {
    if (_isInitialized) return;
    _isInitialized = true;

    socket = IO.io(AppConfig.socketUrl, IO.OptionBuilder()
      .setTransports(['websocket', 'polling'])
      .setReconnectionAttempts(20)
      .setReconnectionDelay(1000)
      .setReconnectionDelayMax(5000)
      .enableReconnection()
      .disableAutoConnect()
      .build());

    socket.connect();

    socket.onConnect((_) {
      print('Connected to socket server');
    });

    socket.onConnectError((error) {
      print('Socket connect error: $error');
    });

    socket.onError((error) {
      print('Socket error: $error');
    });

    socket.on('status_update', (data) {
      print('Real-time status update: $data');
      final int donationId = data['donationId'];
      final String status = data['status'];
      foodBloc?.add(UpdateFoodStatus(donationId, status));
    });

    socket.onDisconnect((_) => print('Disconnected from socket server'));
  }

  void joinDonation(int donationId) {
    socket.emit('join_donation', donationId);
  }

  void joinUser(int userId) {
    socket.emit('join_user', userId);
  }

  void onNotification(void Function(dynamic data) handler) {
    socket.on('notification', handler);
  }

  void onLocationUpdate(void Function(dynamic data) handler) {
    socket.on('location_update', handler);
  }

  void onStatusUpdate(void Function(dynamic data) handler) {
    socket.on('status_update', handler);
  }

  void dispose() {
    if (_isInitialized) {
      socket.dispose();
      _isInitialized = false;
    }
  }
}
