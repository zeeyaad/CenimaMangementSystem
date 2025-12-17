# flutter_customer_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.




## 🔑 Key Features for Customer App

### 1. **Authentication**
- Email/Password Login
- Email/Password Registration (always as "customer" role)
- Firebase Authentication
- Auto-login on app restart if session valid

### 2. **Movie Discovery**
- List all available movies
- Filter movies by time slots
- Movie details with synopsis, rating, duration
- Show available seats per time slot
- Real-time seat availability

### 3. **Ticket Booking**
- Select movie and time slot
- Choose seats from 3D seat map (47 seats per show)
- Set number of tickets
- View price calculation
- Confirm booking

### 4. **Booking Management**
- View all my bookings/reservations
- Cancel bookings (with time restrictions)
- Receive confirmation notifications
- Download or share booking reference

### 5. **User Profile**
- View profile information
- Manage account settings
- Change password
- View booking history

---

## 🏗️ Architecture

### Authentication Flow
User Opens App ↓ AuthWrapper checks isLoggedIn ↓ If YES → Show CustomerHomeScreen (movie list) If NO → Show AuthScreen (login/register)


### Booking Flow
Browse Movies ↓ Select Movie & Time Slot ↓ View Seat Map (3D layout) ↓ Select Seats ↓ View Price Breakdown ↓ Confirm Booking ↓ Receive Confirmation & Reference ID



## 🚀 Setup Instructions

### Prerequisites
- Flutter SDK (3.0+)
- Firebase account with project created
- Android SDK / iOS SDK
- VS Code or Android Studio
