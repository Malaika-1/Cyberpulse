class RfSavedRemote {
  final String id;
  final String name;
  final String brand;
  final String category;
  final String source;
  final DateTime createdAt;
  final List<RfSavedButton> buttons;

  const RfSavedRemote({
    required this.id,
    required this.name,
    required this.brand,
    this.category = 'subghz',
    this.source = 'manual',
    required this.createdAt,
    this.buttons = const [],
  });

  factory RfSavedRemote.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    final buttons = <RfSavedButton>[];
    final buttonData = data['buttons'];

    if (buttonData is Map) {
      buttonData.forEach((key, value) {
        if (value is Map) {
          buttons.add(
            RfSavedButton.fromMap(
              key.toString(),
              Map<dynamic, dynamic>.from(value),
            ),
          );
        }
      });
    }

    final timestamp = data['created_at'];

    return RfSavedRemote(
      id: id,
      name: data['name']?.toString() ?? 'Unnamed Remote',
      brand: data['brand']?.toString() ?? 'Unknown',
      category: data['category']?.toString() ?? 'subghz',
      source: data['source']?.toString() ?? 'manual',
      createdAt: timestamp is num
          ? DateTime.fromMillisecondsSinceEpoch(timestamp.toInt())
          : DateTime.now(),
      buttons: buttons,
    );
  }
}

class RfSavedButton {
  final String id;
  final String name;
  final bool learned;
  final String requestId;
  final String status;
  final int captureId;
  final String captureType;
  final String protocol;
  final double frequencyMhz;
  final int frequency; // Maps to frequency_hz
  final String preset;
  final String modulation;
  final double rxBandwidthKhz;
  final bool decodedValueAvailable;
  final int bit;
  final String value;
  final int repeat;
  final int te;
  final int rawLength;
  final int rawDataLength;
  final int rawChunkCount;
  final int rawChunkSize;
  final String rawDataRef;
  final int frameCount;
  final int consensusFrames;
  final double averageRssiDbm;
  final double strongestRssiDbm;
  final int droppedCallbacks;
  final int captureDurationMs;
  final String captureQuality;
  final bool captureComplete;
  final Map<String, dynamic> metadata;

  const RfSavedButton({
    required this.id,
    required this.name,
    this.learned = false,
    this.requestId = '',
    this.status = '',
    this.captureId = 0,
    this.captureType = '',
    this.protocol = '',
    this.frequencyMhz = 0.0,
    this.frequency = 0,
    this.preset = '',
    this.modulation = '',
    this.rxBandwidthKhz = 0.0,
    this.decodedValueAvailable = false,
    this.bit = 0,
    this.value = '',
    this.repeat = 0,
    this.te = 0,
    this.rawLength = 0,
    this.rawDataLength = 0,
    this.rawChunkCount = 0,
    this.rawChunkSize = 0,
    this.rawDataRef = '',
    this.frameCount = 0,
    this.consensusFrames = 0,
    this.averageRssiDbm = 0.0,
    this.strongestRssiDbm = 0.0,
    this.droppedCallbacks = 0,
    this.captureDurationMs = 0,
    this.captureQuality = '',
    this.captureComplete = false,
    this.metadata = const {},
  });

  factory RfSavedButton.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    final freqHz = _toInt(data['frequency_hz'] ?? data['frequency']);
    final freqMhzRaw = _toDouble(data['frequency_mhz']);
    final computedFreqMhz =
        freqMhzRaw > 0 ? freqMhzRaw : (freqHz > 0 ? freqHz / 1000000.0 : 0.0);

    final valStr = (data['value'] ?? data['key'] ?? '').toString();
    final hasDecoded = data['decoded_value_available'] == true ||
        (valStr.isNotEmpty &&
            (data['capture_type']?.toString().toLowerCase() == 'decoded'));

    return RfSavedButton(
      id: id,
      name: (data['button_name'] ?? data['name'] ?? 'Button').toString(),
      learned: data['learned'] == true || data['status']?.toString() == 'success',
      requestId: data['request_id']?.toString() ?? '',
      status: data['status']?.toString() ?? '',
      captureId: _toInt(data['capture_id']),
      captureType: data['capture_type']?.toString() ?? '',
      protocol: data['protocol']?.toString() ?? '',
      frequencyMhz: computedFreqMhz,
      frequency: freqHz,
      preset: data['preset']?.toString() ?? '',
      modulation: data['modulation']?.toString() ??
          (data['metadata'] is Map
              ? data['metadata']['modulation']?.toString() ?? ''
              : ''),
      rxBandwidthKhz: _toDouble(data['rx_bandwidth_khz']),
      decodedValueAvailable: hasDecoded,
      bit: _toInt(data['bit'] ?? data['bits']),
      value: valStr,
      repeat: _toInt(data['repeat']),
      te: _toInt(data['te']),
      rawLength: _toInt(data['raw_length']),
      rawDataLength: _toInt(data['raw_data_length']),
      rawChunkCount: _toInt(data['raw_chunk_count']),
      rawChunkSize: _toInt(data['raw_chunk_size']),
      rawDataRef: data['raw_data_ref']?.toString() ?? '',
      frameCount: _toInt(data['frame_count']),
      consensusFrames: _toInt(data['consensus_frames']),
      averageRssiDbm: _toDouble(data['average_rssi_dbm']),
      strongestRssiDbm: _toDouble(data['strongest_rssi_dbm']),
      droppedCallbacks: _toInt(data['dropped_callbacks']),
      captureDurationMs: _toInt(data['capture_duration_ms']),
      captureQuality: data['capture_quality']?.toString() ?? '',
      captureComplete: data['capture_complete'] == true,
      metadata: data['metadata'] is Map
          ? Map<String, dynamic>.from(data['metadata'])
          : {},
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'button_id': id,
      'button_name': name,
      'name': name,
      'learned': learned,
      'request_id': requestId,
      'status': status,
      'capture_id': captureId,
      'capture_type': captureType,
      'protocol': protocol,
      'frequency_mhz': frequencyMhz,
      'frequency_hz': frequency,
      'frequency': frequency,
      'preset': preset,
      'modulation': modulation,
      'rx_bandwidth_khz': rxBandwidthKhz,
      'decoded_value_available': decodedValueAvailable,
      'bit': bit,
      'value': value,
      'repeat': repeat,
      'te': te,
      'raw_length': rawLength,
      'raw_data_length': rawDataLength,
      'raw_chunk_count': rawChunkCount,
      'raw_chunk_size': rawChunkSize,
      'raw_data_ref': rawDataRef,
      'frame_count': frameCount,
      'consensus_frames': consensusFrames,
      'average_rssi_dbm': averageRssiDbm,
      'strongest_rssi_dbm': strongestRssiDbm,
      'dropped_callbacks': droppedCallbacks,
      'capture_duration_ms': captureDurationMs,
      'capture_quality': captureQuality,
      'capture_complete': captureComplete,
      'metadata': metadata,
    };
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}