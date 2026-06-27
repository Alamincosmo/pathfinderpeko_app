import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/models/user_model.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/pathfinder_button.dart';
import '../../../widgets/pathfinder_field.dart';

class Step1Personal extends StatefulWidget {
  final UserModel userModel;
  final void Function(UserModel) onNext;
  final VoidCallback? onBack;

  const Step1Personal({
    super.key,
    required this.userModel,
    required this.onNext,
    this.onBack,
  });

  @override
  State<Step1Personal> createState() => _Step1PersonalState();
}

class _Step1PersonalState extends State<Step1Personal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dobController;

  DateTime? _selectedDate;
  int? _calculatedAge;
  String _selectedGender = 'male';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userModel.name);
    _dobController = TextEditingController();
    _selectedGender = widget.userModel.gender.isNotEmpty ? widget.userModel.gender : 'male';

    if (widget.userModel.dob.isNotEmpty) {
      _selectedDate = DateTime.tryParse(widget.userModel.dob);
      if (_selectedDate != null) {
        _dobController.text = DateFormat('dd MMM, yyyy').format(_selectedDate!);
        _calculatedAge = _calculateAge(_selectedDate!);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  int _calculateAge(DateTime birth) {
    final now = DateTime.now();
    int age = now.year - birth.year;
    if (now.month < birth.month ||
        (now.month == birth.month && now.day < birth.day)) {
      age--;
    }
    return age;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime(2010, 1, 1),
      firstDate: DateTime(2005, 1, 1),
      lastDate: DateTime(2015, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dobController.text = DateFormat('dd MMM, yyyy').format(picked);
        _calculatedAge = _calculateAge(picked);
      });
    }
  }

  void _handleNext() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('জন্মতারিখ বেছে নাও',
              style: AppTextStyles.body.copyWith(color: Colors.white)),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    widget.onNext(widget.userModel.copyWith(
      name: _nameController.text.trim(),
      dob: DateFormat('yyyy-MM-dd').format(_selectedDate!),
      gender: _selectedGender,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.pagePaddingH,
        vertical: 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 28),

            // 1. Name
            Text('পুরো নাম *', style: AppTextStyles.formLabel),
            const SizedBox(height: 8),
            PathfinderField(
              controller: _nameController,
              hintText: 'যেমন: Alamin Hossain',
              icon: Icons.person_outline,
              validator: (value) {
                if (value == null || value.trim().length < 2) {
                  return 'কমপক্ষে ২ অক্ষর দাও';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),

            // 2. Date of Birth
            Text('জন্মতারিখ *', style: AppTextStyles.formLabel),
            const SizedBox(height: 8),
            PathfinderField(
              controller: _dobController,
              hintText: 'তারিখ বেছে নাও',
              icon: Icons.cake_outlined,
              readOnly: true,
              onTap: _pickDate,
              helperText: _calculatedAge != null
                  ? 'বয়স: $_calculatedAge বছর'
                  : null,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'জন্মতারিখ দাও';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),

            // 3. Gender
            Text('লিঙ্গ *', style: AppTextStyles.formLabel),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _GenderCard(
                    title: 'পুরুষ',
                    icon: Icons.male_rounded,
                    isSelected: _selectedGender == 'male',
                    onTap: () => setState(() => _selectedGender = 'male'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _GenderCard(
                    title: 'মহিলা',
                    icon: Icons.female_rounded,
                    isSelected: _selectedGender == 'female',
                    onTap: () => setState(() => _selectedGender = 'female'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 48),

            // Buttons
            Row(
              children: [
                if (widget.onBack != null) ...[
                  Expanded(
                    flex: 1,
                    child: PathfinderButton(
                      text: 'Back',
                      isOutlined: true,
                      onPressed: widget.onBack!,
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  flex: 2,
                  child: PathfinderButton(
                    text: 'Next',
                    onPressed: _handleNext,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GenderCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderCard({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.fieldBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTextStyles.body.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
