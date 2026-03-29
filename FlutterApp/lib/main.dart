import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

const String apiBaseUrl = 'https://linear-regression-model-6jmm.onrender.com';

const Color kPrimary = Color(0xFF4F46E5);
const Color kSecondary = Color(0xFF14B8A6);
const Color kBackgroundTop = Color(0xFFF8FAFC);
const Color kBackgroundBottom = Color(0xFFE0F2FE);
const Color kSurface = Color(0xFFFFFFFF);
const Color kTextPrimary = Color(0xFF0F172A);
const Color kTextSecondary = Color(0xFF64748B);

void main() {
  runApp(const DepressionPredictorApp());
}

class DepressionPredictorApp extends StatelessWidget {
  const DepressionPredictorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      colorScheme: const ColorScheme.light(
        primary: kPrimary,
        secondary: kSecondary,
        surface: kSurface,
        background: kBackgroundTop,
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      title: 'Mental Wellness',
      theme: baseTheme.copyWith(
        textTheme: GoogleFonts.manropeTextTheme(baseTheme.textTheme),
        scaffoldBackgroundColor: kBackgroundTop,
      ),
      darkTheme: ThemeData.dark().copyWith(
        textTheme: GoogleFonts.manropeTextTheme(ThemeData.dark().textTheme),
        colorScheme: const ColorScheme.dark(
          primary: kPrimary,
          secondary: kSecondary,
        ),
      ),
      home: const PredictionScreen(),
    );
  }
}

enum RiskLevel { low, moderate, high }

class PredictionScreen extends StatefulWidget {
  const PredictionScreen({super.key});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  final Map<String, double> values = {
    'Gender': 0,
    'Age': 22,
    'City': 0,
    'Profession': 0,
    'Academic Pressure': 4,
    'Work Pressure': 4,
    'CGPA': 7,
    'Study Satisfaction': 6,
    'Sleep Duration': 7,
    'Dietary Habits': 1,
    'Degree': 0,
    'Work/Study Hours': 6,
    'Job Satisfaction': 6,
    'Financial Stress': 4,
    'Have you ever had suicidal thoughts ?': 0,
    'Family History of Mental Illness': 0,
  };

  final List<int> cityOptions = List<int>.generate(10, (index) => index);
  final List<int> professionOptions = List<int>.generate(10, (index) => index);
  final List<int> degreeOptions = List<int>.generate(8, (index) => index);

  final Map<String, String?> fieldErrors = {};

  String? prediction;
  RiskLevel? riskLevel;
  String? errorMessage;
  bool isLoading = false;

  void _setValue(String key, double value) {
    setState(() {
      values[key] = value;
      fieldErrors.remove(key);
    });
  }

  Future<void> handlePredict() async {
    setState(() {
      prediction = null;
      riskLevel = null;
      errorMessage = null;
      isLoading = true;
    });

    if (fieldErrors.isNotEmpty) {
      setState(() {
        errorMessage = 'Please review the highlighted selections.';
        isLoading = false;
      });
      return;
    }

    final Map<String, dynamic> payload = {};
    for (final entry in values.entries) {
      final double value = entry.value;
      final bool isInt = value == value.roundToDouble();
      payload[entry.key] = isInt ? value.toInt() : value;
    }

    try {
      final url = Uri.parse('$apiBaseUrl/predict');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        setState(() {
          errorMessage =
              'We are having trouble connecting. Please try again.';
          isLoading = false;
        });
        return;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final String predictionValue = data['prediction'].toString();
      final double? numericPrediction = double.tryParse(predictionValue);

      setState(() {
        prediction = predictionValue;
        if (numericPrediction != null) {
          if (numericPrediction < 0.33) {
            riskLevel = RiskLevel.low;
          } else if (numericPrediction < 0.66) {
            riskLevel = RiskLevel.moderate;
          } else {
            riskLevel = RiskLevel.high;
          }
        }
        isLoading = false;
      });

      _showResultSheet();
    } catch (_) {
      setState(() {
        errorMessage = 'We are having trouble connecting. Please try again.';
        isLoading = false;
      });
    }
  }

