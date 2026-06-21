import '../core/custom_http.dart';

class ContactService {
  static Future<Map<String, dynamic>> getContacts() async {
    return await CustomHttp.get('/contacts', withAuth: true);
  }

  static Future<Map<String, dynamic>> sendContactRequest(int userId) async {
    return await CustomHttp.post(
      '/contacts/requests',
      body: {'receiverId': userId},
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> getIncomingRequests() async {
    return await CustomHttp.get('/contacts/requests/incoming', withAuth: true);
  }

  static Future<Map<String, dynamic>> getOutgoingRequests() async {
    return await CustomHttp.get('/contacts/requests/outgoing', withAuth: true);
  }

  static Future<Map<String, dynamic>> respondToRequest(
      String requestId, String status) async {
    return await CustomHttp.patch(
      '/contacts/requests/$requestId/respond',
      body: {'status': status},
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> cancelRequest(String requestId) async {
    return await CustomHttp.delete(
      '/contacts/requests/$requestId',
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> removeContact(String contactId) async {
    return await CustomHttp.delete('/contacts/$contactId', withAuth: true);
  }

  static Future<Map<String, dynamic>> blockContact(String contactId) async {
    return await CustomHttp.post(
      '/contacts/$contactId/block',
      body: {},
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> unblockContact(String contactId) async {
    return await CustomHttp.post(
      '/contacts/$contactId/unblock',
      body: {},
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> updateAlias(
      String contactId, String alias) async {
    return await CustomHttp.patch(
      '/contacts/$contactId/alias',
      body: {'alias': alias},
      withAuth: true,
    );
  }
}