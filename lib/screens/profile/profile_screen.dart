import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/listing_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_spacing.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/info_row.dart';
import '../../widgets/responsive_center.dart';

/// Screen 7: Profile. The signed-in user's profile from Firestore
/// (users/{uid}), Edit profile and Log out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will go back to the login screen.',
      confirmLabel: 'Log out',
    );
    if (!confirmed || !context.mounted) return;
    // Close anything above the main tabs; the AuthGate at the root then
    // switches to the Login screen, so Back can't reach these screens.
    Navigator.popUntil(context, (route) => route.isFirst);
    await context.read<AuthProvider>().signOut();
  }

  void _editProfile(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _EditProfileSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final listings = context.watch<ListingProvider>();
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Profile'),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: ResponsiveCenter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSpacing.gapMd,
              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    user.initials,
                    style: AppTextStyles.heading.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
              AppSpacing.gapMd,
              Text(
                user.name,
                style: AppTextStyles.heading,
                textAlign: TextAlign.center,
              ),
              Text(
                'Member since ${Formatters.monthYear(user.joinedAt)}',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              AppSpacing.gapLg,
              Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    children: [
                      InfoRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: user.email,
                      ),
                      InfoRow(
                        icon: Icons.phone_outlined,
                        label: 'Phone',
                        value: user.phone ?? 'Not added',
                      ),
                      InfoRow(
                        icon: Icons.sell_outlined,
                        label: 'Listings',
                        value: listings.status == LoadStatus.ready
                            ? '${listings.myListings(sold: false).length} active · '
                                  '${listings.myListings(sold: true).length} sold'
                            : '…',
                      ),
                    ],
                  ),
                ),
              ),
              AppSpacing.gapSm,
              const Text(
                'This is the contact info buyers see on your listings.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              AppSpacing.gapLg,
              OutlinedButton.icon(
                onPressed: () => _editProfile(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              AppSpacing.gapSm,
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () => _logOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet form that saves a new name and phone to Firestore.
class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet();

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _name = TextEditingController(text: user?.name ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<AuthProvider>().updateProfile(
      name: _name.text,
      phone: _phone.text,
    );
    if (!mounted) return;
    if (error == null) Navigator.pop(context);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Profile saved')));
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Edit profile', style: AppTextStyles.title),
              AppSpacing.gapMd,
              AppTextField(
                label: 'Full name',
                controller: _name,
                prefixIcon: Icons.person_outline,
                validator: (v) => Validators.required(v, 'Full name'),
              ),
              AppTextField(
                label: 'Phone (optional)',
                hint: '05xx xxx xx xx',
                controller: _phone,
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_outlined,
                validator: Validators.optionalPhone,
              ),
              FilledButton(
                onPressed: busy ? null : _save,
                child: busy
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
