import 'package:ecohealth/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Balance the close button
          GestureDetector(
            onTap: () => context.pop(), // Replace with your actual route
            child: Icon(Icons.close, size: 24, color: context.signUpTextHeader),
          ),
          const Spacer(),
          Text(
            'Create Post',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: context.signUpTextHeader,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 24), // Balance the close button
        ],
      ),
    );
  }
}

class AddEmojiButton extends StatelessWidget {
  const AddEmojiButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Handle emoji picker
      },
      child: Column(
        children: [
          FaIcon(
            FontAwesomeIcons.faceSmile,
            size: 28,
            color: context.signUpTextHeader,
          ),
          const SizedBox(height: 8),
          Text(
            'Add Emoji',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontSize: 12,
              color: context.signUpTextHeader,
            ),
          ),
        ],
      ),
    );
  }
}

class UserInfo extends StatelessWidget {
  const UserInfo({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundImage: AssetImage(
              'assets/images/user_avatar.png',
            ), // Replace with actual avatar
            backgroundColor: Colors.grey,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'User',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.signUpTextHeader,
                ),
              ),
              Text(
                'Full Name',
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 14,
                  color: context.signUpTextHeader,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TextPostContentBox extends StatelessWidget {
  const TextPostContentBox({
    super.key,
    required TextEditingController postController,
  }) : _postController = postController;

  final TextEditingController _postController;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.15,
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 15),
      child: TextField(
        controller: _postController,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: TextStyle(
          fontFamily: 'Lexend',
          fontSize: 16,
          color: Colors.black,
        ),
        decoration: InputDecoration(
          hintText: "What's on your mind?",
          hintStyle: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 16,
            color: Colors.black.withAlpha(150),
          ),
          filled: true,
          fillColor: context.fieldFillColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}



class AddImageButton extends StatelessWidget {
  const AddImageButton({
    super.key,
    required bool isPosting,
  }) : _isPosting = isPosting;

  final bool _isPosting;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FaIcon(
          FontAwesomeIcons.image,
          size: 26,
          color: _isPosting ? Colors.grey : context.signUpTextHeader,
        ),
        const SizedBox(height: 8),
        Text(
          'Add Image',
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 12,
            color: _isPosting ? Colors.grey : context.signUpTextHeader,
          ),
        ),
      ],
    );
  }
}


class CustomPostButton extends StatelessWidget {
  const CustomPostButton({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
  }
}

