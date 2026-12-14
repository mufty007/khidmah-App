import 'package:supabase_flutter/supabase_flutter.dart' show StorageException;
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/profile_display.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _cityCtrl;
  ProfileData? _data;
  List<String> _languages = [];
  List<String> _skills = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _bioCtrl = TextEditingController();
    _cityCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  void _bind(ProfileData data, String? initial, String? avatarUrl) {
    if (_data != null) return;
    _data = data;
    _nameCtrl.text = data.fullName;
    _bioCtrl.text = data.bio;
    _cityCtrl.text = data.city;
    _languages = List<String>.from(data.languages);
    _skills = List<String>.from(data.skills);
  }

  bool _photoBusy = false;

  Future<void> _changePhoto(ProfileData data, String? currentUrl) async {
    final hasPhoto = currentUrl != null && currentUrl.isNotEmpty;
    final choice = await showNfSheet<String>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Profile photo',
        children: [
          NfListCard(
            children: [
              NfRow(
                leading: const NfIconTile(icon: Icons.photo_library_outlined),
                title: 'Choose from library',
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.photo_camera_outlined,
                  tone: KhidmahTone.amber,
                ),
                title: 'Take a photo',
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              if (hasPhoto)
                NfRow(
                  leading: const NfIconTile(
                    icon: Icons.delete_outline_rounded,
                    tone: KhidmahTone.rose,
                  ),
                  title: 'Remove photo',
                  onTap: () => Navigator.of(ctx).pop('remove'),
                ),
            ],
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final repo = ref.read(profileRepositoryProvider);

    if (choice == 'remove') {
      setState(() => _photoBusy = true);
      try {
        await repo.removeAvatar(data.profileId);
        ref.invalidate(headerProfileProvider);
        if (mounted) nfToast(context, 'Photo removed');
      } catch (_) {
        if (mounted) {
          nfToast(context, 'Couldn’t remove the photo.', error: true);
        }
      } finally {
        if (mounted) setState(() => _photoBusy = false);
      }
      return;
    }

    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.front,
      );
    } catch (_) {
      if (mounted) nfToast(context, 'Couldn’t open your photos.', error: true);
      return;
    }
    if (file == null || !mounted) return;

    setState(() => _photoBusy = true);
    try {
      final bytes = await file.readAsBytes();
      await repo.uploadAvatar(
        profileId: data.profileId,
        bytes: bytes,
        extension: file.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg',
      );
      ref.invalidate(headerProfileProvider);
      if (mounted) nfToast(context, 'Profile photo updated');
    } on StorageException catch (e) {
      if (!mounted) return;
      nfToast(
        context,
        e.message.toLowerCase().contains('bucket')
            ? 'Photo uploads aren’t switched on for your organization yet.'
            : 'Photo didn’t upload: ${e.message}',
        error: true,
      );
    } catch (_) {
      if (mounted) {
        nfToast(context, 'Photo didn’t upload. Try again.', error: true);
      }
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _save() async {
    final data = _data;
    if (data == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .savePublicProfile(
            profileId: data.profileId,
            volunteerProfileId: data.volunteerProfileId,
            fullName: _nameCtrl.text.trim(),
            bio: _bioCtrl.text.trim(),
            city: _cityCtrl.text.trim(),
            languages: _languages,
            skills: _skills,
          );
      ref.invalidate(profileDataProvider);
      ref.invalidate(headerProfileProvider);
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (_) {
      if (!mounted) return;
      nfToast(
        context,
        'Couldn’t save your profile. Check your connection and try again.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggleSkill(String skill) {
    setState(() {
      if (_skills.contains(skill)) {
        _skills.remove(skill);
      } else {
        _skills.add(skill);
      }
    });
  }

  Future<void> _pickLanguages() async {
    final picked = await showModalBottomSheet<List<String>>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final selected = List<String>.from(_languages);
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Languages',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kAvailableProfileLanguages.map((lang) {
                      final active = selected.contains(lang);
                      return FilterChip(
                        label: Text(lang),
                        selected: active,
                        onSelected: (_) {
                          setModalState(() {
                            if (active) {
                              selected.remove(lang);
                            } else {
                              selected.add(lang);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, selected),
                    child: const Text('Done'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (picked != null) setState(() => _languages = picked);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileDataProvider);
    final header = ref.watch(headerProfileProvider);

    return profile.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (data) {
        final headerData = header.valueOrNull;
        final initial =
            headerData?['initial']?.toString() ??
            (data.fullName.isNotEmpty ? data.fullName[0].toUpperCase() : 'U');
        final avatarUrl = headerData?['avatar_url']?.toString();
        _bind(data, initial, avatarUrl);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: KhidmahColors.discoverBackground,
            body: Column(
              children: [
                Material(
                  color: KhidmahColors.profileHeroBg,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => context.pop(),
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: Colors.white70,
                                ),
                              ),
                              Text(
                                'Profile',
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white70,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Edit profile',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.outfit(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _saving ? null : _save,
                                child: _saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: KhidmahColors.gold,
                                        ),
                                      )
                                    : Text(
                                        'Save',
                                        style: GoogleFonts.outfit(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: KhidmahColors.gold,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: _photoBusy
                              ? null
                              : () => _changePhoto(data, avatarUrl),
                          child: _photoBusy
                              ? const SizedBox(
                                  width: 88,
                                  height: 88,
                                  child: CircularProgressIndicator(
                                    color: KhidmahColors.gold,
                                  ),
                                )
                              : _EditAvatar(
                                  initial: initial,
                                  avatarUrl: avatarUrl,
                                ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _photoBusy
                              ? null
                              : () => _changePhoto(data, avatarUrl),
                          child: Text(
                            _photoBusy ? 'Uploading…' : 'Change photo',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: KhidmahColors.gold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      nfScrollBottom(context),
                    ),
                    children: [
                      _FieldLabel('FULL NAME'),
                      _TextField(controller: _nameCtrl),
                      const SizedBox(height: 16),
                      _FieldLabel('ABOUT ME'),
                      _TextField(
                        controller: _bioCtrl,
                        maxLines: 4,
                        minLines: 3,
                      ),
                      const SizedBox(height: 16),
                      _FieldLabel('CITY'),
                      _TextField(
                        controller: _cityCtrl,
                        suffix: const Icon(
                          Icons.location_on_outlined,
                          color: KhidmahColors.discoverTextMuted,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _FieldLabel('LANGUAGES'),
                      _TapField(
                        value: formatLanguageList(_languages),
                        onTap: _pickLanguages,
                      ),
                      const SizedBox(height: 16),
                      _FieldLabel('SKILLS & INTERESTS'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kAvailableProfileSkills.map((skill) {
                          final selected = _skills.contains(skill);
                          return GestureDetector(
                            onTap: () => _toggleSkill(skill),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? KhidmahColors.discoverNavy
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selected
                                      ? KhidmahColors.discoverNavy
                                      : KhidmahColors.cardBorder,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    selected ? Icons.check_rounded : Icons.add,
                                    size: 16,
                                    color: selected
                                        ? Colors.white
                                        : KhidmahColors.discoverTextMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    skill,
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : KhidmahColors.discoverTextMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: Text(
                            'Email',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              color: KhidmahColors.discoverNavy,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  data.email,
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    color: KhidmahColors.discoverTextMuted,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: KhidmahColors.discoverTextMuted
                                    .withValues(alpha: 0.6),
                              ),
                            ],
                          ),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Contact support to change your email.',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EditAvatar extends StatelessWidget {
  const _EditAvatar({required this.initial, this.avatarUrl});

  final String initial;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (avatarUrl != null && avatarUrl!.isNotEmpty)
          CircleAvatar(
            radius: 44,
            backgroundColor: KhidmahColors.gold,
            backgroundImage: CachedNetworkImageProvider(avatarUrl!),
          )
        else
          CircleAvatar(
            radius: 44,
            backgroundColor: KhidmahColors.gold,
            child: Text(
              initial,
              style: GoogleFonts.outfit(
                fontSize: 36,
                fontWeight: FontWeight.w800,
                color: KhidmahColors.profileHeroBg,
              ),
            ),
          ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: KhidmahColors.profileHeroBg, width: 2),
            ),
            child: const Icon(
              Icons.add,
              size: 16,
              color: KhidmahColors.profileHeroBg,
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: KhidmahColors.discoverTextMuted,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    this.maxLines = 1,
    this.minLines,
    this.suffix,
  });

  final TextEditingController controller;
  final int maxLines;
  final int? minLines;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: minLines,
      style: GoogleFonts.outfit(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: KhidmahColors.discoverNavy,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}

class _TapField extends StatelessWidget {
  const _TapField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: KhidmahColors.discoverTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
