import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../connections/presentation/widgets/connection_manager.dart';

class ParentDashboardScreen extends ConsumerWidget {
  const ParentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F2FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Parent dashboard'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: () => ref.read(authRepositoryProvider).logOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 18, 24, 40),
          child: ConnectionManager(isParent: true),
        ),
      ),
    );
  }
}
