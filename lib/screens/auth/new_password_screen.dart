import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/session_controller.dart';
import '../../data/auth_repository.dart';
import '../../utils/validators.dart';
import '../../widgets/form_widgets.dart';

/// Shown after the user opens a password reset link from their email.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final session = context.read<SessionController>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthRepository>().updatePassword(_password.text);
      session.passwordUpdated();
      messenger.showSnackBar(
        const SnackBar(content: Text('Your password was changed.')),
      );
    } on AuthFailure catch (failure) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = failure.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a new password')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            PasswordField(
              controller: _password,
              label: 'New password',
              autofillHints: const [AutofillHints.newPassword],
              validator: validateNewPassword,
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _confirm,
              label: 'Repeat new password',
              onSubmitted: (_) => _submit(),
              validator: (value) => value != _password.text
                  ? 'The passwords are not the same'
                  : null,
            ),
            if (_error case final error?) FormErrorText(error),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const ButtonSpinner()
                  : const Text('Save password'),
            ),
          ],
        ),
      ),
    );
  }
}
