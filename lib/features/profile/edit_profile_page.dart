import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  final _display = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _picker = ImagePicker();
  XFile? _avatar;
  XFile? _cover;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final me = context.read<AuthController>().profile;
    _display.text = me?.displayName ?? '';
    _username.text = me?.username ?? '';
    _bio.text = me?.bio ?? '';
  }

  @override
  void dispose() {
    _display.dispose();
    _username.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pick(bool cover) async {
    try {
      final f = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: cover ? 1600 : 800,
      );
      if (f == null) return;
      setState(() {
        if (cover) {
          _cover = f;
        } else {
          _avatar = f;
        }
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      var avatarUrl = context.read<AuthController>().profile?.avatarUrl;
      var coverUrl = context.read<AuthController>().profile?.coverUrl;

      if (_avatar != null) {
        avatarUrl = await StorageRepo.uploadFile(_avatar!, 'avatars');
      }
      if (_cover != null) {
        coverUrl = await StorageRepo.uploadFile(_cover!, 'covers');
      }

      await ProfileRepo.update({
        'display_name': _display.text.trim(),
        'username': _username.text.trim(),
        'bio': _bio.text.trim(),
        'avatar_url': avatarUrl,
        'cover_url': coverUrl,
      });
      if (!mounted) return;
      await context.read<AuthController>().refresh();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      toastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthController>().profile;
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('editProfile'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        children: [
          GestureDetector(
            onTap: () => _pick(true),
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: AppColors.brandWide,
                image: _cover != null
                    ? DecorationImage(
                        image: FileImage(File(_cover!.path)), fit: BoxFit.cover)
                    : me?.coverUrl == null
                        ? null
                        : DecorationImage(
                            image: NetworkImage(me!.coverUrl!), fit: BoxFit.cover),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.photo_rounded, size: 13, color: Colors.white),
                          const SizedBox(width: 5),
                          Text(
                            context.tr('tapToChange'),
                            style: const TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: -10,
                    child: GestureDetector(
                      onTap: () => _pick(false),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.bg, width: 2),
                        ),
                        child: AppAvatar(
                          url: me?.avatarUrl,
                          name: me?.displayName,
                          size: 66,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  controller: _display,
                  label: context.tr('displayName'),
                  maxLength: 60,
                  validator: (v) => AppValidators.notEmpty(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _username,
                  label: context.tr('username'),
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9_]')),
                    LengthLimitingTextInputFormatter(24),
                  ],
                  validator: (v) => AppValidators.username(v, context.tr),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _bio,
                  label: context.tr('bio'),
                  maxLines: 3,
                  maxLength: 300,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: context.tr('saveChanges'),
            loading: _busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
