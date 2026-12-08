import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_text_field.dart';
import 'session_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.session, super.key});

  final SessionController session;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _universityCode = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _universityCode.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.session.login(
        universityCode: _universityCode.text,
        email: _email.text,
        password: _password.text,
      );
      if (mounted) context.go('/overview');
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
      });
    } on FormatException catch (exception) {
      if (mounted) setState(() => _errorMessage = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Row(
              children: [
                if (wide) const Expanded(flex: 5, child: _WelcomePanel()),
                Expanded(
                  flex: wide ? 5 : 1,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 48 : 24,
                        vertical: 32,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!wide) ...[
                              const _BrandLockup(),
                              const SizedBox(height: 32),
                            ],
                            Text(
                              'Welcome back',
                              style: Theme.of(context).textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Sign in with your university account to continue.',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 28),
                            CcCard(
                              padding: const EdgeInsets.all(24),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    CcTextField(
                                      controller: _universityCode,
                                      label: 'University code',
                                      hint: 'Enter your university code',
                                      prefixIcon:
                                          Icons.account_balance_outlined,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      textInputAction: TextInputAction.next,
                                      validator: (value) => _required(
                                        value,
                                        'Enter your university code.',
                                        maxLength: 30,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    CcTextField(
                                      controller: _email,
                                      label: 'University email',
                                      hint: 'name@university.edu',
                                      prefixIcon: Icons.mail_outline,
                                      keyboardType: TextInputType.emailAddress,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      textInputAction: TextInputAction.next,
                                      validator: _validateEmail,
                                    ),
                                    const SizedBox(height: 18),
                                    CcTextField(
                                      controller: _password,
                                      label: 'Password',
                                      prefixIcon: Icons.lock_outline,
                                      obscureText: _obscurePassword,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _signIn(),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                      validator: (value) => _required(
                                        value,
                                        'Enter your password.',
                                        maxLength: 128,
                                      ),
                                    ),
                                    if (_errorMessage != null ||
                                        widget.session.restoreError !=
                                            null) ...[
                                      const SizedBox(height: 8),
                                      CcInlineError(
                                        message:
                                            _errorMessage ??
                                            widget.session.restoreError!,
                                      ),
                                    ],
                                    const SizedBox(height: 18),
                                    CcButton(
                                      label: 'Sign in',
                                      onPressed: _signIn,
                                      isLoading: _isSubmitting,
                                      icon: Icons.arrow_forward,
                                      expand: true,
                                    ),
                                    const SizedBox(height: 20),
                                    Center(
                                      child: Wrap(
                                        alignment: WrapAlignment.center,
                                        children: [
                                          Text(
                                            'New to CampusConnect? ',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                context.go('/auth/register'),
                                            child: const Text(
                                              'Create an account',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Your university account keeps campus spaces connected and secure.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String? _required(String? value, String message, {required int maxLength}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return message;
  if (trimmed.length > maxLength) {
    return 'Must be $maxLength characters or fewer.';
  }
  return null;
}

String? _validateEmail(String? value) {
  final requiredError = _required(
    value,
    'Enter your university email.',
    maxLength: 150,
  );
  if (requiredError != null) return requiredError;
  final email = value!.trim();
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'Enter a valid email address.';
  }
  return null;
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.midnightBlue,
      padding: const EdgeInsets.all(56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _BrandLockup(inverse: true),
          const Spacer(),
          Icon(
            Icons.hub_outlined,
            size: 44,
            color: AppColors.teal.withValues(alpha: 0.9),
          ),
          const SizedBox(height: 24),
          Text(
            'One campus.\nOne community.\nEndless connections.',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: Colors.white,
              height: 1.18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Find your people, share what matters, and make campus life work better together.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: const Color(0xFFB7C2D3), height: 1.6),
          ),
          const Spacer(),
          const Text(
            'A community built around your university.',
            style: TextStyle(color: AppColors.sidebarMuted),
          ),
        ],
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup({this.inverse = false});

  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final color = inverse ? Colors.white : AppColors.midnightBlue;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.electricIndigo,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.hub_outlined, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Text(
          'CampusConnect',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
