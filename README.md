# FinWise

FinWise is a comprehensive and user-friendly mobile application designed to empower individuals in managing their personal finances with ease and confidence. With its intuitive interface and powerful features, FinWise aims to provide users with the tools and insights they need to make informed financial decisions and achieve their financial goals.

## Key Features

### 1. Expense Tracking and Budgeting
FinWise allows users to track their expenses effortlessly, categorizing them for better visibility and analysis. The app provides a budgeting feature that enables users to set spending limits, monitor progress against planned budgets with visual indicators, and stay on track with their financial goals.

**Expense Categories:**
- **Life Expenses**: Variable day-to-day costs
- **Fixed Expenses**: Rent, bills, and recurring costs
- **Loans**: Comprehensive apartment loan calculator with advanced features

#### Apartment Loan Calculator
A professional mortgage calculator with advanced features:
- **Apartment Price & Down Payment**: Input total price and down payment percentage with auto-calculated loan amount
- **Flexible Early Payments**: Schedule one-time early payments at specific months
- **Two Payment Strategies**:
  - **Reduce Term**: Pay off the loan faster while keeping the same monthly payment
  - **Reduce Payment**: Lower monthly payments after early payments while maintaining the loan term
- **Comprehensive Amortization Table**: Month-by-month breakdown of principal, interest, and remaining balance
- **Interactive Charts**:
  - Balance over time with three scenario comparison
  - Time savings visualization with bracket annotations
  - Principal vs interest breakdown
- **Detailed Comparison**: Side-by-side analysis of all three scenarios showing time saved and interest saved

### 2. Income Management
Users can conveniently add and manage their income sources with support for multiple currencies (EUR, USD, RSD). Income values are automatically converted and stored in a standardized format while being displayed in the user's preferred currency.

### 3. Multi-Currency Support
- **Three Currency Options**: EUR (€), USD ($), and RSD
- **Automatic Conversion**: All values are stored in EUR and automatically converted to the selected currency for display
- **Real-time Exchange Rates**: Currency conversions use accurate exchange rates (EUR: 1.0, USD: 1.08, RSD: 117.0)
- **Smart Input**: Users can input values in their preferred currency, which are automatically converted to EUR before saving

### 4. Privacy Mode
- **Hide Sensitive Values**: Toggle to hide all financial values with **** for privacy when sharing screen or in public
- **Percentage Visibility**: Important percentages remain visible even when values are hidden
- **Instant Toggle**: Privacy can be enabled/disabled instantly from the settings menu

### 5. Investment Portfolio Tracking
FinWise enables users to keep track of their investment portfolios with real-time data:
- **Real-time Stock Prices**: Integration with Yahoo Finance API for live stock quotes
- **Price History Charts**: Visual representation of 7-day price trends
- **Portfolio Performance**: Track price changes and percentage movements
- **Multiple Assets**: Support for stocks, ETFs, and other securities

### 6. Net Worth Calculation and Visualization
FinWise calculates and tracks users' net worth, providing a holistic view of their financial standing:
- **Interactive Charts**: Beautiful line charts showing net worth trends over time
- **Multi-Metric Views**: Analyze all metrics (Incomes, Savings, Portfolio, Assets, Expenses, Life expenses, Net Worth)
- **Time Period Selection**: View data across different time periods (1W, 1M, 6M, 1Y, All)
- **Data History**: Detailed historical data with clickable entries that highlight corresponding points on graphs

### 7. Advanced Analytics
The app offers comprehensive reports and visualizations:
- **Net Worth Breakdown**: Visual breakdown of assets (Savings, Portfolio, Assets)
- **Budget Progress**: Real-time tracking of actual vs. planned expenses with color-coded indicators
- **Interactive Graphs**: Touch-enabled charts that show detailed tooltips and allow data point selection
- **Vertical Line Indicators**: Selected data points are highlighted with dashed vertical lines on graphs
- **Multiple Chart Types**: Line charts, pie charts, and bar charts for different data visualizations

### 8. Goal Setting and Planning
Track progress towards financial goals with visual indicators:
- **Budget Goals**: Set planned budgets for life expenses and monitor adherence
- **Progress Visualization**: Circular progress indicators showing goal completion percentage
- **Color-coded Status**: Green for on-track, yellow for warning, red for over-budget

### 9. Google Sheets Integration
- **Cloud Storage**: All financial data stored in Google Sheets for easy access and backup
- **Google Sign-In**: Secure authentication using Google OAuth 2.0
- **Automatic Sync**: Real-time data synchronization with Google Sheets

### 10. Security and Privacy
FinWise prioritizes the security and privacy of users' financial data:
- **OAuth 2.0 Authentication**: Secure Google authentication
- **Read-only Access**: App uses read-only scopes for enhanced security
- **Privacy Mode**: Built-in feature to hide sensitive financial information
- **No Local Storage**: Financial data is not stored locally on the device

## Technical Features

- **Cross-Platform**: Built with Flutter for Android, iOS, and other platforms
- **Responsive Design**: Adaptive layouts that work on phones and tablets
- **Dark Mode Optimized**: Beautiful dark theme (#14161F background, #1E2432 cards)
- **Material Design 3**: Modern UI following latest Material Design guidelines
- **Bottom Navigation**: Easy navigation between main sections (Incomes, Expenses, Analytics, Goal, Portfolio)

## Recent Updates

### Apartment Loan Calculator (Latest)
- **Complete loan calculator** with apartment price and down payment percentage input
- **Flexible early payment scheduling** - add multiple one-time payments at specific months
- **Dual strategy comparison**:
  - Reduce Term: Pay off faster, save time
  - Reduce Payment: Lower monthly cost, same duration
- **Three-scenario visualization** on interactive charts with time difference brackets
- **Full amortization tables** showing month-by-month payment breakdown
- **Smart calculations** that recalculate payments dynamically for reduce payment strategy
- **Visual indicators** for early payment months with orange highlights
- **Professional UI** matching app design with color-coded strategies

### Currency Configuration & Privacy
- Added multi-currency support (EUR, USD, RSD)
- Implemented privacy mode to hide financial values
- All graphs and statistics now respect currency settings
- Immediate updates when currency or privacy settings change
- Bottom navigation added to Incomes and Expenses pages
- Interactive data history with graph synchronization

### Data History Selection
- Click on any data history entry to highlight it
- Vertical dashed line appears on graph at selected date
- Automatic scrolling to keep selected entry visible
- Touch graph to select and highlight corresponding history entry

## Getting Started

### Prerequisites
- Flutter SDK (>=2.19.4 <4.0.0)
- Android Studio / Xcode for mobile development
- Google account for authentication

### Installation
1. Clone the repository
2. Run `flutter pub get` to install dependencies
3. Configure Google OAuth credentials
4. Run `flutter run` to start the app

## Dependencies

- `google_sign_in`: Google OAuth authentication
- `googleapis`: Google Sheets API integration
- `fl_chart`: Interactive charts and data visualization
- `http`: Yahoo Finance API integration
- `shared_preferences`: Local settings storage
- `intl`: Number formatting and localization

FinWise aims to empower individuals of all financial backgrounds to take control of their money, make informed decisions, and work towards achieving their financial aspirations. By providing a comprehensive set of features and insightful analytics, FinWise strives to be the go-to app for managing personal finances, helping users navigate their financial journey with confidence.
