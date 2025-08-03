// // dashboard_screen.dart (Updated Integration)

// import 'package:flutter/material.dart';
// import 'dart:async';
// import '../models/ai_tip_models.dart';
// import '../services/ai_tips_service.dart';

// // Add these fields to your DashboardScreen class:
// class DashboardScreen extends StatefulWidget {
//   // ... your existing code

//   @override
//   _DashboardScreenState createState() => _DashboardScreenState();
// }

// class _DashboardScreenState extends State<DashboardScreen> {
//   // Add these fields to your state class
//   List<AiTip> tips = [];
//   bool isLoadingTips = true;
//   PageController _tipCarouselController = PageController();
//   Timer? _autoScrollTimer;
//   int _currentTipIndex = 0;

//   @override
//   void initState() {
//     super.initState();
//     _loadTips();
//   }

//   @override
//   void dispose() {
//     _autoScrollTimer?.cancel();
//     _tipCarouselController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadTips() async {
//     try {
//       setState(() {
//         isLoadingTips = true;
//       });

//       // Simply get today's tip - the service handles generation logic internally
//       final tipResponse = await AiTipsService.getTodaysTipOnly();
      
//       if (tipResponse != null) {
//         setState(() {
//           tips = [tipResponse.tip]; // We get one tip per day
//           isLoadingTips = false;
//         });

//         // If in future you have multiple tips, enable carousel
//         if (tips.length > 1) {
//           _startAutoScroll();
//         }
//       } else {
//         setState(() {
//           isLoadingTips = false;
//         });
//       }
//     } catch (e) {
//       print('Error loading tips: $e');
//       setState(() {
//         isLoadingTips = false;
//       });
//     }
//   }

//   void _startAutoScroll() {
//     _autoScrollTimer?.cancel();
//     _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
//       if (_tipCarouselController.hasClients && tips.length > 1) {
//         _currentTipIndex = (_currentTipIndex + 1) % tips.length;
//         _tipCarouselController.animateToPage(
//           _currentTipIndex,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeInOut,
//         );
//       }
//     });
//   }

//   void _stopAutoScroll() {
//     _autoScrollTimer?.cancel();
//   }

//   IconData _getCategoryIcon(String category) {
//     switch (category.toLowerCase()) {
//       case 'transport':
//         return Icons.directions_car;
//       case 'lifestyle':
//         return Icons.eco;
//       case 'energy':
//         return Icons.flash_on;
//       case 'food':
//         return Icons.restaurant;
//       default:
//         return Icons.lightbulb;
//     }
//   }

//   Color _getImpactColor(BuildContext context, String impact) {
//     switch (impact.toLowerCase()) {
//       case 'high':
//         return Colors.red;
//       case 'medium':
//         return Colors.orange;
//       case 'low':
//       default:
//         return Colors.green;
//     }
//   }

//   // Updated _buildEcoTipsSection method
//   Widget _buildEcoTipsSection(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'Eco Tips of the Day',
//           style: TextStyle(
//             fontFamily: 'Lexend',
//             color: context.signUpTextHeader,
//             fontSize: 24,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         const SizedBox(height: 20),
        
//         if (isLoadingTips)
//           _buildLoadingTipCard(context)
//         else if (tips.isEmpty)
//           _buildEmptyTipCard(context)
//         else if (tips.length == 1)
//           _buildSingleTipCard(context, tips.first)
//         else
//           _buildCarouselTipCards(context),
//       ],
//     );
//   }

//   Widget _buildLoadingTipCard(BuildContext context) {
//     return Container(
//       height: 120,
//       decoration: BoxDecoration(
//         color: context.dashboardEcoTipCard,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: const Center(
//         child: CircularProgressIndicator(
//           valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
//         ),
//       ),
//     );
//   }

