import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../profile/providers/profile_data_providers.dart';
import '../../models/connection.dart';
import '../../providers/connection_providers.dart';

class ConnectionManager extends ConsumerStatefulWidget {
  const ConnectionManager({super.key, required this.isParent});

  final bool isParent;

  @override
  ConsumerState<ConnectionManager> createState() => _ConnectionManagerState();
}

class _ConnectionManagerState extends ConsumerState<ConnectionManager> {
  bool _working = false;
  String? _error;

  Future<void> _sendRequest() async {
    var enteredEmail = '';
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          widget.isParent ? 'Connect with a reader' : 'Connect with a parent',
        ),
        content: TextField(
          key: const ValueKey('connection-email-field'),
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autocorrect: false,
          onChanged: (value) => enteredEmail = value,
          decoration: InputDecoration(
            labelText: widget.isParent ? 'Reader email' : 'Parent email',
          ),
          onSubmitted: (value) {
            final email = value.trim();
            if (email.isNotEmpty) Navigator.pop(dialogContext, email);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = enteredEmail.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (email == null || !mounted) return;
    await _run(() => ref.read(connectionRepositoryProvider).sendRequest(email));
  }

  Future<void> _respond(String requestId, String action) {
    return _run(
      () => ref
          .read(connectionRepositoryProvider)
          .respond(requestId: requestId, action: action),
    );
  }

  Future<void> _unlink({String? childId}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unlink accounts?'),
        content: const Text(
          'Both accounts will remain active and independent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep linked'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Unlink'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(
      () => ref.read(connectionRepositoryProvider).unlink(childId: childId),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await action();
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error.message ?? 'The request could not be completed.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'The request could not be completed.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final incoming = ref.watch(incomingConnectionRequestsProvider);
    final outgoing = ref.watch(outgoingConnectionRequestsProvider);
    final childLink = widget.isParent
        ? const AsyncData<AccountLink?>(null)
        : ref.watch(childLinkProvider);
    final canSendRequest =
        widget.isParent || (childLink.hasValue && childLink.value == null);
    final profile = ref.watch(userProfileProvider).asData?.value;
    final childCanUnlink = (profile?.age ?? 18) >= 14;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.isParent ? 'Linked accounts' : 'Parent connection',
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (canSendRequest)
              FilledButton.icon(
                key: const ValueKey('send-connection-request'),
                onPressed: _working ? null : _sendRequest,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Connect'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          widget.isParent
              ? 'View linked readers and manage their profile settings.'
              : 'Connect with a parent by email, review requests, and manage your connection.',
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Color(0xFFB3261E))),
        ],
        const SizedBox(height: 22),
        if (widget.isParent)
          ref
              .watch(parentLinksProvider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Could not load linked accounts.'),
                data: (links) => links.isEmpty
                    ? const _EmptyLinkCard(text: 'No linked accounts yet.')
                    : Column(
                        children: links
                            .map(
                              (link) => _LinkedChildCard(
                                link: link,
                                disabled: _working,
                                onUnlink: () => _unlink(childId: link.childId),
                              ),
                            )
                            .toList(growable: false),
                      ),
              )
        else
          childLink.when(
            loading: () =>
                const _EmptyLinkCard(text: 'No parent account is linked.'),
            error: (_, _) =>
                const Text('Could not load the parent connection.'),
            data: (link) => link == null
                ? const _EmptyLinkCard(text: 'No parent account is linked.')
                : _LinkCard(
                    title: link.parentName,
                    subtitle: childCanUnlink
                        ? 'Parent account'
                        : 'Parent account • Unlinking unlocks at age 14',
                    onUnlink: childCanUnlink && !_working
                        ? () => _unlink()
                        : null,
                  ),
          ),
        const SizedBox(height: 28),
        Text(
          widget.isParent ? 'Incoming requests' : 'Connection requests',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        _RequestList(
          requests: incoming.asData?.value ?? const [],
          incoming: true,
          emptyText: widget.isParent
              ? 'No incoming requests yet.'
              : 'No connection requests yet.',
          disabled: _working,
          onAction: _respond,
        ),
        const SizedBox(height: 24),
        const Text(
          'Sent requests',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        _RequestList(
          requests: outgoing.asData?.value ?? const [],
          incoming: false,
          emptyText: 'No sent requests yet.',
          disabled: _working,
          onAction: _respond,
        ),
      ],
    );
  }
}

class _EmptyLinkCard extends StatelessWidget {
  const _EmptyLinkCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          const Icon(Icons.link_off_rounded),
          const SizedBox(width: 12),
          Text(text),
        ],
      ),
    ),
  );
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.title,
    required this.subtitle,
    this.onOpen,
    this.onUnlink,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onOpen;
  final VoidCallback? onUnlink;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      onTap: onOpen,
      trailing: PopupMenuButton<String>(
        onSelected: (_) => onUnlink?.call(),
        itemBuilder: (_) => [
          PopupMenuItem(
            enabled: onUnlink != null,
            value: 'unlink',
            child: const Text('Unlink'),
          ),
        ],
      ),
    ),
  );
}

class _LinkedChildCard extends ConsumerWidget {
  const _LinkedChildCard({
    required this.link,
    required this.disabled,
    required this.onUnlink,
  });

  final AccountLink link;
  final bool disabled;
  final VoidCallback onUnlink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(linkedUserProfileProvider(link.childId));
    final name = profile.asData?.value?.name ?? link.childName;
    return _LinkCard(
      title: name,
      subtitle: 'Non-parent account',
      onOpen: () =>
          context.go('/parent/linked/${Uri.encodeComponent(link.childId)}'),
      onUnlink: disabled ? null : onUnlink,
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({
    required this.requests,
    required this.incoming,
    required this.emptyText,
    required this.disabled,
    required this.onAction,
  });

  final List<ConnectionRequest> requests;
  final bool incoming;
  final String emptyText;
  final bool disabled;
  final Future<void> Function(String, String) onAction;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) return Text(emptyText);
    return Column(
      children: requests
          .map((request) {
            final name = incoming ? request.senderName : request.recipientName;
            return Card(
              child: ListTile(
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  incoming ? 'Wants to connect' : 'Waiting for confirmation',
                ),
                trailing: incoming
                    ? Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Decline',
                            onPressed: disabled
                                ? null
                                : () => onAction(request.id, 'decline'),
                            icon: const Icon(Icons.close_rounded),
                          ),
                          IconButton.filled(
                            tooltip: 'Accept',
                            onPressed: disabled
                                ? null
                                : () => onAction(request.id, 'accept'),
                            icon: const Icon(Icons.check_rounded),
                          ),
                        ],
                      )
                    : TextButton(
                        onPressed: disabled
                            ? null
                            : () => onAction(request.id, 'cancel'),
                        child: const Text('Cancel'),
                      ),
              ),
            );
          })
          .toList(growable: false),
    );
  }
}
