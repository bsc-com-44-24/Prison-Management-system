import '../core/api/api_client.dart';
import '../transfer/models/transfer_model.dart';

class TransferApiService {
  Future<void> createTransfer(TransferRequestPayload request) async {
    final response = await ApiClient.instance.post(
      '/transfers',
      body: request.toJson(),
    );
    if (response is! Map) {
      throw const ApiException('Unexpected transfer creation response.');
    }
  }

  Future<List<Map<String, dynamic>>> getTransfers({String? status}) {
    return ApiClient.instance.getAllPages(
      '/transfers',
      filters: status == null ? const {} : {'status': status},
    );
  }

  Future<void> changeTransferStatus(String id, {required String status}) async {
    await ApiClient.instance.post(
      '/transfers/$id/status',
      body: {'status': status},
    );
  }
}
