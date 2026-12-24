import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/session_controller.dart';
import '../data/post_repository.dart';
import '../utils/format.dart';
import '../widgets/report_sheet.dart';

/// Full-screen photos of a POI. Swipe to see the next one, pinch to zoom.
class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({
    required this.photos,
    this.initialIndex = 0,
    super.key,
  });

  final List<PoiPhoto> photos;
  final int initialIndex;

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posts = context.read<PostRepository>();
    final signedIn = context.select<SessionController, bool>(
      (session) => session.isSignedIn,
    );
    final photo = widget.photos[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} / ${widget.photos.length}'),
        actions: [
          if (signedIn)
            IconButton(
              tooltip: 'Report this photo',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportSheet(context, photoId: photo.id),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: widget.photos.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) => InteractiveViewer(
                child: Center(
                  child: Image.network(
                    posts.photoUrl(widget.photos[index].storagePath),
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) =>
                        progress == null
                        ? child
                        : const CircularProgressIndicator(),
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 64,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (photo.caption case final caption?)
                      Text(
                        caption,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '${photo.uploaderName ?? 'Former member'} · '
                      '${formatDate(photo.createdAt)}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
