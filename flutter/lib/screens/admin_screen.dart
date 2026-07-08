import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../utils/app_theme.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<UserProfile> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final users = await ApiService().getAllUsers();
      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) _showErr(e.toString());
    }
  }

  void _showErr(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg.replaceAll('Exception: ', '')),
        backgroundColor: AppTheme.danger,
        behavior: SnackBarBehavior.floating,
      ));

  void _showSuccess(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ));

  Color _roleColor(String role) {
    switch (role) {
      case 'ROLE_ADMIN':
        return AppTheme.danger;
      case 'ROLE_OPERATOR':
        return AppTheme.warning;
      default:
        return AppTheme.primary;
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'ROLE_ADMIN':
        return 'ADMIN';
      case 'ROLE_OPERATOR':
        return 'OPERATOR';
      default:
        return 'USER';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [
          IconButton(
              icon: const Icon(Icons.person_add_rounded),
              onPressed: _showAddUserDialog),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
          IconButton(
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                try {
                  await context.read<AuthProvider>().logout();
                } catch (e) {
                  _showErr('Logout failed: ${e.toString()}');
                }
              }),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : _users.isEmpty
              ? const Center(
                  child: Text('No users found',
                      style: TextStyle(color: AppTheme.textSecondary)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _users.length,
                  itemBuilder: (_, i) => _UserCard(
                    user: _users[i],
                    roleColor: _roleColor,
                    roleLabel: _roleLabel,
                    onToggle: () async {
                      try {
                        await ApiService().toggleUser(_users[i].id);
                        _showSuccess('User status updated');
                        _load();
                      } catch (e) {
                        _showErr(e.toString());
                      }
                    },
                    onChangeRole: () => _showChangeRoleDialog(_users[i]),
                    onDelete: () => _confirmDelete(_users[i]),
                  ),
                ),
    );
  }

  void _showAddUserDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String role = 'ROLE_OPERATOR';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add User',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: StatefulBuilder(
          builder: (_, setSt) => SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                style: const TextStyle(color: AppTheme.textPrimary),
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: role,
                dropdownColor: AppTheme.surfaceLight,
                decoration: const InputDecoration(labelText: 'Role'),
                style: const TextStyle(color: AppTheme.textPrimary),
                items: ['ROLE_ADMIN', 'ROLE_OPERATOR', 'ROLE_USER']
                    .map((r) => DropdownMenuItem(
                        value: r, child: Text(r.replaceAll('ROLE_', ''))))
                    .toList(),
                onChanged: (v) => setSt(() => role = v ?? role),
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiService().createUser(
                  fullName: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  password: passCtrl.text,
                  role: role,
                );
                Navigator.pop(ctx);
                _showSuccess('User created successfully');
                _load();
              } catch (e) {
                _showErr(e.toString());
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showChangeRoleDialog(UserProfile user) {
    String selectedRole = user.role;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Change Role — ${user.fullName}',
            style: const TextStyle(color: AppTheme.textPrimary)),
        content: StatefulBuilder(
          builder: (_, setSt) => DropdownButtonFormField<String>(
            value: selectedRole,
            dropdownColor: AppTheme.surfaceLight,
            decoration: const InputDecoration(labelText: 'Role'),
            style: const TextStyle(color: AppTheme.textPrimary),
            items: ['ROLE_ADMIN', 'ROLE_OPERATOR', 'ROLE_USER']
                .map((r) => DropdownMenuItem(
                    value: r, child: Text(r.replaceAll('ROLE_', ''))))
                .toList(),
            onChanged: (v) => setSt(() => selectedRole = v ?? selectedRole),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiService().changeUserRole(user.id, selectedRole);
                Navigator.pop(ctx);
                _showSuccess('Role updated');
                _load();
              } catch (e) {
                _showErr(e.toString());
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(UserProfile user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete User',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Are you sure you want to delete ${user.fullName}?',
            style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              try {
                await ApiService().deleteUser(user.id);
                Navigator.pop(ctx);
                _showSuccess('User deleted');
                _load();
              } catch (e) {
                _showErr(e.toString());
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserProfile user;
  final Color Function(String) roleColor;
  final String Function(String) roleLabel;
  final VoidCallback onToggle, onChangeRole, onDelete;

  const _UserCard({
    required this.user,
    required this.roleColor,
    required this.roleLabel,
    required this.onToggle,
    required this.onChangeRole,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = roleColor(user.role);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: user.enabled
              ? Colors.white.withOpacity(0.06)
              : AppTheme.danger.withOpacity(0.2),
        ),
      ),
      child: Row(children: [
        // Avatar
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
              style: TextStyle(
                  color: color, fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Info
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(user.fullName,
                  style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
              const SizedBox(width: 8),
              if (!user.enabled)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('DISABLED',
                      style: TextStyle(
                          color: AppTheme.danger,
                          fontSize: 9,
                          fontWeight: FontWeight.w700)),
                ),
            ]),
            Text(user.email,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
          ]),
        ),
        // Role badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(roleLabel(user.role),
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
        // Actions menu
        PopupMenuButton<String>(
          color: AppTheme.surfaceLight,
          icon: const Icon(Icons.more_vert_rounded,
              color: AppTheme.textSecondary),
          onSelected: (v) {
            if (v == 'toggle') onToggle();
            if (v == 'role') onChangeRole();
            if (v == 'delete') onDelete();
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'toggle',
              child: Row(children: [
                Icon(
                    user.enabled
                        ? Icons.block_rounded
                        : Icons.check_circle_rounded,
                    color: user.enabled ? AppTheme.warning : AppTheme.success,
                    size: 18),
                const SizedBox(width: 10),
                Text(user.enabled ? 'Disable' : 'Enable',
                    style: const TextStyle(color: AppTheme.textPrimary)),
              ]),
            ),
            const PopupMenuItem(
              value: 'role',
              child: Row(children: [
                Icon(Icons.manage_accounts_rounded,
                    color: AppTheme.info, size: 18),
                SizedBox(width: 10),
                Text('Change Role',
                    style: TextStyle(color: AppTheme.textPrimary)),
              ]),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(children: [
                Icon(Icons.delete_rounded, color: AppTheme.danger, size: 18),
                SizedBox(width: 10),
                Text('Delete', style: TextStyle(color: AppTheme.danger)),
              ]),
            ),
          ],
        ),
      ]),
    );
  }
}
