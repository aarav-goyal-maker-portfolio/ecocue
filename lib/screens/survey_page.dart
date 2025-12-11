import 'package:ecohealth/services/token_manager.dart';
import 'package:flutter/material.dart';
import 'package:ecohealth/constants/AppColors.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/screens/carbon_footprint_result_page.dart';
import 'package:video_player/video_player.dart';

class _DelayedAnimationWidget extends StatefulWidget {
  final Duration delay;
  final Widget child;

  const _DelayedAnimationWidget({required this.delay, required this.child});

  @override
  _DelayedAnimationWidgetState createState() => _DelayedAnimationWidgetState();
}

class _DelayedAnimationWidgetState extends State<_DelayedAnimationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 720), // Increased by 20%
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    // Start animation after delay with null safety check
    Future.delayed(widget.delay, () {
      if (mounted && _controller.isAnimating == false) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final animationValue = _animation.value.clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(
            (1 - animationValue) * 150,
            0,
          ), // Increased distance for off-screen start
          child: Opacity(opacity: animationValue, child: widget.child),
        );
      },
    );
  }
}

class SurveyPage extends StatefulWidget {
  final bool forceReset;
  
  const SurveyPage({super.key, this.forceReset = false});

  @override
  State<SurveyPage> createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> with TickerProviderStateMixin {
  PageController _pageController = PageController();
  int currentQuestionIndex = 0;
  List<dynamic> selectedAnswers = [];
  List<Map<String, dynamic>> questions = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;

  late AnimationController _animationController;
  VideoPlayerController? _videoController;

  // Progress tracking
  Map<String, dynamic>? progressData;
  bool hasExistingProgress = false;

  // Add variable to track slider totals

  @override
  void initState() {
    super.initState();
    _initializeSurvey();
    _initializeVideo();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 960), // Increased by 20%
      vsync: this,
    );

