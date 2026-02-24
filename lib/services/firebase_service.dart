import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/driver_model.dart';
import '../models/work_record_model.dart';
import '../models/product_model.dart';
import '../models/company_model.dart';
import '../models/supply_model.dart';
import '../models/receipt_model.dart';
import '../models/vehicle_model.dart';
import '../models/organization_document_model.dart';
import '../models/fuel_record_model.dart';
import '../models/accident_report_model.dart';
import '../models/maintenance_report_model.dart';
import '../models/deduction_model.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'drivers';
  final String _workRecordsCollection = 'work_records';
  final String _productsCollection = 'products';
  final String _companiesCollection = 'companies';
  final String _suppliesCollection = 'supplies';
  final String _receiptsCollection = 'receipts';
  final String _maintenanceReportsCollection = 'maintenance_reports';

  // Get all drivers as a stream
  Stream<List<Driver>> getDriversStream() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Driver.fromFirestore(doc)).toList(),
        );
  }

  // Add a new driver
  Future<void> addDriver(Driver driver) async {
    try {
      await _firestore.collection(_collection).add(driver.toMap());
    } catch (e) {
      throw Exception('فشل في إضافة السائق: $e');
    }
  }

  // Update an existing driver
  Future<void> updateDriver(String driverId, Driver driver) async {
    try {
      final updatedDriver = driver.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection(_collection)
          .doc(driverId)
          .update(updatedDriver.toMap());
    } catch (e) {
      throw Exception('فشل في تحديث بيانات السائق: $e');
    }
  }

  // Delete a driver
  Future<void> deleteDriver(String driverId) async {
    try {
      await _firestore.collection(_collection).doc(driverId).delete();
    } catch (e) {
      throw Exception('فشل في حذف السائق: $e');
    }
  }

  // Get driver by ID
  Future<Driver?> getDriver(String driverId) async {
    try {
      final doc = await _firestore.collection(_collection).doc(driverId).get();
      if (doc.exists) {
        return Driver.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('فشل في جلب بيانات السائق: $e');
    }
  }

  // Search drivers
  Stream<List<Driver>> searchDrivers(String searchTerm) {
    return _firestore.collection(_collection).orderBy('name').snapshots().map((
      snapshot,
    ) {
      final drivers = snapshot.docs
          .map((doc) => Driver.fromFirestore(doc))
          .toList();

      if (searchTerm.isEmpty) {
        return drivers;
      }

      return drivers.where((driver) {
        final term = searchTerm.toLowerCase();
        return driver.name.toLowerCase().contains(term) ||
            driver.phone.contains(term) ||
            driver.vehicleNumber.toLowerCase().contains(term);
      }).toList();
    });
  }

  // Get statistics
  Stream<Map<String, int>> getStatistics() {
    return _firestore.collection(_collection).snapshots().map((snapshot) {
      final drivers = snapshot.docs
          .map((doc) => Driver.fromFirestore(doc))
          .toList();
      final totalDrivers = drivers.length;
      final activeDrivers = drivers.where((d) => d.status == 'active').length;

      return {
        'total': totalDrivers,
        'active': activeDrivers,
        'inactive': totalDrivers - activeDrivers,
      };
    });
  }

  // ==================== Work Records Methods ====================

  // Add a new work record
  Future<void> addWorkRecord(WorkRecord workRecord) async {
    try {
      await _firestore
          .collection(_workRecordsCollection)
          .add(workRecord.toMap());
    } catch (e) {
      throw Exception('فشل في إضافة سجل العمل: $e');
    }
  }

  // Get work records for a specific driver
  Stream<List<WorkRecord>> getWorkRecordsForDriver(String driverId) {
    return _firestore
        .collection(_workRecordsCollection)
        .where('driverId', isEqualTo: driverId)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => WorkRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // Delete a work record
  Future<void> deleteWorkRecord(String recordId) async {
    try {
      await _firestore
          .collection(_workRecordsCollection)
          .doc(recordId)
          .delete();
    } catch (e) {
      throw Exception('فشل في حذف سجل العمل: $e');
    }
  }

  // Update a work record
  Future<void> updateWorkRecord(String recordId, WorkRecord workRecord) async {
    try {
      await _firestore
          .collection(_workRecordsCollection)
          .doc(recordId)
          .update(workRecord.toMap());
    } catch (e) {
      throw Exception('فشل في تحديث سجل العمل: $e');
    }
  }

  // Get all fuel records
  Stream<List<FuelRecord>> getAllFuelRecords() {
    return _firestore
        .collection('fuel_records')
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => FuelRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // ==================== Maintenance Reports Methods ====================

  // Add maintenance report
  Future<void> addMaintenanceReport(MaintenanceReport report) async {
    try {
      await _firestore
          .collection(_maintenanceReportsCollection)
          .add(report.toMap());
    } catch (e) {
      throw Exception('فشل في إضافة تقرير الصيانة: $e');
    }
  }

  // Get maintenance reports for a vehicle
  Stream<List<MaintenanceReport>> getMaintenanceReportsForVehicle(
    String vehicleId,
  ) {
    return _firestore
        .collection(_maintenanceReportsCollection)
        .where('vehicleId', isEqualTo: vehicleId)
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
              .map((doc) => MaintenanceReport.fromFirestore(doc))
              .toList();
          // Sort locally to avoid composite index requirement
          reports.sort((a, b) => b.date.compareTo(a.date));
          return reports;
        });
  }

  // Update maintenance report
  Future<void> updateMaintenanceReport(
    String reportId,
    MaintenanceReport report,
  ) async {
    try {
      await _firestore
          .collection(_maintenanceReportsCollection)
          .doc(reportId)
          .update(report.toMap());
    } catch (e) {
      throw Exception('فشل في تحديث تقرير الصيانة: $e');
    }
  }

  // Delete maintenance report
  Future<void> deleteMaintenanceReport(String reportId) async {
    try {
      await _firestore
          .collection(_maintenanceReportsCollection)
          .doc(reportId)
          .delete();
    } catch (e) {
      throw Exception('فشل في حذف تقرير الصيانة: $e');
    }
  }

  // Get all work records
  Stream<List<WorkRecord>> getAllWorkRecords() {
    return _firestore
        .collection(_workRecordsCollection)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => WorkRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // Get all work records within date range
  Future<List<WorkRecord>> getAllWorkRecordsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final snapshot = await _firestore
          .collection(_workRecordsCollection)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      return snapshot.docs
          .map((doc) => WorkRecord.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('فشل في جلب سجلات العمل: $e');
    }
  }

  // Get work records for a specific date range
  Stream<List<WorkRecord>> getWorkRecordsByDateRange(
    String driverId,
    DateTime startDate,
    DateTime endDate,
  ) {
    return _firestore
        .collection(_workRecordsCollection)
        .where('driverId', isEqualTo: driverId)
        .snapshots()
        .map((snapshot) {
          // Filter by date range in client-side to avoid composite index requirement
          final records = snapshot.docs
              .map((doc) => WorkRecord.fromFirestore(doc))
              .where(
                (record) =>
                    record.date.isAfter(
                      startDate.subtract(const Duration(days: 1)),
                    ) &&
                    record.date.isBefore(endDate.add(const Duration(days: 1))),
              )
              .toList();

          // Sort by date descending
          records.sort((a, b) => b.date.compareTo(a.date));
          return records;
        });
  }

  // ===== PRODUCTS METHODS =====

  // Get all products as stream
  Stream<List<Product>> getProductsStream() {
    return _firestore
        .collection(_productsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList(),
        );
  }

  // Add product
  Future<void> addProduct(Product product) async {
    try {
      await _firestore
          .collection(_productsCollection)
          .add(product.toFirestore());
    } catch (e) {
      throw Exception('فشل في إضافة المنتج: $e');
    }
  }

  // Update product
  Future<void> updateProduct(String productId, Product product) async {
    try {
      final updatedProduct = product.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection(_productsCollection)
          .doc(productId)
          .update(updatedProduct.toFirestore());
    } catch (e) {
      throw Exception('فشل في تحديث المنتج: $e');
    }
  }

  // Delete product
  Future<void> deleteProduct(String productId) async {
    try {
      await _firestore.collection(_productsCollection).doc(productId).delete();
    } catch (e) {
      throw Exception('فشل في حذف المنتج: $e');
    }
  }

  // ===== COMPANIES METHODS =====

  // Get all companies as stream
  Stream<List<Company>> getCompaniesStream() {
    return _firestore
        .collection(_companiesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Company.fromFirestore(doc)).toList(),
        );
  }

  // Add company
  Future<void> addCompany(Company company) async {
    try {
      await _firestore
          .collection(_companiesCollection)
          .add(company.toFirestore());
    } catch (e) {
      throw Exception('فشل في إضافة الشركة: $e');
    }
  }

  // Update company
  Future<void> updateCompany(String companyId, Company company) async {
    try {
      final updatedCompany = company.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection(_companiesCollection)
          .doc(companyId)
          .update(updatedCompany.toFirestore());
    } catch (e) {
      throw Exception('فشل في تحديث الشركة: $e');
    }
  }

  // Delete company
  Future<void> deleteCompany(String companyId) async {
    try {
      await _firestore.collection(_companiesCollection).doc(companyId).delete();
    } catch (e) {
      throw Exception('فشل في حذف الشركة: $e');
    }
  }

  // ===== SUPPLIES METHODS =====

  // Get supplies for a company
  Stream<List<Supply>> getSuppliesByCompanyStream(String companyId) {
    return _firestore
        .collection(_suppliesCollection)
        .where('companyId', isEqualTo: companyId)
        .orderBy('supplyDate', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Supply.fromFirestore(doc)).toList(),
        );
  }

  // Get all supplies
  Stream<List<Supply>> getAllSuppliesStream() {
    return _firestore
        .collection(_suppliesCollection)
        .orderBy('supplyDate', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Supply.fromFirestore(doc)).toList(),
        );
  }

  // Add supply
  Future<String> addSupply(Supply supply) async {
    try {
      final docRef = await _firestore
          .collection(_suppliesCollection)
          .add(supply.toFirestore());
      // Update company balance (negative means they owe us)
      await _updateCompanyBalance(supply.companyId, -supply.totalAmount);
      return docRef.id;
    } catch (e) {
      throw Exception('فشل في إضافة التوريد: $e');
    }
  }

  // Delete supply
  Future<void> deleteSupply(
    String supplyId,
    String companyId,
    double amount,
  ) async {
    try {
      await _firestore.collection(_suppliesCollection).doc(supplyId).delete();
      // Reverse the balance change
      await _updateCompanyBalance(companyId, amount);
    } catch (e) {
      throw Exception('فشل في حذف التوريد: $e');
    }
  }

  // ===== RECEIPTS METHODS =====

  // Get receipts for a company
  Stream<List<Receipt>> getReceiptsByCompanyStream(String companyId) {
    return _firestore
        .collection(_receiptsCollection)
        .where('companyId', isEqualTo: companyId)
        .orderBy('receiptDate', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Receipt.fromFirestore(doc)).toList(),
        );
  }

  // Get all receipts
  Stream<List<Receipt>> getAllReceiptsStream() {
    return _firestore
        .collection(_receiptsCollection)
        .orderBy('receiptDate', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Receipt.fromFirestore(doc)).toList(),
        );
  }

  // Add receipt
  Future<void> addReceipt(Receipt receipt) async {
    try {
      await _firestore
          .collection(_receiptsCollection)
          .add(receipt.toFirestore());
      // Update company balance (positive payment reduces what they owe)
      await _updateCompanyBalance(receipt.companyId, receipt.amount);
    } catch (e) {
      throw Exception('فشل في إضافة سند القبض: $e');
    }
  }

  // Delete receipt
  Future<void> deleteReceipt(
    String receiptId,
    String companyId,
    double amount,
  ) async {
    try {
      await _firestore.collection(_receiptsCollection).doc(receiptId).delete();
      // Reverse the balance change
      await _updateCompanyBalance(companyId, -amount);
    } catch (e) {
      throw Exception('فشل في حذف سند القبض: $e');
    }
  }

  // ===== COMPANY-SPECIFIC QUERIES =====

  // Get supplies for a specific company
  Stream<List<Supply>> getCompanySuppliesStream(String companyId) {
    return _firestore
        .collection(_suppliesCollection)
        .where('companyId', isEqualTo: companyId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Supply.fromFirestore(doc)).toList(),
        );
  }

  // Get receipts for a specific company
  Stream<List<Receipt>> getCompanyReceiptsStream(String companyId) {
    return _firestore
        .collection(_receiptsCollection)
        .where('companyId', isEqualTo: companyId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Receipt.fromFirestore(doc)).toList(),
        );
  }

  // ===== HELPER METHODS =====

  // Update company balance
  Future<void> _updateCompanyBalance(String companyId, double amount) async {
    final companyDoc = await _firestore
        .collection(_companiesCollection)
        .doc(companyId)
        .get();
    if (companyDoc.exists) {
      final currentBalance = (companyDoc.data()?['balance'] ?? 0).toDouble();
      await _firestore.collection(_companiesCollection).doc(companyId).update({
        'balance': currentBalance + amount,
        'updatedAt': Timestamp.now(),
      });
    }
  }

  // ===== VEHICLES METHODS =====

  final String _vehiclesCollection = 'vehicles';

  // Get all vehicles as stream
  Stream<List<Vehicle>> getVehiclesStream() {
    return _firestore
        .collection(_vehiclesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Vehicle.fromFirestore(doc)).toList(),
        );
  }

  // Add vehicle
  Future<String> addVehicle(Vehicle vehicle) async {
    try {
      final docRef = await _firestore
          .collection(_vehiclesCollection)
          .add(vehicle.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('فشل في إضافة السيارة: $e');
    }
  }

  // Update vehicle
  Future<void> updateVehicle(String vehicleId, Vehicle vehicle) async {
    try {
      final updatedVehicle = vehicle.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection(_vehiclesCollection)
          .doc(vehicleId)
          .update(updatedVehicle.toMap());
    } catch (e) {
      throw Exception('فشل في تحديث السيارة: $e');
    }
  }

  // Delete vehicle
  Future<void> deleteVehicle(String vehicleId) async {
    try {
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).delete();
    } catch (e) {
      throw Exception('فشل في حذف السيارة: $e');
    }
  }

  // Get vehicle by ID
  Future<Vehicle?> getVehicle(String vehicleId) async {
    try {
      final doc = await _firestore
          .collection(_vehiclesCollection)
          .doc(vehicleId)
          .get();
      if (doc.exists) {
        return Vehicle.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('فشل في جلب بيانات السيارة: $e');
    }
  }

  // Search vehicles
  Stream<List<Vehicle>> searchVehicles(String searchTerm) {
    return _firestore
        .collection(_vehiclesCollection)
        .orderBy('plateNumber')
        .snapshots()
        .map((snapshot) {
          final vehicles = snapshot.docs
              .map((doc) => Vehicle.fromFirestore(doc))
              .toList();

          if (searchTerm.isEmpty) {
            return vehicles;
          }

          return vehicles.where((vehicle) {
            final term = searchTerm.toLowerCase();
            return vehicle.plateNumber.toLowerCase().contains(term) ||
                vehicle.vehicleType.toLowerCase().contains(term) ||
                vehicle.model.toLowerCase().contains(term);
          }).toList();
        });
  }

  // Get vehicles statistics
  Stream<Map<String, int>> getVehiclesStatistics() {
    return _firestore.collection(_vehiclesCollection).snapshots().map((
      snapshot,
    ) {
      final vehicles = snapshot.docs
          .map((doc) => Vehicle.fromFirestore(doc))
          .toList();
      final totalVehicles = vehicles.length;
      final activeVehicles = vehicles.where((v) => v.status == 'active').length;

      return {
        'total': totalVehicles,
        'active': activeVehicles,
        'inactive': totalVehicles - activeVehicles,
      };
    });
  }

  // Get vehicles with expiring documents
  Stream<List<Vehicle>> getVehiclesWithExpiringDocuments({
    int daysThreshold = 30,
  }) {
    return _firestore.collection(_vehiclesCollection).snapshots().map((
      snapshot,
    ) {
      final vehicles = snapshot.docs
          .map((doc) => Vehicle.fromFirestore(doc))
          .toList();

      return vehicles.where((vehicle) {
        final docs = vehicle.documents;
        final now = DateTime.now();
        final threshold = now.add(Duration(days: daysThreshold));

        bool checkExpiry(DocumentInfo? doc) {
          if (doc?.expiryDate == null) return false;
          return doc!.expiryDate!.isBefore(threshold);
        }

        return checkExpiry(docs.registration) ||
            checkExpiry(docs.insurance) ||
            checkExpiry(docs.inspection) ||
            checkExpiry(docs.operationCard);
      }).toList();
    });
  }

  // Update vehicle document
  Future<void> updateVehicleDocument(
    String vehicleId,
    String documentType,
    DocumentInfo documentInfo,
  ) async {
    try {
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).update({
        'documents.$documentType': documentInfo.toMap(),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('فشل في تحديث مستند السيارة: $e');
    }
  }

  // ==================== Organization Documents ====================
  final String _orgDocumentsCollection = 'organization_documents';

  // Get all organization documents as a stream
  Stream<List<OrganizationDocument>> getOrganizationDocumentsStream() {
    return _firestore
        .collection(_orgDocumentsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => OrganizationDocument.fromFirestore(doc))
              .toList(),
        );
  }

  // Add organization document
  Future<String> addOrganizationDocument(OrganizationDocument document) async {
    try {
      final docRef = await _firestore
          .collection(_orgDocumentsCollection)
          .add(document.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('فشل في إضافة مستند المؤسسة: $e');
    }
  }

  // Update organization document
  Future<void> updateOrganizationDocument(
    String documentId,
    OrganizationDocument document,
  ) async {
    try {
      final updatedDoc = document.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection(_orgDocumentsCollection)
          .doc(documentId)
          .update(updatedDoc.toMap());
    } catch (e) {
      throw Exception('فشل في تحديث مستند المؤسسة: $e');
    }
  }

  // Delete organization document
  Future<void> deleteOrganizationDocument(String documentId) async {
    try {
      await _firestore
          .collection(_orgDocumentsCollection)
          .doc(documentId)
          .delete();
    } catch (e) {
      throw Exception('فشل في حذف مستند المؤسسة: $e');
    }
  }

  // Get organization document by ID
  Future<OrganizationDocument?> getOrganizationDocument(
    String documentId,
  ) async {
    try {
      final doc = await _firestore
          .collection(_orgDocumentsCollection)
          .doc(documentId)
          .get();
      if (doc.exists) {
        return OrganizationDocument.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('فشل في جلب مستند المؤسسة: $e');
    }
  }

  // Get expiring organization documents
  Stream<List<OrganizationDocument>> getExpiringOrganizationDocumentsStream({
    int daysThreshold = 30,
  }) {
    final threshold = DateTime.now().add(Duration(days: daysThreshold));
    return _firestore
        .collection(_orgDocumentsCollection)
        .where('expiryDate', isLessThanOrEqualTo: Timestamp.fromDate(threshold))
        .where('expiryDate', isGreaterThan: Timestamp.fromDate(DateTime(2000)))
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => OrganizationDocument.fromFirestore(doc))
              .toList(),
        );
  }

  // ==================== Fuel Records ====================
  final String _fuelRecordsCollection = 'fuel_records';

  // Get fuel records for a specific vehicle
  Stream<List<FuelRecord>> getFuelRecordsForVehicle(String vehicleId) {
    return _firestore
        .collection(_fuelRecordsCollection)
        .where('vehicleId', isEqualTo: vehicleId)
        .snapshots()
        .map((snapshot) {
          final records = snapshot.docs
              .map((doc) => FuelRecord.fromFirestore(doc))
              .toList();
          // Sort locally to avoid composite index requirement
          records.sort((a, b) => b.date.compareTo(a.date));
          return records;
        });
  }

  // Get all fuel records
  Stream<List<FuelRecord>> getAllFuelRecordsStream() {
    return _firestore
        .collection(_fuelRecordsCollection)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => FuelRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // Add fuel record
  Future<String> addFuelRecord(FuelRecord fuelRecord) async {
    try {
      final docRef = await _firestore
          .collection(_fuelRecordsCollection)
          .add(fuelRecord.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('فشل في إضافة سجل الوقود: $e');
    }
  }

  // Delete fuel record
  Future<void> deleteFuelRecord(String recordId) async {
    try {
      await _firestore
          .collection(_fuelRecordsCollection)
          .doc(recordId)
          .delete();
    } catch (e) {
      throw Exception('فشل في حذف سجل الوقود: $e');
    }
  }

  // Update fuel record
  Future<void> updateFuelRecord(String recordId, FuelRecord fuelRecord) async {
    try {
      await _firestore
          .collection(_fuelRecordsCollection)
          .doc(recordId)
          .update(fuelRecord.toFirestore());
    } catch (e) {
      throw Exception('فشل في تحديث سجل الوقود: $e');
    }
  }

  // Get fuel statistics for a vehicle
  Stream<Map<String, double>> getVehicleFuelStatistics(String vehicleId) {
    return _firestore
        .collection(_fuelRecordsCollection)
        .where('vehicleId', isEqualTo: vehicleId)
        .snapshots()
        .map((snapshot) {
          final records = snapshot.docs
              .map((doc) => FuelRecord.fromFirestore(doc))
              .toList();

          double totalQuantity = 0;
          double totalAmount = 0;

          for (var record in records) {
            totalQuantity += record.quantity;
            totalAmount += record.amount;
          }

          return {
            'totalQuantity': totalQuantity,
            'totalAmount': totalAmount,
            'recordsCount': records.length.toDouble(),
          };
        });
  }

  // ==================== Accident Reports ====================
  final String _accidentReportsCollection = 'accident_reports';

  // Get accident reports for a specific vehicle
  Stream<List<AccidentReport>> getAccidentReportsForVehicle(String vehicleId) {
    return _firestore
        .collection(_accidentReportsCollection)
        .where('vehicleId', isEqualTo: vehicleId)
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
              .map((doc) => AccidentReport.fromFirestore(doc))
              .toList();
          // Sort locally to avoid composite index requirement
          reports.sort((a, b) => b.accidentDate.compareTo(a.accidentDate));
          return reports;
        });
  }

  // Get all accident reports
  Stream<List<AccidentReport>> getAllAccidentReportsStream() {
    return _firestore
        .collection(_accidentReportsCollection)
        .orderBy('accidentDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AccidentReport.fromFirestore(doc))
              .toList(),
        );
  }

  // Add accident report
  Future<String> addAccidentReport(AccidentReport report) async {
    try {
      final docRef = await _firestore
          .collection(_accidentReportsCollection)
          .add(report.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('فشل في إضافة تقرير الحادث: $e');
    }
  }

  // Update accident report
  Future<void> updateAccidentReport(
    String reportId,
    AccidentReport report,
  ) async {
    try {
      final updatedReport = report.copyWith(updatedAt: DateTime.now());
      await _firestore
          .collection(_accidentReportsCollection)
          .doc(reportId)
          .update(updatedReport.toFirestore());
    } catch (e) {
      throw Exception('فشل في تحديث تقرير الحادث: $e');
    }
  }

  // Delete accident report
  Future<void> deleteAccidentReport(String reportId) async {
    try {
      await _firestore
          .collection(_accidentReportsCollection)
          .doc(reportId)
          .delete();
    } catch (e) {
      throw Exception('فشل في حذف تقرير الحادث: $e');
    }
  }

  // Get accident statistics for a vehicle
  Stream<Map<String, dynamic>> getVehicleAccidentStatistics(String vehicleId) {
    return _firestore
        .collection(_accidentReportsCollection)
        .where('vehicleId', isEqualTo: vehicleId)
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
              .map((doc) => AccidentReport.fromFirestore(doc))
              .toList();

          int minorCount = 0;
          int moderateCount = 0;
          int severeCount = 0;
          double totalCost = 0;

          for (var report in reports) {
            switch (report.severity) {
              case 'minor':
                minorCount++;
                break;
              case 'moderate':
                moderateCount++;
                break;
              case 'severe':
                severeCount++;
                break;
            }
            totalCost += report.actualCost ?? report.estimatedCost ?? 0;
          }

          return {
            'totalAccidents': reports.length,
            'minorCount': minorCount,
            'moderateCount': moderateCount,
            'severeCount': severeCount,
            'totalCost': totalCost,
          };
        });
  }

  // ==================== Driver-Vehicle Assignment Methods ====================

  // Get unassigned vehicles (vehicles without a driver)
  Stream<List<Vehicle>> getUnassignedVehiclesStream() {
    return _firestore
        .collection(_vehiclesCollection)
        .snapshots()
        .map((snapshot) {
          final vehicles = snapshot.docs
              .map((doc) => Vehicle.fromFirestore(doc))
              .toList();
          // Filter vehicles where driverId is null or empty
          return vehicles
              .where((v) => v.driverId == null || v.driverId!.isEmpty)
              .toList();
        });
  }

  // Get vehicle assigned to a specific driver
  Stream<Vehicle?> getVehicleForDriver(String driverId) {
    return _firestore
        .collection(_vehiclesCollection)
        .where('driverId', isEqualTo: driverId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return Vehicle.fromFirestore(snapshot.docs.first);
        });
  }

  // Assign a driver to a vehicle
  Future<void> assignDriverToVehicle(
    String vehicleId,
    String driverId,
    String driverName,
  ) async {
    try {
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).update({
        'driverId': driverId,
        'driverName': driverName,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('فشل في تعيين السائق للسيارة: $e');
    }
  }

  // Remove driver from vehicle (unassign)
  Future<void> unassignDriverFromVehicle(String vehicleId) async {
    try {
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).update({
        'driverId': null,
        'driverName': null,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('فشل في إلغاء تعيين السائق من السيارة: $e');
    }
  }

  // Get driver by userId (for driver home screen)
  Future<Driver?> getDriverByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      if (snapshot.docs.isEmpty) return null;
      return Driver.fromFirestore(snapshot.docs.first);
    } catch (e) {
      throw Exception('فشل في جلب بيانات السائق: $e');
    }
  }

  // Stream for driver by userId
  Stream<Driver?> getDriverByUserIdStream(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return Driver.fromFirestore(snapshot.docs.first);
        });
  }

  // ==================== Deductions Methods ====================
  final String _deductionsCollection = 'deductions';

  // Add a new deduction
  Future<void> addDeduction(Deduction deduction) async {
    try {
      await _firestore
          .collection(_deductionsCollection)
          .add(deduction.toMap());
    } catch (e) {
      throw Exception('فشل في إضافة الاستقطاع: $e');
    }
  }

  // Get deductions for a specific driver
  Stream<List<Deduction>> getDeductionsForDriver(String driverId) {
    return _firestore
        .collection(_deductionsCollection)
        .where('driverId', isEqualTo: driverId)
        .snapshots()
        .map((snapshot) {
          final deductions = snapshot.docs
              .map((doc) => Deduction.fromFirestore(doc))
              .toList();
          deductions.sort((a, b) => b.date.compareTo(a.date));
          return deductions;
        });
  }

  // Get deductions for a driver within date range
  Stream<List<Deduction>> getDeductionsByDateRange(
    String driverId,
    DateTime startDate,
    DateTime endDate,
  ) {
    return _firestore
        .collection(_deductionsCollection)
        .where('driverId', isEqualTo: driverId)
        .snapshots()
        .map((snapshot) {
          final deductions = snapshot.docs
              .map((doc) => Deduction.fromFirestore(doc))
              .where(
                (deduction) =>
                    deduction.date.isAfter(
                      startDate.subtract(const Duration(days: 1)),
                    ) &&
                    deduction.date.isBefore(endDate.add(const Duration(days: 1))),
              )
              .toList();
          deductions.sort((a, b) => b.date.compareTo(a.date));
          return deductions;
        });
  }

  // Get all deductions
  Stream<List<Deduction>> getAllDeductions() {
    return _firestore
        .collection(_deductionsCollection)
        .snapshots()
        .map((snapshot) {
          final deductions = snapshot.docs
              .map((doc) => Deduction.fromFirestore(doc))
              .toList();
          deductions.sort((a, b) => b.date.compareTo(a.date));
          return deductions;
        });
  }

  // Get all deductions within date range
  Future<List<Deduction>> getAllDeductionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final snapshot = await _firestore
          .collection(_deductionsCollection)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      final deductions = snapshot.docs
          .map((doc) => Deduction.fromFirestore(doc))
          .toList();
      deductions.sort((a, b) => b.date.compareTo(a.date));
      return deductions;
    } catch (e) {
      throw Exception('فشل في جلب الاستقطاعات: $e');
    }
  }

  // Update a deduction
  Future<void> updateDeduction(String deductionId, Deduction deduction) async {
    try {
      await _firestore
          .collection(_deductionsCollection)
          .doc(deductionId)
          .update(deduction.toMap());
    } catch (e) {
      throw Exception('فشل في تحديث الاستقطاع: $e');
    }
  }

  // Delete a deduction
  Future<void> deleteDeduction(String deductionId) async {
    try {
      await _firestore
          .collection(_deductionsCollection)
          .doc(deductionId)
          .delete();
    } catch (e) {
      throw Exception('فشل في حذف الاستقطاع: $e');
    }
  }
}
