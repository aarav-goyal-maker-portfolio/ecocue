import 'package:flutter/material.dart';

/// Sort order for posts in the community feed
enum PostSortOrder {
  newest('Newest', Icons.schedule),
  oldest('Oldest', Icons.history),
  trending('Trending', Icons.trending_up);

  final String displayName;
  final IconData icon;
  const PostSortOrder(this.displayName, this.icon);
}
