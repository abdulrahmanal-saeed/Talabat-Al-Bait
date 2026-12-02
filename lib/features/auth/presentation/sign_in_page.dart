import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/backend_error_text.dart';
import '../data/auth_api.dart';

/// Email + password sign in / sign up. Only reachable in builds with backend
/// credentials (the sign-in CTA appears only then).
class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  bool _signUpMode = false;
  bool _busy = false;
  String? _error;
  bool _checkEmail = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final api = ref.read(authApiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signUpMode) {
        final active = await api.signUpWithEmail(
          email: _email.text.trim(),
          password: _password.text,
          displayName: _displayName.text.trim(),
        );
        if (!active) {
          setState(() => _checkEmail = true);
          return;
        }
      } else {
        await api.signInWithEmail(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on AppFailure catch (e) {
      setState(() => _error = backendErrorText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.authSignInTitle)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsetsDirectional.all(16),
          children: [
            if (_checkEmail)
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(16),
                  child: Text(l.authCheckEmail),
                ),
              )
            else ...[
              if (_signUpMode)
                TextFormField(
                  controller: _displayName,
                  decoration: InputDecoration(labelText: l.authDisplayName),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? l.errorGeneric : null,
                ),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: l.authEmail),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? l.errorGeneric : null,
              ),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(labelText: l.authPassword),
                validator: (v) =>
                    (v == null || v.length < 6) ? l.errorGeneric : null,
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_signUpMode ? l.authSignUpCta : l.authSignInCta),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _signUpMode = !_signUpMode;
                        _error = null;
                      }),
                child: Text(
                  _signUpMode ? l.authSwitchToSignIn : l.authSwitchToSignUp,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
