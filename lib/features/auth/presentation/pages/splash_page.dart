import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/leme_logo.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/usecases/check_auth_usecase.dart';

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

    final checkAuth = GetIt.instance<CheckAuthUseCase>();
    final isAuthenticated = await checkAuth.execute();

    if (!mounted) return;

    if (isAuthenticated) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Spacer(flex: 5),
            LemeMark(size: 72),
            SizedBox(height: 20),
            Text(
              'Leme',
              style: TextStyle(
                color: AppColors.marfim,
                fontSize: 40,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.6,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Você no comando das suas finanças.',
              style: TextStyle(color: AppColors.cinza, fontSize: 16),
            ),
            Spacer(flex: 4),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}
