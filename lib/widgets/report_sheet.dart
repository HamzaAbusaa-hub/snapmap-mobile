import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/session_controller.dart';
import '../data/report_repository.dart';
import '../screens/auth/sign_in_screen.dart';

/// Asks why the user reports a POI or a photo, then saves the report
/// (SRS 3.2.6). Guests are sent to sign in first.
Future<void> showReportSheet(
  BuildContext context, {
  String? poiId,
  String? photoId,
}) async {
  final user = context.read<SessionController>().user;
  final reports = context.read<ReportRepository>();
  final messenger = ScaffoldMessenger.of(context);
  if (user == null) {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SignInScreen()));
    return;
  }
  final reason = await showModalBottomSheet<ReportReason>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              photoId != null ? 'Report this photo' : 'Report this place',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final reason in ReportReason.values)
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(reason.label),
              onTap: () => Navigator.of(context).pop(reason),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (reason == null) return;
  try {
    final saved = await reports.report(
      userId: user.id,
      reason: reason,
      poiId: poiId,
      photoId: photoId,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? 'Thanks, we received your report.'
                : 'You already reported this.',
          ),
        ),
      );
  } catch (error) {
    debugPrint('Could not send the report: $error');
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Could not send the report. Check your internet.'),
      ),
    );
  }
}
