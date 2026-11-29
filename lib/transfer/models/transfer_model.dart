class TransferRequestPayload {
  final String? id;
  final String inmateId;
  final String sourcePrisonId;
  final String destinationPrisonId;
  final String reason;
  final String inmateName;
  final String sourcePrisonName;
  final String destinationPrisonName;
  final String status;

  const TransferRequestPayload({
    this.id,
    required this.inmateId,
    required this.sourcePrisonId,
    required this.destinationPrisonId,
    required this.reason,
    this.inmateName = '',
    this.sourcePrisonName = '',
    this.destinationPrisonName = '',
    this.status = 'PENDING',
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
