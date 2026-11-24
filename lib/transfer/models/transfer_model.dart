class TransferRequestPayload {
  final String inmateId;
  final String sourcePrisonId;
  final String destinationPrisonId;
  final String reason;

  const TransferRequestPayload({
    required this.inmateId,
    required this.sourcePrisonId,
    required this.destinationPrisonId,
    required this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      'inmateId': inmateId,
      'sourcePrisonId': sourcePrisonId,
      'destinationPrisonId': destinationPrisonId,
      'reason': reason,
    };
  }
}
