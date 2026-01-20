import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/organization_provider.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _orgNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();
  bool _isJoiningOrg = false;

  @override
  void dispose() {
    _orgNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orgAsync = ref.watch(currentOrganizationProvider);
    final membersAsync = ref.watch(organizationMembersProvider);
    final userProfile = ref.watch(userProfileProvider);
    final isOwner = ref.watch(isOrgOwnerProvider);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Настройки',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // User Profile Card
              _buildSectionCard(
                title: 'Профиль',
                icon: Icons.person_outline,
                child: userProfile.when(
                  data: (profile) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Email', profile?['email'] ?? '-'),
                      _buildInfoRow('Имя', profile?['fullName'] ?? '-'),
                      _buildInfoRow('Роль', profile?['orgRole'] == 'owner' ? 'Владелец' : 'Участник'),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await ref.read(authActionsProvider).logout();
                        },
                        icon: const Icon(Icons.logout, color: AppColors.error),
                        label: const Text('Выйти', style: TextStyle(color: AppColors.error)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const Text('Ошибка загрузки'),
                ),
              ),
              const SizedBox(height: 20),

              // Organization Card
              _buildSectionCard(
                title: 'Организация',
                icon: Icons.business_outlined,
                child: orgAsync.when(
                  data: (org) {
                    if (org == null) {
                      return _buildNoOrganization();
                    }
                    final permissions = ref.watch(currentUserPermissionsProvider);
                    return _buildOrganizationInfo(org, permissions, isMobile);
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Ошибка: $e'),
                ),
              ),
              const SizedBox(height: 20),

              // Members Card (only if org exists)
              orgAsync.when(
                data: (org) {
                  if (org == null) return const SizedBox.shrink();
                  final permissions = ref.watch(currentUserPermissionsProvider);
                  return _buildSectionCard(
                    title: 'Участники (${org.memberIds.length})',
                    icon: Icons.people_outline,
                    child: membersAsync.when(
                      data: (members) => _buildMembersList(members, isOwner, org.ownerId, permissions),
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Ошибка загрузки'),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

              // Roles Legend Card (only if org exists)
              orgAsync.when(
                data: (org) {
                  if (org == null) return const SizedBox.shrink();
                  return Column(
                    children: [
                      const SizedBox(height: 20),
                      _buildSectionCard(
                        title: 'Роли и права',
                        icon: Icons.admin_panel_settings_outlined,
                        child: _buildRolesLegend(),
                      ),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  bool _isCreatingOrg = false;

  Widget _buildNoOrganization() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'У вас ещё нет организации',
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        
        if (_isJoiningOrg) ...[
          TextField(
            controller: _inviteCodeController,
            decoration: const InputDecoration(
              labelText: 'Код приглашения',
              hintText: 'Введите 8-значный код',
            ),
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton(
                onPressed: () async {
                  try {
                    await ref.read(organizationActionsProvider).joinOrganization(
                      _inviteCodeController.text.trim(),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Вы присоединились к организации!')),
                      );
                      setState(() => _isJoiningOrg = false);
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Ошибка: $e')),
                      );
                    }
                  }
                },
                child: const Text('Присоединиться'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => setState(() => _isJoiningOrg = false),
                child: const Text('Отмена'),
              ),
            ],
          ),
        ] else if (_isCreatingOrg) ...[
          TextField(
            controller: _orgNameController,
            decoration: const InputDecoration(
              labelText: 'Название организации',
              hintText: 'Моя компания',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton(
                onPressed: () async {
                  final name = _orgNameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Введите название')),
                    );
                    return;
                  }
                  try {
                    final user = ref.read(firebaseAuthProvider).currentUser;
                    if (user != null) {
                      await ref.read(organizationActionsProvider).createOrganization(
                        name,
                        user.uid,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Организация создана!')),
                        );
                        setState(() {
                          _isCreatingOrg = false;
                          _orgNameController.clear();
                        });
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Ошибка: $e')),
                      );
                    }
                  }
                },
                child: const Text('Создать'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => setState(() => _isCreatingOrg = false),
                child: const Text('Отмена'),
              ),
            ],
          ),
        ] else ...[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ElevatedButton.icon(
                onPressed: () => setState(() => _isCreatingOrg = true),
                icon: const Icon(Icons.add_business),
                label: const Text('Создать организацию'),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _isJoiningOrg = true),
                icon: const Icon(Icons.group_add),
                label: const Text('Присоединиться по коду'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildOrganizationInfo(Organization org, MemberPermissions permissions, bool isMobile) {
    final currentRole = ref.watch(currentUserRoleProvider);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow('Название', org.name),
        _buildInfoRow('Ваша роль', currentRole.label),
        const SizedBox(height: 16),
        
        // Invite Code Section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.darkBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.vpn_key, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  const Text(
                    'Код приглашения',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.darkCard,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      org.inviteCode,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: org.inviteCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Код скопирован!')),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    tooltip: 'Копировать',
                  ),
                  if (permissions.canManageOrganization)
                    IconButton(
                      onPressed: () async {
                        try {
                          final newCode = await ref.read(organizationActionsProvider).regenerateInviteCode();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Новый код: $newCode')),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Ошибка: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Сгенерировать новый',
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Поделитесь этим кодом, чтобы пригласить коллег',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        
        if (permissions.canManageOrganization) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _showEditOrgNameDialog(org.name),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Изменить название'),
          ),
        ],
        
        // Leave organization button (for non-owners)
        const SizedBox(height: 16),
        const Divider(color: AppColors.darkCardHover),
        const SizedBox(height: 16),
        
        if (!ref.watch(isOrgOwnerProvider)) ...[
          OutlinedButton.icon(
            onPressed: () => _showLeaveOrganizationDialog(),
            icon: const Icon(Icons.exit_to_app, size: 18, color: AppColors.error),
            label: const Text('Покинуть организацию', style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.error),
            ),
          ),
        ] else ...[
          Text(
            'Вы владелец организации. Чтобы покинуть её, передайте права владения другому участнику или удалите организацию.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _showDeleteOrganizationDialog(org),
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
            label: const Text('Удалить организацию', style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.error),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMembersList(List<OrganizationMember> members, bool isOwner, String ownerId, MemberPermissions permissions) {
    if (members.isEmpty) {
      return const Text('Нет участников', style: TextStyle(color: AppColors.textMuted));
    }

    return Column(
      children: members.map((member) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.darkBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: member.isOwner 
                      ? AppColors.gradientPrimary 
                      : null,
                  color: member.isOwner ? null : _getRoleColor(member.role).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    member.fullName.isNotEmpty 
                        ? member.fullName[0].toUpperCase() 
                        : '?',
                    style: TextStyle(
                      color: member.isOwner ? AppColors.darkBackground : _getRoleColor(member.role),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getRoleColor(member.role).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            member.role.label,
                            style: TextStyle(
                              color: _getRoleColor(member.role),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      member.email,
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Edit role button (owner only, not for owner member)
              if (isOwner && !member.isOwner)
                IconButton(
                  onPressed: () => _showChangeRoleDialog(member),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Изменить роль',
                  color: AppColors.primary,
                ),
              // Remove member button (admins and owner can remove, but not owner member)
              if (permissions.canManageMembers && !member.isOwner)
                IconButton(
                  onPressed: () => _showRemoveMemberDialog(member),
                  icon: const Icon(Icons.person_remove_outlined, size: 20),
                  tooltip: 'Удалить участника',
                  color: AppColors.error,
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Color _getRoleColor(MemberRole role) {
    switch (role) {
      case MemberRole.owner:
        return AppColors.primary;
      case MemberRole.admin:
        return Colors.orange;
      case MemberRole.editor:
        return Colors.blue;
      case MemberRole.viewer:
        return Colors.grey;
    }
  }

  Widget _buildRolesLegend() {
    return Column(
      children: MemberRole.values.map((role) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.darkBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _getRoleColor(role).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _getRoleColor(role),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _getRoleColor(role),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role.description,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _showChangeRoleDialog(OrganizationMember member) {
    MemberRole selectedRole = member.role;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.darkCard,
          title: Text('Изменить роль: ${member.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: MemberRole.values
                .where((role) => role != MemberRole.owner) // Can't assign owner role
                .map((role) {
              return RadioListTile<MemberRole>(
                value: role,
                groupValue: selectedRole,
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selectedRole = value);
                  }
                },
                title: Text(role.label),
                subtitle: Text(
                  role.description,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                activeColor: _getRoleColor(role),
                dense: true,
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(organizationActionsProvider).changeMemberRole(
                    member.id,
                    selectedRole,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Роль ${member.fullName} изменена на "${selectedRole.label}"')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Ошибка: $e')),
                    );
                  }
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditOrgNameDialog(String currentName) {
    _orgNameController.text = currentName;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Изменить название'),
        content: TextField(
          controller: _orgNameController,
          decoration: const InputDecoration(
            labelText: 'Название организации',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(organizationActionsProvider).updateName(
                  _orgNameController.text.trim(),
                );
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Название обновлено')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка: $e')),
                  );
                }
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showRemoveMemberDialog(OrganizationMember member) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Удалить участника?'),
        content: Text('Вы уверены, что хотите удалить ${member.fullName} из организации?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(organizationActionsProvider).removeMember(member.id);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${member.fullName} удалён из организации')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showLeaveOrganizationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Покинуть организацию?'),
        content: const Text(
          'Вы уверены, что хотите покинуть эту организацию?\n\n'
          'После выхода вы сможете присоединиться к другой организации по коду приглашения.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(organizationActionsProvider).leaveCurrentOrganization();
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Вы покинули организацию')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Покинуть'),
          ),
        ],
      ),
    );
  }

  void _showDeleteOrganizationDialog(Organization org) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Удалить организацию?'),
        content: Text(
          'Вы уверены, что хотите удалить "${org.name}"?\n\n'
          '⚠️ Все участники будут исключены.\n'
          '⚠️ Все данные организации будут удалены.\n\n'
          'Это действие нельзя отменить!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(organizationActionsProvider).deleteOrganization();
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Организация удалена')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Удалить навсегда'),
          ),
        ],
      ),
    );
  }
}
