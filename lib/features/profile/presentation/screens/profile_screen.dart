import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loan_app/core/themes/app_theme.dart';
import 'package:loan_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:go_router/go_router.dart'; 

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: user == null
          ? const Center(child: Text('No user data'))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: AppTheme.primaryColor,
                    child: Text(
                      user.firstName[0] + user.lastName[0],
                      style: const TextStyle(
                        fontSize: 30,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.fullName,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    user.email,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  
                  // Personal Information
                  // Card(
                  //   child: ListTile(
                  //     leading: const Icon(Icons.person),
                  //     title: const Text('Personal Information'),
                  //     trailing: const Icon(Icons.arrow_forward_ios),
                  //     onTap: () {
                  //       GoRouter.of(context).push('/edit-profile');
                  //     },
                  //   ),
                  // ),
                  
                  // Security
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.security),
                      title: const Text('Change Password'),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () {
                        GoRouter.of(context).push('/change-password');
                      },
                    ),
                  ),
                  
                  // Notifications
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications),
                      title: const Text('Notifications'),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () {
                        GoRouter.of(context).push('/notifications');
                      },
                    ),
                  ),
                  
                  // Advanced Settings
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.settings),
                      title: const Text('Advanced Settings'),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () {
                        GoRouter.of(context).push('/advanced-settings');
                      },
                    ),
                  ),
                  
                  // Edit Profile
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.edit),
                      title: const Text('Edit Profile'),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () {
                        GoRouter.of(context).push('/edit-profile');
                      },
                    ),
                  ),
                  
                  const Spacer(),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.share),
                      title: const Text('Share App'),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () {
                        GoRouter.of(context).push('/install');
                      },
                    ),
                  ),
                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        ref.read(authProvider.notifier).logout();
                        GoRouter.of(context).push('/login');
                      },
                      child: const Text('Logout'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}