import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_failure.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/backend_error_text.dart';
import '../data/household_api.dart';
import '../data/household_providers.dart';

/// Household management: members, roles, invitations. Reached from the Home
/// tab dashboard. Data is server-backed (identity needs connectivity).
class HouseholdPage extends ConsumerWidget {
  const HouseholdPage({super.key});

  String _roleText(AppLocalizations l, String role) => switch (role) {
    'owner' => l.roleOwner,
    'admin' => l.roleAdmin,
    _ => l.roleMember,
  };

  Future<void> _createInvitation(
    BuildContext context,
    WidgetRef ref,
    HouseholdInfo household,
  ) async {
    final l = AppLocalizations.of(context);
    final api = ref.read(householdApiProvider);
    if (api == null) return;
    try {
      final code = await api.createInvitation(household.id);
      ref.invalidate(householdInvitationsProvider);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.inviteCreateCta),
          content: SelectableText(l.inviteCodeReady(code)),
          actions: [
            TextButton(
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(text: l.inviteShareText(code)),
                );
              },
              child: Text(l.inviteShareCta),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l.dialogClose),
            ),
          ],
        ),
      );
    } on AppFailure catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(backendErrorText(l, e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final membership = ref.watch(membershipProvider).value;
    final canManage =
        membership != null &&
        (membership.role == 'owner' || membership.role == 'admin');
    return Scaffold(
      appBar: AppBar(title: Text(membership?.name ?? l.ourHomeTitle)),
      body: membership == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsetsDirectional.all(16),
              children: [
                Text(
                  l.householdMembersTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ..._members(context, ref, l, membership),
                const SizedBox(height: 16),
                if (canManage) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.householdInvitationsTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () =>
                            _createInvitation(context, ref, membership),
                        child: Text(l.inviteCreateCta),
                      ),
                    ],
                  ),
                  ..._invitations(context, ref, l, membership),
                ],
              ],
            ),
    );
  }

  List<Widget> _members(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    HouseholdInfo household,
  ) {
    final members = ref.watch(householdMembersProvider).value ?? [];
    return [
      for (final m in members)
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(m.displayName.isEmpty ? m.userId : m.displayName),
          subtitle: Text(_roleText(l, m.role)),
          trailing: household.role == 'owner' && m.role != 'owner' && !m.isMe
              ? PopupMenuButton<String>(
                  onSelected: (action) =>
                      _memberAction(context, ref, l, household, m, action),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'toggle_role',
                      child: Text(
                        m.role == 'admin'
                            ? l.memberMakeMemberCta
                            : l.memberMakeAdminCta,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text(l.memberRemoveCta),
                    ),
                  ],
                )
              : null,
        ),
    ];
  }

  Future<void> _memberAction(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    HouseholdInfo household,
    HouseholdMember member,
    String action,
  ) async {
    final api = ref.read(householdApiProvider);
    if (api == null) return;
    try {
      if (action == 'toggle_role') {
        await api.setMemberRole(
          household.id,
          member.userId,
          member.role == 'admin' ? 'member' : 'admin',
        );
      } else {
        await api.removeMember(household.id, member.userId);
      }
      ref.invalidate(householdMembersProvider);
    } on AppFailure catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(backendErrorText(l, e))));
      }
    }
  }

  List<Widget> _invitations(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    HouseholdInfo household,
  ) {
    final invitations = ref.watch(householdInvitationsProvider).value ?? [];
    final active = invitations.where((i) => i.isActive).toList();
    if (active.isEmpty) return [ListTile(title: Text(l.inviteNoneActive))];
    return [
      for (final i in active)
        ListTile(
          leading: const Icon(Icons.link),
          title: Text(l.inviteValidUntil(i.expiresAt.toLocal().toString())),
          trailing: TextButton(
            onPressed: () async {
              final api = ref.read(householdApiProvider);
              await api?.revokeInvitation(household.id, i.id);
              ref.invalidate(householdInvitationsProvider);
            },
            child: Text(l.inviteRevokeCta),
          ),
        ),
    ];
  }
}
