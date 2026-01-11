import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/finance_data_provider.dart';
import '../models/portfolio_data.dart';
import '../services/google_sheets_service.dart';
import '../services/yahoo_finance_service.dart';
import '../services/app_settings_service.dart';
import '../widgets/settings_button.dart';

class PortfolioPage extends StatefulWidget {
  const PortfolioPage({super.key});

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

// Helper function to format currency
String formatCurrency(double number) {
  final settings = AppSettingsService();
  return settings.formatCurrency(number);
}

class _PortfolioPageState extends State<PortfolioPage> {
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final YahooFinanceService _yahooFinance = YahooFinanceService();
  List<PortfolioStock> _portfolio = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPortfolioData();
  }

  Future<void> _loadPortfolioData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Step 1: Fetch portfolio from Google Sheets
      final portfolioData = await _sheetsService.fetchPortfolioData();

      if (portfolioData != null && portfolioData.isNotEmpty) {
        // Step 2: Enrich with real-time data from Yahoo Finance
        final enrichedPortfolio = await _enrichWithRealTimeData(portfolioData);

        setState(() {
          _portfolio = enrichedPortfolio;
          _isLoading = false;
        });
      } else {
        // Fallback to demo data if Google Sheets is unavailable
        print('Using demo portfolio data for testing');
        final demoPortfolio = _getDemoPortfolio();
        final enrichedPortfolio = await _enrichWithRealTimeData(demoPortfolio);

        setState(() {
          _portfolio = enrichedPortfolio;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Fallback to demo data on error
      print('Error loading from Google Sheets, using demo data: $e');
      try {
        final demoPortfolio = _getDemoPortfolio();
        final enrichedPortfolio = await _enrichWithRealTimeData(demoPortfolio);

        setState(() {
          _portfolio = enrichedPortfolio;
          _isLoading = false;
        });
      } catch (e2) {
        setState(() {
          _errorMessage = 'Error loading portfolio: $e2';
          _isLoading = false;
        });
      }
    }
  }

  /// Get demo portfolio data for testing
  List<PortfolioStock> _getDemoPortfolio() {
    return [
      PortfolioStock(
        ticker: 'BY6.DE',
        companyName: 'Bayer AG',
        exchange: 'XETRA',
        balance: 0.0,
      ),
      PortfolioStock(
        ticker: 'SPYL.DE',
        companyName: 'SPDR MSCI Europe',
        exchange: 'XETRA',
        balance: 0.0,
      ),
    ];
  }

  /// Enrich portfolio stocks with real-time data from Yahoo Finance
  Future<List<PortfolioStock>> _enrichWithRealTimeData(
    List<PortfolioStock> stocks,
  ) async {
    final enrichedStocks = <PortfolioStock>[];

    for (var stock in stocks) {
      try {
        // Fetch quote data
        final quote = await _yahooFinance.fetchQuote(stock.ticker);

        // Fetch historical prices for mini chart
        final history = await _yahooFinance.fetchHistoricalPrices(stock.ticker);

        if (quote != null) {
          enrichedStocks.add(stock.copyWithRealTimeData(
            currentPrice: quote['price'],
            priceChange: quote['change'],
            priceChangePercent: quote['changePercent'],
            priceHistory: history,
          ));
        } else {
          // If Yahoo Finance fails, keep original stock data
          enrichedStocks.add(stock);
        }
      } catch (e) {
        print('Error enriching $stock.ticker: $e');
        // Keep original stock data on error
        enrichedStocks.add(stock);
      }
    }

    return enrichedStocks;
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF14161F),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF1E2432),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                size: 48,
                color: Color(0xFFB084CC),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'FinWise',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Loading your portfolio...',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: Color(0xFFB084CC),
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF14161F),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: _isLoading
                  ? _buildLoadingScreen()
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Color(0xFFFF6B6B),
                                  size: 64,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton(
                                  onPressed: _loadPortfolioData,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFB084CC),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _portfolio.isEmpty
                          ? const Center(
                              child: Text(
                                'No stocks in portfolio',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            )
                          : _buildPortfolioList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioList() {
    return ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (context, child) {
        return CustomScrollView(
          slivers: [
            // Header with reload and settings buttons
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Portfolio',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          onPressed: () async {
                            // Show loading snackbar
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text('Refreshing from Excel...'),
                                  ],
                                ),
                                backgroundColor: Color(0xFFB084CC),
                                duration: Duration(seconds: 30),
                              ),
                            );

                            // Force refresh from Excel
                            final provider = context.read<FinanceDataProvider>();
                            provider.invalidatePortfolio();
                            await provider.loadPortfolio(forceRefresh: true);
                            // Reload local state
                            _loadPortfolioData();

                            if (context.mounted) {
                              ScaffoldMessenger.of(context).hideCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Row(
                                    children: [
                                      Icon(Icons.check_circle, color: Colors.white, size: 20),
                                      SizedBox(width: 12),
                                      Text('Data refreshed from Excel'),
                                    ],
                                  ),
                                  backgroundColor: Color(0xFFB084CC),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                        const SettingsButton(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Stock list
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildStockCard(_portfolio[index]),
                  childCount: _portfolio.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStockCard(PortfolioStock stock) {
    // Use real-time data if available, otherwise use balance
    final displayPrice = stock.currentPrice ?? stock.balance;
    final priceChange = stock.priceChange ?? 0.0;
    final changePercent = stock.priceChangePercent ?? 0.0;

    final isPositive = changePercent >= 0;
    final priceColor = isPositive
        ? const Color(0xFF4ECDC4)
        : const Color(0xFFFF6B6B);

    // Background color based on change
    final backgroundColor = changePercent == 0
        ? const Color(0xFF6B7280) // Gray for no change
        : isPositive
            ? const Color(0xFF4ECDC4) // Mint for positive
            : const Color(0xFFFF6B6B); // Red for negative

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2432),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Stock icon/logo placeholder
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF2D3748),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                stock.ticker.substring(0, 1),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Stock info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stock.ticker,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stock.exchange,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  stock.companyName,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Mini chart with real-time historical data
          SizedBox(
            width: 80,
            height: 40,
            child: CustomPaint(
              painter: MiniChartPainter(
                color: priceColor,
                prices: stock.priceHistory,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Price and change
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  formatCurrency(displayPrice),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                changePercent == 0
                    ? '--'
                    : '${isPositive ? '+' : ''}${priceChange.toStringAsFixed(2)} (${isPositive ? '+' : ''}${changePercent.toStringAsFixed(2)}%)',
                style: TextStyle(
                  color: priceColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Custom painter for mini chart with real historical prices
class MiniChartPainter extends CustomPainter {
  final Color color;
  final List<double>? prices;

  MiniChartPainter({required this.color, this.prices});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // If we have real price data, draw it
    if (prices != null && prices!.isNotEmpty) {
      // Find min and max for scaling
      final minPrice = prices!.reduce((a, b) => a < b ? a : b);
      final maxPrice = prices!.reduce((a, b) => a > b ? a : b);
      final priceRange = maxPrice - minPrice;

      if (priceRange == 0) {
        // If all prices are the same, draw a horizontal line
        final path = Path();
        path.moveTo(0, size.height * 0.5);
        path.lineTo(size.width, size.height * 0.5);
        canvas.drawPath(path, paint);
        return;
      }

      // Draw the price line
      final path = Path();
      for (int i = 0; i < prices!.length; i++) {
        final x = (i / (prices!.length - 1)) * size.width;
        // Invert y because canvas y increases downward
        final normalizedPrice = (prices![i] - minPrice) / priceRange;
        final y = size.height - (normalizedPrice * size.height);

        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      canvas.drawPath(path, paint);
    } else {
      // Draw a simple placeholder line chart
      final path = Path();
      path.moveTo(0, size.height * 0.5);
      path.lineTo(size.width * 0.2, size.height * 0.3);
      path.lineTo(size.width * 0.4, size.height * 0.6);
      path.lineTo(size.width * 0.6, size.height * 0.4);
      path.lineTo(size.width * 0.8, size.height * 0.2);
      path.lineTo(size.width, size.height * 0.5);

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(MiniChartPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.prices != prices;
  }
}
