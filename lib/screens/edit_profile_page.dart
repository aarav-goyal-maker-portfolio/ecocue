// ignore_for_file: avoid_print

import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as path;
import '../services/api_service.dart';
import '../services/token_manager.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:http_parser/http_parser.dart';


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

  // Dropdown values
  String? selectedGender;
  String? selectedCountry;

  // Dropdown options
  final List<String> genders = ['Male', 'Female', 'Other'];
  final List<String> countries = [
    'India',
    'United States',
    'United Kingdom',
    'United Arab Emirates',
    'Canada',
    'Australia',
    'Germany',
    'France',
    'Netherlands',
    'Singapore',
  ];

  Map<String, dynamic>? userProfile;
  int? userAge;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      imageCache.clear();
      imageCache.clearLiveImages();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  File? _selectedImage;
  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024, // Limit image size
        maxHeight: 1024,
        imageQuality: 85, // Compress image
      );

      if (picked != null) {
        final imageFile = File(picked.path);

        // Verify the file exists
        if (await imageFile.exists()) {
          setState(() {
            _selectedImage = imageFile;
          });
          print('Image selected: ${picked.path}');
          // Automatically upload the image after selection
          _uploadProfilePicture();
        } else {
          _showErrorSnackBar('Selected image file is not accessible.');
        }
      } else {
        print('No image selected by user');
      }
    } catch (e) {
      print('Error picking image: $e');
      _showErrorSnackBar('Failed to select image. Please try again.');
    }
  }



