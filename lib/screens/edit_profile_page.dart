// ignore_for_file: avoid_print

import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ecohealth/constants/AppColors.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      imageCache.clear();
      imageCache.clearLiveImages();
    });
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
    // Don't set Content-Type manually for multipart requests - http package handles it

    print('Request headers: ${request.headers}');

    // Create multipart file with proper filename
    try {
      // Debug the file before creating multipart
      print('File exists: ${await _selectedImage!.exists()}');
      print('File path: ${_selectedImage!.path}');
      print('File basename: ${path.basename(_selectedImage!.path)}');
      print('File extension: ${path.extension(_selectedImage!.path)}');
      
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
      print('Added file with field name: profilePicture');
      print('File name: ${multipartFile.filename}');
      print('Content type: ${multipartFile.contentType}');
      print('File length: ${multipartFile.length}');
      
      // Debug the complete request
      print('Request files count: ${request.files.length}');
      print('Request fields: ${request.fields}');
      print('Complete request headers: ${request.headers}');
    } catch (e) {
      print('ERROR creating multipart file: $e');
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
        _showErrorSnackBar('Upload failed: ${errorData['message'] ?? 'Invalid request'}');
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
      _showErrorSnackBar('Upload failed (${response.statusCode})');
    }
  } catch (e) {
    print('EXCEPTION during upload: $e');
    print('Exception type: ${e.runtimeType}');
    if (e is SocketException) {
      _showErrorSnackBar('Network connection failed');
    } else if (e is FormatException) {
      _showErrorSnackBar('Invalid server response format');
    } else {
      _showErrorSnackBar('Upload failed: ${e.toString()}');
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
  //   print('=== Starting profile picture upload ===');

  //   if (_selectedImage == null) {
  //     print('ERROR: No image selected');
  //     _showErrorSnackBar('No image selected.');
  //     return;
  //   }

  //   print('Selected image path: ${_selectedImage!.path}');

  //   if (!await _selectedImage!.exists()) {
  //     print('ERROR: Selected image file does not exist');
  //     _showErrorSnackBar('Selected image file not found.');
  //     setState(() {
  //       _selectedImage = null;
  //     });
  //     return;
  //   }

  //   // Check file size
  //   final fileSize = await _selectedImage!.length();
  //   print(
  //     'File size: ${fileSize} bytes (${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB)',
  //   );

  //   setState(() {
  //     isSaving = true;
  //   });

  //   try {
  //     final token = await TokenManager.getValidAccessToken();
  //     if (token == null) {
  //       print('ERROR: No valid access token');
  //       _showErrorSnackBar('Authentication failed. Please login again.');
  //       setState(() {
  //         isSaving = false;
  //       });
  //       return;
  //     }

  //     print('Token obtained: ${token.substring(0, 20)}...');

  //     final uri = Uri.parse(
  //       'https://bckn.bytespheredigital.com/api/user/profile-picture',
  //     );
  //     print('Request URL: $uri');

  //     final request = http.MultipartRequest('POST', uri);

  //     // Add headers
  //     request.headers['Authorization'] = 'Bearer $token';
  //     request.headers['Accept'] = 'application/json';

  //     print('Request headers: ${request.headers}');

  //     // Try different field names the API might expect
  //     try {
  //       final multipartFile = await http.MultipartFile.fromPath(
  //         'profilePicture', // Try this first
  //         _selectedImage!.path,
  //         filename: 'profile_picture.jpg',
  //       );
  //       request.files.add(multipartFile);
  //       print('Added file with field name: profilePicture');
  //       print('File name: ${multipartFile.filename}');
  //       print('Content type: ${multipartFile.contentType}');
  //     } catch (e) {
  //       print('ERROR creating multipart file: $e');
  //       _showErrorSnackBar('Failed to prepare image for upload.');
  //       setState(() {
  //         isSaving = false;
  //       });
  //       return;
  //     }

  //     print('Sending request...');
  //     final response = await request.send();
  //     final responseBody = await response.stream.bytesToString();

  //     print('Response status code: ${response.statusCode}');
  //     print('Response headers: ${response.headers}');
  //     print('Response body: $responseBody');

  //     if (response.statusCode == 200) {
  //       try {
  //         final responseData = json.decode(responseBody);
  //         print('Parsed response data: $responseData');

  //         final profilePictureUrl =
  //             responseData['profilePictureUrl'] ??
  //             responseData['data']?['profilePictureUrl'] ??
  //             responseData['url'];

  //         if (profilePictureUrl != null) {
  //           _showSuccessSnackBar('Profile picture uploaded successfully');

  //           // Generate cache-busted URL
  //           final bustedUrl =
  //               '$profilePictureUrl?t=${DateTime.now().millisecondsSinceEpoch}';

  //           // Update cached user data with the clean URL (optional)
  //           final currentUserData = await TokenManager.getUserData();
  //           if (currentUserData != null) {
  //             currentUserData['profilePictureUrl'] = profilePictureUrl;
  //             final refreshToken = await TokenManager.getRefreshToken();
  //             if (refreshToken != null) {
  //               await TokenManager.saveTokens(
  //                 accessToken: token,
  //                 refreshToken: refreshToken,
  //                 userData: currentUserData,
  //               );
  //             }
  //           }

  //           setState(() {
  //             userProfile?['profilePictureUrl'] = bustedUrl;
  //             _selectedImage = null;
  //           });
  //         } else {
  //           print('ERROR: No profile picture URL in response');
  //           _showErrorSnackBar('Upload successful but no URL returned');
  //         }
  //       } catch (e) {
  //         print('ERROR parsing response: $e');
  //         _showErrorSnackBar(
  //           'Upload may have succeeded but response parsing failed',
  //         );
  //       }
  //     } else if (response.statusCode == 400) {
  //       print('Bad Request - possibly wrong field name or file format');
  //       _showErrorSnackBar('Invalid image file or request format');
  //     } else if (response.statusCode == 401) {
  //       print('Unauthorized - token issue');
  //       _showErrorSnackBar('Authentication failed');
  //     } else if (response.statusCode == 413) {
  //       print('File too large');
  //       _showErrorSnackBar('Image file too large');
  //     } else if (response.statusCode == 422) {
  //       print('Unprocessable Entity - validation error');
  //       _showErrorSnackBar('Image validation failed');
  //     } else {
  //       print('Unexpected status code: ${response.statusCode}');
  //       _showErrorSnackBar('Upload failed (${response.statusCode})');
  //     }
  //   } catch (e) {
  //     print('EXCEPTION during upload: $e');
  //     print('Exception type: ${e.runtimeType}');
  //     if (e is SocketException) {
  //       _showErrorSnackBar('Network connection failed');
  //     } else {
  //       _showErrorSnackBar('Upload failed: ${e.toString()}');
  //     }
  //   } finally {
  //     if (mounted) {
  //       setState(() {
  //         isSaving = false;
  //       });
  //     }
  //   }

  //   print('=== Upload attempt completed ===');
  // }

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

      // Handle profile picture URL - only clear selected image if we have a server URL
      final profilePictureUrl = profile['profilePictureUrl'] as String?;
      if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
        print('Profile picture URL loaded: $profilePictureUrl');
      }
      // Don't automatically clear _selectedImage here to allow users to change pictures
    });
  }

  // Updated widget to display profile picture with change option
  Widget _buildProfilePictureWidget() {
    return Stack(
      children: [
        GestureDetector(
          onTap: _showProfilePictureOptions,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
            child: ClipOval(child: _buildProfilePictureContent()),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: GestureDetector(
            onTap: _showProfilePictureOptions,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(Icons.camera_alt, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfilePictureContent() {
    // Priority: Selected image > Server image > Fallback
    if (_selectedImage != null) {
      return Image.file(
        _selectedImage!,
        fit: BoxFit.cover,
        width: 100,
        height: 100,
      );
    }

    final profilePictureUrl = userProfile?['profilePictureUrl'] as String?;
    if (profilePictureUrl != null && profilePictureUrl.isNotEmpty) {
      // Add cache busting and error handling for network images
      return Image.network(
        '$profilePictureUrl?v=${DateTime.now().millisecondsSinceEpoch}',
        fit: BoxFit.cover,
        width: 100,
        height: 100,
        key: ValueKey(profilePictureUrl),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value:
                  loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          print('Error loading profile picture: $error');
          return _buildFallbackAvatar();
        },
      );
    }

    return _buildFallbackAvatar();
  }

  Widget _buildFallbackAvatar() {
    return Image.asset(
      'assets/images/user_avatar.png',
      fit: BoxFit.cover,
      width: 100,
      height: 100,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: Colors.grey.shade300,
          child: Center(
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
                    _buildProfilePictureWidget(), // Use the complete widget instead of the inline one
                    SizedBox(height: 16),
                    // Show upload button only if there's a selected image
                    if (_selectedImage != null)
                      ElevatedButton(
                        onPressed: isSaving ? null : _uploadProfilePicture,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.registerAndGoogleButtonColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child:
                            isSaving
                                ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                                : Text(
                                  'Upload Picture',
                                  style: TextStyle(fontFamily: 'Lexend'),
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
