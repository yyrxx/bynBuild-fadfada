import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key, this.groupId, this.groupName});

  final String? groupId;
  final String? groupName;

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _content = TextEditingController();
  final _picker = ImagePicker();
  XFile? _file;
  String? _mediaType;
  bool _anonymous = false;
  bool _busy = false;
  double _progress = 0;
  List<GroupModel> _groups = [];
  String? _groupId;

  @override
  void initState() {
    super.initState();
    _groupId = widget.groupId;
    final me = context.read<AuthController>().profile;
    _anonymous = me?.anonymousByDefault ?? false;
    if (widget.groupId == null) _loadGroups();
  }

  Future<void> _loadGroups() async {
    try {
      final groups = await GroupRepo.mine();
      if (mounted) setState(() => _groups = groups);
    } catch (_) {}
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool video}) async {
    try {
      final XFile? f = video
          ? await _picker.pickVideo(
              source: ImageSource.gallery, maxDuration: const Duration(minutes: 3))
          : await _picker.pickImage(
              source: ImageSource.gallery, imageQuality: 86, maxWidth: 1600);
      if (f == null) return;
      final name = f.name.toLowerCase();
      final isVideo = name.endsWith('.mp4') || name.endsWith('.mov') || name.endsWith('.webm');
      setState(() {
        _file = f;
        _mediaType = isVideo ? 'video' : 'image';
      });
    } catch (_) {
      if (!mounted) return;
      toast(context, context.tr('mediaPermission'));
    }
  }

  Future<void> _publish() async {
    final text = _content.text.trim();
    if (text.isEmpty && _file == null) {
      toast(context, context.tr('required'));
      return;
    }
    setState(() {
      _busy = true;
      _progress = _file == null ? 0.35 : 0.2;
    });
    try {
      String? mediaUrl;
      if (_file != null) {
        mediaUrl = await StorageRepo.uploadFile(_file!, 'posts');
        if (!mounted) return;
        setState(() => _progress = 0.75);
      }
      await PostRepo.create(
        content: text,
        mediaUrl: mediaUrl,
        mediaType: _file == null ? null : _mediaType,
        anonymous: _anonymous,
        groupId: _groupId,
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
      appBar: AppBar(
        title: Text(widget.groupName ?? context.tr('newPost')),
        actions: [
          TextButton(
            onPressed: _busy ? null : _publish,
            child: Text(
              context.tr('publish'),
              style: const TextStyle(
                color: AppColors.violet,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(14),
            radius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _content,
                  maxLines: 6,
                  maxLength: 5000,
                  style: const TextStyle(fontSize: 14.5, height: 1.6),
                  decoration: InputDecoration(
                    hintText: context.tr('whatsOnYourMind'),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    counterStyle: const TextStyle(fontSize: 10, color: AppColors.muted),
                  ),
                ),
                if (file != null) ...[
                  const SizedBox(height: 10),
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: _mediaType == 'video'
                            ? Container(
                                height: 170,
                                width: double.infinity,
                                color: Colors.black.withOpacity(0.3),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.play_circle_fill_rounded,
                                        size: 46, color: Colors.white70),
                                    const SizedBox(height: 6),
                                    Text(
                                      context.tr('video'),
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              )
                            : Image.file(
                                File(file.path),
                                height: 190,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox(
                                  height: 120,
                                  child: Center(child: Icon(Icons.broken_image_outlined)),
                                ),
                              ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: CircleGlassButton(
                          icon: Icons.close_rounded,
                          size: 32,
                          onPressed: () => setState(() {
                            _file = null;
                            _mediaType = null;
                          }),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    CircleGlassButton(
                      icon: Icons.image_outlined,
                      size: 38,
                      onPressed: _busy ? null : () => _pick(video: false),
                    ),
                    const SizedBox(width: 10),
                    CircleGlassButton(
                      icon: Icons.videocam_outlined,
                      size: 38,
                      onPressed: _busy ? null : () => _pick(video: true),
                    ),
                    const Spacer(),
                    if (file != null)
                      GhostButton(
                        label: context.tr('removeMedia'),
                        icon: Icons.delete_outline_rounded,
                        color: AppColors.danger,
                        onPressed: () => setState(() {
                          _file = null;
                          _mediaType = null;
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            radius: 20,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _anonymous,
              activeColor: AppColors.violet,
              onChanged: (v) => setState(() => _anonymous = v),
              title: Row(
                children: [
                  const Icon(Icons.visibility_off_rounded,
                      size: 18, color: AppColors.violet),
                  const SizedBox(width: 8),
                  Text(context.tr('anonymous'),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 2, left: 26),
                child: Text(
                  context.tr('anonymousHint'),
                  style: const TextStyle(fontSize: 11.2, color: AppColors.muted, height: 1.5),
                ),
              ),
            ),
          ),
          if (widget.groupId == null && _groups.isNotEmpty) ...[
            const SizedBox(height: 14),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('postInGroup'),
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      isExpanded: true,
                      value: _groupId,
                      dropdownColor: AppColors.bg2,
                      hint: Text(context.tr('noGroup'),
                          style: const TextStyle(fontSize: 13)),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(context.tr('noGroup'),
                              style: const TextStyle(fontSize: 13)),
                        ),
                        for (final g in _groups)
                          DropdownMenuItem<String?>(
                            value: g.id,
                            child: Text(g.name, style: const TextStyle(fontSize: 13)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _groupId = v),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 18),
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
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: context.tr('publish'),
            icon: Icons.send_rounded,
            loading: _busy,
            onPressed: _busy ? null : _publish,
          ),
        ],
      ),
    );
  }
}