Future<void> _uploadProfilePicture() async {
  print('=== Starting profile picture upload ===');

  if (_selectedImage == null) {
    print('ERROR: No image selected');
    _showErrorSnackBar('No image selected.');
    return;
  }

  print('Selected image path: ${_selectedImage!.path}');

  if (!await _selectedImage!.exists()) {
    print('ERROR: Selected image file does not exist');
    _showErrorSnackBar('Selected image file not found.');
    setState(() {
      _selectedImage = null;
    });
    return;
  }

  // Check file size
  final fileSize = await _selectedImage!.length();
  print(
    'File size: ${fileSize} bytes (${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB)',
  );

  setState(() {
    isSaving = true;
  });

  try {
    final token = await TokenManager.getValidAccessToken();
    if (token == null) {
      print('ERROR: No valid access token');
      _showErrorSnackBar('Authentication failed. Please login again.');
      setState(() {
        isSaving = false;
      });
      return;
    }

    print('Token obtained: ${token.substring(0, 20)}...');

    final uri = Uri.parse(
      'https://bckn.bytespheredigital.com/api/user/profile-picture',
    );
    print('Request URL: $uri');

    final request = http.MultipartRequest('POST', uri);

    // Add headers
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    print('Request headers: ${request.headers}');

    // Create multipart file with proper filename
    try {
      
      // Force PNG content type as required by API
      final contentType = 'image/png';
      
      print('Using content type: $contentType');
      
      final multipartFile = await http.MultipartFile.fromPath(
        'profilePicture', // Field name as expected by API
        _selectedImage!.path,
        filename: path.basename(_selectedImage!.path), // Use actual filename with extension
        contentType: MediaType.parse(contentType), // Force PNG content type
      );
      request.files.add(multipartFile);
    } catch (e) {
      _showErrorSnackBar('Failed to prepare image for upload.');
      setState(() {
        isSaving = false;
      });
      return;
    }

    print('Sending request...');
    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    print('Response status code: ${response.statusCode}');
    print('Response headers: ${response.headers}');
    print('Response body: $responseBody');

    if (response.statusCode == 200) {
      try {
        final responseData = json.decode(responseBody);
        print('Parsed response data: $responseData');

        // Debug the response structure
        print('Full response keys: ${responseData.keys.toList()}');
        print('profilePictureUrl value: ${responseData['profilePictureUrl']}');
        
        final profilePictureUrl = responseData['profilePictureUrl'];

        if (profilePictureUrl != null) {
          _showSuccessSnackBar('Profile picture uploaded successfully');

          // Generate cache-busted URL
          final bustedUrl =
              '$profilePictureUrl?t=${DateTime.now().millisecondsSinceEpoch}';

          // Update cached user data with the clean URL
          final currentUserData = await TokenManager.getUserData();
          if (currentUserData != null) {
            currentUserData['profilePictureUrl'] = profilePictureUrl;
            final refreshToken = await TokenManager.getRefreshToken();
            if (refreshToken != null) {
              await TokenManager.saveTokens(
                accessToken: token,
                refreshToken: refreshToken,
                userData: currentUserData,
              );
            }
          }

          setState(() {
            userProfile?['profilePictureUrl'] = bustedUrl;
            _selectedImage = null;
          });
        } else {
          print('ERROR: No profile picture URL in response');
          _showErrorSnackBar('Upload successful but no URL returned');
        }
      } catch (e) {
        print('ERROR parsing response: $e');
        _showErrorSnackBar(
          'Upload may have succeeded but response parsing failed',
        );
      }
    } else if (response.statusCode == 400) {
      
      try {
        final errorData = json.decode(responseBody);
        print('Parsed error details: $errorData');
        _showErrorSnackBar('Upload failed - image size too big');
      } catch (e) {
        print('Could not parse error response as JSON');
        _showErrorSnackBar('Invalid request - check image format');
      }
      print('=== END 400 DEBUG ===');
    } else if (response.statusCode == 401) {
      print('Unauthorized - token issue');
      _showErrorSnackBar('Authentication failed');
    } else if (response.statusCode == 413) {
      print('File too large');
      _showErrorSnackBar('Image file too large');
    } else if (response.statusCode == 422) {
      print('Unprocessable Entity - validation error');
      try {
        final errorData = json.decode(responseBody);
        print('Validation error details: $errorData');
        _showErrorSnackBar('Image validation failed');
      } catch (e) {
        _showErrorSnackBar('Image validation failed');
      }
    } else {
      print('Unexpected status code: ${response.statusCode}');
      _showErrorSnackBar('Upload failed');
    }
  } catch (e) {
    print('EXCEPTION during upload: $e');
    print('Exception type: ${e.runtimeType}');
    if (e is SocketException) {
      _showErrorSnackBar('Network connection failed');
    } else if (e is FormatException) {
      _showErrorSnackBar('Invalid server response format');
    } else {
      _showErrorSnackBar('Upload failed');
    }
  } finally {
    if (mounted) {
      setState(() {
        isSaving = false;
      });
    }
  }

  print('=== Upload attempt completed ===');
} 

  // Simplified method to show profile picture options (no remove option)
  void _showProfilePictureOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(Icons.photo_library),
                title: Text(
                  'Choose from Gallery',
                  style: TextStyle(fontFamily: 'Lexend'),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage();
                },
              ),
              ListTile(
                leading: Icon(Icons.cancel),
                title: Text('Cancel', style: TextStyle(fontFamily: 'Lexend')),
                onTap: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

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

      userAge = profile['age'];
      selectedGender = profile['gender'];

      // Set country from profile, default to first in list if not in countries list
      final profileCountry = profile['country'] as String?;
      if (profileCountry != null && countries.contains(profileCountry)) {
        selectedCountry = profileCountry;
      } else if (profileCountry != null && profileCountry.isNotEmpty) {
        // If country exists but not in list, keep it as is
        selectedCountry = profileCountry;
      }

      // Handle profile picture URL - only clear selected image if we have a server URL
      final profilePictureUrl = profile['profilePictureUrl'] as String?;
      if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
        print('Profile picture URL loaded: $profilePictureUrl');
      }
      // Don't automatically clear _selectedImage here to allow users to change pictures
    });
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      // First upload the profile picture if a new one is selected
      if (_selectedImage != null) {
        await _uploadProfilePicture();
      }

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
        'country': selectedCountry ?? '',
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
                debugPrint(errorMessage);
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
    final screenWidth = MediaQuery.of(context).size.width;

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
        centerTitle: true,
        title: Text(
          'Edit Profile',
          style: TextStyle(
            color: context.signUpTextHeader,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            fontFamily: 'Lexend',
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.signUpTextHeader),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Picture Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  // Larger profile picture
                  Stack(
                    children: [
                      GestureDetector(
                        onTap: _showProfilePictureOptions,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.registerAndGoogleButtonColor,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: context.registerAndGoogleButtonColor.withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipOval(child: _buildProfilePictureContentLarge()),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _showProfilePictureOptions,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: context.registerAndGoogleButtonColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: context.dashboardBackground, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(Icons.camera_alt, color: Colors.white, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Tap to change photo',
                    style: TextStyle(
                      color: context.signUpTextHeader.withOpacity(0.6),
                      fontSize: 14,
                      fontFamily: 'Lexend',
                    ),
                  ),
                  // Show uploading indicator
                  if (isSaving && _selectedImage != null)
                    Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.registerAndGoogleButtonColor,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Uploading...',
                            style: TextStyle(
                              color: context.registerAndGoogleButtonColor,
                              fontSize: 14,
                              fontFamily: 'Lexend',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Form Section
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth * 0.06,
                vertical: 24,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Personal Information Header
                    Text(
                      'Personal Information',
                      style: TextStyle(
                        color: context.signUpTextHeader,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Lexend',
                      ),
                    ),
                    SizedBox(height: 24),

                    // Full Name Field
                    _buildFormField(
                      label: 'Full Name',
                      icon: Icons.person_outline,
                      child: _buildTextField(
                        _nameController,
                        hintText: 'Enter your full name',
                      ),
                    ),
                    SizedBox(height: 20),

                    // Age and Gender in a Row
                    Row(
                      children: [
                        Expanded(
                          child: _buildFormField(
                            label: 'Age',
                            icon: Icons.cake_outlined,
                            child: _buildTextField(
                              TextEditingController(text: userAge?.toString() ?? ''),
                              keyboardType: TextInputType.number,
                              hintText: 'Age',
                              onChanged: (value) {
                                setState(() {
                                  userAge = int.tryParse(value);
                                });
                              },
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: _buildFormField(
                            label: 'Gender',
                            icon: Icons.wc_outlined,
                            child: _buildDropdownField(
                              value: selectedGender,
                              items: genders,
                              hintText: 'Select gender',
                              onChanged: (value) => setState(() => selectedGender = value),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),

                    // Country Field
                    _buildFormField(
                      label: 'Country',
                      icon: Icons.public_outlined,
                      child: _buildDropdownField(
                        value: selectedCountry,
                        items: countries,
                        hintText: 'Select country',
                        onChanged: (value) => setState(() => selectedCountry = value),
                      ),
                    ),
                    SizedBox(height: 40),

                    // Save Changes Button
                    Container(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : _updateProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.registerAndGoogleButtonColor,
                          disabledBackgroundColor: context.registerAndGoogleButtonColor.withOpacity(0.6),
                          elevation: 4,
                          shadowColor: context.registerAndGoogleButtonColor.withOpacity(0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: isSaving
                            ? SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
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
          ],
        ),
      ),
    );
  }

  Widget _buildProfilePictureContentLarge() {
    // Priority: Selected image > Server image > Fallback
    if (_selectedImage != null) {
      return Image.file(
        _selectedImage!,
        fit: BoxFit.cover,
        width: 120,
        height: 120,
      );
    }

    final profilePictureUrl = userProfile?['profilePictureUrl'] as String?;
    if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
      return Image.network(
        '$profilePictureUrl?v=${DateTime.now().millisecondsSinceEpoch}',
        fit: BoxFit.cover,
        width: 120,
        height: 120,
        key: ValueKey(profilePictureUrl),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: 120,
            height: 120,
            color: context.fieldFillColor,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
                color: context.registerAndGoogleButtonColor,
                strokeWidth: 2,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          print('Error loading profile picture: $error');
          return _buildFallbackAvatarLarge();
        },
      );
    }

    return _buildFallbackAvatarLarge();
  }

  Widget _buildFallbackAvatarLarge() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.registerAndGoogleButtonColor.withOpacity(0.7),
            context.registerAndGoogleButtonColor,
          ],
        ),
      ),
      child: Center(
        child: Text(
          (_nameController.text.isNotEmpty ? _nameController.text[0] : 'U')
              .toUpperCase(),
          style: TextStyle(
            color: Colors.white,
            fontSize: 48,
            fontWeight: FontWeight.bold,
            fontFamily: 'Lexend',
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: context.signUpTextHeader.withOpacity(0.7),
            ),
            SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: context.signUpTextHeader.withOpacity(0.7),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                fontFamily: 'Lexend',
              ),
            ),
          ],
        ),
        SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller, {
    bool enabled = true,
    TextInputType? keyboardType,
    String? hintText,
    Function(String)? onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final accentGreen = context.registerAndGoogleButtonColor;

    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(
        color: textColor,
        fontFamily: 'Lexend',
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: textColor.withAlpha(100),
          fontFamily: 'Lexend',
          fontSize: 15,
        ),
        filled: true,
        fillColor: isDark ? Colors.white.withAlpha(8) : Colors.black.withAlpha(5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(10),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: accentGreen,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
    String? hintText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final accentGreen = context.registerAndGoogleButtonColor;

    return DropdownButtonFormField<String>(
      value: value,
      style: TextStyle(
        color: textColor,
        fontFamily: 'Lexend',
        fontSize: 15,
      ),
      hint: hintText != null
          ? Text(
              hintText,
              style: TextStyle(
                color: textColor.withAlpha(100),
                fontFamily: 'Lexend',
                fontSize: 15,
              ),
            )
          : null,
      decoration: InputDecoration(
        filled: true,
        fillColor: isDark ? Colors.white.withAlpha(8) : Colors.black.withAlpha(5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? Colors.white.withAlpha(15) : Colors.black.withAlpha(10),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: accentGreen,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red, width: 1),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      dropdownColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: onChanged,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: textColor.withAlpha(150),
      ),
      validator: (value) {
        if (items == genders && (value == null || value.isEmpty)) {
          return 'Please select your gender';
        }
        return null;
      },
    );
  }
}
