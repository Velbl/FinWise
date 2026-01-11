import 'package:flutter/material.dart';
import '../services/app_settings_service.dart';

/// Settings button widget for top-right corner
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsService();

    return PopupMenuButton<String>(
      icon: const Icon(
        Icons.settings,
        color: Colors.white,
        size: 24,
      ),
      color: const Color(0xFF1E2432),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      offset: const Offset(0, 50),
      itemBuilder: (context) => [
        // Currency selector
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Currency',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              ...Currency.values.map((currency) {
                final isSelected = settings.currency == currency;
                return InkWell(
                  onTap: () {
                    settings.setCurrency(currency);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(
                              color: const Color(0xFF4ECDC4),
                              width: 1,
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Text(
                          currency.symbol == currency.code
                              ? currency.code
                              : '${currency.symbol} ${currency.code}',
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFF4ECDC4)
                                : Colors.white,
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        if (isSelected) ...[
                          const Spacer(),
                          const Icon(
                            Icons.check,
                            color: Color(0xFF4ECDC4),
                            size: 18,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const Divider(
                color: Colors.white24,
                height: 24,
                thickness: 1,
              ),
            ],
          ),
        ),
        // Hide values toggle
        PopupMenuItem<String>(
          enabled: false,
          child: InkWell(
            onTap: () {
              settings.toggleHideValues();
              Navigator.pop(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              decoration: BoxDecoration(
                color: settings.hideValues
                    ? const Color(0xFF4ECDC4).withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: settings.hideValues
                    ? Border.all(
                        color: const Color(0xFF4ECDC4),
                        width: 1,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  Icon(
                    settings.hideValues
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: settings.hideValues
                        ? const Color(0xFF4ECDC4)
                        : Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    settings.hideValues ? 'Show Values' : 'Hide Values',
                    style: TextStyle(
                      color: settings.hideValues
                          ? const Color(0xFF4ECDC4)
                          : Colors.white,
                      fontSize: 14,
                      fontWeight: settings.hideValues
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
