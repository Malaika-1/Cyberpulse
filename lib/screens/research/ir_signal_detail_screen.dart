import 'package:flutter/material.dart';

class IRSignalDetailScreen extends StatelessWidget {
  final Map<String, dynamic> signal;

  const IRSignalDetailScreen({
    super.key,
    required this.signal,
  });

  List<int> _parseRaw(String raw) {
    if (raw.isEmpty) return [];

    return raw
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final deviceName = signal['deviceName']?.toString() ?? 'Unknown Device';
    final buttonName = signal['buttonName']?.toString() ?? 'Unknown Button';
    final protocol = signal['protocol']?.toString() ?? 'Unknown';
    final hex = signal['hex']?.toString() ?? 'N/A';
    final frequency = signal['frequency']?.toString() ?? '38';
    final rawLength = signal['rawLength']?.toString() ?? '0';
    final raw = signal['raw']?.toString() ?? '';

    final rawValues = _parseRaw(raw);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        title: Text(
          'Signal Details',
          style: TextStyle(color: theme.colorScheme.onSurface),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '$deviceName - $buttonName',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Captured IR signal analysis and educational waveform.',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 22),

          _infoGrid(
            context,
            items: [
              _InfoItem('Protocol', protocol),
              _InfoItem('HEX', hex),
              _InfoItem('Frequency', '$frequency kHz'),
              _InfoItem('Raw Pulses', rawLength),
            ],
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Raw Signal Waveform'),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
              ),
            ),
            child: rawValues.isEmpty
                ? Text(
                    'No raw signal data found.',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: CustomPaint(
                      size: Size(
                        _waveWidth(rawValues),
                        150,
                      ),
                      painter: IRWaveformPainter(
                        values: rawValues,
                        primary: theme.colorScheme.primary,
                        textColor: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Educational Explanation'),

          const SizedBox(height: 12),

          _learningBox(
            context,
            protocol: protocol,
            rawValues: rawValues,
          ),

          const SizedBox(height: 24),

          _sectionTitle(context, 'Raw Values'),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              raw.isEmpty ? 'No raw data' : raw,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _waveWidth(List<int> values) {
    double width = 0;

    for (final value in values) {
      width += (value / 80).clamp(8, 90);
    }

    return width < 320 ? 320 : width + 20;
  }

  Widget _sectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);

    return Text(
      title,
      style: TextStyle(
        color: theme.colorScheme.onSurface,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _infoGrid(BuildContext context, {required List<_InfoItem> items}) {
    final theme = Theme.of(context);

    return GridView.builder(
      itemCount: items.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.9,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item.label,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _learningBox(
    BuildContext context, {
    required String protocol,
    required List<int> rawValues,
  }) {
    final theme = Theme.of(context);

    String explanation =
        'This IR signal is represented as timed pulses. The waveform shows alternating marks and spaces. A mark means the IR LED is transmitting, while a space means there is a pause. Different timing patterns encode different remote-control commands.';

    if (protocol.toUpperCase().contains('NEC')) {
      explanation =
          'This signal appears to use the NEC protocol. NEC signals usually begin with a long leader pulse followed by encoded address and command bits. Short and long spaces are used to represent binary 0 and 1 values.';
    } else if (protocol.toUpperCase().contains('SONY')) {
      explanation =
          'This signal appears to use a Sony IR protocol. Sony protocols use timed pulse widths to encode command and device information.';
    } else if (protocol.toUpperCase().contains('RC5') ||
        protocol.toUpperCase().contains('RC6')) {
      explanation =
          'This signal appears to use a Philips RC protocol. These protocols commonly use Manchester-style encoding where timing transitions represent data bits.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.school_outlined,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$explanation\n\nTotal captured timing values: ${rawValues.length}. Frequency: usually 38 kHz for common IR remotes.',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoItem {
  final String label;
  final String value;

  _InfoItem(this.label, this.value);
}

class IRWaveformPainter extends CustomPainter {
  final List<int> values;
  final Color primary;
  final Color textColor;

  IRWaveformPainter({
    required this.values,
    required this.primary,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final markPaint = Paint()
      ..color = primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final spacePaint = Paint()
      ..color = textColor.withValues(alpha: 0.28)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final axisPaint = Paint()
      ..color = textColor.withValues(alpha: 0.15)
      ..strokeWidth = 1;

    final highY = size.height * 0.32;
    final lowY = size.height * 0.68;
    final startX = 10.0;

    canvas.drawLine(
      Offset(startX, lowY + 22),
      Offset(size.width - 10, lowY + 22),
      axisPaint,
    );

    double x = startX;
    bool isMark = true;

    for (int i = 0; i < values.length; i++) {
      final duration = values[i];

      final segmentWidth = (duration / 80).clamp(8, 90).toDouble();
      final y = isMark ? highY : lowY;
      final paint = isMark ? markPaint : spacePaint;

      canvas.drawLine(
        Offset(x, y),
        Offset(x + segmentWidth, y),
        paint,
      );

      if (i < values.length - 1) {
        final nextY = isMark ? lowY : highY;
        canvas.drawLine(
          Offset(x + segmentWidth, y),
          Offset(x + segmentWidth, nextY),
          paint,
        );
      }

      if (i < 8) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: '$durationµs',
            style: TextStyle(
              color: textColor.withValues(alpha: 0.55),
              fontSize: 9,
            ),
          ),
          textDirection: TextDirection.ltr,
        );

        textPainter.layout();

        textPainter.paint(
          canvas,
          Offset(x, lowY + 28),
        );
      }

      x += segmentWidth;
      isMark = !isMark;
    }
  }

  @override
  bool shouldRepaint(covariant IRWaveformPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.primary != primary ||
        oldDelegate.textColor != textColor;
  }
}