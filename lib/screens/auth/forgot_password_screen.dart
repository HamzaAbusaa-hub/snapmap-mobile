import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_repository.dart';
import '../../utils/validators.dart';
import '../../widgets/form_widgets.dart';

/// Sends a password reset link by email. Opening the link on the phone
/// brings the user back into the app to choose a new password.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({this.initialEmail = '', super.key});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              _sent
                  ? 'Done. If an account uses ${_email.text.trim()}, we sent it '
                        'a link. Open the link on this phone to choose a new '
                        'password.'
                  : 'Enter the email of your account and we will send you a '
                        'link to choose a new password.',
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              validator: validateEmail,
            ),
            if (_error case final error?) FormErrorText(error),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const ButtonSpinner()
                  : Text(_sent ? 'Send again' : 'Send link'),
            ),
          ],
        ),
      ),
    );
  }
}
