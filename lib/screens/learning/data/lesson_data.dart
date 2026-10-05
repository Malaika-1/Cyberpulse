import 'package:flutter/material.dart';

import '../models/lesson_model.dart';

const List<LearningLesson> learningLessons = [
  // ============================================================
  // RFID / NFC
  // ============================================================

  LearningLesson(
    id: 'rfid_nfc_fundamentals',
    moduleId: 'rfid_nfc',
    title: 'RFID & NFC Fundamentals',
    subtitle: 'Understanding contactless communication',
    description:
        'Learn the fundamental concepts behind RFID and NFC, '
        'including contactless communication, readers, tags, '
        'identification, and common applications.',
    duration: '8 min',
    icon: Icons.contactless,
    sections: [
      LessonSection(
        title: 'What is RFID?',
        content:
            'RFID stands for Radio Frequency Identification. '
            'It is a technology used to identify objects or devices '
            'through radio-frequency communication. A typical RFID '
            'system contains a reader, a tag, and an application '
            'that processes the information obtained during communication.',
      ),
      LessonSection(
        title: 'What is NFC?',
        content:
            'NFC stands for Near Field Communication. It is a '
            'short-range wireless communication technology that '
            'operates at 13.56 MHz. NFC is commonly associated with '
            'close-range contactless interactions and information exchange.',
      ),
      LessonSection(
        title: 'RFID and NFC Relationship',
        content:
            'RFID is a broad family of radio-frequency identification '
            'technologies, while NFC is a specific short-range '
            'communication technology. They share concepts such as '
            'contactless communication and identification, but their '
            'capabilities and use cases depend on the specific technology.',
        type: LessonSectionType.keyPoints,
        points: [
          'RFID is a broad technology family.',
          'NFC is designed for short-range communication.',
          'NFC commonly operates at 13.56 MHz.',
          'Different RFID technologies operate at different frequencies.',
          'Capabilities depend on the reader, tag, and protocol.',
        ],
      ),
      LessonSection(
        title: 'Why Contactless Communication?',
        content:
            'Contactless systems allow information to be exchanged '
            'without requiring a direct electrical connection between '
            'the reader and the tag or device. This makes them useful '
            'for identification, access systems, tracking, and other '
            'applications where physical contact is inconvenient.',
      ),
      LessonSection(
        title: 'RFID/NFC in CyberPulse',
        content:
            'RFID/NFC is one of the core educational technologies in '
            'CyberPulse. The project uses the PN532 module together '
            'with the ESP32 to study authorized RFID/NFC interactions '
            'and display scan information through the CyberPulse application.',
        type: LessonSectionType.cyberPulse,
        points: [
          'ESP32 acts as the main controller.',
          'PN532 handles RFID/NFC communication.',
          'Authorized test tags can be scanned.',
          'Results can be displayed in the application.',
        ],
      ),
    ],
  ),

  // ------------------------------------------------------------
  // RFID VS NFC
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_vs_nfc',
    moduleId: 'rfid_nfc',
    title: 'RFID vs NFC',
    subtitle: 'Understanding the differences and overlap',
    description:
        'Compare RFID and NFC and understand where their concepts '
        'overlap and where they differ.',
    duration: '6 min',
    icon: Icons.compare_arrows,
    sections: [
      LessonSection(
        title: 'RFID as a Technology Family',
        content:
            'RFID refers to technologies that use radio-frequency '
            'communication for identification and related data exchange. '
            'RFID systems can differ significantly in frequency, range, '
            'tag design, communication method, and application.',
      ),
      LessonSection(
        title: 'NFC as a Short-Range Technology',
        content:
            'NFC is designed for very short-range communication and '
            'operates at 13.56 MHz. Its close-range nature makes it '
            'suitable for applications involving intentional proximity '
            'between devices or contactless objects.',
      ),
      LessonSection(
        title: 'Key Differences',
        content:
            'RFID and NFC should not be treated as completely separate '
            'technologies. NFC belongs to the broader family of '
            'contactless radio technologies, but it has its own defined '
            'communication characteristics and use cases.',
        type: LessonSectionType.keyPoints,
        points: [
          'RFID includes multiple frequency ranges and technologies.',
          'NFC operates at 13.56 MHz.',
          'NFC is intended for very short-range interaction.',
          'RFID systems may support different ranges and tag types.',
          'Compatibility depends on the specific technology.',
        ],
      ),
      LessonSection(
        title: 'CyberPulse Perspective',
        content:
            'CyberPulse focuses on educational understanding rather than '
            'treating every RFID or NFC technology as identical. The '
            'PN532-based module provides a practical platform for studying '
            '13.56 MHz contactless communication.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ------------------------------------------------------------
  // RFID SYSTEM COMPONENTS
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_components',
    moduleId: 'rfid_nfc',
    title: 'RFID System Components',
    subtitle: 'Readers, tags, antennas and applications',
    description:
        'Understand the major components that make an RFID system work.',
    duration: '7 min',
    icon: Icons.memory_outlined,
    sections: [
      LessonSection(
        title: 'The Reader',
        content:
            'An RFID reader communicates with compatible tags. '
            'Depending on the technology, the reader can generate '
            'a radio-frequency field and receive information from '
            'a nearby tag.',
      ),
      LessonSection(
        title: 'The Tag',
        content:
            'An RFID tag is a small device that can contain an identifier '
            'and, depending on the tag technology, additional stored data. '
            'Different tags have different memory capacities and capabilities.',
      ),
      LessonSection(
        title: 'The Antenna',
        content:
            'An antenna supports wireless communication between the '
            'reader and the tag. Its characteristics affect how the '
            'radio-frequency interaction takes place.',
      ),
      LessonSection(
        title: 'Application Layer',
        content:
            'The application layer receives information from the reader '
            'and decides how that information should be displayed, stored, '
            'or processed. This creates a connection between the physical '
            'communication layer and the user interface.',
      ),
      LessonSection(
        title: 'CyberPulse Components',
        content:
            'In CyberPulse, the ESP32 provides control and processing, '
            'the PN532 provides RFID/NFC communication, and the Flutter '
            'application provides the user interface for viewing '
            'authorized scan information.',
        type: LessonSectionType.cyberPulse,
        points: [
          'ESP32 — central controller.',
          'PN532 — RFID/NFC communication module.',
          'Flutter — user interface.',
          'Firebase — application data layer.',
        ],
      ),
    ],
  ),

  // ------------------------------------------------------------
  // TAGS READERS ANTENNAS
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_tags_readers_antennas',
    moduleId: 'rfid_nfc',
    title: 'Tags, Readers & Antennas',
    subtitle: 'How the physical components interact',
    description:
        'Explore the role of tags, readers, antennas, and the '
        'communication environment.',
    duration: '7 min',
    icon: Icons.settings_input_antenna,
    sections: [
      LessonSection(
        title: 'Tags',
        content:
            'Tags are contactless devices that participate in RFID '
            'communication. Depending on the tag type, they may provide '
            'an identifier and may also contain memory for additional data.',
      ),
      LessonSection(
        title: 'Readers',
        content:
            'Readers provide the interface through which an RFID system '
            'communicates with compatible tags. A reader may perform '
            'initial detection, communication, and data reception.',
      ),
      LessonSection(
        title: 'Antennas',
        content:
            'Antennas are responsible for electromagnetic coupling or '
            'radio communication between the reader and tag. Antenna '
            'design and positioning can affect communication quality.',
      ),
      LessonSection(
        title: 'Communication Environment',
        content:
            'Real-world contactless communication is influenced by the '
            'environment. Distance, orientation, materials, antenna '
            'characteristics, and the specific tag and reader technology '
            'can all affect communication.',
        type: LessonSectionType.keyPoints,
        points: [
          'Distance can affect communication.',
          'Orientation can affect coupling.',
          'Different tags behave differently.',
          'Reader and antenna design matter.',
          'The environment can affect signal quality.',
        ],
      ),
    ],
  ),

  // ------------------------------------------------------------
  // UID
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_uid',
    moduleId: 'rfid_nfc',
    title: 'Understanding UID',
    subtitle: 'What an identifier represents',
    description:
        'Learn what a UID is, how it can identify a tag, and '
        'why it should not automatically be considered a secret.',
    duration: '6 min',
    icon: Icons.fingerprint,
    sections: [
      LessonSection(
        title: 'What is a UID?',
        content:
            'UID commonly refers to a Unique Identifier associated '
            'with a compatible RFID or NFC tag. During communication, '
            'the identifier can be provided to the reader and used by '
            'an application to distinguish one tag from another.',
      ),
      LessonSection(
        title: 'UID Length',
        content:
            'Different contactless technologies and tags can use '
            'different identifier formats and lengths. Therefore, '
            'software should not assume that every tag has the same '
            'identifier size.',
        type: LessonSectionType.keyPoints,
        points: [
          'UID formats can vary.',
          'UID length can depend on the tag technology.',
          'Applications should handle identifiers appropriately.',
          'A UID identifies; it does not automatically authenticate.',
        ],
      ),
      LessonSection(
        title: 'What a UID Does Not Mean',
        content:
            'A UID is not automatically a password, encryption key, '
            'or proof of authorization. Whether an identifier is used '
            'for authentication depends on the complete security design '
            'of the system.',
      ),
      LessonSection(
        title: 'CyberPulse Perspective',
        content:
            'CyberPulse can display identification information obtained '
            'from authorized test tags. The purpose is educational: '
            'students can observe how a reader detects and reports '
            'information from a contactless tag.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ------------------------------------------------------------
  // NFC COMMUNICATION
  // ------------------------------------------------------------

  LearningLesson(
    id: 'nfc_communication_basics',
    moduleId: 'rfid_nfc',
    title: 'NFC Communication Basics',
    subtitle: 'Understanding short-range contactless interaction',
    description:
        'Learn the basic communication concepts behind NFC systems.',
    duration: '8 min',
    icon: Icons.nfc,
    sections: [
      LessonSection(
        title: 'NFC Frequency',
        content:
            'NFC operates at 13.56 MHz. The technology is designed '
            'for short-range communication, where devices or contactless '
            'objects are brought close to each other.',
      ),
      LessonSection(
        title: 'Short-Range Communication',
        content:
            'NFC is intentionally designed around close-range interaction. '
            'This makes it suitable for situations where the user brings '
            'a device or contactless object near a reader or another compatible device.',
      ),
      LessonSection(
        title: 'Communication Roles',
        content:
            'NFC systems can involve different communication roles '
            'depending on the application and technology. The important '
            'concept is that compatible devices establish communication '
            'within the supported operating conditions.',
        type: LessonSectionType.keyPoints,
        points: [
          'NFC operates at 13.56 MHz.',
          'Communication is short range.',
          'Compatibility depends on the supported NFC technology.',
          'Different NFC applications can use different communication modes.',
        ],
      ),
      LessonSection(
        title: 'CyberPulse and NFC',
        content:
            'CyberPulse uses the PN532 as its contactless communication '
            'module. This allows the project to demonstrate educational '
            'concepts related to NFC and compatible RFID technologies.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ------------------------------------------------------------
  // PN532
  // ------------------------------------------------------------

  LearningLesson(
    id: 'pn532_cyberpulse',
    moduleId: 'rfid_nfc',
    title: 'PN532 Fundamentals',
    subtitle: 'Understanding the RFID/NFC communication module',
    description:
        'Explore the PN532 and understand how it connects the '
        'contactless layer with the ESP32.',
    duration: '8 min',
    icon: Icons.developer_board_outlined,
    sections: [
      LessonSection(
        title: 'What is PN532?',
        content:
            'The PN532 is a controller commonly used for NFC and '
            '13.56 MHz contactless communication applications. '
            'It provides an interface between a host microcontroller '
            'and compatible contactless devices.',
      ),
      LessonSection(
        title: 'PN532 and Microcontrollers',
        content:
            'A PN532 can be connected to a microcontroller so that '
            'the microcontroller can control the communication process '
            'and receive information from the contactless interface.',
      ),
      LessonSection(
        title: 'ESP32 and PN532',
        content:
            'In CyberPulse, the ESP32 acts as the main controller while '
            'the PN532 handles the RFID/NFC communication layer. '
            'The ESP32 coordinates the module and processes authorized '
            'scan information.',
        type: LessonSectionType.cyberPulse,
        points: [
          'ESP32 controls the overall device.',
          'PN532 handles RFID/NFC communication.',
          'Software processes the received information.',
          'The Flutter application presents the result.',
        ],
      ),
      LessonSection(
        title: 'Why PN532 is Useful for Learning',
        content:
            'A dedicated contactless communication module makes it easier '
            'to separate hardware communication concepts from application '
            'logic. Students can therefore study the reader layer, '
            'microcontroller layer, and application layer independently.',
      ),
    ],
  ),

  // ------------------------------------------------------------
  // COMMUNICATION FLOW
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_communication_flow',
    moduleId: 'rfid_nfc',
    title: 'RFID/NFC Communication Flow',
    subtitle: 'From tag interaction to application display',
    description:
        'Understand the complete educational data flow used by CyberPulse.',
    duration: '8 min',
    icon: Icons.account_tree_outlined,
    sections: [
      LessonSection(
        title: 'Step 1 — Tag Interaction',
        content:
            'A compatible test tag is brought within the supported '
            'communication range of the reader. The reader detects '
            'and communicates with the tag according to the supported protocol.',
      ),
      LessonSection(
        title: 'Step 2 — PN532',
        content:
            'The PN532 provides the RFID/NFC communication interface. '
            'It communicates with the compatible contactless tag and '
            'makes relevant information available to the host controller.',
      ),
      LessonSection(
        title: 'Step 3 — ESP32',
        content:
            'The ESP32 acts as the central controller. It receives '
            'information from the PN532, processes it, and coordinates '
            'the next stage of the CyberPulse workflow.',
      ),
      LessonSection(
        title: 'Step 4 — Application Layer',
        content:
            'The processed scan information is passed to the application '
            'layer. The application can display the information and, '
            'where appropriate, store authorized educational records.',
        type: LessonSectionType.cyberPulse,
      ),
      LessonSection(
        title: 'CyberPulse Flow',
        content:
            'The simplified CyberPulse educational flow is: '
            'compatible tag → PN532 → ESP32 → application/Firebase layer '
            '→ Flutter interface. This architecture separates the '
            'physical communication layer from the user interface.',
        type: LessonSectionType.cyberPulse,
        points: [
          'Tag interaction',
          'PN532 communication',
          'ESP32 processing',
          'Application data handling',
          'Flutter visualization',
        ],
      ),
    ],
  ),

  // ------------------------------------------------------------
  // APPLICATIONS
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_nfc_applications',
    moduleId: 'rfid_nfc',
    title: 'RFID & NFC Applications',
    subtitle: 'Where contactless technologies are used',
    description:
        'Explore common real-world applications of RFID and NFC.',
    duration: '7 min',
    icon: Icons.apps_outlined,
    sections: [
      LessonSection(
        title: 'Identification',
        content:
            'RFID can be used to identify objects or items using '
            'contactless tags and readers. This concept is common '
            'in tracking and identification systems.',
      ),
      LessonSection(
        title: 'Inventory and Tracking',
        content:
            'RFID technologies can support inventory and tracking '
            'applications where organizations need to associate '
            'physical objects with digital records.',
      ),
      LessonSection(
        title: 'Contactless Interaction',
        content:
            'NFC is commonly used for close-range contactless interactions '
            'such as information exchange, pairing, and other applications '
            'where compatible devices are intentionally brought together.',
      ),
      LessonSection(
        title: 'Application Areas',
        content:
            'Contactless technologies can appear in many areas, '
            'including logistics, identification, access systems, '
            'retail, transportation, and consumer devices. '
            'The exact implementation depends on the technology and '
            'security requirements.',
        type: LessonSectionType.keyPoints,
        points: [
          'Identification',
          'Inventory management',
          'Contactless interaction',
          'Tracking',
          'Device interaction',
        ],
      ),
      LessonSection(
        title: 'CyberPulse Educational Goal',
        content:
            'CyberPulse uses RFID/NFC as a practical educational example '
            'so students can connect theoretical concepts with a real '
            'embedded system consisting of hardware, firmware, and an application.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ------------------------------------------------------------
  // SECURITY & RESPONSIBLE USE
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_nfc_security',
    moduleId: 'rfid_nfc',
    title: 'RFID/NFC Security & Responsible Use',
    subtitle: 'Understanding security and ethical boundaries',
    description:
        'Learn the security principles and responsible-use boundaries '
        'that should guide RFID/NFC experimentation.',
    duration: '8 min',
    icon: Icons.security_outlined,
    sections: [
      LessonSection(
        title: 'Identifiers Are Not Automatically Secrets',
        content:
            'An identifier such as a UID should not automatically be '
            'treated as a password or secret credential. Secure systems '
            'should use appropriate authentication and protection '
            'mechanisms for the security requirements involved.',
      ),
      LessonSection(
        title: 'Protect Sensitive Information',
        content:
            'Contactless systems can be associated with personal, '
            'organizational, or application-specific information. '
            'Educational experiments should avoid collecting or exposing '
            'information that is not necessary for the experiment.',
        type: LessonSectionType.keyPoints,
        points: [
          'Collect only necessary test information.',
          'Use test cards and tags.',
          'Avoid exposing sensitive personal information.',
          'Store educational records responsibly.',
        ],
      ),
      LessonSection(
        title: 'Authorized Testing',
        content:
            'RFID/NFC experiments should be performed only with tags, '
            'devices, and systems that you own or have explicit permission '
            'to examine. Educational research should remain within a '
            'controlled and authorized environment.',
        type: LessonSectionType.safety,
        points: [
          'Use your own test tags.',
          'Use authorized laboratory equipment.',
          'Do not attempt unauthorized access.',
          'Do not bypass security controls.',
          'Keep experiments within the approved project scope.',
        ],
      ),
      LessonSection(
        title: 'CyberPulse Safety Principle',
        content:
            'CyberPulse is designed as an educational and research platform. '
            'Its RFID/NFC learning material focuses on understanding '
            'communication, identification, hardware, data flow, and '
            'responsible experimentation rather than unauthorized access.',
        type: LessonSectionType.safety,
      ),
    ],
  ),

  // ------------------------------------------------------------
  // CYBERPULSE RFID/NFC WORKFLOW
  // ------------------------------------------------------------

  LearningLesson(
    id: 'rfid_cyberpulse_workflow',
    moduleId: 'rfid_nfc',
    title: 'RFID/NFC in CyberPulse',
    subtitle: 'Connecting hardware, firmware and Flutter',
    description:
        'Understand how the RFID/NFC module fits into the complete '
        'CyberPulse system.',
    duration: '9 min',
    icon: Icons.hub_outlined,
    sections: [
      LessonSection(
        title: 'Hardware Layer',
        content:
            'The RFID/NFC hardware layer contains the PN532 module '
            'connected to the ESP32. The PN532 provides the interface '
            'for compatible contactless communication.',
        type: LessonSectionType.cyberPulse,
      ),
      LessonSection(
        title: 'Firmware Layer',
        content:
            'The ESP32 firmware coordinates communication with the PN532, '
            'processes authorized scan information, and communicates '
            'with the application layer.',
        type: LessonSectionType.cyberPulse,
      ),
      LessonSection(
        title: 'Application Layer',
        content:
            'The Flutter application provides the user-facing interface. '
            'It can display scan results, show device state, and organize '
            'educational information for the user.',
        type: LessonSectionType.cyberPulse,
      ),
      LessonSection(
        title: 'Firebase Layer',
        content:
            'Firebase provides the application data layer used by '
            'CyberPulse. Authorized application information can be '
            'organized so that the Flutter interface and device software '
            'can communicate through the project architecture.',
        type: LessonSectionType.cyberPulse,
      ),
      LessonSection(
        title: 'Complete Architecture',
        content:
            'The overall educational architecture connects the physical '
            'RFID/NFC module with embedded firmware and the Flutter '
            'application. This demonstrates how an embedded communication '
            'module can become part of a complete software system.',
        type: LessonSectionType.cyberPulse,
        points: [
          'PN532 → contactless communication',
          'ESP32 → embedded control',
          'Firmware → processing and coordination',
          'Firebase → application data layer',
          'Flutter → user interface',
        ],
      ),
      LessonSection(
        title: 'Responsible Project Scope',
        content:
            'The RFID/NFC implementation should remain focused on '
            'authorized educational demonstrations. CyberPulse is intended '
            'to teach students how contactless communication works and '
            'how hardware, firmware, cloud services, and mobile interfaces '
            'can be integrated into one system.',
        type: LessonSectionType.safety,
      ),
    ],
  ),

  // ============================================================
  // INFRARED
  // ============================================================

  LearningLesson(
    id: 'ir_fundamentals',
    moduleId: 'infrared',
    title: 'Infrared Fundamentals',
    subtitle: 'Understanding IR communication',
    description:
        'Learn the basic principles behind infrared communication '
        'and the components used to transmit and receive IR signals.',
    duration: '8 min',
    icon: Icons.wb_sunny_outlined,
    sections: [
      LessonSection(
        title: 'What is Infrared?',
        content:
            'Infrared is electromagnetic radiation with wavelengths '
            'longer than visible red light and shorter than microwaves. '
            'Infrared technology is widely used for short-range '
            'communication and sensing.',
      ),
      LessonSection(
        title: 'IR Transmitter',
        content:
            'An infrared transmitter commonly uses an IR LED to emit '
            'modulated infrared light. The transmitted signal can represent '
            'commands or information according to a communication protocol.',
      ),
      LessonSection(
        title: 'IR Receiver',
        content:
            'An IR receiver detects infrared signals. Many consumer '
            'IR receivers are designed to detect modulated carrier signals '
            'and produce a digital output for a microcontroller.',
      ),
      LessonSection(
        title: 'IR in CyberPulse',
        content:
            'CyberPulse includes an IR transmitter and receiver as part '
            'of its educational signal-learning hardware. The module '
            'can later include signal visualization and protocol concepts.',
        type: LessonSectionType.cyberPulse,
        points: [
          'IR LED acts as the transmitter.',
          'IR receiver detects incoming signals.',
          'ESP32 can process received information.',
          'Future lessons can include signal visualization.',
        ],
      ),
      LessonSection(
        title: 'Responsible Use',
        content:
            'IR learning should focus on understanding communication '
            'principles and testing with equipment you own or are '
            'authorized to use.',
        type: LessonSectionType.safety,
      ),
    ],
  ),

  // ============================================================
  // SUB-GHz RF
  // ============================================================

  LearningLesson(
    id: 'rf_fundamentals',
    moduleId: 'sub_ghz',
    title: 'Sub-GHz RF Fundamentals',
    subtitle: 'Understanding radio-frequency communication',
    description:
        'Learn the basic concepts of radio-frequency communication '
        'and the parameters used to describe wireless signals.',
    duration: '9 min',
    icon: Icons.waves,
    sections: [
      LessonSection(
        title: 'What is RF?',
        content:
            'Radio frequency refers to electromagnetic signals used '
            'for wireless communication. RF systems can operate across '
            'many frequency ranges, each with different characteristics '
            'and applications.',
      ),
      LessonSection(
        title: 'Frequency and Wavelength',
        content:
            'Frequency describes how many cycles of a periodic signal occur '
            'per second. Wavelength describes the physical distance occupied '
            'by one cycle. Frequency and wavelength are related through the '
            'speed at which the wave propagates.',
        type: LessonSectionType.keyPoints,
        points: [
          'Frequency is measured in hertz.',
          'Wavelength is commonly measured in metres.',
          'Higher frequency generally corresponds to shorter wavelength.',
          'Signal behaviour depends on the operating environment.',
        ],
      ),
      LessonSection(
        title: 'Modulation',
        content:
            'Modulation is the process of varying properties of a carrier '
            'signal to represent information. Different systems use '
            'different modulation techniques depending on their requirements.',
      ),
      LessonSection(
        title: 'CC1101 in CyberPulse',
        content:
            'CyberPulse includes a CC1101-based Sub-GHz RF module for '
            'educational signal research. The learning content focuses '
            'on RF concepts, signal parameters, and authorized experiments.',
        type: LessonSectionType.cyberPulse,
      ),
      LessonSection(
        title: 'Responsible RF Research',
        content:
            'RF experimentation must follow applicable regulations and '
            'authorization requirements. CyberPulse learning content '
            'should be used for controlled, authorized laboratory '
            'and educational experiments.',
        type: LessonSectionType.safety,
      ),
    ],
  ),

  // ============================================================
  // WI-FI
  // ============================================================

  LearningLesson(
    id: 'wifi_fundamentals',
    moduleId: 'wifi',
    title: 'Wi-Fi Fundamentals',
    subtitle: 'Understanding wireless networking',
    description:
        'Learn how Wi-Fi networks work and how ESP32 uses Wi-Fi '
        'for connectivity.',
    duration: '8 min',
    icon: Icons.wifi,
    sections: [
      LessonSection(
        title: 'What is Wi-Fi?',
        content:
            'Wi-Fi is a family of wireless networking technologies '
            'used to connect devices to local networks and, through '
            'those networks, to other services.',
      ),
      LessonSection(
        title: 'Access Points and Clients',
        content:
            'An access point provides wireless network connectivity, '
            'while client devices connect to the network through the '
            'access point.',
        type: LessonSectionType.keyPoints,
        points: [
          'Access points provide wireless network access.',
          'Clients connect to available networks.',
          'Devices communicate according to networking protocols.',
          'Network configuration affects connectivity.',
        ],
      ),
      LessonSection(
        title: 'ESP32 Wi-Fi',
        content:
            'The ESP32 provides built-in Wi-Fi capabilities, making it '
            'useful for connected embedded applications. CyberPulse uses '
            'the ESP32 as the central controller for device connectivity.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ============================================================
  // BLUETOOTH
  // ============================================================

  LearningLesson(
    id: 'bluetooth_fundamentals',
    moduleId: 'bluetooth',
    title: 'Bluetooth Fundamentals',
    subtitle: 'Understanding short-range wireless communication',
    description:
        'Learn the basic concepts behind Bluetooth and Bluetooth Low Energy.',
    duration: '8 min',
    icon: Icons.bluetooth,
    sections: [
      LessonSection(
        title: 'What is Bluetooth?',
        content:
            'Bluetooth is a short-range wireless communication technology '
            'designed for communication between nearby devices. It supports '
            'different profiles and modes for different application needs.',
      ),
      LessonSection(
        title: 'Bluetooth Low Energy',
        content:
            'Bluetooth Low Energy, commonly called BLE, is designed for '
            'applications where low power consumption and periodic data '
            'exchange are important.',
        type: LessonSectionType.keyPoints,
        points: [
          'BLE is optimized for low-power applications.',
          'Devices can advertise their presence.',
          'Other devices can discover compatible services.',
          'Communication depends on selected profiles and services.',
        ],
      ),
      LessonSection(
        title: 'Bluetooth and ESP32',
        content:
            'The ESP32 family provides Bluetooth capabilities that can '
            'support embedded wireless applications. CyberPulse uses the '
            'ESP32 as the central controller for its wireless capabilities.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ============================================================
  // SIGNAL FUNDAMENTALS
  // ============================================================

  LearningLesson(
    id: 'signal_basics',
    moduleId: 'signal_fundamentals',
    title: 'Signal Fundamentals',
    subtitle: 'Understanding the language of signals',
    description:
        'Build the foundation needed to understand signals across '
        'RFID, IR, RF, Wi-Fi, and Bluetooth.',
    duration: '10 min',
    icon: Icons.multiline_chart,
    sections: [
      LessonSection(
        title: 'What is a Signal?',
        content:
            'A signal is a physical quantity that changes over time and '
            'can carry information. Signals can be electrical, optical, '
            'electromagnetic, or represented digitally.',
      ),
      LessonSection(
        title: 'Frequency',
        content:
            'Frequency describes how frequently a repeating signal completes '
            'a cycle. It is measured in hertz and is one of the most important '
            'parameters in communication systems.',
      ),
      LessonSection(
        title: 'Amplitude',
        content:
            'Amplitude represents the magnitude of a signal. Depending on '
            'the type of signal, amplitude may represent voltage, intensity, '
            'or another measurable quantity.',
      ),
      LessonSection(
        title: 'Modulation',
        content:
            'Communication systems often encode information by changing '
            'one or more properties of a carrier or signal. This process '
            'is called modulation.',
        type: LessonSectionType.keyPoints,
        points: [
          'Amplitude can be varied.',
          'Frequency can be varied.',
          'Phase can be varied.',
          'Different systems use different modulation methods.',
        ],
      ),
      LessonSection(
        title: 'Signal Visualization',
        content:
            'Visualizing signals can make communication concepts easier '
            'to understand. CyberPulse can use graphs and visualizations '
            'to connect theoretical concepts with measured or captured '
            'educational data.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  // ============================================================
  // HARDWARE
  // ============================================================

  LearningLesson(
    id: 'esp32_basics',
    moduleId: 'hardware',
    title: 'ESP32 Fundamentals',
    subtitle: 'The central controller of CyberPulse',
    description:
        'Understand the role of the ESP32 and how it connects the '
        'different CyberPulse modules.',
    duration: '7 min',
    icon: Icons.memory,
    sections: [
      LessonSection(
        title: 'What is ESP32?',
        content:
            'ESP32 is a family of microcontrollers widely used in '
            'embedded and Internet-connected projects. It provides '
            'processing, GPIO interfaces, and wireless capabilities '
            'depending on the model.',
      ),
      LessonSection(
        title: 'ESP32 in CyberPulse',
        content:
            'The ESP32 acts as the main controller of CyberPulse. '
            'It coordinates connected modules, processes information, '
            'and communicates with the application layer.',
        type: LessonSectionType.cyberPulse,
        points: [
          'Controls connected hardware modules.',
          'Processes sensor and communication data.',
          'Provides Wi-Fi and Bluetooth capabilities.',
          'Communicates with the CyberPulse application.',
        ],
      ),
    ],
  ),

  LearningLesson(
    id: 'pn532_hardware',
    moduleId: 'hardware',
    title: 'PN532 Hardware',
    subtitle: 'RFID/NFC communication module',
    description:
        'Understand the PN532 module and its role in CyberPulse.',
    duration: '6 min',
    icon: Icons.developer_board,
    sections: [
      LessonSection(
        title: 'PN532 Overview',
        content:
            'The PN532 is a controller designed for NFC and contactless '
            'communication applications. It can interface with a host '
            'microcontroller such as the ESP32.',
      ),
      LessonSection(
        title: 'PN532 in CyberPulse',
        content:
            'CyberPulse uses the PN532 as its RFID/NFC communication '
            'module. The ESP32 communicates with the PN532 and processes '
            'information received during authorized scans.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),

  LearningLesson(
    id: 'cc1101_hardware',
    moduleId: 'hardware',
    title: 'CC1101 Hardware',
    subtitle: 'Sub-GHz RF module',
    description:
        'Understand the purpose of the CC1101 module within CyberPulse.',
    duration: '6 min',
    icon: Icons.settings_input_antenna,
    sections: [
      LessonSection(
        title: 'CC1101 Overview',
        content:
            'The CC1101 is a low-power RF transceiver designed for '
            'Sub-GHz wireless applications. It can be configured for '
            'different communication parameters depending on the application.',
      ),
      LessonSection(
        title: 'CC1101 in CyberPulse',
        content:
            'CyberPulse includes the CC1101 as part of its educational '
            'Sub-GHz RF module. Its role is to support authorized learning '
            'and research into RF communication concepts.',
        type: LessonSectionType.cyberPulse,
      ),
    ],
  ),
];

// ============================================================
// HELPERS
// ============================================================

List<LearningLesson> getLessonsForModule(String moduleId) {
  return learningLessons
      .where((lesson) => lesson.moduleId == moduleId)
      .toList();
}

LearningLesson? getLessonById(String lessonId) {
  for (final lesson in learningLessons) {
    if (lesson.id == lessonId) {
      return lesson;
    }
  }

  return null;
}