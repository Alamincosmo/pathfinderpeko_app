import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../data/models/user_model.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/pathfinder_button.dart';

class Step0Commitment extends StatefulWidget {
  final UserModel userModel;
  final void Function(UserModel) onNext;

  const Step0Commitment({
    super.key,
    required this.userModel,
    required this.onNext,
  });

  @override
  State<Step0Commitment> createState() => _Step0CommitmentState();
}

class _Step0CommitmentState extends State<Step0Commitment> {
  int? _selectedMinutes;

  final List<Map<String, dynamic>> _options = [
    {
      'time': 10,
      'label': '১০ মিনিট/দিন',
      'desc': 'আস্তে আস্তে শুরু',
      'icon': Icons.coffee,
      'color': AppColors.primary,
      'motivation': 'পাস করা নিশ্চিত করতে! আমাদের ডেটা বলে, যারা প্রতিদিন ১০ মিনিট খেলে, তাদের পরীক্ষায় পাস করার সম্ভাবনা ৮৫% বেড়ে যায়।'
    },
    {
      'time': 15,
      'label': '১৫ মিনিট/দিন',
      'desc': 'নিয়মিত অভ্যাস',
      'icon': Icons.favorite,
      'color': const Color(0xFF1EA850),
      'motivation': 'ফার্স্ট ক্লাস বা A- গ্রেড পেতে! অধিকাংশ সফল শিক্ষার্থীরা প্রতিদিন এই সময়টি বেছে নেয়। এটি সেরা ব্যালেন্স!'
    },
    {
      'time': 30,
      'label': '৩০ মিনিট/দিন',
      'desc': 'সিরিয়াস প্রস্তুতি',
      'icon': Icons.local_fire_department,
      'color': const Color(0xFFFF9800),
      'motivation': 'A+ বা টপ ১০% এ থাকতে! যাদের টার্গেট বোর্ডে স্ট্যান্ড করা বা এডমিশন টেস্টে টপ করা, এটি তাদের জন্য।'
    },
    {
      'time': 60,
      'label': '১ ঘণ্টা/দিন',
      'desc': 'সেরা ফলাফল',
      'icon': Icons.rocket_launch,
      'color': const Color(0xFFE53935),
      'motivation': 'বোর্ড চ্যাম্পিয়ন হতে! লেজেন্ডরা এই অপশনটি বেছে নেয়।'
    },
  ];

  void _showMotivationalBottomSheet(Map<String, dynamic> option) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          // Increased bottom padding to avoid navbar
          padding: EdgeInsets.fromLTRB(28, 24, 28, MediaQuery.of(context).padding.bottom + 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.fieldBorder,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(height: 32),

              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Original Fire Lottie Animation
                  Expanded(
                    flex: 2,
                    child: Animate(
                      effects: [ScaleEffect(duration: 400.ms, curve: Curves.easeOutBack)],
                      child: Lottie.asset(
                        'assets/images/fire.json',
                        height: 140,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  
                  // Motivation Text
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Animate(
                          effects: [FadeEffect(delay: 200.ms), const SlideEffect(begin: Offset(0.2, 0))],
                          child: Text(
                            option['label'],
                            style: AppTextStyles.heading2.copyWith(
                              color: option['color'],
                              fontSize: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Animate(
                          effects: [FadeEffect(delay: 400.ms), const SlideEffect(begin: Offset(0.2, 0))],
                          child: Text(
                            option['motivation'],
                            style: AppTextStyles.body.copyWith(
                              height: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),

              // Next Button
              SizedBox(
                width: double.infinity,
                child: Animate(
                  effects: [ScaleEffect(delay: 600.ms, duration: 400.ms, curve: Curves.easeOutBack)],
                  child: PathfinderButton(
                    text: 'পরবর্তী →',
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onNext(widget.userModel);
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePaddingH, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          
          // Original Cat Lottie Animation
          Center(
            child: Animate(
              effects: [ScaleEffect(duration: 600.ms, curve: Curves.elasticOut)],
              child: Lottie.asset(
                'assets/images/cat.json',
                height: 200,
                fit: BoxFit.contain,
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Title
          Animate(
            effects: [FadeEffect(delay: 200.ms), const SlideEffect(begin: Offset(0, 0.2))],
            child: Text(
              'প্রতিদিন কতক্ষণ খেলতে চাও?',
              textAlign: TextAlign.center,
              style: AppTextStyles.heading1,
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Subtitle
          Animate(
            effects: [FadeEffect(delay: 300.ms)],
            child: Text(
              'তোমার লক্ষ্য অনুযায়ী সময় বেছে নাও',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary,
            ),
          ),
          
          const SizedBox(height: 36),

          // Beautiful Soft Options Grid
          ...List.generate(_options.length, (index) {
            final opt = _options[index];
            final isSelected = _selectedMinutes == opt['time'];

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Animate(
                effects: [
                  FadeEffect(delay: Duration(milliseconds: 400 + (index * 100))), 
                  const SlideEffect(begin: Offset(0, 0.1))
                ],
                child: GestureDetector(
                  onTap: () {
                    setState(() => _selectedMinutes = opt['time']);
                    _showMotivationalBottomSheet(opt);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? opt['color'].withValues(alpha: 0.08) 
                          : Colors.white,
                      border: Border.all(
                        color: isSelected ? opt['color'] : AppColors.fieldBorder,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected 
                              ? opt['color'].withValues(alpha: 0.15) 
                              : Colors.black.withValues(alpha: 0.03),
                          blurRadius: isSelected ? 16 : 8,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: opt['color'].withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            opt['icon'],
                            color: opt['color'],
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt['label'],
                                style: AppTextStyles.heading2.copyWith(
                                  fontSize: 18,
                                  color: isSelected ? opt['color'] : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                opt['desc'],
                                style: AppTextStyles.bodySecondary,
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Animate(
                            effects: const [ScaleEffect(curve: Curves.easeOutBack)],
                            child: Icon(
                              Icons.check_circle_rounded,
                              color: opt['color'],
                              size: 28,
                            ),
                          )
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
