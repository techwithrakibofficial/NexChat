import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/design_system/glass.dart';
import 'cloud_messaging.dart';

class CloudHomeScreen extends StatefulWidget {
  const CloudHomeScreen({super.key});
  @override
  State<CloudHomeScreen> createState() => _CloudHomeScreenState();
}

class _CloudHomeScreenState extends State<CloudHomeScreen> {
  late final CloudMessaging api;
  int tab = 0;
  final search = TextEditingController();
  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> inbox = [];
  List<Map<String, dynamic>> requests = [];
  Map<String, dynamic>? profile;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    api = CloudMessaging(Supabase.instance.client);
    refresh();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final values = await Future.wait([
        api.conversations(),
        api.incomingRequests(),
        api.profile(),
      ]);
      if (!mounted) return;
      setState(() {
        inbox = values[0] as List<Map<String, dynamic>>;
        requests = values[1] as List<Map<String, dynamic>>;
        profile = values[2] as Map<String, dynamic>;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not load cloud data. Confirm the Phase 1 Supabase migration is applied, then retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> findUsers(String value) async {
    try {
      final result = await api.searchUsers(value);
      if (mounted) {
        setState(() {
          users = result;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'User search is unavailable. Check your connection and database setup.',
        );
      }
    }
  }

  Future<void> runAction(Future<void> Function() action) async {
    try {
      await action();
      await refresh();
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Action could not be completed. Check the connection and account permissions.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = ['Chats', 'People', 'Profile'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('NexChat'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: busy ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => runAction(api.signOut),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: busy && inbox.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : IndexedStack(
                index: tab,
                children: [_chats(), _people(), _profile()],
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            label: labels[0],
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            label: labels[1],
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: labels[2],
          ),
        ],
      ),
    );
  }

  Widget _chats() => RefreshIndicator(
    onRefresh: refresh,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (error != null) _errorBanner(),
        const Text(
          'Your conversations',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (inbox.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Text(
              'No conversations yet. Find someone in People and connect to start chatting.',
              textAlign: TextAlign.center,
            ),
          ),
        ...inbox.map((row) {
          final conv = row['conversations'] as Map<String, dynamic>?;
          if (conv == null) return const SizedBox.shrink();
          final members = (conv['conversation_members'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
          final others = members
              .where(
                (member) =>
                    member['user_id'] !=
                    Supabase.instance.client.auth.currentUser?.id,
              )
              .toList();
          final other = others.isEmpty ? null : others.first;
          final otherProfile = other?['profiles'] as Map<String, dynamic>?;
          final title =
              (conv['title'] as String?) ??
              (otherProfile?['display_name'] as String?) ??
              (otherProfile?['username'] as String?) ??
              'Conversation';
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(title),
              subtitle: const Text('Open cloud conversation'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CloudConversationScreen(
                    conversationId: conv['id'] as String,
                    title: title,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    ),
  );

  Widget _people() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      if (error != null) _errorBanner(),
      const Text(
        'Find people',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: search,
        onChanged: findUsers,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Search username or name',
        ),
      ),
      const SizedBox(height: 12),
      ...users.map(
        (user) => Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text((user['display_name'] as String?) ?? 'NexChat user'),
            subtitle: Text('@${user['username'] ?? 'user'}'),
            trailing: Wrap(
              children: [
                IconButton(
                  tooltip: 'Send friend request',
                  icon: const Icon(Icons.person_add_alt_1),
                  onPressed: () => runAction(
                    () => api.sendFriendRequest(user['id'] as String),
                  ),
                ),
                IconButton(
                  tooltip: 'Start chat with accepted friend',
                  icon: const Icon(Icons.chat_outlined),
                  onPressed: () async {
                    try {
                      final id = await api.openDirectConversation(
                        user['id'] as String,
                      );
                      if (!mounted) return;
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => CloudConversationScreen(
                            conversationId: id,
                            title:
                                (user['display_name'] as String?) ?? 'NexChat',
                          ),
                        ),
                      );
                      await refresh();
                    } catch (_) {
                      if (mounted) {
                        setState(
                          () => error =
                              'Accept this user’s friend request first. Then start the chat.',
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      const Divider(height: 32),
      const Text(
        'Friend requests',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      ...requests.map((request) {
        final sender = request['profiles'] as Map<String, dynamic>?;
        return Card(
          child: ListTile(
            title: Text(
              (sender?['display_name'] as String?) ??
                  (sender?['username'] as String?) ??
                  'NexChat user',
            ),
            subtitle: const Text('Wants to connect with you'),
            trailing: Wrap(
              children: [
                IconButton(
                  tooltip: 'Accept request',
                  onPressed: () => runAction(
                    () => api.respondToRequest(request['id'] as String, true),
                  ),
                  icon: const Icon(Icons.check),
                ),
                IconButton(
                  tooltip: 'Decline request',
                  onPressed: () => runAction(
                    () => api.respondToRequest(request['id'] as String, false),
                  ),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        );
      }),
    ],
  );

  Widget _profile() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      if (error != null) _errorBanner(),
      const Text(
        'Your profile',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 20),
      if (profile != null) ...[
        Text('Name: ${profile!['display_name'] ?? ''}'),
        Text('Username: @${profile!['username'] ?? 'not set'}'),
        Text('Bio: ${profile!['bio'] ?? ''}'),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _editProfile,
          icon: const Icon(Icons.edit),
          label: const Text('Edit profile'),
        ),
      ],
      Text(
        'Signed in as ${Supabase.instance.client.auth.currentUser?.email ?? ''}',
      ),
    ],
  );

  Future<void> _editProfile() async {
    final name = TextEditingController(
      text: profile?['display_name'] as String? ?? '',
    );
    final username = TextEditingController(
      text: profile?['username'] as String? ?? '',
    );
    final bio = TextEditingController(text: profile?['bio'] as String? ?? '');
    final form = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                TextFormField(
                  controller: username,
                  decoration: const InputDecoration(
                    labelText: 'Username (a-z, 0-9, _)',
                  ),
                  validator: (v) =>
                      RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(v ?? '')
                      ? null
                      : 'Use 3–24 letters, numbers or underscore',
                ),
                TextFormField(
                  controller: bio,
                  maxLength: 160,
                  decoration: const InputDecoration(labelText: 'Bio'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!(form.currentState?.validate() ?? false)) return;
              try {
                await api.updateProfile(
                  displayName: name.text,
                  username: username.text,
                  bio: bio.text,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                await refresh();
              } catch (_) {
                if (mounted) {
                  setState(
                    () => error =
                        'Profile could not be saved. Username may already be taken.',
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    name.dispose();
    username.dispose();
    bio.dispose();
  }

  Widget _errorBanner() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(padding: const EdgeInsets.all(12), child: Text(error!)),
    ),
  );
}

class CloudConversationScreen extends StatefulWidget {
  const CloudConversationScreen({
    super.key,
    required this.conversationId,
    required this.title,
  });
  final String conversationId;
  final String title;
  @override
  State<CloudConversationScreen> createState() =>
      _CloudConversationScreenState();
}

class _CloudConversationScreenState extends State<CloudConversationScreen> {
  late final CloudMessaging api;
  final input = TextEditingController();
  bool sending = false;
  String? error;

  @override
  void initState() {
    super.initState();
    api = CloudMessaging(Supabase.instance.client);
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final body = input.text.trim();
    if (body.isEmpty || sending) return;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await api.sendMessage(widget.conversationId, body);
      input.clear();
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Message could not be sent. Verify conversation membership and Supabase migration.',
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Column(
      children: [
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: api.messageStream(widget.conversationId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Messages are unavailable. Check backend setup.'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!;
              if (rows.isEmpty) {
                return const Center(
                  child: Text('Say hello to start this conversation.'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final mine =
                      row['sender_id'] ==
                      Supabase.instance.client.auth.currentUser?.id;
                  return Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 300),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: mine
                            ? Palette.violet.withValues(alpha: .3)
                            : Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(row['body'] as String? ?? ''),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (error != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(error!)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    maxLength: 4000,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Write a message',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: sending ? null : send,
                  icon: const Icon(Icons.send),
                  tooltip: 'Send message',
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