//   Widget _buildEmptyTipCard(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: context.dashboardEcoTipCard,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'No tips available',
//                   style: TextStyle(
//                     fontFamily: 'Lexend',
//                     color: context.signUpTextHeader,
//                     fontSize: 18,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   'Check back later for personalized eco tips!',
//                   style: TextStyle(
//                     fontFamily: 'Lexend',
//                     color: context.dashboardEcoTipText,
//                     fontSize: 14,
//                     fontWeight: FontWeight.w400,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Container(
//             width: 80,
//             height: 80,
//             decoration: BoxDecoration(
//               color: context.dashboardEcoTipIconBg,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Icon(
//               Icons.eco,
//               color: Colors.white,
//               size: 40,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSingleTipCard(BuildContext context, AiTip tip) {
//     return GestureDetector(
//       onTap: () {
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (context) => AiTipDetailPage(tip: tip),
//           ),
//         );
//       },
//       child: Container(
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: context.dashboardEcoTipCard,
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Row(
//           children: [
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 4,
//                         ),
//                         decoration: BoxDecoration(
//                           color: _getImpactColor(context, tip.impact).withOpacity(0.1),
//                           borderRadius: BorderRadius.circular(12),
//                           border: Border.all(
//                             color: _getImpactColor(context, tip.impact).withOpacity(0.3),
//                           ),
//                         ),
//                         child: Text(
//                           '${tip.impact} Impact',
//                           style: TextStyle(
//                             fontFamily: 'Lexend',
//                             color: _getImpactColor(context, tip.impact),
//                             fontSize: 12,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       Text(
//                         tip.category.toUpperCase(),
//                         style: TextStyle(
//                           fontFamily: 'Lexend',
//                           color: context.dashboardEcoTipText,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w400,
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     tip.title,
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       color: context.signUpTextHeader,
//                       fontSize: 18,
//                       fontWeight: FontWeight.w600,
//                     ),
//                     maxLines: 2,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     tip.message,
//                     style: TextStyle(
//                       fontFamily: 'Lexend',
//                       color: context.dashboardEcoTipText,
//                       fontSize: 14,
//                       fontWeight: FontWeight.w400,
//                     ),
//                     maxLines: 2,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   const SizedBox(height: 8),
//                   Row(
//                     children: [
//                       Icon(
//                         Icons.eco,
//                         size: 16,
//                         color: Colors.green,
//                       ),
//                       const SizedBox(width: 4),
//                       Text(
//                         tip.estimatedCO2Reduction,
//                         style: TextStyle(
//                           fontFamily: 'Lexend',
//                           color: Colors.green,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                       const SizedBox(width: 16),
//                       Icon(
//                         Icons.access_time,
//                         size: 16,
//                         color: context.dashboardEcoTipText,
//                       ),
//                       const SizedBox(width: 4),
//                       Text(
//                         tip.timeRequired,
//                         style: TextStyle(
//                           fontFamily: 'Lexend',
//                           color: context.dashboardEcoTipText,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w400,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(width: 16),
//             Container(
//               width: 80,
//               height: 80,
//               decoration: BoxDecoration(
//                 color: context.dashboardEcoTipIconBg,
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Icon(
//                 _getCategoryIcon(tip.category),
//                 color: Colors.white,
//                 size: 40,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildCarouselTipCards(BuildContext context) {
//     return Column(
//       children: [
//         SizedBox(
//           height: 160,
//           child: GestureDetector(
//             onPanDown: (details) => _stopAutoScroll(),
//             onPanCancel: () => _startAutoScroll(),
//             child: PageView.builder(
//               controller: _tipCarouselController,
//               onPageChanged: (index) {
//                 setState(() {
//                   _currentTipIndex = index;
//                 });
//               },
//               itemCount: tips.length,
//               itemBuilder: (context, index) {
//                 return Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 4),
//                   child: _buildSingleTipCard(context, tips[index]),
//                 );
//               },
//             ),
//           ),
//         ),
//         const SizedBox(height: 12),
//         // Page indicators
//         if (tips.length > 1)
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: tips.asMap().entries.map((entry) {
//               return Container(
//                 width: 8,
//                 height: 8,
//                 margin: const EdgeInsets.symmetric(horizontal: 4),
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: _currentTipIndex == entry.key
//                       ? Colors.green
//                       : Colors.grey.shade300,
//                 ),
//               );
//             }).toList(),
//           ),
//       ],
//     );
//   }

//   // Add this method to your existing build method or wherever you handle refresh
//   Future<void> _refreshTips() async {
//     await _loadTips();
//   }