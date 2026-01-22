import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/vehicle_model.dart';
import '../services/firebase_service.dart';
import '../screens/vehicle_details_screen.dart';

class ExpiryAlertsWidget extends StatelessWidget {
  final int daysThreshold;

  const ExpiryAlertsWidget({
    super.key,
    this.daysThreshold = 30,
  });

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return StreamBuilder<List<Vehicle>>(
      stream: firebaseService.getVehiclesWithExpiringDocuments(
        daysThreshold: daysThreshold,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final vehicles = snapshot.data ?? [];
        if (vehicles.isEmpty) {
          return const SizedBox.shrink();
        }

        // Collect all expiring documents
        final List<_ExpiringDocument> expiringDocs = [];
        for (final vehicle in vehicles) {
          final docs = vehicle.documents;

          void addIfExpiring(String type, DocumentInfo? doc) {
            if (doc?.expiryDate == null) return;
            final daysLeft = doc!.expiryDate!.difference(DateTime.now()).inDays;
            if (daysLeft <= daysThreshold) {
              expiringDocs.add(_ExpiringDocument(
                vehicle: vehicle,
                documentType: type,
                documentInfo: doc,
                daysLeft: daysLeft,
              ));
            }
          }

          addIfExpiring('registration', docs.registration);
          addIfExpiring('insurance', docs.insurance);
          addIfExpiring('inspection', docs.inspection);
          addIfExpiring('operationCard', docs.operationCard);
        }

        // Sort by days left (most urgent first)
        expiringDocs.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFF59E0B),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'تنبيهات المستندات',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${expiringDocs.length}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // List of expiring documents
              ...expiringDocs.take(5).map((doc) => _buildAlertItem(context, doc)),

              if (expiringDocs.length > 5) ...[
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'و ${expiringDocs.length - 5} تنبيهات أخرى',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlertItem(BuildContext context, _ExpiringDocument doc) {
    final isExpired = doc.daysLeft < 0;
    final isUrgent = doc.daysLeft <= 7;

    Color statusColor;
    String statusText;

    if (isExpired) {
      statusColor = const Color(0xFFEF4444);
      statusText = 'منتهي منذ ${-doc.daysLeft} يوم';
    } else if (isUrgent) {
      statusColor = const Color(0xFFEF4444);
      statusText = 'ينتهي خلال ${doc.daysLeft} يوم';
    } else {
      statusColor = const Color(0xFFF59E0B);
      statusText = 'ينتهي خلال ${doc.daysLeft} يوم';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VehicleDetailsScreen(vehicle: doc.vehicle),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: statusColor.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getDocumentIcon(doc.documentType),
                  color: statusColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Vehicle.getDocumentTypeName(doc.documentType)} - ${doc.vehicle.plateNumber}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'تاريخ الانتهاء: ${DateFormat('yyyy/MM/dd').format(doc.documentInfo.expiryDate!)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getDocumentIcon(String type) {
    switch (type) {
      case 'registration':
        return Icons.article_outlined;
      case 'insurance':
        return Icons.security_outlined;
      case 'inspection':
        return Icons.fact_check_outlined;
      case 'operationCard':
        return Icons.credit_card_outlined;
      default:
        return Icons.description_outlined;
    }
  }
}

class _ExpiringDocument {
  final Vehicle vehicle;
  final String documentType;
  final DocumentInfo documentInfo;
  final int daysLeft;

  _ExpiringDocument({
    required this.vehicle,
    required this.documentType,
    required this.documentInfo,
    required this.daysLeft,
  });
}
