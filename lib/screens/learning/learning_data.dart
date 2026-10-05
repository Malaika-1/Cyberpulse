import 'package:flutter/material.dart';

class LearningModule {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color accentColor;
  final List<String> topics;
  final bool available;

  const LearningModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.topics,
    this.available = true,
  });
}

const List<LearningModule> cyberPulseModules = [
  LearningModule(
    id: 'rfid_nfc',
    title: 'RFID / NFC',
    subtitle: 'Contactless Communication',
    description:
        'Learn how RFID and NFC systems work, how readers and tags '
        'communicate, and how PN532 is used in CyberPulse.',
    icon: Icons.contactless,
    accentColor: Color(0xFF26A69A),
    topics: [
      'RFID fundamentals',
      'NFC fundamentals',
      'RFID vs NFC',
      'Readers and tags',
      'UID concepts',
      'PN532',
      'Communication flow',
      'RFID in CyberPulse',
    ],
  ),

  LearningModule(
    id: 'infrared',
    title: 'Infrared',
    subtitle: 'IR Communication & Signals',
    description:
        'Understand infrared communication, transmitters, receivers, '
        'protocol concepts, and signal representation.',
    icon: Icons.wb_sunny_outlined,
    accentColor: Color(0xFFFF9800),
    topics: [
      'Infrared fundamentals',
      'IR transmitters',
      'IR receivers',
      'IR communication',
      'Modulation concepts',
      'IR protocols',
      'Signal representation',
      'IR in CyberPulse',
    ],
  ),

  LearningModule(
    id: 'sub_ghz',
    title: 'Sub-GHz RF',
    subtitle: 'Radio Frequency Communication',
    description:
        'Explore radio-frequency communication, frequency concepts, '
        'modulation, and the role of the CC1101 module.',
    icon: Icons.waves,
    accentColor: Color(0xFF42A5F5),
    topics: [
      'RF fundamentals',
      'Frequency',
      'Wavelength',
      'Modulation concepts',
      'ASK and FSK concepts',
      'CC1101',
      'Signal parameters',
      'RF in CyberPulse',
    ],
  ),

  LearningModule(
    id: 'wifi',
    title: 'Wi-Fi',
    subtitle: 'Wireless Networking',
    description:
        'Understand wireless networking concepts and how ESP32 uses '
        'Wi-Fi for communication and connectivity.',
    icon: Icons.wifi,
    accentColor: Color(0xFF7E57C2),
    topics: [
      'Wi-Fi fundamentals',
      'Wireless networks',
      'Access points',
      'Clients',
      'Channels',
      '2.4 GHz concepts',
      'ESP32 Wi-Fi',
      'Network communication',
    ],
  ),

  LearningModule(
    id: 'bluetooth',
    title: 'Bluetooth',
    subtitle: 'Short-Range Wireless',
    description:
        'Learn the fundamentals of Bluetooth and BLE communication '
        'and how ESP32 supports short-range wireless connectivity.',
    icon: Icons.bluetooth,
    accentColor: Color(0xFF5C6BC0),
    topics: [
      'Bluetooth fundamentals',
      'BLE',
      'Devices',
      'Advertising',
      'Connections',
      'ESP32 Bluetooth',
      'Wireless communication',
      'Bluetooth concepts',
    ],
  ),

  LearningModule(
    id: 'signal_fundamentals',
    title: 'Signal Fundamentals',
    subtitle: 'Understanding Signals',
    description:
        'Build the foundation needed to understand wireless signals, '
        'frequency, amplitude, modulation, and signal visualization.',
    icon: Icons.multiline_chart,
    accentColor: Color(0xFFAB47BC),
    topics: [
      'What is a signal?',
      'Frequency',
      'Amplitude',
      'Wavelength',
      'Phase',
      'Modulation',
      'Signal representation',
      'Signal visualization',
    ],
  ),

  LearningModule(
    id: 'hardware',
    title: 'CyberPulse Hardware',
    subtitle: 'Understand the Device',
    description:
        'Learn about the hardware components that make up CyberPulse '
        'and how the modules work together.',
    icon: Icons.memory,
    accentColor: Color(0xFFEF5350),
    topics: [
      'ESP32',
      'PN532',
      'CC1101',
      'IR transmitter',
      'IR receiver',
      'OLED display',
      'Buttons',
      'Power system',
    ],
  ),
];

LearningModule? getLearningModuleById(String id) {
  for (final module in cyberPulseModules) {
    if (module.id == id) {
      return module;
    }
  }

  return null;
}