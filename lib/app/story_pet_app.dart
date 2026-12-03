import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/lumie_design_system.dart';
import 'app_router.dart';

class StoryPetApp extends ConsumerWidget {
  const StoryPetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'AI Story Pet',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: LumieTheme.night,
      darkTheme: LumieTheme.night,
      themeMode: ThemeMode.dark,
    );
  }
}
