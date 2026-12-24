import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/app_events.dart';
import '../controllers/session_controller.dart';
import '../data/poi_repository.dart';
import '../data/post_repository.dart';
import '../models/nearby_poi.dart';
import '../models/poi_details.dart';
import '../utils/format.dart';
import '../widgets/category_style.dart';
import '../widgets/report_sheet.dart';
import 'auth/sign_in_screen.dart';
import 'photo_viewer_screen.dart';
import 'upload_post_screen.dart';

/// One POI: its category, description, who added it, and its photos
/// (SRS 3.2.1). Registered users can upload photos here and report it.
class PoiDetailsScreen extends StatefulWidget {
  const PoiDetailsScreen({required this.poiId, this.preview, super.key});

  final String poiId;

  /// What the nearby list already knows, shown while the rest loads.
  final NearbyPoi? preview;

  @override
  State<PoiDetailsScreen> createState() => _PoiDetailsScreenState();
}

class _PoiDetailsScreenState extends State<PoiDetailsScreen> {
  PoiDetails? _details;
  List<PoiPhoto>? _photos;
  bool _failed = false;
  bool _missing = false;
  late final AppEvents _events;

  @override
  void initState() {
    super.initState();
    _events = context.read<AppEvents>()..addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _events.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final pois = context.read<PoiRepository>();
    final posts = context.read<PostRepository>();
    if (_failed) setState(() => _failed = false);
    try {
      // Both requests run at the same time.
      final (details, photos) = await (
        pois.fetchDetails(widget.poiId),
        posts.fetchPoiPhotos(widget.poiId),
      ).wait;
      if (!mounted) return;
      setState(() {
        _details = details;
        _missing = details == null;
        _photos = photos;
      });
    } catch (error) {
      debugPrint('Could not load the place: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  String get _name => _details?.name ?? widget.preview?.name ?? 'Place';

  Future<void> _uploadPhotos() async {
    final navigator = Navigator.of(context);
    final signedIn = context.read<SessionController>().isSignedIn;
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => signedIn
            ? UploadPostScreen(poiId: widget.poiId, poiName: _name)
            : const SignInScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<SessionController, bool>(
      (session) => session.isSignedIn,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (signedIn && !_missing)
            IconButton(
              tooltip: 'Report this place',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportSheet(context, poiId: widget.poiId),
            ),
        ],
      ),
      floatingActionButton: _missing
          ? null
          : FloatingActionButton.extended(
              onPressed: _uploadPhotos,
              icon: Icon(signedIn ? Icons.add_a_photo_outlined : Icons.login),
              label: Text(
                signedIn ? 'Upload photos here' : 'Sign in to share photos',
              ),
            ),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    if (_missing) {
      return const Center(child: Text('This place is no longer on the map.'));
    }
    final details = _details;
    final preview = widget.preview;
    if (details == null && preview == null) {
      return _failed
          ? _ErrorView(onRetry: _load)
          : const Center(child: CircularProgressIndicator());
    }
    final theme = Theme.of(context);
    final categoryName = details?.categoryName ?? preview!.categoryName;
    final color = categoryColor(details?.markerHue ?? preview!.markerHue);
    final description = details?.description ?? preview?.description;
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            sliver: SliverList.list(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: Icon(categoryIcon(categoryName), color: color),
                      label: Text(categoryName),
                    ),
                    if (preview != null)
                      Chip(
                        avatar: const Icon(Icons.near_me_outlined),
                        label: Text(
                          '${formatDistance(preview.distanceMeters)} away',
                        ),
                      ),
                  ],
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(description, style: theme.textTheme.bodyLarge),
                ],
                if (details != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Added by ${details.creatorName ?? 'a former member'} · '
                    '${formatDate(details.createdAt)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 20),
                Text('Photos', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
              ],
            ),
          ),
          ..._photoSlivers(context),
          // Room so the floating button never hides the last photos.
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  List<Widget> _photoSlivers(BuildContext context) {
    final photos = _photos;
    if (photos == null) {
      return [
        SliverToBoxAdapter(
          child: _failed
              ? _ErrorView(onRetry: _load)
              : const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
        ),
      ];
    }
    if (photos.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('No photos yet. Be the first to share one!'),
          ),
        ),
      ];
    }
    final posts = context.read<PostRepository>();
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: photos.length,
          itemBuilder: (context, index) => InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    PhotoViewerScreen(photos: photos, initialIndex: index),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                posts.photoUrl(photos[index].storagePath),
                fit: BoxFit.cover,
                cacheWidth: 400,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Colors.black12,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 40),
          const SizedBox(height: 12),
          const Text(
            'Could not load this place. Check your internet connection.',
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