  void _showResultSheet() {
    if (prediction == null) {
      return;
    }

    final textTheme = Theme.of(context).textTheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _riskColor().withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.psychology, color: _riskColor()),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Depression Risk',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: kTextPrimary,
                        ),
                      ),
                      Text(
                        _riskLabel(),
                        style: textTheme.bodyMedium?.copyWith(
                          color: _riskColor(),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Predicted score: $prediction',
                style: textTheme.bodySmall?.copyWith(color: kTextSecondary),
              ),
              const SizedBox(height: 16),
              Text(
                'Contributing factors',
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              for (final factor in _buildFactors())
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 6, color: kTextSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          factor,
                          style: textTheme.bodySmall?.copyWith(color: kTextSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Recommendations',
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              for (final tip in _buildRecommendations())
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    tip,
                    style: textTheme.bodySmall?.copyWith(color: kTextSecondary),
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<String> _buildFactors() {
    final List<String> factors = [];
    if ((values['Sleep Duration'] ?? 0) < 5) {
      factors.add('Short sleep duration');
    }
    if ((values['Financial Stress'] ?? 0) > 7) {
      factors.add('Elevated financial stress');
    }
    if ((values['Work/Study Hours'] ?? 0) > 10) {
      factors.add('Extended work or study hours');
    }
    if (factors.isEmpty) {
      factors.add('Balanced day-to-day patterns');
    }
    return factors;
  }

  List<String> _buildRecommendations() {
    final List<String> tips = [];
    if ((values['Sleep Duration'] ?? 0) < 5) {
      tips.add('Aim for a consistent sleep schedule.');
    }
    if ((values['Financial Stress'] ?? 0) > 7) {
      tips.add('Try short decompression or budgeting routines.');
    }
    if ((values['Work/Study Hours'] ?? 0) > 10) {
      tips.add('Add a short break or lighten workload when possible.');
    }
    if (tips.isEmpty) {
      tips.add('Keep maintaining your current healthy rhythm.');
    }
    return tips;
  }

  Color _riskColor() {
    switch (riskLevel) {
      case RiskLevel.low:
        return const Color(0xFF16A34A);
      case RiskLevel.moderate:
        return const Color(0xFFF59E0B);
      case RiskLevel.high:
        return const Color(0xFFEF4444);
      default:
        return kTextSecondary;
    }
  }

  String _riskLabel() {
    switch (riskLevel) {
      case RiskLevel.low:
        return 'Low';
      case RiskLevel.moderate:
        return 'Moderate';
      case RiskLevel.high:
        return 'High';
      default:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [kBackgroundTop, kBackgroundBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 12 * (1 - value)),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      _buildHeader(textTheme),
                      const SizedBox(height: 16),
                      if (errorMessage != null)
                        _buildAlert(textTheme, errorMessage!),
                      _buildSectionSurface(
                        child: _buildProfileSection(textTheme),
                      ),
                      const SizedBox(height: 16),
                      _buildSectionSurface(
                        child: _buildLifestyleSection(textTheme),
                      ),
                      const SizedBox(height: 16),
                      _buildSectionSurface(
                        child: _buildMentalSection(textTheme),
                      ),
                      const SizedBox(height: 16),
                      _PrimaryButton(
                        label: 'Predict',
                        isLoading: isLoading,
                        onPressed: isLoading ? null : handlePredict,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    return Card(
      elevation: 10,
      shadowColor: const Color(0x22000000),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFC7D2FE), Color(0xFFA5B4FC)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.self_improvement, color: kPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mental Wellness',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Answer a few questions to reflect on your well-being.',
                    style: textTheme.bodySmall?.copyWith(color: kTextSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlert(TextTheme textTheme, String message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEDD5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.info, color: Color(0xFFFB923C)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF9A3412),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionSurface({required Widget child}) {
    return Card(
      elevation: 12,
      shadowColor: const Color(0x22000000),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: child,
      ),
    );
  }

  Widget _buildProfileSection(TextTheme textTheme) {
    return _SectionCard(
      title: 'Profile',
      subtitle: 'Your background and daily demands',
      children: [
        _buildSegmentedField(
          label: 'Gender',
          keyName: 'Gender',
          options: const {0: 'Female', 1: 'Male'},
        ),
        _buildSliderField(
          label: 'Age',
          keyName: 'Age',
          min: 10,
          max: 100,
          divisions: 90,
          unit: 'yrs',
          icon: Icons.cake_outlined,
        ),
        _buildDropdownField(
          label: 'City',
          keyName: 'City',
          options: cityOptions,
          icon: Icons.location_city_outlined,
        ),
        _buildDropdownField(
          label: 'Profession',
          keyName: 'Profession',
          options: professionOptions,
          icon: Icons.work_outline,
        ),
        _buildDropdownField(
          label: 'Degree',
          keyName: 'Degree',
          options: degreeOptions,
          icon: Icons.school_outlined,
        ),
        _buildSliderField(
          label: 'CGPA',
          keyName: 'CGPA',
          min: 0,
          max: 10,
          divisions: 10,
          icon: Icons.bar_chart,
          labels: const ['Low', 'Moderate', 'High'],
        ),
        _buildSliderField(
          label: 'Academic Pressure',
          keyName: 'Academic Pressure',
          min: 0,
          max: 10,
          divisions: 10,
          icon: Icons.school_outlined,
          labels: const ['Low', 'Moderate', 'High'],
        ),
        _buildSliderField(
          label: 'Work Pressure',
          keyName: 'Work Pressure',
          min: 0,
          max: 10,
          divisions: 10,
          icon: Icons.workspaces_outline,
          labels: const ['Low', 'Moderate', 'High'],
        ),
      ],
    );
  }

  Widget _buildLifestyleSection(TextTheme textTheme) {
    return _SectionCard(
      title: 'Lifestyle',
      subtitle: 'Daily habits that influence your energy',
      children: [
        _buildSliderField(
          label: 'Sleep Duration',
          keyName: 'Sleep Duration',
          min: 0,
          max: 10,
          divisions: 10,
          unit: 'hrs',
          icon: Icons.bedtime_outlined,
          labels: const ['Low', 'Moderate', 'High'],
        ),
        _buildSegmentedField(
          label: 'Dietary Habits',
          keyName: 'Dietary Habits',
          options: const {0: 'Needs care', 1: 'Balanced', 2: 'Healthy'},
          useSecondary: true,
        ),
        _buildSliderField(
          label: 'Work/Study Hours',
          keyName: 'Work/Study Hours',
          min: 0,
          max: 24,
          divisions: 24,
          unit: 'hrs',
          icon: Icons.schedule,
          labels: const ['Low', 'Moderate', 'High'],
        ),
      ],
    );
  }

  Widget _buildMentalSection(TextTheme textTheme) {
    return _SectionCard(
      title: 'Mental Health',
      subtitle: 'Emotional well-being signals',
      children: [
        _buildSliderField(
          label: 'Study Satisfaction',
          keyName: 'Study Satisfaction',
          min: 0,
          max: 10,
          divisions: 10,
          icon: Icons.sentiment_satisfied_alt,
          labels: const ['Low', 'Moderate', 'High'],
        ),
        _buildSliderField(
          label: 'Job Satisfaction',
          keyName: 'Job Satisfaction',
          min: 0,
          max: 10,
          divisions: 10,
          icon: Icons.mood_outlined,
          labels: const ['Low', 'Moderate', 'High'],
        ),
        _buildSliderField(
          label: 'Financial Stress',
          keyName: 'Financial Stress',
          min: 0,
          max: 10,
          divisions: 10,
          icon: Icons.flash_on_outlined,
          labels: const ['Low', 'Moderate', 'High'],
        ),
        _buildSegmentedField(
          label: 'Suicidal Thoughts',
          keyName: 'Have you ever had suicidal thoughts ?',
          options: const {0: 'No', 1: 'Yes'},
        ),
        _buildSegmentedField(
          label: 'Family History',
          keyName: 'Family History of Mental Illness',
          options: const {0: 'No', 1: 'Yes'},
        ),
      ],
    );
  }

  Widget _buildSliderField({
    required String label,
    required String keyName,
    required double min,
    required double max,
    required int divisions,
    String? unit,
    required IconData icon,
    List<String>? labels,
  }) {
    final value = values[keyName] ?? min;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: kTextSecondary),
            const SizedBox(width: 8),
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: kTextPrimary,
              ),
            ),
            const Spacer(),
            Text(
              _formatValue(value, unit),
              style: textTheme.bodySmall?.copyWith(color: kTextSecondary),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: kPrimary,
            inactiveTrackColor: const Color(0xFFE2E8F0),
            thumbColor: kPrimary,
            trackHeight: 6,
            overlayColor: kPrimary.withOpacity(0.12),
            valueIndicatorColor: kPrimary,
            showValueIndicator: ShowValueIndicator.always,
            valueIndicatorTextStyle: textTheme.bodySmall?.copyWith(
              color: Colors.white,
            ),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: _formatValue(value, unit),
            onChanged: (newValue) => _setValue(keyName, newValue),
          ),
        ),
        if (labels != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: labels
                  .map(
                    (text) => Text(
                      text,
                      style: textTheme.labelSmall?.copyWith(
                        color: kTextSecondary,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildSegmentedField({
    required String label,
    required String keyName,
    required Map<int, String> options,
    bool useSecondary = false,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final int selected = (values[keyName] ?? 0).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: kTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: options.entries
              .map(
                (entry) => ButtonSegment<int>(
                  value: entry.key,
                  label: Text(entry.value),
                ),
              )
              .toList(),
          selected: {selected},
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? (useSecondary ? kSecondary : kPrimary)
                  : kSurface,
            ),
            foregroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? Colors.white
                  : kTextSecondary,
            ),
            side: WidgetStateProperty.all(
              const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              _setValue(keyName, selection.first.toDouble());
            }
          },
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String keyName,
    required List<int> options,
    required IconData icon,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final int selected = (values[keyName] ?? 0).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: kTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          value: selected,
          items: options
              .map(
                (value) => DropdownMenuItem<int>(
                  value: value,
                  child: Text('$label ${value + 1}'),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) {
              _setValue(keyName, value.toDouble());
            }
          },
          decoration: InputDecoration(
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  String _formatValue(double value, String? unit) {
    final formatted = value.roundToDouble() == value
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return unit == null ? formatted : '$formatted $unit';
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: kTextPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(color: kTextSecondary),
        ),
        const SizedBox(height: 16),
        ...children.map(
          (child) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatefulWidget {
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    required this.isLoading,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<_PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<_PrimaryButton> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTapDown: (_) => setState(() => isPressed = true),
      onTapUp: (_) => setState(() => isPressed = false),
      onTapCancel: () => setState(() => isPressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: isPressed ? 0.98 : 1,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x332E2B5F),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: TextButton(
            onPressed: widget.onPressed,
            child: widget.isLoading
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Predicting...',
                        style: textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                : Text(
                    widget.label,
                    style: textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

