import 'package:flutter/material.dart';
import 'models/product.dart';
import 'models/delivery_job.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_switch_screen.dart';
import 'screens/buyer/buyer_home_screen.dart';
import 'screens/buyer/product_comparison_screen.dart';
import 'screens/buyer/negotiation_screen.dart';
import 'screens/buyer/create_order_screen.dart';
import 'screens/buyer/negotiation_chat_screen.dart';
import 'screens/buyer/order_tracking_screen.dart';
import 'screens/buyer/order_history_screen.dart';
import 'screens/buyer/my_orders_screen.dart';
import 'screens/seller/seller_dashboard_screen.dart';
import 'screens/seller/add_product_screen.dart';
import 'screens/seller/seller_products_screen.dart';
import 'screens/seller/edit_product_screen.dart';
import 'screens/seller/order_requests_screen.dart';
import 'screens/seller/seller_chat_screen.dart';
import 'screens/seller/delivery_assignment_screen.dart';
import 'screens/seller/create_delivery_screen.dart';
import 'screens/driver/driver_home_screen.dart';
import 'screens/driver/active_delivery_screen.dart';
import 'screens/driver/earnings_screen.dart';
import 'screens/driver/driver_profile_form_screen.dart';
import 'screens/driver/delivery_navigation_screen.dart';
import 'screens/common/profile_screen.dart';
import 'screens/common/settings_screen.dart';
import 'screens/common/location_picker_screen.dart';

class AppRoutes {
  // Auth Routes
  static const String login = '/login';
  static const String roleSwitch = '/role-switch';
  
  // Buyer Routes
  static const String buyerHome = '/buyer/home';
  static const String buyerOrders = '/buyer/orders';
  static const String productComparison = '/buyer/comparison';
  static const String negotiation = '/buyer/negotiate';
  static const String createOrder = '/buyer/create-order';
  static const String negotiationChat = '/buyer/chat';
  static const String orderTracking = '/buyer/tracking';
  static const String orderHistory = '/buyer/history';
  
  // Seller Routes
  static const String sellerDashboard = '/seller/dashboard';
  static const String addProduct = '/seller/add-product';
  static const String sellerProducts = '/seller/products';
  static const String editProduct = '/seller/edit-product';
  static const String orderRequests = '/seller/order-requests';
  static const String sellerChat = '/seller/chat';
  static const String deliveryAssignment = '/seller/delivery';
  static const String createDelivery = '/seller/create-delivery';
  
  // Driver Routes
  static const String driverHome = '/driver/home';
  static const String activeDelivery = '/driver/delivery';
  static const String earnings = '/driver/earnings';
  static const String driverProfileForm = '/driver/profile-form';
  static const String deliveryNavigation = '/driver/delivery-navigation';
  
  // Common Routes
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String locationPicker = '/location-picker';
  
  static Map<String, WidgetBuilder> getRoutes() {
    return <String, WidgetBuilder>{
      login: (context) => const LoginScreen(),
      roleSwitch: (context) => const RoleSwitchScreen(),
      buyerHome: (context) => const BuyerHomeScreen(),
      buyerOrders: (context) => const MyOrdersScreen(),
      productComparison: (context) {
        final product = ModalRoute.of(context)!.settings.arguments as Product?;
        return ProductComparisonScreen(currentProduct: product);
      },
      negotiation: (context) {
        final product = ModalRoute.of(context)!.settings.arguments as Product;
        return NegotiationScreen(product: product);
      },
      createOrder: (context) {
        final product = ModalRoute.of(context)!.settings.arguments as Product;
        return CreateOrderScreen(product: product);
      },
      negotiationChat: (context) => const NegotiationChatScreen(),
      orderTracking: (context) => const OrderTrackingScreen(),
      orderHistory: (context) => const OrderHistoryScreen(),
      sellerDashboard: (context) => const SellerDashboardScreen(),
      addProduct: (context) => const AddProductScreen(),
      sellerProducts: (context) => const SellerProductsScreen(),
      editProduct: (context) {
        final product = ModalRoute.of(context)!.settings.arguments as Product;
        return EditProductScreen(product: product);
      },
      orderRequests: (context) => const OrderRequestsScreen(),
      sellerChat: (context) => const SellerChatScreen(),
      deliveryAssignment: (context) => const DeliveryAssignmentScreen(),
      createDelivery: (context) => const CreateDeliveryScreen(),
      driverHome: (context) => const DriverHomeScreen(),
      activeDelivery: (context) {
        final job = ModalRoute.of(context)!.settings.arguments as DeliveryJob;
        return ActiveDeliveryScreen(job: job);
      },
      earnings: (context) => const EarningsScreen(),
      driverProfileForm: (context) => const DriverProfileFormScreen(),
      deliveryNavigation: (context) {
        final job = ModalRoute.of(context)!.settings.arguments as DeliveryJob;
        return DeliveryNavigationScreen(job: job);
      },
      profile: (context) => const ProfileScreen(),
      settings: (context) => const SettingsScreen(),
      locationPicker: (context) => const LocationPickerScreen(),
    };
  }
}