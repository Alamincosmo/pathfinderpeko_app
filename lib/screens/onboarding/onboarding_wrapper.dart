import 'package:flutter/material.dart';
import '../../../data/models/user_model.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/progress_header.dart';
import 'step0_commitment.dart';
import 'step1_personal.dart';
import 'step2_academic.dart';
import 'step3_account.dart';
import '../../../services/audio_service.dart';

class OnboardingWrapper extends StatefulWidget {
  const OnboardingWrapper({super.key});

  @override
  State<OnboardingWrapper> createState() => _OnboardingWrapperState();
}

class _OnboardingWrapperState extends State<OnboardingWrapper> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  // Build the UserModel progressively
  late UserModel _userModel;

  @override
  void initState() {
    super.initState();
    AudioService.instance.init();
    _userModel = UserModel(
      uid: '',
      name: '',
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    if (step < 0 || step > 3) return; // 4 steps now (0, 1, 2, 3)
    if (step > _currentStep) {
      AudioService.instance.playTransition();
    }
    setState(() => _currentStep = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _nextStep() => _goToStep(_currentStep + 1);
  void _prevStep() => _goToStep(_currentStep - 1);

  void _updateUser(UserModel updated) {
    setState(() => _userModel = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress header
            ProgressHeader(
              currentStep: _currentStep,
              totalSteps: 4,
              onClose: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(
                      'বের হতে চাও?',
                      style: AppTextStyles.heading2,
                    ),
                    content: Text(
                      'তোমার দেওয়া তথ্য মুছে যাবে।',
                      style: AppTextStyles.body,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(
                          'থাকবো',
                          style: AppTextStyles.accentTextBold.copyWith(
                            fontSize: 14,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          'বের হবো',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  Step0Commitment(
                    userModel: _userModel,
                    onNext: (updated) {
                      _updateUser(updated);
                      _nextStep();
                    },
                  ),
                  Step1Personal(
                    userModel: _userModel,
                    onNext: (updated) {
                      _updateUser(updated);
                      _nextStep();
                    },
                    onBack: _prevStep,
                  ),
                  Step2Academic(
                    userModel: _userModel,
                    onNext: (updated) {
                      _updateUser(updated);
                      _nextStep();
                    },
                    onBack: _prevStep,
                  ),
                  Step3Account(
                    userModel: _userModel,
                    onBack: _prevStep,
                    onUpdate: _updateUser,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
