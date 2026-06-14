import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../state/spendly_cubit.dart';
import '../../widgets/app_toast.dart';

/// First-launch onboarding: a few themed intro slides, then a name capture and
/// a "Get started" button that flips `onboardingDone`. Shown only until the
/// user finishes (or skips).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  final _nameController = TextEditingController();
  int _page = 0;

  static const _slides = <_Slide>[
    _Slide(
      icon: Icons.account_balance_wallet_rounded,
      title: 'Welcome to Spendly',
      message:
          'Track your income, expenses and savings in one clean, fast place.',
    ),
    _Slide(
      icon: Icons.group_rounded,
      title: 'Split with friends',
      message:
          'Split bills, see who owes who, and settle up over UPI in a tap.',
    ),
    _Slide(
      icon: Icons.insights_rounded,
      title: 'Know your money',
      message:
          'Budgets, savings goals and insights show exactly where it goes.',
    ),
    _Slide(
      icon: Icons.cloud_done_rounded,
      title: 'Backed up & in sync',
      message:
          'Sign in with Google to back up and sync across your devices.',
    ),
  ];

  // Order: intro slides → auth (sign in / continue) → name (final).
  int get _authPageIndex => _slides.length;
  int get _namePageIndex => _slides.length + 1;
  int get _lastIndex => _namePageIndex;

  bool _signingIn = false;

  bool get _nameValid => _nameController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Rebuild so the Get Started button enables/disables as the name is typed.
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _goToName() {
    FocusScope.of(context).unfocus();
    _controller.animateToPage(_namePageIndex,
        duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
  }

  /// Auth page → Sign in with Google, then go to the name step (prefilled with
  /// the Google name).
  Future<void> _signIn() async {
    final cubit = context.read<SpendlyCubit>();
    setState(() => _signingIn = true);
    await cubit.signInToCloud(); // auth only
    if (!mounted) return;
    setState(() => _signingIn = false);
    if (cubit.state.cloudEmail == null) {
      showToast(context, cubit.state.syncError ?? 'Sign-in cancelled',
          type: ToastType.error);
      return;
    }
    final gName = cubit.state.cloudDisplayName?.trim() ?? '';
    if (gName.isNotEmpty && _nameController.text.trim().isEmpty) {
      _nameController.text = gName;
    }
    _goToName();
  }

  /// Auth page → continue without an account → go to the name step.
  void _continueWithoutAccount() => _goToName();

  /// Name page → finish onboarding. The name is saved LOCALLY ONLY (no cloud
  /// push); when signed in, the follow-up merge pulls the cloud's
  /// UPI/budget/savings and pushes the union — so an empty profile can't
  /// clobber existing cloud data.
  Future<void> _finishWithName() async {
    if (!_nameValid) {
      showToast(context, 'Please enter your name', type: ToastType.error);
      return;
    }
    final cubit = context.read<SpendlyCubit>();
    FocusScope.of(context).unfocus();
    await cubit.completeOnboarding(_nameController.text.trim());
    if (cubit.state.cloudEmail != null) unawaited(cubit.syncNow());
    // onboardingDone flips → the app root rebuilds to HomeShell.
  }

  void _next() {
    FocusScope.of(context).unfocus();
    _controller.nextPage(
        duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final onAuthPage = _page == _authPageIndex;
    final onNamePage = _page == _namePageIndex;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                // Button-driven so the required name can't be swiped past.
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _slides.length + 2,
                itemBuilder: (_, i) {
                  if (i < _slides.length) return _SlideView(slide: _slides[i]);
                  if (i == _authPageIndex) {
                    return _AuthPage(
                      signingIn: _signingIn,
                      cloudAvailable:
                          context.read<SpendlyCubit>().cloudAvailable,
                      onSignIn: _signIn,
                      onContinue: _continueWithoutAccount,
                    );
                  }
                  return _NamePage(controller: _nameController);
                },
              ),
            ),
            // Page dots.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i <= _lastIndex; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? AppColors.primaryBright
                          : AppColors.glassStroke,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            // The auth page carries its own buttons, so hide the generic one.
            if (!onAuthPage)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Opacity(
                  // Dim Get Started on the name page until a name is entered.
                  opacity: (onNamePage && !_nameValid) ? 0.5 : 1,
                  child: GestureDetector(
                    onTap: onNamePage ? _finishWithName : _next,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.glow.withValues(alpha: 0.4),
                            blurRadius: 16,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: Text(onNamePage ? 'Get Started' : 'Next',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  final IconData icon;
  final String title;
  final String message;
  const _Slide(
      {required this.icon, required this.title, required this.message});
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  const _SlideView({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary.withValues(alpha: 0.25),
                  AppColors.primary.withValues(alpha: 0.06),
                ],
              ),
              border:
                  Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.glow.withValues(alpha: 0.25),
                  blurRadius: 40,
                  spreadRadius: -10,
                ),
              ],
            ),
            child: Icon(slide.icon, color: AppColors.primaryBright, size: 64),
          ),
          const SizedBox(height: 40),
          Text(slide.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Text(slide.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  height: 1.45)),
        ],
      ),
    );
  }
}

class _AuthPage extends StatelessWidget {
  final bool signingIn;
  final bool cloudAvailable;
  final VoidCallback onSignIn;
  final VoidCallback onContinue;

  const _AuthPage({
    required this.signingIn,
    required this.cloudAvailable,
    required this.onSignIn,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.glow.withValues(alpha: 0.4),
                  blurRadius: 30,
                  spreadRadius: -8,
                ),
              ],
            ),
            child: const Icon(Icons.cloud_done_rounded,
                color: Colors.white, size: 48),
          ),
          const SizedBox(height: 32),
          Text('Back up your data',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text(
              cloudAvailable
                  ? 'Sign in to sync across devices, or start right away — '
                      'you can sign in later in Settings.'
                  : 'You’re all set. Your data stays safely on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 14, height: 1.4)),
          const SizedBox(height: 32),
          if (cloudAvailable) ...[
            GestureDetector(
              onTap: signingIn ? null : onSignIn,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: signingIn
                    ? const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.login_rounded,
                              color: Colors.white, size: 20),
                          SizedBox(width: 10),
                          Text('Sign in with Google',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextButton(
            onPressed: signingIn ? null : onContinue,
            child: Text(
                cloudAvailable ? 'Continue without an account' : 'Continue',
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _NamePage extends StatelessWidget {
  final TextEditingController controller;
  const _NamePage({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.glow.withValues(alpha: 0.4),
                  blurRadius: 30,
                  spreadRadius: -8,
                ),
              ],
            ),
            child: const Icon(Icons.waving_hand_rounded,
                color: Colors.white, size: 48),
          ),
          const SizedBox(height: 36),
          Text('What should we call you?',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text('You can change this later in Settings.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 28),
          TextField(
            controller: controller,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Your name',
              hintStyle: TextStyle(color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.glassFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ],
      ),
    );
  }
}
