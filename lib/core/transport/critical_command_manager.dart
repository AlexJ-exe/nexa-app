import 'dart:async';
import '../../data/models/data_frame.dart';
import 'hardware_transport.dart';

/// Pending critical command waiting for ACK
class PendingCommand {
  final int sequenceNumber;
  final String commandPayload;
  final Completer<bool> completer;
  final HardwareTransport transport;
  int retriesLeft;
  Timer? timeoutTimer;

  PendingCommand({
    required this.sequenceNumber,
    required this.commandPayload,
    required this.completer,
    required this.transport,
    this.retriesLeft = 3,
  });
}

/// Manager for generating sequence numbers, tracking ACKs, and handling retries with backoff
class CriticalCommandManager {
  int _sequenceCounter = 1;
  final Map<int, PendingCommand> _pendingCommands = {};

  /// Get next incremental sequence number
  int getNextSequenceNumber() {
    _sequenceCounter = (_sequenceCounter % 65535) + 1;
    return _sequenceCounter;
  }

  /// Send a critical command through transport and wait for ACK response
  Future<bool> sendCriticalCommand({
    required HardwareTransport transport,
    required String payload,
    required int sequenceNumber,
    Duration timeoutDuration = const Duration(milliseconds: 2000),
    int maxRetries = 3,
  }) {
    final completer = Completer<bool>();

    final pending = PendingCommand(
      sequenceNumber: sequenceNumber,
      commandPayload: payload,
      completer: completer,
      transport: transport,
      retriesLeft: maxRetries,
    );

    _pendingCommands[sequenceNumber] = pending;

    // Send initial command
    transport.send(payload, critical: true, sequenceNumber: sequenceNumber);

    // Schedule timeout and retry handler
    _scheduleTimeout(pending, timeoutDuration);

    return completer.future;
  }

  /// Handle incoming ACK frame
  void handleAck(DataFrame ackFrame) {
    if (ackFrame.type != DataFrameType.ack || ackFrame.sequenceNumber == null) return;

    final seq = ackFrame.sequenceNumber!;
    final pending = _pendingCommands.remove(seq);

    if (pending != null) {
      pending.timeoutTimer?.cancel();
      if (!pending.completer.isCompleted) {
        pending.completer.complete(true);
      }
    }
  }

  void _scheduleTimeout(PendingCommand pending, Duration timeoutDuration) {
    pending.timeoutTimer?.cancel();
    pending.timeoutTimer = Timer(timeoutDuration, () async {
      if (pending.retriesLeft > 0) {
        pending.retriesLeft--;
        // Exponential backoff multiplier
        final nextTimeout = Duration(milliseconds: (timeoutDuration.inMilliseconds * 1.5).round());

        // Resend command
        await pending.transport.send(
          pending.commandPayload,
          critical: true,
          sequenceNumber: pending.sequenceNumber,
        );

        _scheduleTimeout(pending, nextTimeout);
      } else {
        // Max retries reached
        _pendingCommands.remove(pending.sequenceNumber);
        if (!pending.completer.isCompleted) {
          pending.completer.complete(false);
        }
      }
    });
  }

  /// Clear all pending commands
  void dispose() {
    for (final cmd in _pendingCommands.values) {
      cmd.timeoutTimer?.cancel();
      if (!cmd.completer.isCompleted) {
        cmd.completer.complete(false);
      }
    }
    _pendingCommands.clear();
  }
}