    // Start animation after a small delay to ensure widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _animationController.forward();
      }
    });
  }

  Future<void> _initializeVideo() async {
    try {
      // Fetch video URL from splash endpoint
      String? accessToken = await _getAccessToken();
      if (accessToken == null) return;

      final response = await http.get(
        Uri.parse('https://bckn.bytespheredigital.com/api/feed/splash?limit=1'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final posts = data['data']?['posts'] as List<dynamic>?;
        
        if (posts != null && posts.isNotEmpty) {
          final videoUrl = posts[0]['videoUrl'] as String?;
          
          if (videoUrl != null) {
            // Initialize video player with the fetched URL
            try {
              _videoController = VideoPlayerController.networkUrl(
                Uri.parse(videoUrl),
              )
                ..setLooping(true)
                ..setVolume(0.0);
              
              // Add error listener
              _videoController!.addListener(() {
                if (_videoController!.value.hasError) {
                  print('Video player error: ${_videoController!.value.errorDescription}');
                  if (mounted) setState(() {});
                }
              });
              
              _videoController!.initialize().then((_) {
                if (mounted && !_videoController!.value.hasError) {
                  setState(() {});
                  _videoController?.play();
                }
              }).catchError((error) {
                print('Error initializing video: $error');
                if (mounted) setState(() {});
              });
            } catch (e) {
              print('Error setting up video player: $e');
            }
          }
        }
      }
    } catch (e) {
      print('Error initializing video: $e');
    }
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
          // UNLESS forceReset parameter is true (for reset progress)
          if (data['isCompleted'] == true && !widget.forceReset) {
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
        Uri.parse(
          'https://bckn.bytespheredigital.com/api/onboarding/questions',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final questionsData = data['questions'] as Map<String, dynamic>;

        // Flatten all questions from different categories into a single list
        List<Map<String, dynamic>> allQuestions = [];

        // Process each category (transport, diet, electricity, lifestyle)
        questionsData.forEach((category, categoryQuestions) {
          if (categoryQuestions is List) {
            for (var question in categoryQuestions) {
              Map<String, dynamic> processedQuestion = {
                'id': question['id'],
                'question': question['question'],
                'field': question['field'],
                'type': question['type'],
                'category': category, // Store the category for internal use
              };

              // Handle options if they exist
              if (question['options'] != null) {
                processedQuestion['options'] =
                    (question['options'] as List)
                        .map(
                          (option) => {
                            'value': option['value'],
                            'label': option['label'],
                            'icon': option['icon'],
                          },
                        )
                        .toList();
              }

              // Handle conditional questions
              if (question['condition'] != null) {
                processedQuestion['condition'] = question['condition'];
              }

              // Handle slider-specific properties
              if (question['type'] == 'slider') {
                processedQuestion['min'] = question['min'];
                processedQuestion['max'] = question['max'];
                processedQuestion['step'] = question['step'];
                processedQuestion['unit'] = question['unit'];
                if (question['description'] != null) {
                  processedQuestion['description'] = question['description'];
                }
              }

              // Handle number input properties
              if (question['type'] == 'number_input') {
                if (question['placeholder'] != null) {
                  processedQuestion['placeholder'] = question['placeholder'];
                }
                if (question['min'] != null) {
                  processedQuestion['min'] = question['min'];
                }
                if (question['max'] != null) {
                  processedQuestion['max'] = question['max'];
                }
              }

              // Handle multi_input properties
              if (question['type'] == 'multi_input') {
                if (question['categories'] != null) {
                  processedQuestion['categories'] = question['categories'];
                }
                if (question['classes'] != null) {
                  processedQuestion['classes'] = question['classes'];
                }
                if (question['description'] != null) {
                  processedQuestion['description'] = question['description'];
                }
              }

              allQuestions.add(processedQuestion);
            }
          }
        });

        setState(() {
          questions = allQuestions;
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
        errorMessage =
            e.toString();
        isLoading = false;
      });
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
      Map<String, dynamic> submissionData = {};

      for (int i = 0; i < questions.length; i++) {
        if (selectedAnswers[i] != null) {
          final question = questions[i];
          final field = question['field'];

          if (question['type'] == 'single_choice') {
            final selectedOption = question['options'][selectedAnswers[i]!];
            submissionData[field] = selectedOption['value'];
          } else if (question['type'] == 'slider') {
            submissionData[field] = selectedAnswers[i];
          } else if (question['type'] == 'number_input') {
            submissionData[field] = selectedAnswers[i];
          } else if (question['type'] == 'multi_select') {
            // For multi-select, selectedAnswers[i] should be a List<String>
            submissionData[field] = selectedAnswers[i];
          } else if (question['type'] == 'multi_input') {
            // For multi-input, flatten the nested structure
            final multiInputData = selectedAnswers[i] as Map<String, dynamic>?;
            if (multiInputData != null) {
              // Add each field from the multi-input directly to submissionData
              multiInputData.forEach((key, value) {
                if (value != null && value > 0) {
                  submissionData[key] = value;
                }
              });
            }
          }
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

        // Navigate to carbon footprint result page
        final carbonData = responseData['carbonData'];
        final totalFootprint = carbonData['totalCarbonFootprint'];
        

        if (mounted) {
          context.go('/carbon-footprint-result/${totalFootprint.toDouble()}');
        }
      } else {
        final errorData = json.decode(response.body);
        print(errorData);
        print('🔥🔥🔥🔥🔥🔥🔥');
        _showError(errorData ?? 'Failed to submit survey');
      }
    } catch (e) {
      _showError(e.toString());
      // _showError('Network error. Please check your connection.');
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  void _selectAnswer(dynamic value) {
    setState(() {
      selectedAnswers[currentQuestionIndex] = value;
      
      // Update slider total when a slider answer changes

      // Clear answers for questions that become invalid
      String changedField = questions[currentQuestionIndex]['field'];
      for (int i = currentQuestionIndex + 1; i < questions.length; i++) {
        final question = questions[i];
        if (question['condition'] != null &&
            question['condition']['field'] == changedField &&
            !_shouldShowQuestion(i)) {
          selectedAnswers[i] = null;
        }
      }
    });
  }

  // Add method to calculate slider total

  void _selectMultiAnswer(String value) {
    setState(() {
      List<String> currentSelection = List<String>.from(
        selectedAnswers[currentQuestionIndex] ?? [],
      );

      if (currentSelection.contains(value)) {
        currentSelection.remove(value);
      } else {
        currentSelection.add(value);
      }

      selectedAnswers[currentQuestionIndex] = currentSelection;
    });
  }

  void _nextQuestion() {
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;

        // Skip questions that shouldn't be shown
        while (currentQuestionIndex < questions.length - 1 &&
            !_shouldShowQuestion(currentQuestionIndex)) {
          selectedAnswers[currentQuestionIndex] = null;
          currentQuestionIndex++;
        }
      });

      _pageController.animateToPage(
        currentQuestionIndex,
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

  Future<String?> _getAccessToken() async {
    return await TokenManager.getAccessToken();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }



  bool _shouldShowQuestion(int questionIndex) {
    final question = questions[questionIndex];

    if (question['condition'] == null) return true;

    final condition = question['condition'];
    final conditionField = condition['field'];
    final conditionValues = List<String>.from(condition['values']);

    // Find the question with the matching field
    for (int i = 0; i < questions.length; i++) {
      if (questions[i]['field'] == conditionField) {
        final answer = selectedAnswers[i];
        if (answer != null) {
          String answerValue;
          if (questions[i]['type'] == 'single_choice') {
            answerValue = questions[i]['options'][answer]['value'].toString();
          } else {
            answerValue = answer.toString();
          }
          return conditionValues.contains(answerValue);
        }
        break;
      }
    }

    return false;
  }


  Widget _buildAnimatedMultiInputQuestion(Map<String, dynamic> question, int questionIndex) {
    // Initialize answer map if not present
    if (selectedAnswers[questionIndex] == null) {
      selectedAnswers[questionIndex] = {};
    }
    Map<String, dynamic> answerMap = Map<String, dynamic>.from(selectedAnswers[questionIndex] ?? {});

    // Get categories and classes with null safety
    final categories = question['categories'] as List<dynamic>? ?? [];
    final classes = question['classes'] as List<dynamic>? ?? [];

    // Store controllers to prevent disposal issues
    Map<String, TextEditingController> controllers = {};

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 40),
          Text(
            question['question'],
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ).animate().slideY(
            begin: 3.0,
            end: 0.0,
            duration: 250.ms,
          ),
          if (question['description'] != null) ...[
            SizedBox(height: 16),
            Text(
              question['description'],
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
          ],
          SizedBox(height: 24),
          ...List.generate(
            categories.length,
            (catIdx) {
              final category = categories[catIdx];
              return _DelayedAnimationWidget(
                delay: Duration(milliseconds: 150 + (catIdx * 100)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                        color: context.selectedOptionRingPageGraphColor.withAlpha(26),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        category['name'] ?? 'Category ${catIdx + 1}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    ...List.generate(
                      classes.length,
                      (classIdx) {
                        final flightClass = classes[classIdx];
                        final fieldKey = '${category['field']}_${flightClass.toString().replaceAll(' ', '_')}';
                        
                        // Create or get existing controller
                        if (!controllers.containsKey(fieldKey)) {
                          controllers[fieldKey] = TextEditingController(
                            text: answerMap[fieldKey]?.toString() ?? '',
                          );
                        }
                        final controller = controllers[fieldKey]!;
                        
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Container(
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              border: Border.all(
                                color: (answerMap[fieldKey] != null && answerMap[fieldKey] > 0) 
                                    ? context.selectedOptionRingPageGraphColor
                                    : context.unselectedOptionRingPageGraphColor,
                                width: (answerMap[fieldKey] != null && answerMap[fieldKey] > 0) ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    flightClass.toString(),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                SizedBox(
                                  width: 80,
                                  child: TextField(
                                    controller: controller,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    textInputAction: TextInputAction.next,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: '0',
                                      hintStyle: TextStyle(
                                        color: context.signUpTextHeader.withAlpha(128),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(6),
                                        borderSide: BorderSide(
                                          color: Colors.white.withOpacity(0.5),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(6),
                                        borderSide: BorderSide(
                                          color: Color(0xFF4CAF50),
                                          width: 2,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(6),
                                        borderSide: BorderSide(
                                          color: context.unselectedOptionRingPageGraphColor.withAlpha(128),
                                        ),
                                      ),
                                      contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                      filled: true,
                                      fillColor: context.dashboardBackground,
                                    ),
                                    onChanged: (value) {
                                      int? numValue = int.tryParse(value);
                                      answerMap[fieldKey] = numValue ?? 0;
                                      selectedAnswers[questionIndex] = Map<String, dynamic>.from(answerMap);
                                      // Trigger a rebuild to update border colors
                                      setState(() {});
                                    },
                                    onSubmitted: (value) {
                                      // Move focus to next field or unfocus if this is the last field
                                      FocusScope.of(context).nextFocus();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              );
            },
          ),
          // Add some bottom padding for better scrolling experience
          SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildQuestionWidget(int questionIndex) {
    // Safety check for questions bounds
    if (questions.isEmpty || questionIndex >= questions.length || questionIndex < 0) {
      return Container(
        child: Center(
          child: Text(
            'Question not available',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ),
      );
    }

    final question = questions[questionIndex];
    final questionType = question['type'];

    switch (questionType) {
      case 'single_choice':
        return _buildAnimatedSingleChoiceQuestion(question, questionIndex);
      case 'slider':
        return _buildAnimatedSliderQuestion(question, questionIndex);
      case 'number_input':
        return _buildAnimatedNumberInputQuestion(question, questionIndex);
      case 'multi_select':
        return _buildAnimatedMultiSelectQuestion(question, questionIndex);
      case 'multi_input':
        return _buildAnimatedMultiInputQuestion(question, questionIndex);
      default:
        return _buildAnimatedSingleChoiceQuestion(question, questionIndex);
    }
  }

  Widget _buildAnimatedSingleChoiceQuestion(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 40),
        // Question text - animates from bottom to top first
        Text(
          question['question'],
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ).animate().slideY(
          begin: 3.0, // Start from bottom
          end: 0.0, // Move to original position
          duration: 250.ms, // Reduced from 900ms
        ),
        SizedBox(height: 40),
        // Options - animate from right after question animation
        Expanded(
          child: ListView.builder(
            itemCount: question['options'].length,
            itemBuilder: (context, optionIndex) {
              bool isSelected = selectedAnswers[questionIndex] == optionIndex;
              final option = question['options'][optionIndex];

              return _DelayedAnimationWidget(
                delay: Duration(
                  milliseconds: 200 + (optionIndex * 25),
                ), // Tighter staggered delays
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
                          color: Colors.white.withOpacity(0.5),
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
                                color:
                                    isSelected
                                        ? context
                                            .selectedOptionRingPageGraphColor
                                        : context
                                            .unselectedOptionRingPageGraphColor,
                                width: 2,
                              ),
                            ),
                            child:
                                isSelected
                                    ? Icon(
                                      Icons.circle,
                                      color:
                                          context
                                              .selectedOptionRingPageGraphColor,
                                      size: 12,
                                    )
                                    : null,
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              option['label'],
                              style: TextStyle(
                                color: Colors.white,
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
        ).animate().slideX(
          begin: 1.0, // Start from right
          end: 0.0, // Move to original position
          duration: 250.ms, // Reduced from 500ms
          delay: 150.ms, // Reduced from 600ms to start sooner
        ),
      ],
    );
  }

  Widget _buildAnimatedNumberInputQuestion(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    TextEditingController controller = TextEditingController();

    if (selectedAnswers[questionIndex] != null) {
      controller.text = selectedAnswers[questionIndex].toString();
    }

    return GestureDetector(
      onTap: () {
        // This will unfocus any currently focused widget
        FocusScope.of(context).unfocus();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 40),
          // Question text - animates from bottom to top first
          Text(
            question['question'],
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ).animate().slideY(
            begin: 3.0, // Start from bottom
            end: 0.0, // Move to original position
            duration: 250.ms,
          ),
          SizedBox(height: 40),
          // Input field - animates from right after question animation
          GestureDetector(
            onTap: () {
              // Prevent the outer GestureDetector from unfocusing when tapping the input
            },
            child: Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border.all(
                  color: Colors.white.withOpacity(0.5),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                style: TextStyle(color: Colors.black, fontSize: 18),
                decoration: InputDecoration(
                  hintText: question['placeholder'] ?? 'Enter number',
                  hintStyle: TextStyle(color: Colors.grey[600]),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  // Store the value without calling setState immediately
                  // This prevents the TextField from losing focus during typing
                  if (value.isNotEmpty) {
                    final numValue = int.tryParse(value);
                    if (numValue != null) {
                      selectedAnswers[questionIndex] = numValue;
                    }
                  } else {
                    selectedAnswers[questionIndex] = null;
                  }
                },
                onSubmitted: (value) {
                  // This will be called when user presses "Done" on keyboard
                  final trimmedValue = value.trim();
                  setState(() {
                    if (trimmedValue.isNotEmpty) {
                      final numValue = int.tryParse(trimmedValue);
                      if (numValue != null) {
                        selectedAnswers[questionIndex] = numValue;
                      }
                    } else {
                      selectedAnswers[questionIndex] = null;
                    }
                  });
                  // TextField will automatically lose focus after onSubmitted
                  FocusScope.of(context).unfocus();
                },
                onEditingComplete: () {
                  // Also update state when editing is complete (e.g., focus lost)
                  setState(() {
                    final value = controller.text.trim();
                    if (value.isNotEmpty) {
                      final numValue = int.tryParse(value);
                      if (numValue != null) {
                        selectedAnswers[questionIndex] = numValue;
                      }
                    } else {
                      selectedAnswers[questionIndex] = null;
                    }
                  });
                },
              ),
            ),
          ).animate().slideX(
            begin: 1.0,
            end: 0.0,
            duration: 250.ms,
            delay: 150.ms,
          ),
          Spacer(),
        ],
      ),
    );
  }

  Widget _buildAnimatedMultiSelectQuestion(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    List<String> currentSelection = List<String>.from(
      selectedAnswers[questionIndex] ?? [],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 40),
        // Question section - animates from bottom to top first
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question['question'],
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            SizedBox(height: 20),
            Text(
              'Select all that apply',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
          ],
        ).animate().slideY(
          begin: 3.0, // Start from bottom
          end: 0.0, // Move to original position
          duration: 250.ms, // Reduced from 900ms
        ),
        SizedBox(height: 40),
        // Options - animate from right after question animation
        Expanded(
          child: ListView.builder(
            itemCount: question['options'].length,
            itemBuilder: (context, optionIndex) {
              final option = question['options'][optionIndex];
              bool isSelected = currentSelection.contains(option['value']);

              return _DelayedAnimationWidget(
                delay: Duration(
                  milliseconds: 200 + (optionIndex * 25),
                ), // Tighter staggered delays
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: GestureDetector(
                    onTap: () => _selectMultiAnswer(option['value']),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        border: Border.all(
                          color:
                              isSelected
                                  ? context.selectedOptionRingPageGraphColor
                                  : context.unselectedOptionRingPageGraphColor,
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
                              shape: BoxShape.rectangle,
                              borderRadius: BorderRadius.circular(4),
                              color:
                                  isSelected
                                      ? context.selectedOptionRingPageGraphColor
                                      : Colors.transparent,
                              border: Border.all(
                                color:
                                    isSelected
                                        ? context
                                            .selectedOptionRingPageGraphColor
                                        : context
                                            .unselectedOptionRingPageGraphColor,
                                width: 2,
                              ),
                            ),
                            child:
                                isSelected
                                    ? Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    )
                                    : null,
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              option['label'],
                              style: TextStyle(
                                color: Colors.white,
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
        ).animate().slideX(
          begin: 1.0, // Start from right
          end: 0.0, // Move to original position
          duration: 250.ms, // Reduced from 500ms
          delay: 150.ms, // Reduced from 600ms to start sooner
        ),
      ],
    );
  }

  Widget _buildAnimatedSliderQuestion(
    Map<String, dynamic> question,
    int questionIndex,
  ) {
    double currentValue =
        (selectedAnswers[questionIndex] ?? question['min']).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 40),
        // Question section - animates from bottom to top first
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question['question'],
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            if (question['description'] != null) ...[
              SizedBox(height: 16),
              Text(
                question['description'],
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 16,
                ),
              ),
            ],
          ],
        ).animate().slideY(
          begin: 3.0, // Start from bottom
          end: 0.0, // Move to original position
          duration: 250.ms, // Reduced from 900ms
        ),
        SizedBox(height: 40),
        // Slider section - animates from right after question animation
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(
              color: Colors.white.withOpacity(0.5),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                '${currentValue.toInt()}${question['unit'] ?? ''}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 20),
              Slider(
                value: currentValue,
                min: question['min'].toDouble(),
                max: question['max'].toDouble(),
                divisions:
                    ((question['max'] - question['min']) / question['step'])
                        .round(),
                activeColor: AppColors.startButtonChallengesPage,
                inactiveColor: context.unselectedOptionRingPageGraphColor,
                onChanged: (value) {
                  setState(() {
                    selectedAnswers[questionIndex] = value.round();
                  });
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${question['min']}${question['unit'] ?? ''}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '${question['max']}${question['unit'] ?? ''}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ).animate().slideX(
          begin: 1.0, // Start from right
          end: 0.0, // Move to original position
          duration: 250.ms, // Reduced from 500ms
          delay: 150.ms, // Reduced from 600ms to start sooner
        ),
      ],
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
                    color: Colors.white,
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
                hasExistingProgress
                    ? 'Resuming your survey...'
                    : 'Loading questions...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (progressData != null) ...[
                SizedBox(height: 8),
                Text(
                  'Progress: ${progressData!['completedQuestions']}/${progressData!['totalQuestions']} questions',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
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

  bool _isCurrentQuestionAnswered() {
    // Check if questions list is empty or currentQuestionIndex is out of bounds
    if (questions.isEmpty || currentQuestionIndex >= questions.length || currentQuestionIndex < 0) {
      return false;
    }

    final answer = selectedAnswers[currentQuestionIndex];
    final question = questions[currentQuestionIndex];

    if (answer == null) return false;

    // For multi-select questions, check if at least one option is selected
    if (question['type'] == 'multi_select') {
      return (answer as List).isNotEmpty;
    }

    // For multi-input questions, check if at least one field has a value > 0
    if (question['type'] == 'multi_input') {
      if (answer is Map) {
        return answer.values.any((value) => value != null && value > 0);
      }
      return false;
    }

    return true;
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
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Video background
          if (_videoController != null && 
              _videoController!.value.isInitialized && 
              !_videoController!.value.hasError)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController!.value.size.width,
                  height: _videoController!.value.size.height,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            ),
          // Black translucent overlay
          Container(
            color: Colors.black.withOpacity(0.5),
          ),
          // Content overlay
          SafeArea(
            child: Column(
          children: [
            // Header with back button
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
                              color: Colors.white.withOpacity(0.7),
                              size: 15,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Back',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                      : SizedBox(width: 48),

                  // Question counter
                  Text(
                    questions.isEmpty ? '0/0' : '${currentQuestionIndex + 1}/${questions.length}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  SizedBox(width: 48), // Balance the layout
                ],
              ),
            ),

            // Progress bar
            LinearProgressIndicator(
              value: questions.isEmpty ? 0.0 : (currentQuestionIndex + 1) / questions.length,
              backgroundColor: context.unselectedOptionRingPageGraphColor
                  .withAlpha(77),
              valueColor: AlwaysStoppedAnimation<Color>(
                AppColors.startButtonChallengesPage,
              ),
            ),

            // Question content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: NeverScrollableScrollPhysics(),
                itemCount: questions.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: _buildQuestionWidget(index),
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
                  onPressed:
                      _isCurrentQuestionAnswered() && !isSubmitting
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
                  child:
                      isSubmitting
                          ? CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          )
                          : Text(
                            questions.isEmpty 
                                ? 'Loading...'
                                : (currentQuestionIndex == questions.length - 1
                                    ? 'Finish'
                                    : 'Next'),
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
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    _videoController?.dispose();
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
          color: Colors.white,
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
        backgroundColor: Colors.white.withOpacity(0.3),
        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
        minHeight: 4,
      ),
    );
  }
}
