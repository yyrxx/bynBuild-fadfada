import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';

class CreateStoryPage extends StatefulWidget {
  const CreateStoryPage({super.key});

  @override
  State<CreateStoryPage> createState() => _CreateStoryPageState();
}

class _CreateStoryPageState extends State<CreateStoryPage> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  XFile? _file;
  String _type = 'image';
  bool _busy = false;
  double _progress = 0;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  bool _isVideo(XFile f) {
    final n = f.name.toLowerCase();
    return n.endsWith('.mp4') || n.endsWith('.mov') || n.endsWith('.webm');
  }

  Future<void> _pick(ImageSource source, {required bool video}) async {
    try {
      final XFile? f = video
          ? await _picker.pickVideo(
              source: source, maxDuration: const Duration(seconds: 30))
          : await _picker.pickImage(
              source: source, imageQuality: 88, maxWidth: 1440);
      if (f == null) return;
      setState(() {
        _file = f;
        _type = _isVideo(f) ? 'video' : 'image';
      });
    } catch (e) {
      if (!mounted) return;
      toast(context, context.tr('mediaPermission'));
    }
  }

  Future<void> _publish() async {
    final file = _file;
    if (file == null) {
      toast(context, context.tr('required'));
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0.25;
    });
    try {
      final url = await StorageRepo.uploadFile(file, 'stories');
      if (!mounted) return;
      setState(() => _progress = 0.75);
      await StoryRepo.create(
        mediaUrl: url,
        mediaType: _type,
        caption: _caption.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('addStory'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        children: [
          AspectRatio(
            aspectRatio: 9 / 12,
            child: GlassCard(
              padding: EdgeInsets.zero,
              radius: 26,
              child: file == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.auto_awesome_rounded,
                            size: 40, color: AppColors.violet),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('expiresIn'),
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleGlassButton(
                              icon: Icons.image_rounded,
                              onPressed: () => _pick(ImageSource.gallery, video: false),
                            ),
                            const SizedBox(width: 12),
                            CircleGlassButton(
                              icon: Icons.videocam_rounded,
                              onPressed: () => _pick(ImageSource.gallery, video: true),
                            ),
                            const SizedBox(width: 12),
                            CircleGlassButton(
                              icon: Icons.camera_alt_rounded,
                              onPressed: () => _pick(ImageSource.camera, video: false),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(26),
                            child: Image.file(
                              File(file.path),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(
                                  _type == 'video'
                                      ? context.tr('video')
                                      : context.tr('image'),
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleGlassButton(
                            icon: Icons.close_rounded,
                            onPressed: () => setState(() => _file = null),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _caption,
            label: context.tr('caption'),
            maxLines: 2,
            maxLength: 140,
          ),
          const SizedBox(height: 16),
          if (_busy) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _progress == 0 ? null : _progress,
                minHeight: 6,
                backgroundColor: Colors.white10,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('pleaseWait'),
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
          ],
          PrimaryButton(
            label: context.tr('addStory'),
            loading: _busy,
            onPressed: _busy ? null : _publish,
          ),
        ],
      ),
    );
  }
}
