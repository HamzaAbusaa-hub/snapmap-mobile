import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/session_controller.dart';
import '../data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../utils/validators.dart';
import '../widgets/form_widgets.dart';
import '../widgets/sign_in_prompt.dart';

/// Profile tab (SRS 3.2.2). Guests are asked to sign in or create an account.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: session.isSignedIn
          ? _ProfileView(session: session)
          : const SignInPrompt(
              icon: Icons.person_outline,
              message: 'Sign in to see your profile and the photos you shared.',
            ),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView({required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = session.displayName;
    final danger = theme.colorScheme.error;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 40,
            child: Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: theme.textTheme.headlineMedium,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          name,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        Text(
          session.user?.email ?? '',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        if (session.profile?.bio case final bio? when bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(bio, textAlign: TextAlign.center),
          ),
        const SizedBox(height: 16),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Edit profile'),
          onTap: () => _editProfile(context),
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Sign out'),
          onTap: () => _signOut(context),
        ),
        ListTile(
          leading: Icon(Icons.delete_forever_outlined, color: danger),
          title: Text('Delete account', style: TextStyle(color: danger)),
          onTap: () => _deleteAccount(context),
        ),
      ],
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final profiles = context.read<ProfileRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final userId = session.user!.id;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EditProfileDialog(
        initialName: session.displayName,
        initialBio: session.profile?.bio ?? '',
        onSave: (name, bio) =>
            profiles.updateProfile(userId, displayName: name, bio: bio),
      ),
    );
    if (saved != true) return;
    await session.reloadProfile();
    messenger.showSnackBar(const SnackBar(content: Text('Profile saved.')));
  }

  Future<void> _signOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AuthRepository>().signOut();
    } on AuthFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final profiles = context.read<ProfileRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final userId = session.user!.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        return AlertDialog(
          title: const Text('Delete your account?'),
          content: const Text(
            'This permanently deletes your profile and all the photos you '
            'shared. Places you added stay on the map, without your name. '
            'This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete account'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Deleting your account…')),
    );
    try {
      await profiles.deleteAccount(userId);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Your account was deleted.')),
        );
    } catch (error) {
      debugPrint('Could not delete the account: $error');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Could not delete the account. Check your internet connection '
              'and try again.',
            ),
          ),
        );
    }
  }
}

/// Edit the display name and the short bio.
class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.initialName,
    required this.initialBio,
    required this.onSave,
  });

  final String initialName;
  final String initialBio;
  final Future<void> Function(String name, String bio) onSave;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);
  late final _bio = TextEditingController(text: widget.initialBio);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_name.text.trim(), _bio.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save. Check your internet connection.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Display name'),
              validator: validateDisplayName,
            ),
            TextFormField(
              controller: _bio,
              maxLength: 160,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(labelText: 'Short bio'),
            ),
            if (_error case final error?) FormErrorText(error),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy ? const ButtonSpinner() : const Text('Save'),
        ),
      ],
    );
  }
}
