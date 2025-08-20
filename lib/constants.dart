class AppConstants {
  // API Endpoints
  static const String baseUrl = 'https://api.fetchit.com/v1';
  static const String loginEndpoint = '/auth/login';
  static const String signupEndpoint = '/auth/signup';
  static const String productsEndpoint = '/products';
  static const String ordersEndpoint = '/orders';
  static const String driversEndpoint = '/drivers';
  
  // App Strings
  static const String appName = 'FetchIt';
  static const String loginTitle = 'Welcome to FetchIt';
  static const String signupTitle = 'Join FetchIt';
  
  // User Roles
  static const String buyerRole = 'Buyer';
  static const String sellerRole = 'Seller';
  static const String driverRole = 'Driver';
  
  static const List<String> userRoles = [buyerRole, sellerRole, driverRole];
  
  // Storage Keys
  static const String userTokenKey = 'user_token';
  static const String userRoleKey = 'user_role';
  static const String userDataKey = 'user_data';
  
  // Order Status
  static const String orderPending = 'pending';
  static const String orderAccepted = 'accepted';
  static const String orderPickedUp = 'picked_up';
  static const String orderOnTheWay = 'on_the_way';
  static const String orderDelivered = 'delivered';
  static const String orderCancelled = 'cancelled';
  
  // Vehicle Types
  static const List<String> vehicleTypes = [
    'Motorcycle',
    'Car',
    'Van',
    'Truck'
  ];
  
  // Product Categories
  static const List<String> productCategories = [
    'Electronics',
    'Clothing',
    'Food & Beverages',
    'Books',
    'Home & Garden',
    'Sports',
    'Health & Beauty',
    'Automotive',
    'Others'
  ];
}