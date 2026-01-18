import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:ecohealth/services/bill_parser_service.dart';

/// Type of bill being uploaded
enum BillType { electricity, water }

/// Widget for uploading and parsing utility bills
class BillUploadWidget extends StatefulWidget {
  /// Type of bill (electricity or water)
  final BillType billType;

  /// Callback when a value is extracted and confirmed
  /// For electricity: (kWh value, null)
  /// For water: (value, unit)
  final Function(num value, String? unit) onValueConfirmed;

  /// Accent color for styling
  final Color accentColor;

  /// Current value (if already set via manual entry)
  final num? currentValue;

  /// Current unit (for water bills)
  final String? currentUnit;

  const BillUploadWidget({
    super.key,
    required this.billType,
    required this.onValueConfirmed,
    required this.accentColor,
    this.currentValue,
    this.currentUnit,
  });

  @override
  State<BillUploadWidget> createState() => _BillUploadWidgetState();
}

class _BillUploadWidgetState extends State<BillUploadWidget>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  File? _selectedFile;
  bool _isProcessing = false;
  BillParseResult? _parseResult;
  String? _errorMessage;

  // For editable confirmation
  late TextEditingController _valueController;
  String _selectedUnit = 'm3';

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _valueController = TextEditingController();
    _selectedUnit = widget.currentUnit ?? 'm3';

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _valueController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _showSourcePicker() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _SourcePickerSheet(
        billType: widget.billType,
        onCameraTap: () {
          Navigator.pop(context);
          _pickFromCamera();
        },
        onGalleryTap: () {
          Navigator.pop(context);
          _pickFromGallery();
        },
        onPdfTap: () {
          Navigator.pop(context);
          _pickPdf();
        },
      ),
    );
  }

  Future<void> _pickFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (image != null) {
        await _processFile(File(image.path));
      }
    } catch (e) {
      _showError('Failed to capture photo');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );

      if (image != null) {
        await _processFile(File(image.path));
      }
    } catch (e) {
      _showError('Failed to select image');
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final path = result.files.first.path;
        if (path != null) {
          await _processFile(File(path));
        }
      }
    } catch (e) {
      _showError('Failed to select PDF');
    }
  }

  Future<void> _processFile(File file) async {
    setState(() {
      _selectedFile = file;
      _isProcessing = true;
      _errorMessage = null;
      _parseResult = null;
    });

    try {
      final billTypeStr =
          widget.billType == BillType.electricity ? 'electricity' : 'water';

      final result = await BillParserService.parseBill(file, billTypeStr);

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _parseResult = result;

        if (result.success) {
          _valueController.text = result.extractedValue?.toString() ?? '';
          if (widget.billType == BillType.water && result.unit != null) {
            _selectedUnit = result.unit!;
          }
          _animController.forward(from: 0);
        } else {
          _errorMessage = result.errorMessage ??
              result.notes ??
              'Could not extract values. Please enter manually.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Failed to process bill. Please try again.';
      });
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmValue() {
    final value = num.tryParse(_valueController.text);
    if (value != null && value > 0) {
      HapticFeedback.mediumImpact();

      if (widget.billType == BillType.electricity) {
        widget.onValueConfirmed(value, null);
      } else {
        widget.onValueConfirmed(value, _selectedUnit);
      }

      // Reset state after confirmation
      setState(() {
        _selectedFile = null;
        _parseResult = null;
        _valueController.clear();
      });

      Navigator.pop(context);
    } else {
      _showError('Please enter a valid value');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                widget.billType == BillType.electricity
                    ? 'Upload Electricity Bill'
                    : 'Upload Water Bill',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: context.signUpTextHeader,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'We\'ll extract the usage from your bill',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.dashboardEcoTipText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Main content area
              if (_isProcessing)
                _buildProcessingState(isDark)
              else if (_parseResult != null && _parseResult!.success)
                _buildSuccessState(isDark)
              else if (_errorMessage != null)
                _buildErrorState(isDark)
              else
                _buildUploadPrompt(isDark),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadPrompt(bool isDark) {
    return Column(
      children: [
        InkWell(
          onTap: _showSourcePicker,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.03),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? Colors.white24 : Colors.black12,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.upload_file_rounded,
                    size: 40,
                    color: widget.accentColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tap to upload bill',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: context.signUpTextHeader,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Supports JPG, PNG, and PDF',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 13,
                    color: context.dashboardEcoTipText,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.dashboardEcoTipText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProcessingState(bool isDark) {
    return Column(
      children: [
        // File preview
        if (_selectedFile != null) _buildFilePreview(isDark),
        const SizedBox(height: 24),

        // Loading indicator
        SizedBox(
          width: 60,
          height: 60,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation<Color>(widget.accentColor),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Analyzing your bill...',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: context.signUpTextHeader,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'This may take a few seconds',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            color: context.dashboardEcoTipText,
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessState(bool isDark) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Success header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.green.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.green,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Value extracted!',
                        style: TextStyle(
                          fontFamily: 'Lexend',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: context.signUpTextHeader,
                        ),
                      ),
                      if (_parseResult!.billingPeriod != null)
                        Text(
                          'Period: ${_parseResult!.billingPeriod}',
                          style: TextStyle(
                            fontFamily: 'Lexend',
                            fontSize: 12,
                            color: context.dashboardEcoTipText,
                          ),
                        ),
                    ],
                  ),
                ),
                _buildConfidenceBadge(),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Editable value field
          Text(
            'Extracted value (you can edit if needed):',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 14,
              color: context.dashboardEcoTipText,
            ),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _valueController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: context.signUpTextHeader,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.black.withOpacity(0.03),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: widget.accentColor,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Unit display/selector
              if (widget.billType == BillType.electricity)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'kWh',
                    style: TextStyle(
                      fontFamily: 'Lexend',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: widget.accentColor,
                    ),
                  ),
                )
              else
                _buildUnitSelector(isDark),
            ],
          ),

          if (_parseResult!.notes != null &&
              _parseResult!.confidence != 'high') ...[
            const SizedBox(height: 12),
            Text(
              _parseResult!.notes!,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: context.dashboardEcoTipText,
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Confirm button
          ElevatedButton(
            onPressed: _confirmValue,
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.accentColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_rounded, size: 22),
                SizedBox(width: 10),
                Text(
                  'Confirm Value',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Try again button
          TextButton(
            onPressed: _showSourcePicker,
            child: Text(
              'Upload different bill',
              style: TextStyle(
                fontFamily: 'Lexend',
                color: context.dashboardEcoTipText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(bool isDark) {
    return Column(
      children: [
        // File preview
        if (_selectedFile != null) _buildFilePreview(isDark),
        const SizedBox(height: 24),

        // Error message
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.orange.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_rounded,
                  color: Colors.orange,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _errorMessage!,
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontSize: 14,
                    color: context.signUpTextHeader,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Action buttons
        ElevatedButton(
          onPressed: _showSourcePicker,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.accentColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.refresh_rounded, size: 22),
              SizedBox(width: 10),
              Text(
                'Try Different Photo',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Enter values manually instead',
            style: TextStyle(
              fontFamily: 'Lexend',
              color: context.dashboardEcoTipText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilePreview(bool isDark) {
    final isImage =
        !(_selectedFile!.path.toLowerCase().endsWith('.pdf'));

    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.accentColor.withOpacity(0.3),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: isImage
            ? Image.file(
                _selectedFile!,
                fit: BoxFit.cover,
                width: double.infinity,
              )
            : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.picture_as_pdf_rounded,
                      size: 40,
                      color: Colors.red[400],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'PDF Document',
                      style: TextStyle(
                        fontFamily: 'Lexend',
                        fontSize: 14,
                        color: context.signUpTextHeader,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildConfidenceBadge() {
    final confidence = _parseResult!.confidence;
    Color color;
    String label;

    switch (confidence) {
      case 'high':
        color = Colors.green;
        label = 'High confidence';
        break;
      case 'medium':
        color = Colors.orange;
        label = 'Medium confidence';
        break;
      default:
        color = Colors.red;
        label = 'Low confidence';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildUnitSelector(bool isDark) {
    final units = ['m3', 'litres', 'gallons', 'kL'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedUnit,
          items: units.map((unit) {
            return DropdownMenuItem(
              value: unit,
              child: Text(
                unit,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: widget.accentColor,
                ),
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedUnit = value;
              });
            }
          },
          dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        ),
      ),
    );
  }
}

/// Bottom sheet for selecting file source
class _SourcePickerSheet extends StatelessWidget {
  final BillType billType;
  final VoidCallback onCameraTap;
  final VoidCallback onGalleryTap;
  final VoidCallback onPdfTap;

  const _SourcePickerSheet({
    required this.billType,
    required this.onCameraTap,
    required this.onGalleryTap,
    required this.onPdfTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Upload Bill',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.signUpTextHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose how you want to upload your ${billType == BillType.electricity ? "electricity" : "water"} bill',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 14,
                color: context.dashboardEcoTipText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: _SourceOption(
                    icon: Icons.camera_alt_rounded,
                    label: 'Camera',
                    onTap: onCameraTap,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceOption(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    onTap: onGalleryTap,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceOption(
                    icon: Icons.picture_as_pdf_rounded,
                    label: 'PDF',
                    onTap: onPdfTap,
                    iconColor: Colors.red[400],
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

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  const _SourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = iconColor ?? context.startButtonChallengesPage;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.black.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 28,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.signUpTextHeader,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
