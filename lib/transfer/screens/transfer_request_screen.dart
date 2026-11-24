import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../services/commissioner_service.dart';
import '../../services/transfer_service.dart';
import '../models/transfer_model.dart';
import '../widgets/custom_bottom_nav.dart';

class TransferRequestScreen extends StatefulWidget {
  const TransferRequestScreen({super.key});

  @override
  State<TransferRequestScreen> createState() => _TransferRequestScreenState();
}

class _TransferRequestScreenState extends State<TransferRequestScreen> {
  int _currentIndex = 2;

  final _formKey = GlobalKey<FormState>();
  final _inmateIdController = TextEditingController();
  final _reasonController = TextEditingController();
  final _transferApi = TransferApiService();

  List<Map<String, String>> _registeredPrisons = [];
  String? _selectedSourcePrisonId;
  String? _selectedDestinationPrisonId;
  String? _prisonLoadError;
  bool _isLoadingPrisons = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchRegisteredPrisons();
  }

  @override
  void dispose() {
    _inmateIdController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _fetchRegisteredPrisons() async {
    setState(() {
      _isLoadingPrisons = true;
      _prisonLoadError = null;
    });

    try {
      final prisons = await CommissionerApiService().getPrisons();
      if (!mounted) return;

      setState(() {
        _registeredPrisons = prisons
            .map((prison) => {'id': prison.id, 'name': prison.name})
            .toList();
        _isLoadingPrisons = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _prisonLoadError = error.message;
        _isLoadingPrisons = false;
      });
    }
  }

  Future<void> _submitTransferRequest() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await _transferApi.createTransfer(
        TransferRequestPayload(
          inmateId: _inmateIdController.text.trim(),
          sourcePrisonId: _selectedSourcePrisonId!,
          destinationPrisonId: _selectedDestinationPrisonId!,
          reason: _reasonController.text.trim(),
        ),
      );

      if (!mounted) return;
      _formKey.currentState!.reset();
      _inmateIdController.clear();
      _reasonController.clear();
      setState(() {
        _selectedSourcePrisonId = null;
        _selectedDestinationPrisonId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transfer request submitted for review.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Transfer request failed: ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _requiredSelection(String? value, String message) {
    if (value == null || value.isEmpty) return message;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B2E20),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: const Text('Transfer Request'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fill in the details below to request an inmate transfer.',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _inmateIdController,
                decoration: const InputDecoration(
                  labelText: 'Inmate ID',
                  prefixIcon: Icon(Icons.badge),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter inmate ID'
                    : null,
              ),
              const SizedBox(height: 12),
              if (_prisonLoadError != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not load prisons: $_prisonLoadError',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                    TextButton(
                      onPressed: _fetchRegisteredPrisons,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              DropdownButtonFormField<String>(
                initialValue: _selectedSourcePrisonId,
                decoration: const InputDecoration(
                  labelText: 'Current Prison (Source)',
                  prefixIcon: Icon(Icons.apartment),
                ),
                items: _registeredPrisons
                    .map(
                      (prison) => DropdownMenuItem<String>(
                        value: prison['id'],
                        child: Text(prison['name'] ?? ''),
                      ),
                    )
                    .toList(),
                onChanged: _isLoadingPrisons
                    ? null
                    : (value) {
                        setState(() {
                          _selectedSourcePrisonId = value;
                          if (_selectedDestinationPrisonId == value) {
                            _selectedDestinationPrisonId = null;
                          }
                        });
                      },
                validator: (value) =>
                    _requiredSelection(value, 'Please select source prison'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedDestinationPrisonId,
                decoration: const InputDecoration(
                  labelText: 'Requested Prison (Destination)',
                  prefixIcon: Icon(Icons.apartment),
                ),
                items: _registeredPrisons
                    .where((prison) => prison['id'] != _selectedSourcePrisonId)
                    .map(
                      (prison) => DropdownMenuItem<String>(
                        value: prison['id'],
                        child: Text(prison['name'] ?? ''),
                      ),
                    )
                    .toList(),
                onChanged: _isLoadingPrisons
                    ? null
                    : (value) =>
                          setState(() => _selectedDestinationPrisonId = value),
                validator: (value) => _requiredSelection(
                  value,
                  'Please select a different destination prison',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason for Transfer',
                  prefixIcon: Icon(Icons.description),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter transfer reason'
                    : null,
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Text(
                    'Status: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Chip(
                    label: Text('PENDING'),
                    backgroundColor: Color(0xFFE6F4EA),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: 220,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7A1F2D),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _isLoadingPrisons || _isSubmitting
                        ? null
                        : _submitTransferRequest,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send, size: 18),
                    label: Text(
                      _isSubmitting ? 'Submitting...' : 'Submit Request',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
