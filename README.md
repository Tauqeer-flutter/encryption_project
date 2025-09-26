# encryption_project

A new Flutter project.

## Getting Started

# Chat App

A modern Flutter chat application built with Riverpod MVVM architecture, featuring real-time messaging, user authentication, and a beautiful Material Design 3 UI.

## Features

- **Authentication**: Login, registration, password reset
- **End-to-End Encryption**: Secure messages with AES-256-GCM encryption
- **Real-time Messaging**: Send and receive messages instantly
- **Chat Management**: Create direct chats and group chats
- **Media Sharing**: Share images, videos, and files (TODO)
- **User Profiles**: Manage user profiles and settings
- **Message Status**: Read receipts and delivery status
- **Search**: Search through chats and messages
- **Encryption Management**: Key generation, exchange, and settings
- **Settings**: Customizable app settings and preferences

## Architecture

This project follows the **MVVM (Model-View-ViewModel)** pattern with **Riverpod** for state management:

- **Models**: Data models with JSON serialization
- **Services**: Data layer with API calls and business logic (marked with TODOs)
- **ViewModels**: State management using Riverpod providers
- **Views**: UI components and screens

### Project Structure

```
lib/
├── core/
│   ├── models/           # Data models
│   ├── services/         # API services and data layer
│   └── routing/          # App routing configuration
├── features/
│   ├── auth/             # Authentication feature
│   │   ├── viewmodels/   # Auth state management
│   │   └── views/        # Login, register screens
│   ├── chat_list/        # Chat list feature
│   │   ├── viewmodels/   # Chat list state management
│   │   └── views/        # Chat list screen
│   ├── chat_room/        # Chat room feature
│   │   ├── viewmodels/   # Chat room state management
│   │   └── views/        # Chat room screen
│   ├── profile/          # User profile feature
│   │   ├── viewmodels/   # Profile state management
│   │   └── views/        # Profile screens
│   └── settings/         # Settings feature
│       ├── viewmodels/   # Settings state management
│       └── views/        # Settings screens
└── main.dart             # App entry point
```

## Dependencies

### Main Dependencies
- **flutter_riverpod**: State management
- **dio**: HTTP client for API calls
- **json_annotation**: JSON serialization
- **flutter_secure_storage**: Secure token storage
- **shared_preferences**: Local preferences storage
- **intl**: Internationalization support
- **timeago**: Human-readable timestamps
- **uuid**: Unique ID generation
- **image_picker**: Image selection
- **cached_network_image**: Cached network images
- **crypto**: Cryptographic functions for E2EE
- **pointycastle**: Advanced cryptography library
- **convert**: Data conversion utilities

### Dev Dependencies
- **build_runner**: Code generation
- **json_serializable**: JSON serialization code generation

## Setup Instructions

### 1. Prerequisites
- Flutter SDK (latest stable version)
- Dart SDK (comes with Flutter)
- Android Studio / VS Code with Flutter extensions
- An Android/iOS device or emulator

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Generate Code
This project uses code generation for JSON serialization. Run:

```bash
flutter packages pub run build_runner build
```

For development with automatic code generation:
```bash
flutter packages pub run build_runner watch
```

### 4. Run the App
```bash
flutter run
```

## Important Notes

### Service Implementation
All service files contain **TODO comments** indicating where functionality needs to be implemented. This includes:

- Authentication API calls
- Chat management
- Message handling  
- User management
- WebSocket connections for real-time features

### API Integration
To fully implement the app, you'll need to:

1. Set up a backend API server
2. Implement the TODO functions in service files
3. Configure API endpoints in the service classes
4. Set up WebSocket connections for real-time messaging

### Sample Implementation
The current implementation provides:
- Complete UI/UX with Material Design 3
- Full MVVM architecture with Riverpod
- Navigation and routing system
- State management structure
- Error handling patterns
- Loading states and user feedback

### End-to-End Encryption
The chat app includes comprehensive E2EE implementation:
- **AES-256-GCM**: Message content encryption
- **RSA-2048**: Key exchange and digital signatures
- **Secure Key Storage**: Keys stored using FlutterSecureStorage
- **Per-Chat Keys**: Each chat has its own encryption key
- **Forward Secrecy**: Keys can be rotated and reset
- **Message Authentication**: Digital signatures prevent tampering

## Development

### Code Generation
When adding new models, remember to run:
```bash
flutter packages pub run build_runner build --delete-conflicting-outputs
```

### Adding New Features
1. Create models in `lib/core/models/`
2. Implement services in `lib/core/services/` (with TODO functions)
3. Create ViewModels in the feature's `viewmodels/` directory
4. Build UI in the feature's `views/` directory
5. Update routing in `lib/core/routing/app_router.dart`

### State Management Pattern
This app uses Riverpod's StateNotifier approach:
```dart
class FeatureViewModel extends StateNotifier<AsyncValue<DataType>> {
  final Service _service;

  FeatureViewModel(this._service) : super(const AsyncValue.loading()) {
    // Initialize state
  }
  
  // Add methods for state mutations
}

final featureViewModelProvider = StateNotifierProvider<FeatureViewModel, AsyncValue<DataType>>((ref) {
  final service = Service(dio: ref.read(dioProvider));
  return FeatureViewModel(service);
});
```

## Testing

Run tests with:
```bash
flutter test
```

## Building for Production

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement your feature with appropriate tests
4. Update documentation
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions, please open an issue in the GitHub repository.
