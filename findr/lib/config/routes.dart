import 'package:flutter/material.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/post_item/post_item_screen.dart';
import '../screens/item_detail/item_detail_screen.dart';
import '../screens/claim/claim_form_screen.dart';
import '../screens/claim/claim_review_screen.dart';
import '../screens/verification/otp_screen.dart';
import '../screens/verification/handover_checklist_screen.dart';
import '../screens/chat/chat_list_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/report/fraud_report_screen.dart';
import '../screens/rating/rating_screen.dart';
import '../screens/notifications/notifications_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String postItem = '/post-item';
  static const String itemDetail = '/item-detail';
  static const String claimForm = '/claim-form';
  static const String claimReview = '/claim-review';
  static const String otpScreen = '/otp';
  static const String handoverChecklist = '/handover-checklist';
  static const String chatList = '/chat-list';
  static const String chat = '/chat';
  static const String profile = '/profile';
  static const String fraudReport = '/fraud-report';
  static const String rating = '/rating';
  static const String notifications = '/notifications';

  static Map<String, WidgetBuilder> get routes => {
        splash: (context) => const SplashScreen(),
        login: (context) => const LoginScreen(),
        register: (context) => const RegisterScreen(),
        home: (context) => const HomeScreen(),
        postItem: (context) => const PostItemScreen(),
        chatList: (context) => const ChatListScreen(),
        profile: (context) => const ProfileScreen(),
        notifications: (context) => const NotificationsScreen(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case itemDetail:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => ItemDetailScreen(itemId: args['itemId']),
        );
      case claimForm:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => ClaimFormScreen(itemId: args['itemId']),
        );
      case claimReview:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => ClaimReviewScreen(claimId: args['claimId']),
        );
      case otpScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => OtpScreen(
            claimId: args['claimId'],
            isClaimant: args['isClaimant'] ?? true,
          ),
        );
      case handoverChecklist:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) =>
              HandoverChecklistScreen(claimId: args['claimId']),
        );
      case chat:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => ChatScreen(chatId: args['chatId']),
        );
      case fraudReport:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => FraudReportScreen(
            claimId: args['claimId'],
            itemId: args['itemId'],
          ),
        );
      case rating:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => RatingScreen(
            itemId: args['itemId'],
            ratedUserId: args['ratedUserId'],
          ),
        );
      default:
        return MaterialPageRoute(
          builder: (context) => const SplashScreen(),
        );
    }
  }
}
