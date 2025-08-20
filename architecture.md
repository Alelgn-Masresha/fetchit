# FetchIt - Delivery Sender App Architecture

## Overview
FetchIt is a comprehensive delivery management app for businesses and individuals to request and track deliveries. The app follows a clean architecture with modular components and modern UI/UX principles.

## Core Features Implementation Plan

### 1. Authentication & Onboarding
- **Login Screen**: Phone number, email, or business ID authentication
- **Business Profile Setup**: Name, address, payment methods, vehicle preferences
- **Profile Management**: Edit business details and preferences

### 2. Home & Dashboard
- **Home Screen**: Central hub with "Create Delivery" CTA
- **Active Deliveries**: Real-time status tracking (Pending → Picked Up → Delivered)
- **Quick Actions**: Re-order frequent deliveries, saved addresses

### 3. Create Delivery Flow
- **Step 1**: Pickup location (GPS auto-detect, saved addresses)
- **Step 2**: Drop-off location (manual entry, map pin, multi-drop support)
- **Step 3**: Package details (size, weight, description, fragile flag)
- **Step 4**: Vehicle type selection (motorcycle, van, truck)
- **Step 5**: Scheduling (immediate or scheduled delivery)
- **Step 6**: Payment method selection

### 4. Tracking & Status
- **Live Tracking**: Real-time driver location on map
- **Status Updates**: Progress indicators with ETA
- **Proof of Delivery**: Signature/photo confirmation

### 5. Supporting Features
- **Delivery History**: Past deliveries with invoices
- **Driver Ratings**: Review and rate delivery experience
- **Notifications**: Push notifications and SMS updates

## Technical Architecture

### Data Models
- `User`: Business profile and authentication
- `Delivery`: Complete delivery information
- `Address`: Pickup/dropoff locations
- `Package`: Item details and specifications
- `Driver`: Driver information and ratings

### Key Screens
1. `LoginScreen` - Authentication
2. `ProfileSetupScreen` - Business onboarding
3. `HomeScreen` - Main dashboard
4. `CreateDeliveryScreen` - Multi-step delivery creation
5. `TrackingScreen` - Live delivery tracking
6. `HistoryScreen` - Past deliveries
7. `ProfileScreen` - User profile management

### Services
- `AuthService`: User authentication management
- `DeliveryService`: Delivery CRUD operations
- `NotificationService`: Push and SMS notifications
- `StorageService`: Local data persistence

### State Management
- Using built-in Flutter state management with StatefulWidget
- Local storage for persistence using shared_preferences

## Implementation Priority
1. Core UI structure and navigation
2. Data models and services
3. Authentication flow
4. Create delivery workflow
5. Home screen with delivery status
6. Tracking and status updates
7. History and profile features
8. Polish and refinements