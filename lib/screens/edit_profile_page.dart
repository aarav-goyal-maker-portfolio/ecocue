// ignore_for_file: avoid_print
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
import '../services/api_service.dart';
import '../services/token_manager.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/core/theme/app_theme.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  bool isLoading = true;
  bool isSaving = false;

  // Controllers for form fields
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _countryController = TextEditingController();
  final _waterIntakeController = TextEditingController();
  final _stepGoalController = TextEditingController();

  // Dropdown values
  String? selectedActivityLevel;
  String? selectedDietType;
  String? selectedTransportMode;
  String? selectedWasteManagement;
  String? selectedEcoGoal;
  String? selectedGender;
  String? selectedBloodGroup;

  // Dropdown options
  final List<String> activityLevels = ['Low', 'Moderate', 'High', 'Very High'];
  final List<String> dietTypes = [
    'Vegetarian',
    'Vegan',
    'Omnivore',
    'Pescatarian',
    'Keto',
    'Mediterranean',
  ];
  final List<String> transportModes = [
    'Walking',
    'Cycling',
    'Public Transport',
    'Car',
    'Mixed',
  ];
  final List<String> wasteManagements = [
    'Recycle',
    'Compost',
    'Both',
    'Neither',
  ];
  final List<String> ecoGoals = [
    'Reduce Plastic',
    'Eat Local',
    'Save Energy',
    'All Above',
  ];
  final List<String> genders = ['Male', 'Female', 'Other'];
  final List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  Map<String, dynamic>? userProfile;
  int? userAge;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _waterIntakeController.dispose();
    _stepGoalController.dispose();
    super.dispose();
  }

  File? _selectedImage;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
      });
    }
  }

  Future<void> _uploadProfilePicture() async {
    if (_selectedImage == null) {
      _showErrorSnackBar('No image selected.');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      // Use getValidAccessToken for automatic token refresh
      final token = await TokenManager.getValidAccessToken();
      if (token == null) {
        _showErrorSnackBar('Authentication failed. Please login again.');
        setState(() {
          isSaving = false;
        });
        return;
      }

      final uri = Uri.parse(
        'https://bckn.bytespheredigital.com/api/user/profile-picture',
      );
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token';

      request.files.add(
        await http.MultipartFile.fromPath(
          'profilePicture',
          _selectedImage!.path,
        ),
      );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        // Parse the response to get the profile picture URL
        final responseData = json.decode(responseBody);
        final profilePictureUrl = responseData['profilePictureUrl'];

        _showSuccessSnackBar('Profile picture uploaded successfully');

        // Update cached user data with new profile picture URL
        final currentUserData = await TokenManager.getUserData();
        if (currentUserData != null) {
          currentUserData['profilePictureUrl'] = profilePictureUrl;
          await TokenManager.saveTokens(
            accessToken: token,
            refreshToken: await TokenManager.getRefreshToken() ?? '',
            userData: currentUserData,
          );
        }

        // Optionally reload profile info or update UI
        setState(() {
          userProfile?['profilePictureUrl'] = profilePictureUrl;
        });
      } else {
        // Handle different error status codes
        final errorMessage =
            response.statusCode == 400
                ? 'Invalid image file'
                : response.statusCode == 401
                ? 'Authentication failed'
                : response.statusCode == 413
                ? 'Image file too large'
                : response.statusCode == 500
                ? 'Server error occurred'
                : 'Failed to upload image (${response.statusCode})';

        _showErrorSnackBar(errorMessage);
        print('Upload error response: $responseBody');
      }
    } catch (e) {
      print('Error uploading image: $e');
      _showErrorSnackBar(
        'Network connection failed. Please check your internet.',
      );
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  } //to update

  Future<void> _loadUserProfile() async {
    try {
      final cachedUserData = await TokenManager.getUserData();
      if (cachedUserData != null) {
        _populateFields(cachedUserData);
      }

      final freshProfile = await ApiService.getUserProfile();
      if (freshProfile != null) {
        _populateFields(freshProfile);
      }
    } catch (e) {
      print('Error loading profile: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _populateFields(Map<String, dynamic> profile) {
    setState(() {
      userProfile = profile;
      _nameController.text = profile['name'] ?? '';
      _emailController.text = profile['email'] ?? '';
      _cityController.text = profile['city'] ?? '';
      _countryController.text = profile['country'] ?? '';
      _waterIntakeController.text =
          profile['waterIntakeGoal']?.toString() ?? '';
      _stepGoalController.text = profile['stepGoal']?.toString() ?? '';

      userAge = profile['age'];
      selectedGender = profile['gender'];
      selectedBloodGroup = profile['bloodGroup'];
      selectedActivityLevel = profile['activityLevel'];
      selectedDietType = profile['dietType'];
      selectedTransportMode = profile['transportMode'];
      selectedWasteManagement = profile['wasteManagement'];
      selectedEcoGoal = profile['ecoGoal'];

      // Handle profile picture URL - clear selected image if we have a server URL
      final profilePictureUrl = profile['profilePictureUrl'] as String?;
      if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
        // Clear any locally selected image since we have a server image
        _selectedImage = null;
        print('Profile picture URL loaded: $profilePictureUrl');
      }
    });
  } // to update

  Widget _buildFallbackAvatar() {
    return Image.asset(
      'assets/images/user_avatar.png',
      fit: BoxFit.cover,
      width: 100,
      height: 100,
      errorBuilder: (context, error, stackTrace) {
        return Center(
          child: Text(
            (_nameController.text.isNotEmpty ? _nameController.text[0] : 'U')
                .toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
              fontFamily: 'Lexend',
            ),
          ),
        );
      },
    );
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final token = await TokenManager.getAccessToken();
      if (token == null) {
        _showErrorSnackBar('Authentication token not found');
        setState(() {
          isSaving = false;
        });
        return;
      }

      // Validate age
      if (userAge == null || userAge! < 1 || userAge! > 120) {
        _showErrorSnackBar('Please enter a valid age (1-120)');
        setState(() {
          isSaving = false;
        });
        return;
      }

      final updateData = {
        'name': _nameController.text.trim(),
        'age': userAge!,
        'gender': selectedGender ?? 'Male',
        'bloodGroup': selectedBloodGroup ?? 'O+',
      };

      final response = await http.put(
        Uri.parse('https://bckn.bytespheredigital.com/api/user/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(updateData),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        // Update cached user data
        await TokenManager.saveTokens(
          accessToken: token,
          refreshToken: await TokenManager.getRefreshToken() ?? '',
          userData: responseData['data'],
        );

        _showSuccessSnackBar('Profile updated successfully');

        // Navigate back to settings using go_router
        await Future.delayed(Duration(milliseconds: 200));
        if (!mounted) return;
        context.pop(true);
      } else {
        final errorMessage =
            response.statusCode == 400
                ? 'Invalid profile data'
                : response.statusCode == 401
                ? 'Authentication failed'
                : response.statusCode == 500
                ? 'Server error occurred'
                : 'Failed to update profile (${response.statusCode})';
        _showErrorSnackBar(errorMessage);
      }
    } catch (e) {
      print('Error updating profile: $e');
      _showErrorSnackBar(
        'Network connection failed. Please check your internet.',
      );
    } finally {
      setState(() {
        isSaving = false;
      });
      
    }
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(fontFamily: 'Lexend')),
          backgroundColor: context.successGreen,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(fontFamily: 'Lexend')),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: context.dashboardBackground,
        appBar: AppBar(
          backgroundColor: context.dashboardBackground,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: CircularProgressIndicator(
            color: context.registerAndGoogleButtonColor,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.dashboardBackground,
      appBar: AppBar(
        backgroundColor: context.dashboardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width * 0.045,
          vertical: MediaQuery.of(context).size.height * 0.015,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Picture and Basic Info
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: context.profileAvatarBackground,
                          shape: BoxShape.circle,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(50),
                              child:
                                  _selectedImage != null
                                      ? Image.file(
                                        _selectedImage!,
                                        fit: BoxFit.cover,
                                        width: 100,
                                        height: 100,
                                      )
                                      : (userProfile?['profilePictureUrl'] !=
                                              null &&
                                          userProfile!['profilePictureUrl']
                                              .toString()
                                              .isNotEmpty)
                                      ? Image.network(
                                        userProfile!['profilePictureUrl'],
                                        fit: BoxFit.cover,
                                        width: 100,
                                        height: 100,
                                        loadingBuilder: (
                                          context,
                                          child,
                                          loadingProgress,
                                        ) {
                                          if (loadingProgress == null)
                                            return child;
                                          return Center(
                                            child: CircularProgressIndicator(
                                              value:
                                                  loadingProgress
                                                              .expectedTotalBytes !=
                                                          null
                                                      ? loadingProgress
                                                              .cumulativeBytesLoaded /
                                                          loadingProgress
                                                              .expectedTotalBytes!
                                                      : null,
                                            ),
                                          );
                                        },
                                        errorBuilder: (
                                          context,
                                          error,
                                          stackTrace,
                                        ) {
                                          print(
                                            'Error loading profile picture: $error',
                                          );
                                          return _buildFallbackAvatar();
                                        },
                                      )
                                      : _buildFallbackAvatar(),
                            ),
                            // Black overlay
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.black.withAlpha(127),
                                shape: BoxShape.circle,
                              ),
                            ),
                            // Camera icon
                            Icon(
                              Icons.camera_alt,
                              size: 36,
                              color: Colors.white.withAlpha(127),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_selectedImage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12.0),
                        child: ElevatedButton(
                          onPressed: isSaving ? null : _uploadProfilePicture,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                context.registerAndGoogleButtonColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 10,
                            ),
                          ),
                          child:
                              isSaving
                                  ? SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : Text(
                                    'Upload Profile Picture',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Lexend',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                        ),
                      ),
                    SizedBox(height: 16),
                    Text(
                      _nameController.text.isNotEmpty
                          ? _nameController.text
                          : 'user name',
                      style: TextStyle(
                        color: context.signUpTextHeader,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Lexend',
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _emailController.text.isNotEmpty
                          ? _emailController.text
                          : 'user@mail.com',
                      style: TextStyle(
                        color: context.signUpTextHeader,
                        fontSize: 14,
                        fontFamily: 'Lexend',
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              // Full Name
              _buildSectionLabel('Full Name'),
              SizedBox(height: 8),
              _buildTextField(_nameController),
              SizedBox(height: 24),

              // Age Field
              _buildSectionLabel('Age'),
              SizedBox(height: 8),
              _buildTextField(
                TextEditingController(text: userAge?.toString() ?? ''),
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  setState(() {
                    userAge = int.tryParse(value);
                  });
                },
              ),
              SizedBox(height: 24),

              // Gender
              _buildSectionLabel('Gender'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedGender,
                items: genders,
                onChanged: (value) => setState(() => selectedGender = value),
              ),
              SizedBox(height: 24),

              // Blood Group
              _buildSectionLabel('Blood Group'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedBloodGroup,
                items: bloodGroups,
                onChanged:
                    (value) => setState(() => selectedBloodGroup = value),
              ),
              SizedBox(height: 24),

              // Email Address
              _buildSectionLabel('Email Address'),
              SizedBox(height: 8),
              _buildTextField(_emailController, enabled: false),
              SizedBox(height: 24),

              // City and Country
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel('City'),
                        SizedBox(height: 8),
                        _buildTextField(_cityController),
                      ],
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel('Country'),
                        SizedBox(height: 8),
                        _buildTextField(_countryController),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 32),

              // Health & Lifestyle Section
              Text(
                'Health & Lifestyle',
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Lexend',
                ),
              ),
              SizedBox(height: 20),

              // Activity Level
              _buildSectionLabel('Activity Level'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedActivityLevel,
                items: activityLevels,
                onChanged:
                    (value) => setState(() => selectedActivityLevel = value),
              ),
              SizedBox(height: 24),

              // Diet Type
              _buildSectionLabel('Diet Type'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedDietType,
                items: dietTypes,
                onChanged: (value) => setState(() => selectedDietType = value),
              ),
              SizedBox(height: 24),

              // Water Intake Goal
              _buildSectionLabel('Water Intake Goal (L/day)'),
              SizedBox(height: 8),
              _buildTextField(
                _waterIntakeController,
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 24),

              // Step Goal
              _buildSectionLabel('Step Goal (steps/day)'),
              SizedBox(height: 8),
              _buildTextField(
                _stepGoalController,
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 32),

              // Eco Preferences Section
              Text(
                'Eco Preferences',
                style: TextStyle(
                  color: context.signUpTextHeader,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Lexend',
                ),
              ),
              SizedBox(height: 20),

              // Preferred Transport Mode
              _buildSectionLabel('Preferred Transport Mode'),
              _buildSubtitle('Walking, Cycling, Public Transport'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedTransportMode,
                items: transportModes,
                onChanged:
                    (value) => setState(() => selectedTransportMode = value),
              ),
              SizedBox(height: 24),

              // Waste Management Practice
              _buildSectionLabel('Waste Management Practice'),
              _buildSubtitle('Recycle, Compost'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedWasteManagement,
                items: wasteManagements,
                onChanged:
                    (value) => setState(() => selectedWasteManagement = value),
              ),
              SizedBox(height: 24),

              // Eco Goal
              _buildSectionLabel('Eco Goal'),
              _buildSubtitle('Reduce Plastic, Eat Local, Save Energy'),
              SizedBox(height: 8),
              _buildDropdownField(
                value: selectedEcoGoal,
                items: ecoGoals,
                onChanged: (value) => setState(() => selectedEcoGoal = value),
              ),
              SizedBox(height: 40),

              // Save Changes Button
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _updateProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.registerAndGoogleButtonColor,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child:
                      isSaving
                          ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                          : Text(
                            'Save Changes',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Lexend',
                            ),
                          ),
                ),
              ),
              SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: context.signUpTextHeader,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        fontFamily: 'Lexend',
      ),
    );
  }

  Widget _buildSubtitle(String subtitle) {
    return Padding(
      padding: EdgeInsets.only(top: 4),
      child: Text(
        subtitle,
        style: TextStyle(
          color: context.profileSubtitleText,
          fontSize: 12,
          fontFamily: 'Lexend',
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller, {
    bool enabled = true,
    TextInputType? keyboardType,
    Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(color: Colors.black, fontFamily: 'Lexend', fontSize: 14),
      decoration: InputDecoration(
        filled: true,
        fillColor: context.fieldFillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: (value) {
        if (controller == _nameController) {
          if (value == null || value.trim().isEmpty) {
            return 'Full name is required';
          }
          if (value.trim().length < 2) {
            return 'Name must be at least 2 characters';
          }
          if (value.trim().length > 50) {
            return 'Name cannot exceed 50 characters';
          }
        }

        // Age validation
        if (keyboardType == TextInputType.number &&
            controller.text.isNotEmpty) {
          final age = int.tryParse(value ?? '');
          if (age == null) {
            return 'Please enter a valid number';
          }
          if (age < 1 || age > 120) {
            return 'Age must be between 1 and 120';
          }
        }

        return null;
      },
    );
  }

  Widget _buildDropdownField({
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      style: TextStyle(color: Colors.black, fontFamily: 'Lexend', fontSize: 14),
      decoration: InputDecoration(
        filled: true,
        fillColor: context.fieldFillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      dropdownColor: context.fieldFillColor,
      items:
          items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: TextStyle(
                  color: Colors.black,
                  fontFamily: 'Lexend',
                  fontSize: 14,
                ),
              ),
            );
          }).toList(),
      onChanged: onChanged,
      icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[700]),
      validator: (value) {
        // Only validate required API fields
        if (items == genders && (value == null || value.isEmpty)) {
          return 'Please select your gender';
        }
        if (items == bloodGroups && (value == null || value.isEmpty)) {
          return 'Please select your blood group';
        }
        return null;
      },
    );
  }
}
