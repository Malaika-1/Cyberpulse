import 'package:flutter/material.dart';

import 'ir_signal_detail_screen.dart';

class IRAnalysisScreen extends StatelessWidget {
  const IRAnalysisScreen({super.key});

  static final List<Map<String, dynamic>> dummySignals = [
    
    {
      'id': 'ir_002',
      'deviceName': 'TV',
      'buttonName': 'Power',
      'protocol': 'NEC',
      'hex': '0x20DF10EF',
      'frequency': 38,
      'rawLength': 32,
      'raw':
          '9000,4500,560,560,560,560,560,1690,560,560,560,1690,560,1690,560,560,560,560,560,1690,560,560,560,1690,560,560,560,560,560,1690,560,560,560,1690',
    },
    
  ];

  Map<String, List<Map<String, dynamic>>> _groupSignals() {
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    for (final signal in dummySignals) {
      final deviceName = signal['deviceName']?.toString() ?? 'Unknown Device';
      grouped.putIfAbsent(deviceName, () => []);
      grouped[deviceName]!.add(signal);
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grouped = _groupSignals();
    final devices = grouped.keys.toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        title: Text(
          'IR Analysis',
          style: TextStyle(color: theme.colorScheme.onSurface),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Captured IR Devices',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Dummy frontend data. Select a device to inspect saved IR buttons and waveforms.',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 22),

          ...devices.map((deviceName) {
            final signals = grouped[deviceName]!;
            final protocols = signals
                .map((e) => e['protocol']?.toString() ?? 'Unknown')
                .toSet()
                .join(', ');

            return _deviceCard(
              context,
              deviceName: deviceName,
              subtitle: '${signals.length} signals • Protocols: $protocols',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IRDeviceSignalsScreen(
                      deviceName: deviceName,
                      signals: signals,
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _deviceCard(
    BuildContext context, {
    required String deviceName,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    IconData icon = Icons.settings_remote;
    final lower = deviceName.toLowerCase();

    if (lower.contains('tv')) {
      icon = Icons.tv;
    } else if (lower.contains('ac')) {
      icon = Icons.ac_unit;
    } else if (lower.contains('fan')) {
      icon = Icons.wind_power;
    } else if (lower.contains('projector')) {
      icon = Icons.videocam;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: theme.colorScheme.primary,
              size: 34,
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deviceName,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    subtitle,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            Icon(
              Icons.arrow_forward_ios,
              size: 15,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}

class IRDeviceSignalsScreen extends StatelessWidget {
  final String deviceName;
  final List<Map<String, dynamic>> signals;

  const IRDeviceSignalsScreen({
    super.key,
    required this.deviceName,
    required this.signals,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final sortedSignals = [...signals];

    sortedSignals.sort((a, b) {
      final aName = a['buttonName']?.toString() ?? '';
      final bName = b['buttonName']?.toString() ?? '';
      return aName.compareTo(bName);
    });

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        title: Text(
          '$deviceName Signals',
          style: TextStyle(color: theme.colorScheme.onSurface),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            deviceName,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Select a button to view dummy protocol details and waveform.',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 22),

          ...sortedSignals.map((signal) {
            final buttonName = signal['buttonName']?.toString() ?? 'Button';
            final protocol = signal['protocol']?.toString() ?? 'Unknown';
            final rawLength = signal['rawLength']?.toString() ?? '0';

            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IRSignalDetailScreen(signal: signal),
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.touch_app,
                      color: theme.colorScheme.primary,
                      size: 31,
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            buttonName,
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            '$protocol • $rawLength pulses',
                            style: TextStyle(
                              color:
                                  theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Icon(
                      Icons.analytics_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}