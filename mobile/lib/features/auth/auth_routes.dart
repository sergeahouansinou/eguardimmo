import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_error_screen.dart';
import '../account/screens/account_screen.dart';
import 'screens/activation_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/login_screen.dart';
import 'screens/new_password_screen.dart';
import 'screens/register_screen.dart';
import 'screens/reset_sent_screen.dart';
import 'services/auth_service.dart';
import 'services/social_sign_in.dart';
import 'viewmodels/forgot_password_viewmodel.dart';
import 'viewmodels/login_viewmodel.dart';
import 'viewmodels/register_viewmodel.dart';
import 'viewmodels/resend_viewmodel.dart';
import 'viewmodels/reset_password_viewmodel.dart';
import 'viewmodels/session_viewmodel.dart';

Widget accountTab() => const AccountScreen(config: AppConfig.current);

LoginViewModel _login(BuildContext context) => LoginViewModel(
  context.read<AuthService>(),
  context.read<SessionViewModel>(),
  social: context.read<SocialSignIn>(),
);

Widget? authPage(String? name, Object? arguments) => switch (name) {
  RouteName.login => ChangeNotifierProvider(
    create: _login,
    child: const LoginScreen(),
  ),
  RouteName.register => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: _login),
      ChangeNotifierProvider(
        create: (context) => RegisterViewModel(context.read<AuthService>()),
      ),
    ],
    child: const RegisterScreen(),
  ),
  RouteName.activation => switch (arguments) {
    final EmailArgs args => ChangeNotifierProvider(
      create: (context) => ResendViewModel(
        () => context.read<AuthService>().resendVerification(args.email),
        confirmation: 'Si un compte non vérifié correspond à cette adresse, un nouveau message vient de lui être envoyé.',
      )..start(),
      child: ActivationScreen(email: args.email),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.forgotPassword => ChangeNotifierProvider(
    create: (context) => ForgotPasswordViewModel(context.read<AuthService>()),
    child: const ForgotPasswordScreen(),
  ),
  RouteName.resetSent => switch (arguments) {
    final EmailArgs args => ChangeNotifierProvider(
      create: (context) => ResendViewModel(
        () => context.read<AuthService>().requestPasswordReset(args.email),
        confirmation: 'Si un compte correspond à cette adresse, un e-mail vient de lui être envoyé.',
        maxSends: 4,
      )..start(),
      child: ResetSentScreen(email: args.email),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.newPassword => switch (arguments) {
    final ResetPasswordArgs args when args.isValid => ChangeNotifierProvider(
      create: (context) => ResetPasswordViewModel(
        context.read<AuthService>(),
        email: args.email,
        token: args.token,
      ),
      child: const NewPasswordScreen(),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};
