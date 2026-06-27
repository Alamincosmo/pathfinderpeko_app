import 'package:flutter/material.dart';
import '../../../data/models/user_model.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/pathfinder_button.dart';
import '../../../widgets/subject_chip.dart';
import 'package:provider/provider.dart';
import '../../../services/remote_config_service.dart';

class Step2Academic extends StatefulWidget {
  final UserModel userModel;
  final void Function(UserModel) onNext;
  final VoidCallback onBack;

  const Step2Academic({
    super.key,
    required this.userModel,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<Step2Academic> createState() => _Step2AcademicState();
}

class _Step2AcademicState extends State<Step2Academic> {
  late String _selectedBatch;
  late List<String> _selectedSubjects;

  static const _batches = ['SSC \'27', 'SSC \'28', 'SSC \'29'];
  static const _batchValues = ['SSC27', 'SSC28', 'SSC29'];

  IconData _getIconForSubject(String id) {
    switch (id) {
      case 'BanglaOne':
      case 'Bangla1st':
      case 'BAngla2nd':
      case 'Bangla2nd':
        return Icons.menu_book;
      case 'EnglishOne':
      case 'English1st':
      case 'English2nd':
        return Icons.language;
      case 'Math':
      case 'HigherMath':
        return Icons.calculate;
      case 'Science':
      case 'Physics':
      case 'Chemistry':
        return Icons.science;
      case 'Biology':
        return Icons.biotech;
      case 'ICT':
        return Icons.computer;
      default:
        return Icons.book;
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedBatch = widget.userModel.classLevel.isNotEmpty
        ? widget.userModel.classLevel
        : 'SSC28';
    _selectedSubjects = List.from(widget.userModel.subjects);
  }

  void _handleNext() {
    if (_selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('কমপক্ষে ১টি বিষয় বেছে নাও',
              style: AppTextStyles.body.copyWith(color: Colors.white)),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    widget.onNext(widget.userModel.copyWith(
      classLevel: _selectedBatch,
      subjects: _selectedSubjects,
    ));
  }

  void _showGamifiedBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.fieldBorder,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(height: 24),
              Text('তোমার ব্যাচ বেছে নাও', style: AppTextStyles.heading2),
              const SizedBox(height: 24),
              ...List.generate(_batches.length, (i) {
                final isSelected = _selectedBatch == _batchValues[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedBatch = _batchValues[i]);
                      Navigator.pop(context);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.fieldBorder,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.3)
                                : AppColors.fieldBorder,
                            blurRadius: 0,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _batches[i],
                            style: AppTextStyles.formLabel.copyWith(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle_rounded,
                                color: AppColors.primary, size: 28)
                          else
                            const Icon(Icons.radio_button_unchecked_rounded,
                                color: AppColors.fieldBorder, size: 28),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pagePaddingH,
        vertical: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('তোমার পড়াশোনার কথা বলো',
              style: AppTextStyles.heading1),
          const SizedBox(height: 28),

          // 1. SSC Batch
          Text('SSC Batch *', style: AppTextStyles.formLabel),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _showGamifiedBottomSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.borderRadiusField),
                border: Border.all(color: AppColors.fieldBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.school_outlined,
                    color: AppColors.textSecondary,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _batches[_batchValues.indexOf(_selectedBatch)],
                      style: AppTextStyles.body.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 3. Subjects (multi-select)
          Text(
            'তুমি কোন বিষয়গুলো পড়ছ? (একাধিক বেছে নিতে পারো) *',
            style: AppTextStyles.formLabel,
          ),
          const SizedBox(height: 12),
          Consumer<RemoteConfigService>(
            builder: (context, remoteConfig, child) {
              if (!remoteConfig.isInitialized) {
                return const Center(child: CircularProgressIndicator());
              }
              final subjectsList = remoteConfig.subjectCatalog;
              
              return Wrap(
                spacing: 8,
                runSpacing: 10,
                children: List.generate(subjectsList.length, (index) {
                  final subj = subjectsList[index];
                  final label = subj.displayName;
                  final id = subj.id;
                  final isSelected = _selectedSubjects.contains(id);
                  return SubjectChip(
                    icon: _getIconForSubject(id),
                    label: label,
                    isSelected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSubjects.add(id);
                        } else {
                          _selectedSubjects.remove(id);
                        }
                      });
                    },
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 48),

          // Goal section removed

          // Bottom buttons
          Row(
            children: [
              Expanded(
                child: PathfinderButton(
                  text: '← আগে যাও',
                  isOutlined: true,
                  onPressed: widget.onBack,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: PathfinderButton(
                  text: 'পরবর্তী →',
                  onPressed: _handleNext,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// Card widget removed
