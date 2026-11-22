import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/initials_avatar.dart';
import '../widgets/primary_button.dart';

/// "View profile" page: personal information (opened from drawer/settings).
class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _headlineController;
  late final TextEditingController _phoneController;
  late final TextEditingController _locationController;
  late final TextEditingController _schoolController;
  DateTime? _birthday;
  bool _saving = false;

  String get _email => Supabase.instance.client.auth.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    final p = AppState.instance.profile.value;
    _nameController = TextEditingController(text: p?.fullName ?? '');
    _headlineController = TextEditingController(text: p?.headline ?? '');
    _phoneController = TextEditingController(text: p?.phone ?? '');
    _locationController = TextEditingController(text: p?.location ?? '');
    _schoolController = TextEditingController(text: p?.school ?? '');
    _birthday = p?.birthday;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _schoolController.dispose();
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthday = picked);
  }

  String? _validatePhone(String? v) {
    final text = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (text.isEmpty) return null; // optional
    if (!RegExp(r'^(\+?63|0)9\d{9}$').hasMatch(text)) {
      return 'Use a PH number, e.g. 09171234567';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await AppState.instance.updateProfile(
        fullName: _nameController.text,
        headline: _headlineController.text,
        birthday: _birthday,
        phone: _phoneController.text,
        location: _locationController.text,
        school: _schoolController.text,
      );
      _toast('Profile updated.');
    } on AppException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: AppText.body14.copyWith(color: AppColors.textTertiary),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.wine700, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.danger),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: AppText.small12Medium),
  );

  @override
  Widget build(BuildContext context) {
    final profile = AppState.instance.profile.value;
    final b = _birthday;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'My profile'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            InitialsAvatar(
                              name: profile?.fullName ?? '',
                              imageUrl: profile?.avatarUrl,
                              size: 96,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              profile?.fullName ?? '',
                              style: AppText.heading20,
                            ),
                            Text(profile?.roleLabel ?? '',
                                style: AppText.small12),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      _label('Full name'),
                      TextFormField(
                        controller: _nameController,
                        style: AppText.body14,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: Validators.fullName,
                        decoration: _decoration('Your full name'),
                      ),
                      const SizedBox(height: 16),
                      _label('Headline'),
                      TextFormField(
                        controller: _headlineController,
                        style: AppText.body14,
                        textInputAction: TextInputAction.next,
                        decoration:
                        _decoration('e.g. Flutter & Web Developer'),
                      ),
                      const SizedBox(height: 16),
                      _label('Birthday'),
                      GestureDetector(
                        onTap: _pickBirthday,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 18),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  b == null
                                      ? 'Select your birthday'
                                      : '${shortDate(b)}, ${b.year}',
                                  style: AppText.body14.copyWith(
                                    color: b == null
                                        ? AppColors.textTertiary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const Icon(Icons.calendar_today_outlined,
                                  size: 18, color: AppColors.textTertiary),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _label('Phone number'),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        style: AppText.body14,
                        textInputAction: TextInputAction.next,
                        validator: _validatePhone,
                        decoration: _decoration('09171234567'),
                      ),
                      const SizedBox(height: 16),
                      _label('Email'),
                      TextFormField(
                        initialValue: _email,
                        enabled: false,
                        style: AppText.body14
                            .copyWith(color: AppColors.textSecondary),
                        decoration: _decoration(''),
                      ),
                      const SizedBox(height: 16),
                      _label('Location'),
                      TextFormField(
                        controller: _locationController,
                        style: AppText.body14,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _decoration('City, Province'),
                      ),
                      const SizedBox(height: 16),
                      _label('School graduated'),
                      TextFormField(
                        controller: _schoolController,
                        style: AppText.body14,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        decoration:
                        _decoration('e.g. Batangas State University'),
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: _saving ? 'Saving…' : 'Save changes',
                        icon: Icons.check_rounded,
                        onPressed: _saving ? null : _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}