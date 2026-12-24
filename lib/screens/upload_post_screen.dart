import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/app_events.dart';
import '../controllers/session_controller.dart';
import '../data/post_repository.dart';
import '../services/photo_picker.dart';
import '../widgets/form_widgets.dart';

/// Share up to 10 photos of a POI with a caption (SRS 3.2.5).
class UploadPostScreen extends StatefulWidget {
  const UploadPostScreen({
    required this.poiId,
    required this.poiName,
    super.key,
  });

  final String poiId;
  final String poiName;

  @override
  State<UploadPostScreen> createState() => _UploadPostScreenState();
}

class _UploadPostScreenState extends State<UploadPostScreen> {
  static const maxPhotos = 10;

  final List<Uint8List> _photos = [];
  final _caption = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _canAdd => !_busy && _photos.length < maxPhotos;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _addPhotos(Future<List<Uint8List>> Function() pick) async {
    try {
      final photos = await pick();
      if (!mounted) return;
      setState(() {
        _photos.addAll(photos.take(maxPhotos - _photos.length));
        _error = null;
      });
    } catch (error) {
      debugPrint('Could not get the photo: $error');
      if (mounted) setState(() => _error = 'Could not get the photo.');
    }
  }

  Future<void> _takePhoto() {
    final picker = context.read<PhotoPicker>();
    return _addPhotos(() async => [?await picker.takePhoto()]);
  }

  Future<void> _pickPhotos() {
    final picker = context.read<PhotoPicker>();
    return _addPhotos(
      () => picker.pickFromGallery(max: maxPhotos - _photos.length),
    );
  }

  Future<void> _share() async {
    if (_photos.isEmpty) {
      setState(() => _error = 'Add at least one photo.');
      return;
    }
    final userId = context.read<SessionController>().user?.id;
    final posts = context.read<PostRepository>();
    final events = context.read<AppEvents>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (userId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final count = _photos.length;
      await posts.createPost(
        userId: userId,
        poiId: widget.poiId,
        photos: List.of(_photos),
        caption: _caption.text,
      );
      events.placesChanged();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            count == 1
                ? 'Your photo was shared.'
                : 'Your $count photos were shared.',
          ),
        ),
      );
    } catch (error) {
      debugPrint('Upload failed: $error');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not upload. Check your internet and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Share photos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.poiName, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _canAdd ? _takePhoto : null,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Take photo'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _canAdd ? _pickPhotos : null,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_photos.length} of $maxPhotos photos',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          if (_photos.isNotEmpty)
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _photos[i],
                          fit: BoxFit.cover,
                          cacheWidth: 300,
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton.filledTonal(
                          tooltip: 'Remove photo',
                          iconSize: 18,
                          onPressed: _busy
                              ? null
                              : () => setState(() => _photos.removeAt(i)),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _caption,
            maxLength: 300,
            maxLines: 3,
            minLines: 1,
            enabled: !_busy,
            decoration: const InputDecoration(
              labelText: 'Caption (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error case final error?) FormErrorText(error),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy ? null : _share,
            icon: _busy
                ? const ButtonSpinner()
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(_busy ? 'Uploading…' : 'Share'),
          ),
          const SizedBox(height: 12),
          Text(
            'Photos are made smaller and their location data is removed '
            'before upload.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
