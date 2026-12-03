import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../routes/app_routes.dart';
import '../../domain/usecases/resolve_startup_route_usecase.dart';
import '../widgets/splash_emblem.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final destination =
        await GetIt.instance<ResolveStartupRouteUseCase>().execute();

    if (!mounted) return;

    if (destination == StartupDestination.home) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: SplashEmblem()),
    );
  }
}
