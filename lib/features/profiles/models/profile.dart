import 'package:cloud_firestore/cloud_firestore.dart';

/// Placa soportada. `other` permite clones/placas no listadas.
enum BoardType {
  uno('Arduino Uno'),
  nano('Arduino Nano'),
  mega('Arduino Mega'),
  esp32('ESP32'),
  esp8266('ESP8266'),
  sparki('ArcBotics Sparki'),
  other('Otra');

  final String label;
  const BoardType(this.label);

  static BoardType fromName(String? name) =>
      BoardType.values.firstWhere((b) => b.name == name, orElse: () => BoardType.other);
}

/// Cómo se conecta la app al Arduino. Los `id` coinciden con los
/// `transportId` de `lib/data/transports/` (`serial`, `mqtt`).
enum TransportKind {
  serial('serial', 'USB / Serial'),
  ble('ble', 'Bluetooth LE'),
  mqtt('mqtt', 'MQTT (WiFi)');

  final String id;
  final String label;
  const TransportKind(this.id, this.label);

  static TransportKind fromId(String? id) =>
      TransportKind.values.firstWhere((t) => t.id == id, orElse: () => TransportKind.serial);
}

/// Un perfil de la cuenta: un proyecto/Arduino con sus propios módulos y
/// su propio dashboard (documento `users/{uid}/profiles/{id}`).
///
/// `connection` es el mismo mapa que recibe `HardwareTransport.connect(config)`
/// (p. ej. `{portName, baudRate}` o `{host, port, subscribeTopics}`).
class Profile {
  final String id;
  final String name;
  final BoardType board;
  final TransportKind transport;
  final Map<String, dynamic> connection;
  final DateTime? createdAt;

  const Profile({
    required this.id,
    required this.name,
    this.board = BoardType.uno,
    this.transport = TransportKind.serial,
    this.connection = const {},
    this.createdAt,
  });

  Profile copyWith({
    String? name,
    BoardType? board,
    TransportKind? transport,
    Map<String, dynamic>? connection,
  }) =>
      Profile(
        id: id,
        name: name ?? this.name,
        board: board ?? this.board,
        transport: transport ?? this.transport,
        connection: connection ?? this.connection,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
    'name': name,
    'board': board.name,
    'transport': transport.id,
    'connection': connection,
  };

  factory Profile.fromMap(String id, Map<String, dynamic> map) {
    return Profile(
      id: id,
      name: map['name'] as String? ?? 'Perfil',
      board: BoardType.fromName(map['board'] as String?),
      transport: TransportKind.fromId(map['transport'] as String?),
      connection: Map<String, dynamic>.from(map['connection'] as Map? ?? {}),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
