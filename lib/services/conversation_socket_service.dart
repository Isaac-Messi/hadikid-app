import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../core/app_credentials.dart';
import '../core/app_storage.dart';

typedef ConversationSocketCallback = void Function(Map<String, dynamic> data);

class ConversationSocketService {
  ConversationSocketService._();

  static final ConversationSocketService instance =
      ConversationSocketService._();

  IO.Socket? _socket;
  int _refCount = 0;

  static String newMessageEvent(String conversationId) =>
      'chat:$conversationId:new_message';

  static String deliverAckEvent(String conversationId) =>
      'chat:$conversationId:deliver_ack_request';

  Future<void> acquire() async {
    _refCount++;
    await _ensureConnected();
  }

  void release() {
    _refCount--;
    if (_refCount <= 0) {
      _refCount = 0;
      disconnect();
    }
  }

  Future<void> _ensureConnected() async {
    if (_socket?.connected == true) return;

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

    _socket!.connect();
  }

  void onConversationCreated(ConversationSocketCallback callback) {
    _socket?.on('conversation_created', (data) {
      if (data is Map) {
        callback(Map<String, dynamic>.from(data));
      }
    });
  }

  void offConversationCreated(ConversationSocketCallback callback) {
    _socket?.off('conversation_created');
  }

  void onNewMessage(
    String conversationId,
    ConversationSocketCallback callback,
  ) {
    final event = newMessageEvent(conversationId);
    _socket?.on(event, (data) {
      if (data is Map) {
        callback(Map<String, dynamic>.from(data));
      }
    });
  }

  void offNewMessage(
    String conversationId,
    ConversationSocketCallback callback,
  ) {
    _socket?.off(newMessageEvent(conversationId));
  }

  void onDeliverAck(
    String conversationId,
    ConversationSocketCallback callback,
  ) {
    final event = deliverAckEvent(conversationId);
    _socket?.on(event, (data) {
      if (data is Map) {
        callback(Map<String, dynamic>.from(data));
      }
    });
  }

  void offDeliverAck(
    String conversationId,
    ConversationSocketCallback callback,
  ) {
    _socket?.off(deliverAckEvent(conversationId));
  }

  void onMessagesSeen(ConversationSocketCallback callback) {
    _socket?.on('messages_seen', (data) {
      if (data is Map) {
        callback(Map<String, dynamic>.from(data));
      }
    });
  }

  void offMessagesSeen(ConversationSocketCallback callback) {
    _socket?.off('messages_seen');
  }

  void onMessagesDelivered(ConversationSocketCallback callback) {
    _socket?.on('messages_delivered', (data) {
      if (data is Map) {
        callback(Map<String, dynamic>.from(data));
      }
    });
  }

  void offMessagesDelivered(ConversationSocketCallback callback) {
    _socket?.off('messages_delivered');
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}
