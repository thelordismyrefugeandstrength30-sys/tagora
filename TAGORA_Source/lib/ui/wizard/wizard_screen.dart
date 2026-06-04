import 'package:flutter/material.dart';
import 'steps/step1_name.dart';
import 'steps/step2_marker.dart';
import 'steps/step3_upload.dart';
import 'steps/step4_processor.dart';
import 'steps/step5_vcf.dart';
import 'steps/step6_media.dart';
import '../theme/app_theme.dart';

class WizardScreen extends StatefulWidget {
  const WizardScreen({super.key});

  @override
  State<WizardScreen> createState() => _WizardScreenState();
}

class _WizardScreenState extends State<WizardScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 6;

  // Wizard Data State
  String campaignName = '';
  String markerCode = '';
  String globalPrefix = '+1'; // Default global prefix
  String csvFilePath = '';
  String mediaPath = '';

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishWizard();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _finishWizard() {
    // Save to database and navigate to finished screen / main dashboard
    print("Wizard Finished: $campaignName, $markerCode");
    // TODO: Navigate to Campaign Dashboard or Instructions
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Campaign'),
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _previousStep,
              )
            : null,
      ),
      body: Column(
        children: [
          // Progress Bar
          LinearProgressIndicator(
            value: (_currentStep + 1) / _totalSteps,
            backgroundColor: AppTheme.surfaceColor,
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            minHeight: 8,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(), // Disable swipe
              onPageChanged: (index) {
                setState(() {
                  _currentStep = index;
                });
              },
              children: [
                Step1Name(
                  initialName: campaignName,
                  onSaved: (val) {
                    setState(() => campaignName = val);
                    _nextStep();
                  },
                ),
                Step2Marker(
                  initialMarker: markerCode,
                  onSaved: (val) {
                    setState(() => markerCode = val);
                    _nextStep();
                  },
                ),
                Step3Upload(
                  initialPrefix: globalPrefix,
                  initialCsvPath: csvFilePath,
                  onSaved: (prefix, csvPath) {
                    setState(() {
                      globalPrefix = prefix;
                      csvFilePath = csvPath;
                    });
                    _nextStep();
                  },
                ),
                Step4Processor(
                  csvFilePath: csvFilePath,
                  globalPrefix: globalPrefix,
                  onProcessed: () => _nextStep(),
                ),
                Step5Vcf(
                  markerCode: markerCode,
                  onGenerated: () => _nextStep(),
                ),
                Step6Media(
                  initialMediaPath: mediaPath,
                  onSaved: (path) {
                    setState(() => mediaPath = path);
                    _nextStep();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
