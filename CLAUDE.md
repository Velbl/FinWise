# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

FinWise is a comprehensive personal finance management mobile application built with Flutter. The app empowers users to manage expenses, income, budgets, investments, and track net worth with detailed analytics and reporting.

**Key Features:**
- Expense tracking and budgeting with categorization
- Income management with automation support
- Financial goal setting and planning
- Investment portfolio tracking (stocks, mutual funds, real estate)
- Net worth calculation and visualization
- Reports and analytics with spending patterns and savings growth
- Security-focused with encryption and authentication

## Development Commands

### Running the Application
```bash
# Run on default device
flutter run

# Run on specific device
flutter run -d <device_id>

# List available devices
flutter devices
```

### Testing
```bash
# Run all tests
flutter test

# Run a specific test file
flutter test test/widget_test.dart

# Run tests with coverage
flutter test --coverage
```

### Code Quality
```bash
# Analyze code for issues
flutter analyze

# Format code
flutter format lib/ test/

# Check formatting without applying
flutter format --set-exit-if-changed lib/ test/
```

### Build Commands
```bash
# Build for Android
flutter build apk
flutter build appbundle  # For Play Store

# Build for iOS
flutter build ios

# Build for web
flutter build web

# Build for desktop
flutter build linux
flutter build macos
flutter build windows
```

### Dependencies
```bash
# Get dependencies
flutter pub get

# Upgrade dependencies
flutter pub upgrade

# Check for outdated packages
flutter pub outdated
```

## Current Dependencies

**Production Dependencies:**
- `provider: ^6.0.0` - State management (declared, not yet fully utilized)
- `google_sign_in: ^6.1.5` - Google OAuth authentication
- `googleapis: ^11.4.0` - Google APIs (Sheets v4, Drive v3)
- `googleapis_auth: ^1.4.1` - Google API authentication
- `extension_google_sign_in_as_googleapis_auth: ^2.0.12` - Auth bridge for Google APIs
- `fl_chart: ^0.66.0` - Interactive charts and data visualization
- `intl: ^0.18.1` - Internationalization and number formatting
- `http: ^1.1.0` - HTTP client for network requests
- `english_words: ^4.0.0` - Word generation utilities

**Dev Dependencies:**
- `flutter_lints: ^2.0.0` - Comprehensive linting rules

## Project Structure

The project follows a feature-based architecture with clear separation of concerns:

```
lib/
├── config/
│   └── app_config.dart          # Application configuration and constants
├── models/
│   └── networth_data.dart       # Data models for business logic
├── services/
│   ├── google_auth_service.dart # Google OAuth authentication (singleton)
│   └── google_sheets_service.dart # Google Sheets API integration (singleton)
├── widgets/
│   └── networth_chart.dart      # Reusable interactive chart widget (fl_chart)
└── main.dart                    # App entry point with MyHomePage and NetworthChartPage
```

**Additional Project Files:**
- `test/widget_test.dart` - Widget tests (template, needs expansion for current features)
- `pubspec.yaml` - Project dependencies and configuration
- `analysis_options.yaml` - Strict linting rules configuration
- Platform-specific folders: `android/`, `ios/`, `linux/`, `macos/`, `windows/`, `web/`

### Implemented Features

**Currently Functional:**
- Google Sign-In authentication with OAuth 2.0 (scopes: email, spreadsheets.readonly, drive.readonly)
- Google Sheets integration for fetching financial data
- Net worth visualization with interactive multi-series line chart
- Data display across 7 metrics: incomes, savings, portfolio, assets, expenses, life expenses, and net worth
- Spreadsheet data preview on home screen (first 10 rows)
- Silent authentication on app startup
- Responsive UI with Material Design 3

**Planned Features (from README):**
- Expense tracking and categorization
- Budgeting with category limits and alerts
- Income management with automation support
- Financial goal setting and planning tools
- Investment portfolio tracking (stocks, mutual funds, real estate)
- Comprehensive reports and analytics dashboard
- Local data persistence layer (database)
- Advanced security features (encryption, biometric authentication)
- Direct bank account integration

