import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../account/providers/account_providers.dart';
import '../../models/user_profile.dart';
import '../../providers/profile_data_providers.dart';
import '../../providers/user_profile_providers.dart';

const _profileBackground = Color(0xFFF9F5FF);
const _profileInk = Color(0xFF171B2C);
const _profileMuted = Color(0xFF72768A);
const _profilePurple = Color(0xFF7561E8);
const _profileYellow = Color(0xFFFFD47A);

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    return Material(
      color: _profileBackground,
      child: SafeArea(
        bottom: false,
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _ProfileLoadError(
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
          data: (value) => value == null
              ? _ProfileLoadError(
                  onRetry: () => ref.invalidate(userProfileProvider),
                )
              : SingleChildScrollView(
                  key: const ValueKey('profile-screen'),
                  padding: const EdgeInsets.only(bottom: 30),
                  child: Column(
                    children: [
                      _ProfileHero(profile: value),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
                        child: Column(
                          children: [
                            _LumieButton(
                              onTap: () => context.push('/profile/lumie'),
                            ),
                            const SizedBox(height: 24),
                            _InterestsCard(
                              profile: value,
                              onTap: () => context.push('/profile/interests'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9A86F2), Color(0xFF6654DD)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -75,
            top: -100,
            child: _DecorativeCircle(size: 210, color: Color(0x269E8BEF)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Profile',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 29,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('profile-settings-button'),
                    tooltip: 'Settings',
                    onPressed: () => context.push('/profile/settings'),
                    style: IconButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.settings_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  ProfileAvatar(
                    name: profile.name,
                    avatarKey: profile.avatarKey,
                    radius: 49,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          key: const ValueKey('profile-name'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 29,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          profile.age == null
                              ? 'Age not set'
                              : 'Age ${profile.age}',
                          key: const ValueKey('profile-age'),
                          style: const TextStyle(
                            color: Color(0xFFEDE8FF),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LumieButton extends StatelessWidget {
  const _LumieButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _profileYellow,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        key: const ValueKey('profile-lumie-button'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 17, 14),
          child: Row(
            children: [
              Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4D3),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: const Image(
                    image: AssetImage('assets/images/lumi_fox.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lumie',
                      style: TextStyle(
                        color: Color(0xFF5A3A00),
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Your story companion',
                      style: TextStyle(
                        color: Color(0xFF7C5814),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Color(0x66FFF8E8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF6A4700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InterestsCard extends StatelessWidget {
  const _InterestsCard({required this.profile, required this.onTap});

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10513D70),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Hobbies & reading goals',
                  style: TextStyle(
                    color: _profileInk,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('edit-profile-interests-button'),
                tooltip: 'Edit hobbies and reading goals',
                onPressed: onTap,
                style: IconButton.styleFrom(
                  foregroundColor: _profilePurple,
                  backgroundColor: const Color(0xFFF0EBFF),
                ),
                icon: const Icon(Icons.edit_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _InterestPreview(
            icon: Icons.interests_rounded,
            label: 'Hobbies',
            values: profile.hobbies,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1, color: Color(0xFFEAE6F1)),
          ),
          _InterestPreview(
            icon: Icons.flag_rounded,
            label: 'Reading goals',
            values: profile.readingGoals,
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('open-profile-interests-button'),
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: _profilePurple,
                side: const BorderSide(color: Color(0xFFD8D0F5)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.tune_rounded, size: 19),
              label: const Text(
                'Edit hobbies and goals',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InterestPreview extends StatelessWidget {
  const _InterestPreview({
    required this.icon,
    required this.label,
    required this.values,
  });

  final IconData icon;
  final String label;
  final List<String> values;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFF0EBFF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _profilePurple, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _profileInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                values.isEmpty ? 'Nothing added yet' : values.join(' • '),
                style: const TextStyle(
                  color: _profileMuted,
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ProfileInterestsScreen extends ConsumerWidget {
  const ProfileInterestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(userProfileProvider)
        .when(
          loading: () => const ColoredBox(
            color: _profileBackground,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _ProfileLoadError(
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
          data: (profile) => profile == null
              ? _ProfileLoadError(
                  onRetry: () => ref.invalidate(userProfileProvider),
                )
              : _InterestsEditor(profile: profile),
        );
  }
}

class _InterestsEditor extends ConsumerStatefulWidget {
  const _InterestsEditor({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_InterestsEditor> createState() => _InterestsEditorState();
}

class _InterestsEditorState extends ConsumerState<_InterestsEditor> {
  static const _suggestedHobbies = ['Writing', 'Exercise', 'Hiking', 'Movies'];
  static const _suggestedGoals = [
    'Read every day',
    'Practice feelings',
    'Make friends',
  ];

  late final Set<String> _hobbies;
  late final Set<String> _goals;
  final _hobbyController = TextEditingController();
  final _goalController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _hobbies = widget.profile.hobbies.toSet();
    _goals = widget.profile.readingGoals.toSet();
  }

  @override
  void dispose() {
    _hobbyController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  void _toggle(Set<String> values, String value) {
    setState(
      () => values.contains(value) ? values.remove(value) : values.add(value),
    );
  }

  void _add(Set<String> values, TextEditingController controller) {
    final value = controller.text.trim();
    if (value.isEmpty) return;
    setState(() {
      values.add(value);
      controller.clear();
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_hobbies.isEmpty || _goals.isEmpty) {
      setState(() => _error = 'Keep at least one hobby and one reading goal.');
      return;
    }
    final userId = ref.read(activeProfileIdProvider);
    if (userId == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(userProfileRepositoryProvider)
          .updateInterests(
            userId: userId,
            readingGoals: _goals.toList(growable: false),
            hobbies: _hobbies.toList(growable: false),
          );
      if (mounted) context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'We could not save those changes. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ProfileSubpage(
      title: 'Hobbies & Reading Goals',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EditableChoices(
            title: 'Hobbies',
            suggestions: _suggestedHobbies,
            selected: _hobbies,
            controller: _hobbyController,
            hint: 'Add a hobby',
            onToggle: (value) => _toggle(_hobbies, value),
            onAdd: () => _add(_hobbies, _hobbyController),
          ),
          const SizedBox(height: 26),
          _EditableChoices(
            title: 'Reading goals',
            suggestions: _suggestedGoals,
            selected: _goals,
            controller: _goalController,
            hint: 'Add a reading goal',
            onToggle: (value) => _toggle(_goals, value),
            onAdd: () => _add(_goals, _goalController),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFB3261E),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 26),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('save-profile-interests-button'),
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: _profilePurple,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save changes'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableChoices extends StatelessWidget {
  const _EditableChoices({
    required this.title,
    required this.suggestions,
    required this.selected,
    required this.controller,
    required this.hint,
    required this.onToggle,
    required this.onAdd,
  });

  final String title;
  final List<String> suggestions;
  final Set<String> selected;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onToggle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final allChoices = {...suggestions, ...selected};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _profileInk,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: allChoices
              .map((choice) {
                final isSelected = selected.contains(choice);
                return FilterChip(
                  label: Text(choice),
                  selected: isSelected,
                  onSelected: (_) => onToggle(choice),
                  selectedColor: const Color(0xFFE8E0FF),
                  checkmarkColor: _profilePurple,
                );
              })
              .toList(growable: false),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onAdd(),
                decoration: InputDecoration(
                  hintText: hint,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Add',
              onPressed: onAdd,
              style: IconButton.styleFrom(backgroundColor: _profilePurple),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(userProfileProvider)
        .when(
          loading: () => const ColoredBox(
            color: _profileBackground,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _ProfileLoadError(
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
          data: (profile) => profile == null
              ? _ProfileLoadError(
                  onRetry: () => ref.invalidate(userProfileProvider),
                )
              : _SettingsEditor(profile: profile),
        );
  }
}

class _SettingsEditor extends ConsumerStatefulWidget {
  const _SettingsEditor({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_SettingsEditor> createState() => _SettingsEditorState();
}

class _SettingsEditorState extends ConsumerState<_SettingsEditor> {
  static const _avatars = ['initials', 'star', 'reader', 'explorer'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late DateTime _birthday;
  late String _avatarKey;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _birthday =
        widget.profile.birthday ??
        DateTime(DateTime.now().year - (widget.profile.age ?? 8));
    _avatarKey = widget.profile.avatarKey;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _chooseBirthday() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthday,
      firstDate: DateTime(now.year - 18, now.month, now.day),
      lastDate: DateTime(now.year - 3, now.month, now.day),
    );
    if (selected != null) setState(() => _birthday = selected);
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final userId = ref.read(activeProfileIdProvider);
    if (userId == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(userProfileRepositoryProvider)
          .updateSettings(
            userId: userId,
            name: _nameController.text,
            birthday: _birthday,
            avatarKey: _avatarKey,
          );
      if (mounted) context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'We could not save those changes. Please try again.';
      });
    }
  }

  Future<void> _confirmLogOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-profile-logout'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(authRepositoryProvider).logOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('We could not log you out.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ProfileSubpage(
      title: 'Settings',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Profile picture',
              style: TextStyle(
                color: _profileInk,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _avatars
                  .map((avatar) {
                    final selected = avatar == _avatarKey;
                    return InkWell(
                      key: ValueKey('profile-avatar-$avatar'),
                      onTap: () => setState(() => _avatarKey = avatar),
                      borderRadius: BorderRadius.circular(40),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? _profilePurple
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: ProfileAvatar(
                          name: _nameController.text,
                          avatarKey: avatar,
                          radius: 28,
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
            const SizedBox(height: 24),
            TextFormField(
              key: const ValueKey('profile-name-field'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: _settingsInput('Name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a name.'
                  : null,
            ),
            const SizedBox(height: 15),
            InkWell(
              key: const ValueKey('profile-birthday-field'),
              onTap: _chooseBirthday,
              borderRadius: BorderRadius.circular(17),
              child: InputDecorator(
                decoration: _settingsInput('Birthday'),
                child: Text(_formatBirthday(_birthday)),
              ),
            ),
            const SizedBox(height: 15),
            const _AccountSecuritySection(),
            const SizedBox(height: 15),
            ListTile(
              key: const ValueKey('profile-connections-button'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              tileColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(17)),
              ),
              leading: const Icon(Icons.link_rounded, color: _profilePurple),
              title: const Text('Parent connection'),
              subtitle: const Text('Requests and linked account'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/profile/connections'),
            ),
            const SizedBox(height: 15),
            const ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 16),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(17)),
              ),
              leading: Icon(Icons.palette_rounded, color: _profilePurple),
              title: Text('Color scheme'),
              subtitle: Text('Coming soon'),
              trailing: Icon(Icons.lock_clock_rounded),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFB3261E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('save-profile-settings-button'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: _profilePurple,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save changes'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                key: const ValueKey('profile-logout-button'),
                onPressed: _confirmLogOut,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFB3261E),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSecuritySection extends ConsumerWidget {
  const _AccountSecuritySection();

  String _errorMessage(String code) {
    return switch (code) {
      'wrong-password' ||
      'invalid-credential' => 'The current password is incorrect.',
      'email-already-in-use' => 'That email is already in use.',
      'invalid-email' => 'Enter a valid email.',
      'weak-password' => 'Choose a stronger password.',
      'requires-recent-login' => 'Please log out, log back in, and try again.',
      'too-many-requests' => 'Please wait a moment and try again.',
      _ => 'We could not update the account.',
    };
  }

  Future<void> _changeEmail(
    BuildContext context,
    WidgetRef ref,
    String currentEmail,
  ) async {
    final formKey = GlobalKey<FormState>();
    var newEmail = currentEmail;
    var currentPassword = '';
    var working = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: const Text('Change email'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('new-email-field'),
                  initialValue: currentEmail,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'New email'),
                  onChanged: (value) => newEmail = value,
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (!RegExp(
                      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                    ).hasMatch(email)) {
                      return 'Enter a valid email.';
                    }
                    if (email.toLowerCase() == currentEmail.toLowerCase()) {
                      return 'Enter a different email.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('email-current-password-field'),
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                  ),
                  onChanged: (value) => currentPassword = value,
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your current password.'
                      : null,
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    dialogError!,
                    style: const TextStyle(color: Color(0xFFB3261E)),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: working ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('send-email-change-button'),
              onPressed: working
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        working = true;
                        dialogError = null;
                      });
                      try {
                        await ref
                            .read(authRepositoryProvider)
                            .requestEmailChange(
                              newEmail: newEmail,
                              currentPassword: currentPassword,
                            );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Verification sent to ${newEmail.trim()}.',
                            ),
                          ),
                        );
                      } on FirebaseAuthException catch (error) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          working = false;
                          dialogError = _errorMessage(error.code);
                        });
                      } catch (_) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          working = false;
                          dialogError = 'We could not update that email.';
                        });
                      }
                    },
              child: working
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Send verification'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    var currentPassword = '';
    var newPassword = '';
    var confirmation = '';
    var working = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: const Text('Change password'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('password-current-field'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                    ),
                    onChanged: (value) => currentPassword = value,
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your current password.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('new-password-field'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                    ),
                    onChanged: (value) => newPassword = value,
                    validator: (value) => (value?.length ?? 0) < 8
                        ? 'Use at least 8 characters.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('confirm-password-field'),
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                    ),
                    onChanged: (value) => confirmation = value,
                    validator: (_) => confirmation != newPassword
                        ? 'Passwords do not match.'
                        : null,
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      dialogError!,
                      style: const TextStyle(color: Color(0xFFB3261E)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: working ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('change-password-button'),
              onPressed: working
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        working = true;
                        dialogError = null;
                      });
                      try {
                        await ref
                            .read(authRepositoryProvider)
                            .changePassword(
                              currentPassword: currentPassword,
                              newPassword: newPassword,
                            );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Password updated.')),
                        );
                      } on FirebaseAuthException catch (error) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          working = false;
                          dialogError = _errorMessage(error.code);
                        });
                      } catch (_) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          working = false;
                          dialogError = 'We could not update that password.';
                        });
                      }
                    },
              child: working
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Update password'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentEmail = ref.watch(currentUserProvider)?.email?.trim() ?? '';
    const tileShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(17)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Account security',
          style: TextStyle(
            color: _profileInk,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        ListTile(
          key: const ValueKey('account-email-button'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          tileColor: Colors.white,
          shape: tileShape,
          leading: const Icon(Icons.email_rounded, color: _profilePurple),
          title: const Text('Email'),
          subtitle: Text(
            currentEmail.isEmpty ? 'Email unavailable' : currentEmail,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: currentEmail.isEmpty
              ? null
              : () => _changeEmail(context, ref, currentEmail),
        ),
        const SizedBox(height: 10),
        ListTile(
          key: const ValueKey('account-password-button'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          tileColor: Colors.white,
          shape: tileShape,
          leading: const Icon(Icons.lock_rounded, color: _profilePurple),
          title: const Text('Password'),
          subtitle: const Text('Change your password'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _changePassword(context, ref),
        ),
      ],
    );
  }
}

class LumieScreen extends StatelessWidget {
  const LumieScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _ProfileSubpage(
      title: 'Lumie',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: _profileYellow,
          borderRadius: BorderRadius.circular(28),
        ),
        child: const Column(
          children: [
            Image(
              image: AssetImage('assets/images/lumi_fox.png'),
              width: 130,
              height: 130,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 18),
            Text(
              'Lumie’s page is coming soon',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF5A3A00),
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.avatarKey,
    required this.radius,
  });

  final String name;
  final String avatarKey;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final config = switch (avatarKey) {
      'star' => (Icons.star_rounded, const Color(0xFFFF9A74)),
      'reader' => (Icons.menu_book_rounded, const Color(0xFF62CAA7)),
      'explorer' => (Icons.explore_rounded, const Color(0xFFFFCA69)),
      _ => (null, const Color(0xFF8571EA)),
    };
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius + 4,
      backgroundColor: Colors.white,
      child: CircleAvatar(
        key: const ValueKey('profile-avatar'),
        radius: radius,
        backgroundColor: config.$2,
        child: config.$1 == null
            ? Text(
                initial,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: radius * 0.76,
                  fontWeight: FontWeight.w900,
                ),
              )
            : Icon(config.$1, color: Colors.white, size: radius * 0.92),
      ),
    );
  }
}

class _ProfileSubpage extends StatelessWidget {
  const _ProfileSubpage({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _profileBackground,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: 'Back',
                onPressed: () => context.pop(),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _profileInk,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  color: _profileInk,
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('We could not load your profile.'),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

InputDecoration _settingsInput(String label) {
  return InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: BorderSide.none,
    ),
  );
}

String _formatBirthday(DateTime value) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[value.month - 1]} ${value.day}, ${value.year}';
}
