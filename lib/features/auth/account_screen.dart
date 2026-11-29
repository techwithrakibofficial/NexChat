import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/auth/supabase_config.dart';
import '../../core/design_system/glass.dart';
import 'auth_validation.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  late final StreamSubscription<AuthState> _subscription;
  final _auth = Supabase.instance.client.auth;
  bool _signup = false, _busy = false, _obscure = true, _error = false;
  int _step = 0;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _subscription = _auth.onAuthStateChange.listen(
      (_) {
        if (mounted) setState(() {});
      },
      onError: (Object _) {
        if (mounted) {
          _message(
            'Your session could not refresh. Check your connection.',
            error: true,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _notice = text;
      _error = error;
    });
  }

  String _networkMessage(Object exception) {
    final details = exception.toString().toLowerCase();
    if (exception is SocketException ||
        exception is TimeoutException ||
        details.contains('failed host lookup') ||
        details.contains('socketexception') ||
        details.contains('name or service not known')) {
      return 'NexChat could not reach the account server. Check your internet connection. If other apps work, the server address may need to be corrected.';
    }
    return 'Something went wrong. Please try again.';
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      _message(e.message, error: true);
    } catch (e) {
      _message(_networkMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _validateCurrentStep() => _form.currentState?.validate() ?? false;

  Future<void> _continueSignup() async {
    if (!_validateCurrentStep()) return;
    if (_step < 2) {
      setState(() {
        _step++;
        _notice = null;
      });
      return;
    }
    await _run(() async {
      final first = _firstName.text.trim();
      final last = _lastName.text.trim();
      final result = await _auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
        data: {
          'first_name': first,
          'last_name': last,
          'display_name': '$first $last'.trim(),
        },
        emailRedirectTo: SupabaseConfig.callback,
      );
      if (!mounted) return;
      _password.clear();
      _confirm.clear();
      if (result.session == null) {
        setState(() {
          _signup = false;
          _step = 0;
        });
        _message(
          'Your details are saved. Check your email and confirm your address before signing in.',
        );
      } else {
        _message('Your NexChat account is ready.');
      }
    });
  }

  Future<void> _signIn() async {
    if (!_validateCurrentStep()) return;
    await _run(() async {
      await _auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      _password.clear();
      _confirm.clear();
    });
  }

  Future<void> _reset() async {
    final error = validateEmail(_email.text);
    if (error != null) {
      _message(error, error: true);
      return;
    }
    await _run(() async {
      await _auth.resetPasswordForEmail(
        _email.text.trim(),
        redirectTo: SupabaseConfig.callback,
      );
      _message(
        'If this account exists, a password reset email will arrive. Open its link on this phone.',
      );
    });
  }

  Future<void> _resendConfirmation() async {
    final error = validateEmail(_email.text);
    if (error != null) {
      _message(error, error: true);
      return;
    }
    await _run(() async {
      await _auth.resend(
        type: OtpType.signup,
        email: _email.text.trim(),
        emailRedirectTo: SupabaseConfig.callback,
      );
      _message('Confirmation requested. Check your inbox and spam folder.');
    });
  }

  void _toggleMode() {
    setState(() {
      _signup = !_signup;
      _step = 0;
      _notice = null;
      _password.clear();
      _confirm.clear();
    });
    _form.currentState?.reset();
  }

  Widget _nameField(
    TextEditingController controller,
    String label,
    TextInputAction action,
  ) => TextFormField(
    controller: controller,
    enabled: !_busy,
    textCapitalization: TextCapitalization.words,
    textInputAction: action,
    autofillHints: const [AutofillHints.name],
    validator: validatePersonName,
    decoration: InputDecoration(labelText: label),
  );

  Widget _signupStep() {
    switch (_step) {
      case 0:
        return Column(
          key: const ValueKey('signup-name-step'),
          children: [
            _nameField(_firstName, 'First name', TextInputAction.next),
            const SizedBox(height: 14),
            _nameField(_lastName, 'Last name', TextInputAction.done),
            const SizedBox(height: 12),
            const Text(
              'Use the name your friends will recognize. You can update your profile later.',
            ),
          ],
        );
      case 1:
        return Column(
          key: const ValueKey('signup-email-step'),
          children: [
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              validator: validateEmail,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.alternate_email),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'We will send a confirmation link to this address. You can sign in after confirming it.',
            ),
          ],
        );
      default:
        return Column(
          key: const ValueKey('signup-password-step'),
          children: [
            TextFormField(
              controller: _password,
              enabled: !_busy,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.newPassword],
              validator: validateNewPassword,
              decoration: InputDecoration(
                labelText: 'Create password',
                helperText: 'Use at least 12 characters.',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirm,
              enabled: !_busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) =>
                  value != _password.text ? 'Passwords do not match' : null,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.verified_user_outlined),
              ),
            ),
          ],
        );
    }
  }

  Widget _signInFields() => Column(
    children: [
      TextFormField(
        controller: _email,
        enabled: !_busy,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        validator: validateEmail,
        decoration: const InputDecoration(
          labelText: 'Email address',
          prefixIcon: Icon(Icons.alternate_email),
        ),
      ),
      const SizedBox(height: 14),
      TextFormField(
        controller: _password,
        enabled: !_busy,
        obscureText: _obscure,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: const [AutofillHints.password],
        validator: (value) =>
            (value?.isEmpty ?? true) ? 'Enter your password' : null,
        decoration: InputDecoration(
          labelText: 'Password',
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            tooltip: _obscure ? 'Show password' : 'Hide password',
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(
              _obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final title = _signup
        ? const ['Your name', 'Your email', 'Secure your account'][_step]
        : 'Welcome back';
    return Scaffold(
      appBar: AppBar(title: const Text('NexChat Account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(24),
              children: [
                GlassCard(
                  reduced: MediaQuery.disableAnimationsOf(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.lock_person_outlined,
                        size: 48,
                        color: Palette.cyan,
                      ),
                      const SizedBox(height: 20),
                      if (user != null) ...[
                        Text(
                          user.userMetadata?['display_name'] as String? ??
                              'Your account',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(user.email ?? ''),
                        const SizedBox(height: 12),
                        Text(
                          user.emailConfirmedAt != null
                              ? 'Email verified'
                              : 'Email confirmation pending',
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Your account is signed in. Cloud messaging availability depends on the backend setup.',
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _run(() async {
                                  await _auth.signOut();
                                  _message('You have been signed out.');
                                }),
                          child: const Text('Sign out'),
                        ),
                      ] else ...[
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _signup
                              ? 'Create your NexChat account in three simple steps.'
                              : 'Sign in securely with your email and password.',
                        ),
                        if (_signup) ...[
                          const SizedBox(height: 20),
                          Semantics(
                            label: 'Sign-up step ${_step + 1} of 3',
                            child: LinearProgressIndicator(
                              value: (_step + 1) / 3,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Step ${_step + 1} of 3',
                            textAlign: TextAlign.end,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                        const SizedBox(height: 24),
                        Form(
                          key: _form,
                          child: AutofillGroup(
                            child: _signup ? _signupStep() : _signInFields(),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _busy
                              ? null
                              : (_signup ? _continueSignup : _signIn),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 54),
                          ),
                          child: Text(
                            _signup
                                ? (_step == 2 ? 'Create account' : 'Continue')
                                : 'Sign in',
                          ),
                        ),
                        if (_signup && _step > 0)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() => _step--),
                            child: const Text('Back'),
                          ),
                        TextButton(
                          onPressed: _busy ? null : _toggleMode,
                          child: Text(
                            _signup
                                ? 'Already have an account? Sign in'
                                : 'New to NexChat? Create an account',
                          ),
                        ),
                        if (!_signup) ...[
                          TextButton(
                            onPressed: _busy ? null : _reset,
                            child: const Text('Forgot password?'),
                          ),
                          TextButton(
                            onPressed: _busy ? null : _resendConfirmation,
                            child: const Text('Resend confirmation email'),
                          ),
                        ],
                      ],
                      if (_busy) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(
                          semanticsLabel: 'Working on your account',
                        ),
                      ],
                      if (_notice != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _notice!,
                              style: TextStyle(
                                color: _error
                                    ? Theme.of(context).colorScheme.error
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