## Linting Rules

The project uses strict Flutter linting (analysis_options.yaml):
- `prefer_const_constructors`: Use const constructors where possible
- `prefer_final_fields`: Make fields final when they won't change
- `use_key_in_widget_constructors`: Always use keys in widgets
- `prefer_const_literals_to_create_immutables`: Use const for immutable collections
- `prefer_const_constructors_in_immutables`: Const constructors in immutable widgets
- `avoid_print`: Don't use print() for logging in production code

## Development Notes

- SDK Version: `>=2.19.4 <4.0.0`
- Uses Material Design 3 (`useMaterial3: true`)
- Package name: `fin_wise`
- The project is multi-platform enabled (Android, iOS, Linux, macOS, Windows, Web)
- Provider is configured but not yet fully utilized in current implementation
- Security and data privacy are critical considerations for financial data handling

### Architecture Patterns

**Current Implementation:**
- **Singleton Services**: `GoogleAuthService` and `GoogleSheetsService` use singleton pattern for consistent global state
- **Service Layer**: Clean separation between authentication (`google_auth_service.dart`), data fetching (`google_sheets_service.dart`), and UI
- **Model Layer**: Data classes with factory methods for parsing spreadsheet data (e.g., `NetworthData.fromRow()`)
- **Widget Composition**: Reusable, self-contained widgets (`NetworthChart`) for complex UI components

**Authentication Architecture:**
- Google OAuth 2.0 with scopes: `email`, `spreadsheets.readonly`, `drive.readonly`
- OAuth Client ID: `24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com`
- Silent sign-in on app startup for seamless user experience
- Read-only access to Google Sheets and Drive (security best practice)

**Data Flow:**
1. User authenticates via `GoogleAuthService.signIn()`
2. `GoogleSheetsService` fetches data from configured spreadsheet (ID: `YOUR_SPREADSHEET_ID`)
3. Raw spreadsheet data parsed into strongly-typed model objects (`NetworthData`)
4. UI widgets consume model data and render with charts and formatted currency values (€)

### Key Services

**GoogleAuthService** (`lib/services/google_auth_service.dart`):
- Singleton pattern for global auth state
- Methods: `signIn()`, `signOut()`, `signInSilently()`, `currentUser`, `authClient`
- Manages OAuth flow and provides authenticated HTTP client for API calls

**GoogleSheetsService** (`lib/services/google_sheets_service.dart`):
- Singleton pattern for API access
- Methods: `findSpreadsheetByName()`, `listSpreadsheets()`, `fetchSheetData()`, `fetchMultipleRanges()`, `getSpreadsheetMetadata()`, `fetchNetworthData()`
- Integrates with Google Sheets API v4 and Drive API v3

### Testing Considerations

- Widget tests template exists but needs expansion for implemented features
- **Recommended test coverage:**
  - Authentication flow tests (sign in, sign out, silent sign in)
  - Google Sheets API integration tests (mock API responses)
  - Data model parsing tests (`NetworthData.fromRow()` with various inputs)
  - Chart widget tests (data rendering, touch interactions)
  - UI navigation tests (home to chart navigation)
  - Error handling tests (network failures, auth failures)

### Known Limitations

- **No local data persistence**: All data fetched from Google Sheets on demand, no offline mode
- **No data caching**: Repeated fetches for same data
- **No encryption**: Local data not encrypted (currently no local storage)
- **Provider not utilized**: State management dependency added but not yet integrated
- **Limited error handling**: Basic error handling, needs improvement for production
- **No comprehensive tests**: Only template widget test exists
- **Hardcoded spreadsheet ID**: Configured in `app_config.dart`, not user-configurable
- **Single spreadsheet support**: No multi-spreadsheet or multi-user support yet
