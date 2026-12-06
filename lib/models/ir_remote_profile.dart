
class IrRemoteProfile {
  final String id;
  final String deviceId;
  final String brand;
  final String category;
  final String model;
  final String sourceFile;
  final List<IrRemoteButton> buttons;

  IrRemoteProfile({
    required this.id,
    required this.deviceId,
    required this.brand,
    required this.category,
    required this.model,
    required this.sourceFile,
    required this.buttons,
  });

  factory IrRemoteProfile.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    final buttons = <IrRemoteButton>[];
    final buttonsData = data['buttons'];

    if (buttonsData is List) {
      for (final item in buttonsData) {
        if (item is Map) {
          buttons.add(
            IrRemoteButton.fromMap(
              Map<dynamic, dynamic>.from(item),
            ),
          );
        }
      }
    } else if (buttonsData is Map) {
      buttonsData.forEach((key, value) {
        if (value is Map) {
          buttons.add(
            IrRemoteButton.fromMap(
              Map<dynamic, dynamic>.from(value),
            ),
          );
        }
      });
    }

    return IrRemoteProfile(
      id: id,
      deviceId: data['device_id']?.toString() ?? id,
      brand: data['brand']?.toString() ?? 'Unknown',
      category: data['category']?.toString() ?? 'Other',
      model: data['model']?.toString() ?? 'Unknown Model',
      sourceFile: data['source_file']?.toString() ?? '',
      buttons: buttons,
    );
  }
}

class IrRemoteButton {
  final String name;
  final String type;

  // Parsed IR fields
  final String protocol;
  final String address;
  final String command;

  // Raw IR frequency
  // frequency is retained in Hz for compatibility with IrService.
  final int frequency;
  final double frequencyHz;
  final double frequencyKHz;

  // Raw IR data
  final double dutyCycle;
  final List<int> data;
  final int rawLength;

  // Additional database metadata
  final String comments;
  final Map<String, dynamic> extraFields;

  IrRemoteButton({
    required this.name,
    required this.type,
    this.protocol = '',
    this.address = '',
    this.command = '',
    this.frequency = 0,
    this.frequencyHz = 0,
    this.frequencyKHz = 0,
    this.dutyCycle = 0,
    this.data = const [],
    this.rawLength = 0,
    this.comments = '',
    this.extraFields = const {},
  });

  factory IrRemoteButton.fromMap(
    Map<dynamic, dynamic> data,
  ) {
    final rawData = data['data'];

    final timings = rawData is List
        ? rawData.map((value) => _toInt(value)).toList()
        : <int>[];

    // Prefer the explicitly stored Hz value.
    // Fall back to the original frequency field.
    // If only kHz is available, convert it to Hz.
    final storedFrequencyHz = _toDouble(
      data['frequency_hz'] ?? data['frequency'],
    );

    final storedFrequencyKHz = _toDouble(
      data['frequency_khz'],
    );

    final resolvedFrequencyHz = storedFrequencyHz > 0
        ? storedFrequencyHz
        : storedFrequencyKHz * 1000;

    final resolvedFrequencyKHz = storedFrequencyKHz > 0
        ? storedFrequencyKHz
        : resolvedFrequencyHz / 1000;

    final knownKeys = <String>{
      'name',
      'type',
      'protocol',
      'address',
      'command',
      'frequency',
      'frequency_hz',
      'frequency_khz',
      'duty_cycle',
      'data',
      'raw_length',
      'comments',
      'comment',
      'extra_fields',
    };

    final extras = <String, dynamic>{};

    data.forEach((key, value) {
      final keyString = key.toString();

      if (!knownKeys.contains(keyString)) {
        extras[keyString] = value;
      }
    });

    final explicitExtras = data['extra_fields'];

    if (explicitExtras is Map) {
      explicitExtras.forEach((key, value) {
        extras[key.toString()] = value;
      });
    }

    return IrRemoteButton(
      name: data['name']?.toString() ?? 'Unknown Button',
      type: data['type']?.toString() ?? 'unknown',

      // Parsed protocol information
      protocol: data['protocol']?.toString() ?? '',
      address: data['address']?.toString() ?? '',
      command: data['command']?.toString() ?? '',

      // Frequency in both units
      frequency: resolvedFrequencyHz.round(),
      frequencyHz: resolvedFrequencyHz,
      frequencyKHz: resolvedFrequencyKHz,

      // Raw signal information
      dutyCycle: _toDouble(data['duty_cycle']),
      data: timings,
      rawLength: _toInt(data['raw_length']) > 0
          ? _toInt(data['raw_length'])
          : timings.length,

      // Additional metadata
      comments: (
        data['comments'] ?? data['comment'] ?? ''
      ).toString(),
      extraFields: extras,
    );
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(
          value?.toString().trim() ?? '',
        ) ??
        0;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(
          value?.toString().trim() ?? '',
        ) ??
        0.0;
  }

  bool get isRaw => type.toLowerCase() == 'raw';

  bool get isParsed => type.toLowerCase() == 'parsed';

  bool get hasRawData => isRaw && data.isNotEmpty;

  bool get hasParsedData =>
      isParsed &&
      protocol.isNotEmpty &&
      address.isNotEmpty &&
      command.isNotEmpty;
}
