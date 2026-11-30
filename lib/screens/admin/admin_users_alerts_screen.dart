import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../theme/app_colors.dart';
import '../../services/app_state.dart';
import '../../models/user_model.dart';
import '../../widgets/custom_button.dart';
import '../auth/login_screen.dart';
import '../main_navigation_screen.dart';

class AdminUsersAlertsScreen extends StatefulWidget {
  const AdminUsersAlertsScreen({super.key});

  @override
  State<AdminUsersAlertsScreen> createState() => _AdminUsersAlertsScreenState();
}

class _AdminUsersAlertsScreenState extends State<AdminUsersAlertsScreen> {
  final _alertController = TextEditingController();
  final _searchController = TextEditingController();
  String _userQuery = '';
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshUsersFromFirebase();
    });
  }

  @override
  void dispose() {
    _alertController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _sendAlert() {
    final text = _alertController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an alert message'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    AppState().sendPushAlert(text);
    _alertController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Push notification broadcast sent to all farmers!'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Future<void> _refreshUsersFromFirebase() async {
    setState(() => _isRefreshing = true);
    try {
      final List<UserModel> remoteUsers = [];

      // 1. Fetch from 'users' collection
      try {
        final snap = await FirebaseFirestore.instance.collection('users').get();
        for (var doc in snap.docs) {
          remoteUsers.add(UserModel.fromMap(doc.data(), docId: doc.id));
        }
      } catch (e) {
        debugPrint('Fetch users error: $e');
      }

      // 2. Fetch from 'Users' collection (case sensitivity fallback)
      try {
        final snapUpper = await FirebaseFirestore.instance.collection('Users').get();
        for (var doc in snapUpper.docs) {
          remoteUsers.add(UserModel.fromMap(doc.data(), docId: doc.id));
        }
      } catch (_) {}

      // 3. Merge with local registered users so no users are lost
      final Map<String, UserModel> map = {};
      for (var u in AppState().users) {
        if (u.email.isNotEmpty) map['email_${u.email.toLowerCase()}'] = u;
        if (u.id.isNotEmpty) map['id_${u.id}'] = u;
      }
      for (var u in remoteUsers) {
        if (u.email.isNotEmpty) map['email_${u.email.toLowerCase()}'] = u;
        if (u.id.isNotEmpty) map['id_${u.id}'] = u;
      }

      // Ensure current logged-in user is included if real
      final curr = AppState().currentUser;
      if (curr.email.isNotEmpty && curr.name.isNotEmpty) {
        if (!map.containsKey('email_${curr.email.toLowerCase()}')) {
          map['email_${curr.email.toLowerCase()}'] = curr;
          AppState().ensureUserInFirestore(curr);
        }
      }

      final combined = map.values.toList();
      AppState().setUsers(combined);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(remoteUsers.isNotEmpty
                ? 'Synced ${remoteUsers.length} real users from Firebase!'
                : 'Showing ${combined.length} registered users (auto-synced to Firebase)'),
            backgroundColor: AppColors.primaryGreen,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sync note: ${e.toString()}'),
            backgroundColor: AppColors.textMedium,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  void _showAddUserDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    String selectedRole = 'farmer';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Add New User', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name (e.g. Ramesh Patel)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number (e.g. +91 98765 43210)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address (e.g. ramesh@gmail.com)',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Role', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedRole,
                      items: const [
                        DropdownMenuItem(value: 'farmer', child: Text('Farmer')),
                        DropdownMenuItem(value: 'trader', child: Text('Trader / Agent')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedRole = val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textMedium)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                final email = emailController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter user name'), backgroundColor: AppColors.error),
                  );
                  return;
                }
                final newUser = UserModel(
                  id: 'user_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  phoneNumber: phone,
                  email: email,
                  role: selectedRole,
                  isActive: true,
                  isBlocked: false,
                );
                await AppState().addUser(newUser);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text('User "$name" added to Firebase!'),
                      backgroundColor: AppColors.primaryGreen,
                    ),
                  );
                }
              },
              child: const Text('Add User', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showUserDetailsDialog(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: user.isBlocked ? const Color(0xFFFFEBEE) : const Color(0xFFEFF7EE),
              child: Icon(
                user.isBlocked ? Icons.block_rounded : Icons.person_rounded,
                color: user.isBlocked ? AppColors.priceFallRed : AppColors.primaryGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                user.name,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Email', user.email.isNotEmpty ? user.email : 'Not provided', Icons.email_outlined),
            const SizedBox(height: 10),
            _detailRow('Phone', user.phoneNumber.isNotEmpty ? user.phoneNumber : 'Not provided', Icons.phone_outlined),
            const SizedBox(height: 10),
            _detailRow('Role', user.role.toUpperCase(), Icons.badge_outlined),
            const SizedBox(height: 10),
            _detailRow('Status', user.isBlocked ? 'Blocked' : 'Active', Icons.verified_user_outlined),
            const SizedBox(height: 10),
            _detailRow('User ID', user.id, Icons.tag_rounded),
          ],
        ),
        actions: [
          if (user.phoneNumber.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.call, size: 18, color: AppColors.primaryGreen),
              label: const Text('Call', style: TextStyle(color: AppColors.primaryGreen)),
              onPressed: () {
                Navigator.pop(ctx);
                AppState().makePhoneCall(user.phoneNumber);
              },
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              AppState().toggleUserBlock(user.id);
            },
            child: Text(
              user.isBlocked ? 'Unblock User' : 'Block User',
              style: TextStyle(
                color: user.isBlocked ? AppColors.primaryGreen : AppColors.priceFallRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: AppColors.textMedium)),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.textMedium),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textLight)),
              Text(
                value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: AppColors.textDark),
          onPressed: () {
            AppState().setAdminMode(false);
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        ),
        title: const Text(
          'Users & Alerts',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          IconButton(
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGreen),
                  )
                : const Icon(Icons.refresh_rounded, color: AppColors.textDark),
            tooltip: 'Sync Real Users from Firebase',
            onPressed: _isRefreshing ? null : _refreshUsersFromFirebase,
          ),
          InkWell(
            onTap: () {
              AppState().setAdminPreviewMode(true);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF7EE),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primaryGreen, width: 1.2),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.visibility_rounded, size: 16, color: AppColors.primaryGreen),
                  SizedBox(width: 4),
                  Text(
                    'User View',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundImage: AssetImage('assets/images/admin_avatar.png'),
              backgroundColor: AppColors.mintLight,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Send Push Notification',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notification Message',
                      style: TextStyle(fontSize: 13, color: AppColors.textMedium),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _alertController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: 'Type alert message here (e.g. Market is closed...)',
                        hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              CustomPrimaryButton(
                text: 'Send Alert',
                onPressed: _sendAlert,
              ),

              const SizedBox(height: 32),

              ListenableBuilder(
                listenable: AppState(),
                builder: (context, _) {
                  final allUsers = AppState().users;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Registered Users (${allUsers.length})',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF7EE),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.primaryGreen, width: 0.8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.cloud_done_rounded, size: 12, color: AppColors.primaryGreen),
                                  SizedBox(width: 3),
                                  Text(
                                    'Real-time',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _showAddUserDialog(context),
                        icon: const Icon(Icons.person_add_rounded, size: 14, color: Colors.white),
                        label: const Text('+ Add User', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),

              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _userQuery = val.trim().toLowerCase()),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'Search user by name, phone or email...',
                    hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
                    prefixIcon: Icon(Icons.search, color: AppColors.textMuted, size: 20),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              ListenableBuilder(
                listenable: AppState(),
                builder: (context, _) {
                  var users = AppState().users;
                  if (_userQuery.isNotEmpty) {
                    users = users.where((u) =>
                        u.name.toLowerCase().contains(_userQuery) ||
                        u.phoneNumber.contains(_userQuery) ||
                        u.email.toLowerCase().contains(_userQuery)).toList();
                  }

                  if (users.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FBF9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _userQuery.isNotEmpty ? Icons.search_off_rounded : Icons.people_outline_rounded,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _userQuery.isNotEmpty
                                ? 'No users matching "$_userQuery"'
                                : 'No Registered Users Yet',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _userQuery.isNotEmpty
                                ? 'Please try searching with a different name, phone or email.'
                                : 'Users who sign up or log in to AgriYard will automatically appear here in real-time from Firebase.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.4),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final u = users[index];
                      final hasPhone = u.phoneNumber.trim().isNotEmpty;
                      final hasEmail = u.email.trim().isNotEmpty;

                      return InkWell(
                        onTap: () => _showUserDetailsDialog(u),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: u.isBlocked ? AppColors.priceFallRed.withOpacity(0.3) : AppColors.borderLight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: u.isBlocked ? const Color(0xFFFFEBEE) : const Color(0xFFEFF7EE),
                                child: Text(
                                  u.name.isNotEmpty ? u.name[0].toUpperCase() : 'U',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: u.isBlocked ? AppColors.priceFallRed : AppColors.primaryGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            u.name,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textDark,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (u.role == 'admin') ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.purple.shade50,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: Colors.purple.shade200, width: 0.8),
                                            ),
                                            child: Text(
                                              'ADMIN',
                                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.purple.shade700),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    if (hasPhone)
                                      Row(
                                        children: [
                                          const Icon(Icons.phone_iphone_rounded, size: 13, color: AppColors.textLight),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              u.phoneNumber,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppColors.textMedium,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    if (hasEmail)
                                      Row(
                                        children: [
                                          const Icon(Icons.email_outlined, size: 13, color: AppColors.textLight),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              u.email,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textLight,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => AppState().toggleUserBlock(u.id),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: u.isBlocked ? const Color(0xFFFFEBEE) : const Color(0xFFEFF7EE),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: u.isBlocked ? AppColors.priceFallRed.withOpacity(0.4) : AppColors.primaryGreen.withOpacity(0.4),
                                    ),
                                  ),
                                  child: Text(
                                    u.isBlocked ? 'Blocked' : 'Active',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: u.isBlocked ? AppColors.priceFallRed : AppColors.primaryGreen,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
