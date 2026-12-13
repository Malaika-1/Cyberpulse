class IrAppliance {
  final String id;
  final String name;
  final String type;
  final Map<String, IrButton> buttons;

  IrAppliance({
    required this.id,
    required this.name,
    required this.type,
    required this.buttons,
  });

  factory IrAppliance.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    final buttons = <String, IrButton>{};

    final buttonsData = data['buttons'];

    if (buttonsData is Map) {
      buttonsData.forEach((key, value) {
        if (value is Map) {
          buttons[key.toString()] = IrButton.fromMap(
            key.toString(),
            Map<dynamic, dynamic>.from(value),
          );
        }
      });
    }

    return IrAppliance(
      id: id,
      name: data['name']?.toString() ?? 'Unnamed Appliance',
      type: data['type']?.toString() ?? 'Other',
      buttons: buttons,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type,
    };
  }
}

class IrButton {
  final String id;
  final String name;
  final String captureId;
  final String captureType;
  final String protocol;
  final String protocolId;
  final int bits;
  final String value;
  final int frequency;
  final int stateLength;
  final List<dynamic> stateData;
  final int rawLength;
  final String raw;
  final List<int> rawData;
  final int capturedAt;
  final String deviceId;

  IrButton({
    required this.id,
    required this.name,
    required this.captureId,
    required this.captureType,
    required this.protocol,
    required this.protocolId,
    required this.bits,
    required this.value,
    required this.frequency,
    required this.stateLength,
    required this.stateData,
    required this.rawLength,
    required this.raw,
    required this.rawData,
    required this.capturedAt,
    required this.deviceId,
  });

  factory IrButton.fromMap(
    String id,
    Map<dynamic, dynamic> data,
  ) {
    final rawSource = data['rawData'] ?? data['raw'];
    final parsedRawList = <int>[];
    String rawString = '';

    if (rawSource is List) {
      for (final item in rawSource) {
        final v = int.tryParse(item?.toString().trim() ?? '');
        if (v != null) parsedRawList.add(v);
      }
      rawString = parsedRawList.join(',');
    } else if (rawSource != null) {
      rawString = rawSource.toString().trim();
      if (rawString.isNotEmpty) {
        for (final part in rawString.split(',')) {
          final v = int.tryParse(part.trim());
          if (v != null) parsedRawList.add(v);
        }
      }
    }

    final parsedRawLength = int.tryParse(
          data['rawLength']?.toString() ?? '',
        ) ??
        parsedRawList.length;

    return IrButton(
      id: id,
      name: data['buttonName']?.toString() ??
          data['name']?.toString() ??
          'IR Button',
      captureId: data['captureId']?.toString() ?? '',
      captureType: data['captureType']?.toString() ?? '',
      protocol: data['protocol']?.toString() ?? '',
      protocolId: data['protocolId']?.toString() ?? '',
      bits: int.tryParse(data['bits']?.toString() ?? '') ?? 0,
      value: data['value']?.toString() ?? '',
      frequency: int.tryParse(data['frequency']?.toString() ?? '') ?? 0,
      stateLength: int.tryParse(data['stateLength']?.toString() ?? '') ?? 0,
      stateData: data['stateData'] is List
          ? List<dynamic>.from(data['stateData'])
          : [],
      rawLength: parsedRawLength,
      raw: rawString,
      rawData: parsedRawList,
      capturedAt: int.tryParse(data['capturedAt']?.toString() ?? '') ?? 0,
      deviceId: data['deviceId']?.toString() ?? '',
    );
  }
}