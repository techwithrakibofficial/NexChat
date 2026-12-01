import 'package:supabase_flutter/supabase_flutter.dart';

class CloudMessaging {
  CloudMessaging(this.client);
  final SupabaseClient client;

  String get userId {
    final id = client.auth.currentUser?.id;
    if (id == null) throw AuthException('Sign in required');
    return id;
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final term = query.trim().replaceAll('%', '').replaceAll(',', '');
    if (term.length < 2) return [];
    final rows = await client
        .from('profiles')
        .select('id, username, display_name, avatar_path, bio')
        .or('username.ilike.%$term%,display_name.ilike.%$term%')
        .neq('id', userId)
        .limit(25);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> sendFriendRequest(String recipientId) async {
    await client.from('friend_requests').insert({
      'sender_id': userId,
      'receiver_id': recipientId,
    });
  }

  Future<List<Map<String, dynamic>>> incomingRequests() async {
    final rows = await client
        .from('friend_requests')
        .select(
          'id, sender_id, status, created_at, profiles!friend_requests_sender_id_fkey(username, display_name)',
        )
        .eq('receiver_id', userId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> respondToRequest(String requestId, bool accept) async {
    await client.rpc(
      'respond_to_friend_request',
      params: {'request_id': requestId, 'accept_request': accept},
    );
  }

  Future<String> openDirectConversation(String otherUserId) async {
    final id = await client.rpc(
      'create_direct_conversation',
      params: {'target_user_id': otherUserId},
    );
    return id as String;
  }

  Future<List<Map<String, dynamic>>> conversations() async {
    final rows = await client
        .from('conversation_members')
        .select('conversation_id, conversations(id, kind, title, created_at)')
        .eq('user_id', userId)
        .order('joined_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>> profile() async {
    final row = await client
        .from('profiles')
        .select('id, username, display_name, avatar_path, bio')
        .eq('id', userId)
        .single();
    return Map<String, dynamic>.from(row);
  }

  Future<void> updateProfile({
    required String displayName,
    required String username,
    required String bio,
  }) async {
    await client
        .from('profiles')
        .update({
          'display_name': displayName.trim(),
          'username': username.trim().toLowerCase(),
          'bio': bio.trim(),
        })
        .eq('id', userId);
  }

  Stream<List<Map<String, dynamic>>> messageStream(String conversationId) {
    return client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at')
        .map((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> sendMessage(String conversationId, String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    if (text.length > 4000) throw ArgumentError('Message is too long');
    await client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': userId,
      'body': text,
      'message_type': 'text',
    });
  }

  /// Marks a message as delivered or read for the current recipient.
  /// The database RPC enforces conversation membership and prevents senders
  /// from acknowledging their own messages.
  Future<void> acknowledgeMessage(
    String messageId, {
    required bool read,
  }) async {
    await client.rpc(
      'set_message_receipt',
      params: {
        'target_message_id': messageId,
        'receipt_status': read ? 'read' : 'delivered',
      },
    );
  }

  /// Realtime receipt updates for a single message.
  Stream<List<Map<String, dynamic>>> receiptStream(String messageId) {
    return client
        .from('message_receipts')
        .stream(primaryKey: ['message_id', 'user_id'])
        .eq('message_id', messageId)
        .map((rows) => List<Map<String, dynamic>>.from(rows));
  }

  /// Publishes a short-lived typing lease. The server caps each lease at
  /// eight seconds, so clients must renew it while the user is typing.
  Future<void> setTyping(String conversationId, bool isTyping) async {
    await client.rpc(
      'set_conversation_typing',
      params: {
        'target_conversation_id': conversationId,
        'is_typing': isTyping,
      },
    );
  }

  /// Realtime typing state. Expired leases are filtered on the client too.
  Stream<List<Map<String, dynamic>>> typingStream(String conversationId) {
    return client
        .from('conversation_typing')
        .stream(primaryKey: ['conversation_id', 'user_id'])
        .eq('conversation_id', conversationId)
        .map((rows) {
          final now = DateTime.now().toUtc();
          return rows
              .where((row) {
                final expires = DateTime.tryParse(
                  row['expires_at'] as String? ?? '',
                );
                return expires != null && expires.isAfter(now);
              })
              .map((row) => Map<String, dynamic>.from(row))
              .toList();
        });
  }

  Future<void> signOut() => client.auth.signOut();
}
