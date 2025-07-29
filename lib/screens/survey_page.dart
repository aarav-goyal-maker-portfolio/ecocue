import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SurveyPage extends StatefulWidget {
  const SurveyPage({super.key});

  @override
  State<SurveyPage> createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> {
  PageController _pageController = PageController();
  int currentQuestionIndex = 0;
  List<int?> selectedAnswers = [];
  List<Map<String, dynamic>> questions = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  
  // Progress tracking
  Map<String, dynamic>? progressData;
  bool hasExistingProgress = false;

  @override
  void initState() {
    super.initState();
    _initializeSurvey();
  }

  Future<void> _initializeSurvey() async {
    await _checkProgress();
    await _fetchQuestions();
  }

  Future<void> _checkProgress() async {
    try {
      String? accessToken = await _getAccessToken();
      if (accessToken == null) return;

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/onboarding/progress'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          progressData = data;
          hasExistingProgress = data['completedQuestions'] > 0;
          
          // If user has completed all questions, redirect to dashboard
          if (data['isCompleted'] == true) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.go('/dashboard');
            });
            return;
          }
          
          // Set current question to next incomplete question
          if (data['nextQuestion'] != null) {
            currentQuestionIndex = (data['nextQuestion'] as int) - 1;
          }
        });
      }
    } catch (e) {
      print('Error checking progress: $e');
    }
  }

  Future<void> _fetchQuestions() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      String? accessToken = await _getAccessToken();

      if (accessToken == null) {
        setState(() {
          errorMessage = 'Authentication required. Please log in again.';
          isLoading = false;
        });
        return;
      }

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/onboarding/questions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final questionsData = data['questions'] as List;

        setState(() {
          questions = questionsData
              .map((q) => {
                    'id': q['id'],
                    'question': q['question'],
                    'field': q['field'],
                    'type': q['type'],
                    'options': (q['options'] as List)
                        .map((option) => {
                              'value': option['value'],
                              'label': option['label'],
                              'icon': option['icon'],
                            })
                        .toList(),
                  })
              .toList();

          selectedAnswers = List.filled(questions.length, null);
          
          isLoading = false;
        });

        // Navigate to the correct question if resuming
        if (hasExistingProgress && currentQuestionIndex > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _pageController.animateToPage(
              currentQuestionIndex,
              duration: Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          });
        }
      } else if (response.statusCode == 401) {
        setState(() {
          errorMessage = 'Session expired. Please log in again.';
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'Failed to load questions. Please try again.';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Network error. Please check your connection.';
        isLoading = false;
      });
    }
  }

  // Pre-loading removed since API doesn't provide actual selected values
  // Users will continue from their next incomplete question

  Future<String?> _getAccessToken() async {
    return await TokenManager.getAccessToken();
  }

  void _selectAnswer(int optionIndex) {
    setState(() {
      selectedAnswers[currentQuestionIndex] = optionIndex;
    });
  }

  void _nextQuestion() {
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
      });
      _pageController.nextPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousQuestion() {
    if (currentQuestionIndex > 0) {
      setState(() {
        currentQuestionIndex--;
      });
      _pageController.previousPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skipQuestion() {
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        selectedAnswers[currentQuestionIndex] = null;
        currentQuestionIndex++;
      });
      _pageController.nextPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submitSurvey() async {
    if (isSubmitting) return;

    setState(() {
      isSubmitting = true;
    });

    try {
      String? accessToken = await _getAccessToken();
      if (accessToken == null) {
        _showError('Authentication required. Please log in again.');
        return;
      }

      // Build submission data
      Map<String, String> submissionData = {};
// TODO      
      for (int i = 0; i < questions.length; i++) {
        if (selectedAnswers[i] != null) {
          final question = questions[i];
          final selectedOption = question['options'][selectedAnswers[i]!];
          submissionData[question['field']] = selectedOption['value'];
        }
      }

      final response = await http.post(
        Uri.parse('https://bckn.bytespheredigital.com/api/onboarding/submit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: json.encode(submissionData),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        // Show success message or handle carbon data
        // _showSubmissionSuccess(responseData);
        
        // Navigate to dashboard after successful submission
        await Future.delayed(Duration(seconds: 2));
        if (mounted) {
          context.go('/dashboard');
        }
      } else {
        final errorData = json.decode(response.body);
        _showError(errorData['message'] ?? 'Failed to submit survey');
      }
    } catch (e) {
      _showError('Network error. Please check your connection.');
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  Future<void> _fetchDashboardData() async {
    try {
      String? accessToken = await _getAccessToken();
      if (accessToken == null) return;

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/onboarding/dashboard'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final dashboardData = json.decode(response.body);
        // Handle dashboard data - you might want to pass this to the dashboard page
        print('Dashboard data received: $dashboardData');
      }
    } catch (e) {
      print('Error fetching dashboard data: $e');
    }
  }

  // void _showSubmissionSuccess(Map<String, dynamic> responseData) {
  //   final carbonData = responseData['carbonData'];
  //   final gamificationBonus = responseData['gamificationBonus'];
    
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (BuildContext context) {
  //       return AlertDialog(
  //         backgroundColor: context.dashboardBackground,
  //         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  //         title: Text(
  //           'Survey Complete! 🎉',
  //           style: TextStyle(
  //             color: context.signUpTextHeader,
  //             fontSize: 24,
  //             fontWeight: FontWeight.bold,
  //           ),
  //         ),
  //         content: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Text(
  //               'Your carbon footprint has been calculated!',
  //               style: TextStyle(
  //                 color: context.signUpTextHeader,
  //                 fontSize: 16,
  //               ),
  //             ),
  //             SizedBox(height: 16),
  //             Container(
  //               padding: EdgeInsets.all(16),
  //               decoration: BoxDecoration(
  //                 color: AppColors.startButtonChallengesPage.withOpacity(0.1),
  //                 borderRadius: BorderRadius.circular(12),
  //               ),
  //               child: Column(
  //                 children: [
  //                   Text(
  //                     '${carbonData['totalCarbonFootprint']} ${carbonData['unit']}',
  //                     style: TextStyle(
  //                       color: AppColors.startButtonChallengesPage,
  //                       fontSize: 20,
  //                       fontWeight: FontWeight.bold,
  //                     ),
  //                   ),
  //                   Text(
  //                     'Category: ${carbonData['category']}',
  //                     style: TextStyle(
  //                       color: context.signUpTextHeader,
  //                       fontSize: 14,
  //                     ),
  //                   ),
  //                   if (gamificationBonus > 0) ...[
  //                     SizedBox(height: 12),
  //                     Text(
  //                       '🎁 Bonus: $gamificationBonus EcoPoints!',
  //                       style: TextStyle(
  //                         color: AppColors.startButtonChallengesPage,
  //                         fontSize: 16,
  //                         fontWeight: FontWeight.w600,
  //                       ),
  //                     ),
  //                   ],
  //                 ],
  //               ),
  //             ),
  //           ],
  //         ),
  //         actions: [
  //           TextButton(
  //             onPressed: () {
  //               Navigator.of(context).pop();
  //             },
  //             child: Text(
  //               'Continue',
  //               style: TextStyle(
  //                 color: AppColors.startButtonChallengesPage,
  //                 fontWeight: FontWeight.w600,
  //               ),
  //             ),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }

  Widget _buildErrorState() {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                SizedBox(height: 16),
                Text(
                  errorMessage ?? 'Something went wrong',
                  style: TextStyle(
                    color: context.signUpTextHeader,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => _initializeSurvey(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.startButtonChallengesPage,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: AppColors.startButtonChallengesPage,
              ),
              SizedBox(height: 16),
              Text(
                hasExistingProgress ? 'Resuming your survey...' : 'Loading questions...',
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (progressData != null) ...[
                SizedBox(height: 8),
                Text(
                  'Progress: ${progressData!['completedQuestions']}/${progressData!['totalQuestions']} questions',
                  style: TextStyle(
                    color: context.signUpTextHeader.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoadingState();
    }

    if (errorMessage != null) {
      return _buildErrorState();
    }

    if (questions.isEmpty) {
      return _buildErrorState();
    }

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header with skip button
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back button (only show from question 2 onwards)
                  currentQuestionIndex > 0
                      ? GestureDetector(
                          onTap: _previousQuestion,
                          child: Row(
                            children: [
                              Icon(
                                Icons.arrow_back_ios_new_sharp,
                                color: AppColors.darkSkipButtonColor,
                                size: 15,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Back',
                                style: TextStyle(
                                  color: AppColors.darkSkipButtonColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : SizedBox(width: 48),

                  ActiveQuestionNumber(
                    currentQuestionIndex: currentQuestionIndex,
                    questions: questions,
                  ),

                  GestureDetector(
                    onTap: _skipQuestion,
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        color: AppColors.darkSkipButtonColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Progress bar
            ProgressBarTop(
              currentQuestionIndex: currentQuestionIndex,
              questions: questions,
            ),

            // Question content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: NeverScrollableScrollPhysics(),
                itemCount: questions.length,
                itemBuilder: (context, index) {
                  final questionIndex = currentQuestionIndex;

                  return Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 40),

                        // Question text
                        Text(
                          questions[questionIndex]['question'],
                          style: TextStyle(
                            color: context.signUpTextHeader,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),

                        SizedBox(height: 40),

                        // Options
                        Expanded(
                          child: ListView.builder(
                            itemCount: questions[questionIndex]['options'].length,
                            itemBuilder: (context, optionIndex) {
                              bool isSelected =
                                  selectedAnswers[questionIndex] == optionIndex;
                              final option = questions[questionIndex]['options'][optionIndex];

                              return SingleChildScrollView(
                                scrollDirection: Axis.vertical,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: GestureDetector(
                                    onTap: () => _selectAnswer(optionIndex),
                                    child: Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: Colors.transparent,
                                        border: Border.all(
                                          color: context.unselectedOptionRingPageGraphColor,
                                          width: 2,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.transparent,
                                              border: Border.all(
                                                color: isSelected
                                                    ? context.selectedOptionRingPageGraphColor
                                                    : context.unselectedOptionRingPageGraphColor,
                                                width: 2,
                                              ),
                                            ),
                                            child: isSelected
                                                ? Icon(
                                                    Icons.circle,
                                                    color: context.selectedOptionRingPageGraphColor,
                                                    size: 12,
                                                  )
                                                : null,
                                          ),
                                          SizedBox(width: 16),
                                          Expanded(
                                            child: Text(
                                              option['label'],
                                              style: TextStyle(
                                                color: context.signUpTextHeader,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Next/Finish button
            Padding(
              padding: const EdgeInsets.only(right: 20.0, left: 20, bottom: 10),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: selectedAnswers[currentQuestionIndex] != null && !isSubmitting
                      ? () {
                          if (currentQuestionIndex == questions.length - 1) {
                            // Submit survey on last question
                            _submitSurvey();
                          } else {
                            _nextQuestion();
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.startButtonChallengesPage,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    elevation: 0,
                  ),
                  child: isSubmitting
                      ? CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        )
                      : Text(
                          currentQuestionIndex == questions.length - 1 ? 'Finish' : 'Next',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}

class ActiveQuestionNumber extends StatelessWidget {
  const ActiveQuestionNumber({
    super.key,
    required this.currentQuestionIndex,
    required this.questions,
  });

  final int currentQuestionIndex;
  final List<Map<String, dynamic>> questions;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        'Question ${currentQuestionIndex + 1} of ${questions.length}',
        style: TextStyle(
          color: context.communityPostContent,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class ProgressBarTop extends StatelessWidget {
  const ProgressBarTop({
    super.key,
    required this.currentQuestionIndex,
    required this.questions,
  });

  final int currentQuestionIndex;
  final List<Map<String, dynamic>> questions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: LinearProgressIndicator(
        value: (currentQuestionIndex + 1) / questions.length,
        backgroundColor: Colors.grey[800],
        valueColor: AlwaysStoppedAnimation<Color>(context.progressBarColor),
        minHeight: 4,
      ),
    );
  }
}
