
class RfProfile {
  final String id;
  final String deviceId;
  final String brand;
  final String category;
  final String model;
  final String sourceFile;
  final List<RfSignal> signals;

  RfProfile({
    required this.id,
    required this.deviceId,
    required this.brand,
    required this.category,
    required this.model,
    required this.sourceFile,
    required this.signals,
  });

  factory RfProfile.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    final signals = <RfSignal>[];
    final signalData = data['signals'];

    if (signalData is List) {
      for (var i = 0; i < signalData.length; i++) {
        final item = signalData[i];
        if (item is Map) {
          signals.add(
            RfSignal.fromMap(
              i,
              Map<dynamic, dynamic>.from(item),
            ),
          );
        }
      }
    } else if (signalData is Map) {
      signalData.forEach((key, value) {
        if (value is Map) {
          signals.add(
            RfSignal.fromMap(
              int.tryParse(key.toString()) ?? signals.length,
              Map<dynamic, dynamic>.from(value),
            ),
          );
        }
      });
    }

    return RfProfile(
      id: id,
      deviceId: data['device_id']?.toString() ?? id,
      brand: data['brand']?.toString() ?? 'Unknown',
      category: data['category']?.toString() ?? 'Other',
      model: data['model']?.toString() ?? 'Unknown',
      sourceFile: data['source_file']?.toString() ?? '',
      signals: signals,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'device_id': deviceId,
      'brand': brand,
      'category': category,
      'model': model,
      'source_file': sourceFile,
      'signal_count': signals.length,
      'signals': signals.map((s) => s.toMap()).toList(),
    };
  }
}

class RfSignal {
  final int index;
  final String type;
  final String protocol;
  final String key;
  final int frequency;
  final String preset;
  final int bit;
  final int repeat;
  final int te;
  final int rawLength;
  final int rawDataLength;
  final int rawChunkCount;
  final int rawChunkSize;
  final String rawDataRef;
  final Map<String, dynamic> metadata;

  RfSignal({
    required this.index,
    required this.type,
    required this.protocol,
    required this.key,
    required this.frequency,
    required this.preset,
    required this.bit,
    required this.repeat,
    required this.te,
    required this.rawLength,
    required this.rawDataLength,
    required this.rawChunkCount,
    required this.rawChunkSize,
    required this.rawDataRef,
    required this.metadata,
  });

  factory RfSignal.fromMap(
    int index,
    Map<dynamic, dynamic> data,
  ) {
    final metadataData = data['metadata'];

    return RfSignal(
      index: index,
      type: data['type']?.toString() ?? 'unknown',
      protocol: data['protocol']?.toString() ?? '',
      key: data['key']?.toString() ?? '',
      frequency: _toInt(
        data['frequency_hz'] ?? data['frequency'],
      ),
      preset: data['preset']?.toString() ?? '',
      bit: _toInt(data['bit']),
      repeat: _toInt(data['repeat']),
      te: _toInt(data['te']),
      rawLength: _toInt(data['raw_length']),
      rawDataLength: _toInt(data['raw_data_length']),
      rawChunkCount: _toInt(data['raw_chunk_count']),
      rawChunkSize: _toInt(data['raw_chunk_size']),
      rawDataRef: data['raw_data_ref']?.toString() ?? '',
      metadata: metadataData is Map
          ? Map<String, dynamic>.from(metadataData)
          : {},
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'protocol': protocol,
      'key': key,
      'frequency': frequency,
      'preset': preset,
      'bit': bit,
      'repeat': repeat,
      'te': te,
      'raw_length': rawLength,
      'raw_data_length': rawDataLength,
      'raw_chunk_count': rawChunkCount,
      'raw_chunk_size': rawChunkSize,
      'raw_data_ref': rawDataRef,
      'metadata': metadata,
    };
  }

  bool get isRaw =>
      type.toLowerCase() == 'raw' ||
      protocol.toUpperCase() == 'RAW';

  bool get isDecoded => !isRaw;

  bool get hasRawData =>
      isRaw && rawDataRef.isNotEmpty && rawChunkCount > 0;

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
