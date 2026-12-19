import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories.dart';

class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _picker = ImagePicker();
  XFile? _avatar;
  bool _private = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final f = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
      );
      if (f != null) setState(() => _avatar = f);
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      String? avatarUrl;
      if (_avatar != null) {
        avatarUrl = await StorageRepo.uploadFile(_avatar!, 'groups');
      }
      await GroupRepo.create(
        name: _name.text,
        description: _desc.text,
        isPrivate: _private,
        avatarUrl: avatarUrl,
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
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('createGroup'))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pick,
              child: Stack(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: AppColors.brandWide,
                      image: _avatar == null
                          ? null
                          : DecorationImage(
                              image: FileImage(File(_avatar!.path)),
                              fit: BoxFit.cover,
                            ),
                    ),
                    child: _avatar == null
                        ? const Icon(Icons.groups_rounded, size: 40, color: Colors.white)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.violet,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.bg, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 15, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              context.tr('tapToChange'),
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 22),
          Form(
            key: _form,
            child: Column(
              children: [
                AppTextField(
                  controller: _name,
                  label: context.tr('groupName'),
                  maxLength: 60,
                  validator: (v) =>
                      (v ?? '').trim().length < 2 ? context.tr('required') : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _desc,
                  label: context.tr('groupDescription'),
                  maxLines: 4,
                  maxLength: 400,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GlassCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _private,
              activeColor: AppColors.violet,
              onChanged: (v) => setState(() => _private = v),
              title: Text(
                context.tr('privateGroup'),
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                _private ? context.tr('privateGroup') : context.tr('publicGroup'),
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: context.tr('createGroup'),
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
