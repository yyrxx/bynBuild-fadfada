import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme.dart';

/// Image or video block used by posts and stories.
class MediaBlock extends StatelessWidget {
  final String url;
  final bool isVideo;
  final double aspectRatio;
  final BoxFit fit;
  final double radius;

  const MediaBlock({
    super.key,
    required this.url,
    required this.isVideo,
    this.aspectRatio = 4 / 3,
    this.fit = BoxFit.cover,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    if (isVideo) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: VideoBlock(url: url, aspectRatio: aspectRatio),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: CachedNetworkImage(
          imageUrl: url,
          fit: fit,
          placeholder: (_, __) => Container(
            color: Colors.white.withOpacity(0.04),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          errorWidget: (_, __, ___) => Container(
            color: Colors.white.withOpacity(0.04),
            child: const Icon(Icons.broken_image_outlined, color: AppColors.muted),
          ),
        ),
      ),
    );
  }
}

class VideoBlock extends StatefulWidget {
  final String url;
  final double aspectRatio;
  const VideoBlock({super.key, required this.url, this.aspectRatio = 4 / 3});

  @override
  State<VideoBlock> createState() => _VideoBlockState();
}

class _VideoBlockState extends State<VideoBlock> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _init({bool play = true}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _ready = true;
      });
      if (play) await c.play();
    } catch (e) {
      if (mounted) setState(() => _error = 'video_error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready && _controller != null) {
      return AspectRatio(
        aspectRatio: _controller!.value.aspectRatio == 0
            ? widget.aspectRatio
            : _controller!.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller!),
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    if (_controller!.value.isPlaying) {
                      _controller!.pause();
                    } else {
                      _controller!.play();
                    }
                  });
                },
                child: AnimatedOpacity(
                  opacity: _controller!.value.isPlaying ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    color: Colors.black26,
                    child: const Center(
                      child: Icon(Icons.play_circle_fill_rounded,
                          size: 58, color: Colors.white70),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 6,
              child: VideoProgressIndicator(
                _controller!,
                allowScrubbing: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                colors: const VideoProgressColors(
                  playedColor: AppColors.violet,
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white10,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Container(
        color: Colors.black.withOpacity(0.35),
        child: Center(
          child: _loading
              ? const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              : IconButton(
                  onPressed: _error == null ? () => _init() : () => _init(),
                  iconSize: 62,
                  icon: Icon(
                    _error == null
                        ? Icons.play_circle_fill_rounded
                        : Icons.error_outline_rounded,
                    color: Colors.white70,
                  ),
                ),
        ),
      ),
    );
  }
}
