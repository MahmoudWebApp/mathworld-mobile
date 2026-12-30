import 'package:easy_localization/easy_localization.dart';
import 'auth_captcha.dart';
import 'package:flutter/material.dart';
import '../../widgets/mathworld_feedback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/constants.dart';
import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/error_message.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/atlas_auth_panel.dart';
import '../../widgets/math_background.dart';
import '../../widgets/premium_button.dart';
import '../../widgets/social_sign_in_buttons.dart';
import '../../utils/locale_text.dart';

/// Displays the email and password authentication form.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _passwordSubmitting = false;
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_passwordSubmitting || ref.read(authProvider).isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _passwordSubmitting = true);
    try {
      // Ordinary sign-in submits credentials directly over HTTPS. Only a
      // server-demanded challenge (CAPTCHA_REQUIRED / CAPTCHA_INVALID) opens
      // the verification dialog — the client never decides on its own.
      try {
        await ref.read(authProvider.notifier).login(
              _emailController.text.trim(),
              _passwordController.text,
            );
        if (!mounted) {
          return;
        }
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
        return;
      } on AppException catch (challenge) {
        if (!challenge.requiresCaptchaChallenge || !mounted) {
          rethrow;
        }
        final captcha = await requestAuthCaptcha(
            context, 'login', context.locale.languageCode == 'ar');
        if (!mounted) {
          return;
        }
        if (captcha == null) {
          // The student closed the challenge; surface the server message
          // without another credential submission.
          rethrow;
        }
        // Exactly one retry after verification: repeated CAPTCHA errors can
        // never loop the dialog or spam the API.
        await ref.read(authProvider.notifier).login(
              _emailController.text.trim(),
              _passwordController.text,
              captchaToken: captcha,
            );
        if (!mounted) {
          return;
        }
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
    } finally {
      if (mounted) setState(() => _passwordSubmitting = false);
    }
  }

  Future<void> _recoverPassword() async {
    final lang = context.locale.languageCode;
    // Only the official website handles recovery secrets; no arbitrary links,
    // WebView, browser credentials or reset token are passed from the app.
    try {
      if (await launchUrl(AppConstants.passwordRecoveryUrl(lang),
          mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (!mounted) return;
    showMathWorldNotice(context,pickLocaleText(lang,'تعذّر فتح صفحة الاستعادة.','Could not open the recovery page.','Kan de herstelpagina niet openen.'),kind:MathWorldNoticeKind.error);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      authProvider.select((state) => state.isSubmitting),
    );
    return Scaffold(
      body: MathBackground(
        showSymbols: false,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AtlasAuthPanel(
                  title: 'login_title'.tr(),
                  subtitle: 'login_subtitle'.tr(),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: 'email'.tr(),
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          validator: (value) {
                            final input = value?.trim() ?? '';
                            if (input.isEmpty) {
                              return 'email_required'.tr();
                            }
                            if (!AppValidators.isValidEmail(input)) {
                              return 'invalid_email'.tr();
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'password'.tr(),
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (value) => value?.isNotEmpty == true
                              ? null
                              : 'password_required'.tr(),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: isLoading ? null : _recoverPassword,
                            child: Text(pickLocaleText(context.locale.languageCode,
                                'نسيت كلمة المرور؟',
                                'Forgot password?',
                                'Wachtwoord vergeten?')),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        PremiumButton(
                          onPressed: isLoading || _passwordSubmitting ? null : _submit,
                          label: 'login'.tr(),
                          leadingIcon: Icons.login_rounded,
                          // A Google sign-in disables this button but must not animate it.
                          isLoading: _passwordSubmitting,
                          expand: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const SocialSignInButtons(),
                        TextButton(
                          onPressed: isLoading
                              ? null
                              : () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.register,
                                  ),
                          child: Text('create_account_prompt'.tr()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
