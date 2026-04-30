import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:open_filex/open_filex.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:universal_html/html.dart' as html;

class MergedFarmerDataScreen extends StatefulWidget {
  @override
  _MergedFarmerDataScreenState createState() => _MergedFarmerDataScreenState();
}

class _MergedFarmerDataScreenState extends State<MergedFarmerDataScreen> {
  List<Map<String, dynamic>> _mergedData = [];
  List<Map<String, dynamic>> _filteredData = [];
  bool _isLoading = true;
  bool _hasMore = true;
  DocumentSnapshot? _lastDocument;
  final int _pageSize = 50;
  final ScrollController _scrollController = ScrollController();
  final List<ColumnDef> _columnDefs = [];

  TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounce;

  // List of mandatory fields that must be present in both documents
  final List<String> _mandatoryFarmerFields = [
    'rationCard',
    'farmerName',
  ];

  final List<String> _mandatoryExpenseFields = [
    'crop',
    'crop_type',
    'season',
  ];

  @override
  void initState() {
    super.initState();
    _initializeColumnDefs();
    _fetchFirstPage();
    _scrollController.addListener(_scrollListener);

    _searchController.addListener(() {
      if (_debounce?.isActive ?? false) _debounce!.cancel();
      _debounce = Timer(Duration(milliseconds: 300), () {
        setState(() {
          _searchQuery = _searchController.text.toLowerCase();
          _filterData();
        });
      });
    });
  }

  void _filterData() {
    if (_searchQuery.isEmpty) {
      _filteredData = List.from(_mergedData);
    } else {
      _filteredData = _mergedData.where((entry) {
        return entry.values.any((value) =>
            value.toString().toLowerCase().contains(_searchQuery));
      }).toList();
    }
    print("DEBUG: Filtered to ${_filteredData.length} records");
  }

  void _initializeColumnDefs() {
    _columnDefs.addAll([
      ColumnDef('Ration Card No', 'rationCardNo', TextAlign.center),
      ColumnDef('Farmer Name', 'farmerName', TextAlign.left),
      ColumnDef('Village', 'village', TextAlign.left),
      ColumnDef('Block', 'block', TextAlign.left),
      ColumnDef('Mobile', 'mobile', TextAlign.center),
      // Land Size Fields from farm_expenses (NOT farmer_details)
      ColumnDef('Own Land Size (Bigha)', 'ownLandSize', TextAlign.center),
      ColumnDef('Rented Land Size (Bigha)', 'rentedLandSize', TextAlign.center),
      ColumnDef('Survey Numbers', 'surveyNumbers', TextAlign.left),
      ColumnDef('Field Name', 'fieldName', TextAlign.left),
      ColumnDef('District', 'district', TextAlign.left),
      
      // Crop details
      ColumnDef('Crop', 'crop', TextAlign.left),
      ColumnDef('Crop Type', 'cropType', TextAlign.left),
      ColumnDef('Season', 'season', TextAlign.left),
      ColumnDef('Crop Cultivation Area', 'Crop cultivation area', TextAlign.left),
      
      // Land preparation
      ColumnDef('Land Preparation Before Planting', 'landPrepBefore', TextAlign.center),
      ColumnDef('Land Preparation Cost', 'landPreparationCost', TextAlign.center),
      
      // Seeds and planting
      ColumnDef('Seed Cost', 'seedCost', TextAlign.center),
      ColumnDef('Transplant Cost', 'transplantCost', TextAlign.center),
      
      // Fertilizers
      ColumnDef('DAP Quantity', 'dapQuantity', TextAlign.center),
      ColumnDef('DAP Cost', 'dapCost', TextAlign.center),
      ColumnDef('Urea Quantity', 'ureaQuantity', TextAlign.center),
      ColumnDef('Urea Cost', 'ureaCost', TextAlign.center),
      ColumnDef('SSP Quantity', 'sspQuantity', TextAlign.center),
      ColumnDef('SSP Cost', 'sspCost', TextAlign.center),
      ColumnDef('NPK Quantity', 'npkQuantity', TextAlign.center),
      ColumnDef('NPK Cost', 'npkCost', TextAlign.center),
      ColumnDef('Bio Fertilizer Quantity', 'bioFertilizerQuantity', TextAlign.center),
      ColumnDef('Bio Fertilizer Cost', 'bioFertilizerCost', TextAlign.center),
      
      // Weed and pest control
      ColumnDef('Weedicides Cost', 'weedicidesCost', TextAlign.center),
      ColumnDef('Diseases', 'diseases', TextAlign.left),
      ColumnDef('Pests', 'pests', TextAlign.left),
      ColumnDef('Disease Control Cost', 'diseaseControlCost', TextAlign.center),
      ColumnDef('Pesticides Cost', 'pesticidesCost', TextAlign.center),
      
      // Irrigation
      ColumnDef('Irrigation Count', 'irrigationCount', TextAlign.center),
      ColumnDef('Irrigation Cost', 'irrigationCost', TextAlign.center),
      
      // Harvest and labor
      ColumnDef('Harvest Cost', 'harvestCost', TextAlign.center),
      ColumnDef('Labor Cost', 'laborCost', TextAlign.center),
      ColumnDef('Other Cost', 'otherCost', TextAlign.center),
      
      // Production and income
      ColumnDef('Total Production', 'totalProduction', TextAlign.center),
      ColumnDef('Selling Price', 'sellingPrice', TextAlign.center),
      ColumnDef('Total Income', 'totalIncome', TextAlign.center),
      ColumnDef('Total Expense', 'totalExpense', TextAlign.center),
      ColumnDef('Net Income', 'netIncome', TextAlign.center),
      
      // Other products
      ColumnDef('Other Products', 'otherProducts', TextAlign.center),
      ColumnDef('Other Products Value', 'otherProductsValue', TextAlign.center),
      
      // Additional fields from fieldKeys
      ColumnDef('Diseases Other', 'diseasesOther', TextAlign.left),
      ColumnDef('Pests Other', 'pestsOther', TextAlign.left),
      ColumnDef('Edible Other', 'edibleOther', TextAlign.left),
      ColumnDef('Vegetable Other', 'vegetableOther', TextAlign.left),
      ColumnDef('Horticulture Other', 'horticultureOther', TextAlign.left),
      
      // Timestamps
      ColumnDef('Farmer Timestamp', 'farmerTimestamp', TextAlign.center),
      ColumnDef('Expense Timestamp', 'expenseTimestamp', TextAlign.center),
    ]);
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      _fetchNextPage();
    }
  }

  Future<void> _fetchFirstPage() async {
    setState(() {
      _isLoading = true;
      _mergedData = [];
      _lastDocument = null;
      _hasMore = true;
    });
    await _fetchMergedData();
    setState(() => _isLoading = false);
  }

  Future<void> _fetchNextPage() async {
    if (!_hasMore || _isLoading) return;
    setState(() => _isLoading = true);
    await _fetchMergedData();
    setState(() => _isLoading = false);
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return '-';
    if (timestamp is Timestamp) {
      return DateFormat('dd MMM yyyy HH:mm').format(timestamp.toDate());
    }
    return timestamp.toString();
  }

  String _formatArray(dynamic value) {
    if (value == null) return '-';
    if (value is List) {
      return value.isEmpty ? '-' : value.join(', ');
    }
    return value.toString();
  }

  // Helper function to format field values for display
  String _formatValueForDisplay(dynamic value) {
    if (value == null) return '-';
    final strValue = value.toString().trim();
    return strValue.isEmpty ? '-' : strValue;
  }

  Future<void> _fetchMergedData() async {
  try {
    print("=== SCREEN FETCH: Starting ===");
    
    // Fetch paginated expense records (instead of farmers)
    // This ensures every expense is shown even if there are thousands of farmers
    Query expenseQuery = FirebaseFirestore.instance
        .collection('farm_expenses')
        .orderBy('timestamp', descending: true)
        .limit(_pageSize);

    if (_lastDocument != null) {
      print("SCREEN: Starting after last document");
      expenseQuery = expenseQuery.startAfterDocument(_lastDocument!);
    }

    final expenseSnapshot = await expenseQuery.get();
    if (!mounted) return;
    print("SCREEN: Fetched ${expenseSnapshot.docs.length} expense records");
    
    if (expenseSnapshot.docs.isEmpty) {
      setState(() {
        _hasMore = false;
        print("SCREEN: No more expense records");
      });
      return;
    }

    _lastDocument = expenseSnapshot.docs.last;
    print("SCREEN: Set last document for pagination");

    // Collect unique ration cards from the expenses
    Set<String> allRationCards = Set();
    for (var doc in expenseSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final rationCard = data['ration_card_no']?.toString().trim() ?? '';
      if (rationCard.isNotEmpty) {
        allRationCards.add(rationCard);
      }
    }

    print("SCREEN: Unique ration cards in batch: ${allRationCards.length}");

    // Convert Set to List for whereIn query to fetch farmer details
    List<String> rationCardList = allRationCards.toList();
    Map<String, Map<String, dynamic>> farmerDataMap = {};

    if (rationCardList.isNotEmpty) {
      // Fetch corresponding farmer details in batches
      int batchSize = 25; 
      for (int i = 0; i < rationCardList.length; i += batchSize) {
        int end = i + batchSize < rationCardList.length ? i + batchSize : rationCardList.length;
        List<String> batch = rationCardList.sublist(i, end);
        
        try {
          final farmerSnapshot = await FirebaseFirestore.instance
              .collection('farmer_details')
              .where('rationCard', whereIn: batch)
              .get();
          
          for (var doc in farmerSnapshot.docs) {
            final farmerData = doc.data() as Map<String, dynamic>;
            final rationCard = farmerData['rationCard']?.toString().trim() ?? '';
            final farmerName = farmerData['farmerName']?.toString().trim() ?? '';
            if (rationCard.isNotEmpty && farmerName.isNotEmpty) {
              final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
              farmerDataMap[compositeKey] = farmerData;
            }
          }
        } catch (e) {
          print("SCREEN: Error fetching farmer batch: $e");
        }
      }
    }

    print("SCREEN: Farmer records found: ${farmerDataMap.length}");

    // Merge data
    List<Map<String, dynamic>> pageData = [];
    int matchCount = 0;
    int noMatchCount = 0;
    
    for (var doc in expenseSnapshot.docs) {
      final cropData = doc.data() as Map<String, dynamic>;
      final rationCard = cropData['ration_card_no']?.toString().trim() ?? '';
      final farmerName = cropData['farmer_name']?.toString().trim() ?? '';
      final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
      
      if (!farmerDataMap.containsKey(compositeKey)) {
        noMatchCount++;
        continue;
      }
      
      matchCount++;
      final farmerData = farmerDataMap[compositeKey]!;

      // Validate mandatory fields
      bool hasAllFarmerFields = _mandatoryFarmerFields.every(
        (field) => farmerData.containsKey(field) && farmerData[field] != null
      );
      
      bool hasAllExpenseFields = _mandatoryExpenseFields.every(
        (field) => cropData.containsKey(field) && cropData[field] != null
      );
      
      if (!hasAllFarmerFields || !hasAllExpenseFields) {
        continue;
      }

      // Calculate net income
      final totalIncome = (cropData['total_income'] as num?)?.toDouble() ?? 0;
      final totalExpense = (cropData['total_expense'] as num?)?.toDouble() ?? 0;
      final netIncome = totalIncome - totalExpense;

      // Format arrays
      final surveyNumbers = _formatArray(cropData['survey_numbers']);
      final diseases = _formatArray(cropData['diseases']);
      final pests = _formatArray(cropData['pests']);

      pageData.add({
        'rationCardNo': _formatValueForDisplay(rationCard),
        'farmerName': _formatValueForDisplay(farmerName),
        'village': _formatValueForDisplay(farmerData['village']),
        'block': _formatValueForDisplay(farmerData['block']),
        'mobile': _formatValueForDisplay(farmerData['mobile']),
        'ownLandSize': _formatValueForDisplay(cropData['own_land_size']),
        'rentedLandSize': _formatValueForDisplay(cropData['rented_land_size']),
        'surveyNumbers': _formatValueForDisplay(surveyNumbers),
        'fieldName': _formatValueForDisplay(farmerData['fieldName']),
        'district': _formatValueForDisplay(farmerData['district']),
        'farmerTimestamp': _formatTimestamp(farmerData['timestamp']),

        // Crop details
        'crop': _formatValueForDisplay(cropData['crop']),
        'cropType': _formatValueForDisplay(cropData['crop_type']),
        'season': _formatValueForDisplay(cropData['season']),
        'Crop cultivation area': _formatValueForDisplay(cropData['Crop cultivation area']),
        
        // Land preparation
        'landPrepBefore': _formatValueForDisplay(cropData['land_preparation_before_planting']),
        'landPreparationCost': _formatValueForDisplay(cropData['land_preparation_cost']),
        
        // Seeds and planting
        'seedCost': _formatValueForDisplay(cropData['seed_cost']),
        'transplantCost': _formatValueForDisplay(cropData['transplant_cost']),
        
        // Fertilizers
        'dapQuantity': _formatValueForDisplay(cropData['dap_quantity']),
        'dapCost': _formatValueForDisplay(cropData['dap_cost']),
        'ureaQuantity': _formatValueForDisplay(cropData['urea_quantity']),
        'ureaCost': _formatValueForDisplay(cropData['urea_cost']),
        'sspQuantity': _formatValueForDisplay(cropData['ssp_quantity']),
        'sspCost': _formatValueForDisplay(cropData['ssp_cost']),
        'npkQuantity': _formatValueForDisplay(cropData['npk_quantity']),
        'npkCost': _formatValueForDisplay(cropData['npk_cost']),
        'bioFertilizerQuantity': _formatValueForDisplay(cropData['bio_fertilizer_quantity']),
        'bioFertilizerCost': _formatValueForDisplay(cropData['bio_fertilizer_cost']),
        
        // Weed and pest control
        'weedicidesCost': _formatValueForDisplay(cropData['weedicides_cost']),
        'diseases': _formatValueForDisplay(diseases),
        'pests': _formatValueForDisplay(pests),
        'diseaseControlCost': _formatValueForDisplay(cropData['disease_control_cost']),
        'pesticidesCost': _formatValueForDisplay(cropData['pesticides_cost']),
        
        // Irrigation
        'irrigationCount': _formatValueForDisplay(cropData['irrigation_count']),
        'irrigationCost': _formatValueForDisplay(cropData['irrigation_cost']),
        
        // Harvest and labor
        'harvestCost': _formatValueForDisplay(cropData['harvest_cost']),
        'laborCost': _formatValueForDisplay(cropData['labor_cost']),
        'otherCost': _formatValueForDisplay(cropData['other_cost']),
        
        // Production and income
        'totalProduction': _formatValueForDisplay(cropData['total_production']),
        'sellingPrice': _formatValueForDisplay(cropData['selling_price']),
        'totalIncome': totalIncome == 0 ? '-' : totalIncome.toStringAsFixed(2),
        'totalExpense': totalExpense == 0 ? '-' : totalExpense.toStringAsFixed(2),
        'netIncome': netIncome == 0 ? '-' : netIncome.toStringAsFixed(2),
        
        // Other products
        'otherProducts': _formatValueForDisplay(cropData['other_products']),
        'otherProductsValue': _formatValueForDisplay(cropData['other_products_value']),
        
        // Additional fields from fieldKeys
        'diseasesOther': _formatValueForDisplay(cropData['diseases_other']),
        'pestsOther': _formatValueForDisplay(cropData['pests_other']),
        'edibleOther': _formatValueForDisplay(cropData['edible_other']),
        'vegetableOther': _formatValueForDisplay(cropData['vegetable_other']),
        'horticultureOther': _formatValueForDisplay(cropData['horticulture_other']),
        
        'expenseTimestamp': _formatTimestamp(cropData['timestamp']),
      });
    }

    print("=== SCREEN SUMMARY ===");
    print("Expenses in batch: ${expenseSnapshot.docs.length}");
    print("Matched: $matchCount, No match: $noMatchCount");
    print("New merged records: ${pageData.length}");
    print("Total screen records now: ${_mergedData.length + pageData.length}");
    print("=== END SUMMARY ===");

    if (!mounted) return;

    setState(() {
      _mergedData.addAll(pageData);
      _filterData();
      
      if (expenseSnapshot.docs.length < _pageSize) {
        _hasMore = false;
      }
    });
  } catch (e) {
    print("Error fetching merged data: $e");
    setState(() {
      _isLoading = false;
    });
  }
}

  // Fetch ALL data for Excel export - Using SAME LOGIC as screen but with original values
 Future<List<Map<String, dynamic>>> _fetchAllDataForExcel() async {
  List<Map<String, dynamic>> allData = [];
  
  try {
    print("=== EXCEL: Starting data fetch ===");
    
    // Fetch all farmer details
    final farmerSnapshot = await FirebaseFirestore.instance
        .collection('farmer_details')
        .get();

    print("EXCEL: Found ${farmerSnapshot.docs.length} total farmer documents");
    
    // Create a map of NORMALIZED COMPOSITE KEY to farmer data
    Map<String, Map<String, dynamic>> farmerMap = {};
    for (var doc in farmerSnapshot.docs) {
      final farmerData = doc.data() as Map<String, dynamic>;
      final rationCard = farmerData['rationCard']?.toString().trim() ?? '';
      final farmerName = farmerData['farmerName']?.toString().trim() ?? '';
      if (rationCard.isNotEmpty && farmerName.isNotEmpty) {
        final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
        farmerMap[compositeKey] = farmerData;
      }
    }

    print("EXCEL: Farmer map has ${farmerMap.length} entries");

    // Fetch all expense records
    final cropSnapshot = await FirebaseFirestore.instance
        .collection('farm_expenses')
        .get();

    print("EXCEL: Found ${cropSnapshot.docs.length} total expense records");

    // Process each expense record with NORMALIZED COMPOSITE KEY matching
    int matchCount = 0;
    
    for (var cropDoc in cropSnapshot.docs) {
      final cropData = cropDoc.data() as Map<String, dynamic>;
      final rationCard = cropData['ration_card_no']?.toString().trim() ?? '';
      final farmerName = cropData['farmer_name']?.toString().trim() ?? '';
      
      if (rationCard.isNotEmpty && farmerName.isNotEmpty) {
        final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
        
        if (farmerMap.containsKey(compositeKey)) {
          matchCount++;
          final farmerData = farmerMap[compositeKey]!;
          
          // Calculate net income
          final totalIncome = (cropData['total_income'] as num?)?.toDouble() ?? 0;
          final totalExpense = (cropData['total_expense'] as num?)?.toDouble() ?? 0;
          final netIncome = totalIncome - totalExpense;

          // Format arrays
          final surveyNumbers = _formatArray(cropData['survey_numbers']);
          final diseases = _formatArray(cropData['diseases']);
          final pests = _formatArray(cropData['pests']);

          allData.add({
            'rationCardNo': rationCard,
            'farmerName': farmerName,
            'village': farmerData['village'] ?? '',
            'block': farmerData['block'] ?? '',
            'mobile': farmerData['mobile'] ?? '',
            'ownLandSize': cropData['own_land_size']?.toString() ?? '',
            'rentedLandSize': cropData['rented_land_size']?.toString() ?? '',
            'surveyNumbers': surveyNumbers,
            'fieldName': farmerData['fieldName'] ?? '',
            'district': farmerData['district'] ?? '',
            'farmerTimestamp': _formatTimestamp(farmerData['timestamp']),

            // Crop details
            'crop': cropData['crop'] ?? '',
            'cropType': cropData['crop_type'] ?? '',
            'season': cropData['season'] ?? '',
            'Crop cultivation area': cropData['Crop cultivation area'] ?? '',
            
            // Land preparation
            'landPrepBefore': cropData['land_preparation_before_planting'] ?? '',
            'landPreparationCost': cropData['land_preparation_cost']?.toString() ?? '',
            
            // Seeds and planting
            'seedCost': cropData['seed_cost']?.toString() ?? '',
            'transplantCost': cropData['transplant_cost']?.toString() ?? '',
            
            // Fertilizers
            'dapQuantity': cropData['dap_quantity']?.toString() ?? '',
            'dapCost': cropData['dap_cost']?.toString() ?? '',
            'ureaQuantity': cropData['urea_quantity']?.toString() ?? '',
            'ureaCost': cropData['urea_cost']?.toString() ?? '',
            'sspQuantity': cropData['ssp_quantity']?.toString() ?? '',
            'sspCost': cropData['ssp_cost']?.toString() ?? '',
            'npkQuantity': cropData['npk_quantity']?.toString() ?? '',
            'npkCost': cropData['npk_cost']?.toString() ?? '',
            'bioFertilizerQuantity': cropData['bio_fertilizer_quantity']?.toString() ?? '',
            'bioFertilizerCost': cropData['bio_fertilizer_cost']?.toString() ?? '',
            
            // Weed and pest control
            'weedicidesCost': cropData['weedicides_cost']?.toString() ?? '',
            'diseases': diseases,
            'pests': pests,
            'diseaseControlCost': cropData['disease_control_cost']?.toString() ?? '',
            'pesticidesCost': cropData['pesticides_cost']?.toString() ?? '',
            
            // Irrigation
            'irrigationCount': cropData['irrigation_count']?.toString() ?? '',
            'irrigationCost': cropData['irrigation_cost']?.toString() ?? '',
            
            // Harvest and labor
            'harvestCost': cropData['harvest_cost']?.toString() ?? '',
            'laborCost': cropData['labor_cost']?.toString() ?? '',
            'otherCost': cropData['other_cost']?.toString() ?? '',
            
            // Production and income
            'totalProduction': cropData['total_production']?.toString() ?? '',
            'sellingPrice': cropData['selling_price']?.toString() ?? '',
            'totalIncome': totalIncome.toStringAsFixed(2),
            'totalExpense': totalExpense.toStringAsFixed(2),
            'netIncome': netIncome.toStringAsFixed(2),
            
            // Other products
            'otherProducts': cropData['other_products']?.toString() ?? '',
            'otherProductsValue': cropData['other_products_value']?.toString() ?? '',
            
            // Additional fields from fieldKeys
            'diseasesOther': cropData['diseases_other'] ?? '',
            'pestsOther': cropData['pests_other'] ?? '',
            'edibleOther': cropData['edible_other'] ?? '',
            'vegetableOther': cropData['vegetable_other'] ?? '',
            'horticultureOther': cropData['horticulture_other'] ?? '',
            
            'expenseTimestamp': _formatTimestamp(cropData['timestamp']),
          });
        }
      }
    }

    print("=== EXCEL SUMMARY ===");
    print("Total exported records: ${allData.length}");
    print("=== END EXCEL DEBUG ===");

    return allData;
  } catch (e) {
    print("Error fetching all data for Excel: $e");
    throw e;
  }
}

   Future<void> _exportToExcel(BuildContext context) async {
    try {
      // Show export progress dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Exporting data to Excel...'),
            ],
          ),
        );
      },
    );

      // Fetch ALL data for Excel export
      final allData = await _fetchAllDataForExcel();
      
      // Close the initial dialog and show progress dialog
      if (!mounted) return;
      Navigator.of(context).pop();
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Generating Excel file...\nRecords: ${allData.length}'),
              ],
            ),
          );
        },
      );

      print("Starting Excel export with ${allData.length} records");

      // Create Excel with optimized settings for large datasets
      final excel = Excel.createExcel();
      final sheet = excel['Farmer Data'];

      // Add headers
      List<String> headers = _columnDefs.map((col) => col.header).toList();
      sheet.appendRow(headers);

      // Add data rows in batches to avoid memory issues
      final int batchSize = 1000; // Process 1000 rows at a time
      int processedRows = 0;
      
      for (int i = 0; i < allData.length; i += batchSize) {
        final end = (i + batchSize < allData.length) ? i + batchSize : allData.length;
        final batch = allData.sublist(i, end);
        
        for (var data in batch) {
          List<dynamic> row = _columnDefs.map((col) {
            final value = data[col.key] ?? '';
            // Handle numeric values for Excel
            if (col.key.endsWith('Cost') ||
                col.key.endsWith('Income') ||
                col.key.endsWith('Expense') ||
                col.key.endsWith('Price') ||
                col.key.endsWith('Value') ||
                col.key.contains('LandSize') ||
                col.key.contains('Production') ||
                col.key.contains('Quantity')) {
              final numValue = double.tryParse(value.toString());
              return numValue ?? value.toString();
            }
            return value.toString();
          }).toList();
          
          sheet.appendRow(row);
          processedRows++;
        }
        
        // Update progress every batch
        if (processedRows % batchSize == 0) {
          print("Processed $processedRows rows...");
        }
      }

      print("Completed processing $processedRows rows");

      // Encode the Excel file
      final encodedBytes = excel.encode();
      
      if (encodedBytes == null) {
        throw Exception('Failed to encode Excel file');
      }

      final fileName = 'Farmers_Data_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';

      // Close the progress dialog
      if (!mounted) return;
      Navigator.of(context).pop();

      // Only share the file (removed download logic)
      await _shareFile(encodedBytes, fileName, context);

      print("Excel export completed successfully: $fileName");

    } catch (e) {
      // Close any open dialogs on error
      Navigator.of(context).pop();
      print("Error exporting to Excel: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  // Unified file sharing method
  Future<void> _shareFile(List<int> bytes, String fileName, BuildContext context) async {
    try {
      if (kIsWeb) {
        // For web, create a temporary file and share (if supported by browser)
        _shareFileOnWeb(bytes, fileName, context);
      } else {
        // For mobile, save temporarily and share
        await _shareFileOnMobile(bytes, fileName, context);
      }
    } catch (e) {
      print("File sharing error: $e");
      rethrow;
    }
  }

   // Web file sharing implementation
void _shareFileOnWeb(List<int> bytes, String fileName, BuildContext context) {
  try {
    // Create a Blob and download link for web
    final blob = html.Blob([bytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Excel file is ready for sharing!'),
        backgroundColor: Colors.green,
      ),
    );
  } catch (e) {
    print("Web file sharing error: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('File sharing failed: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  // Mobile file sharing implementation
  Future<void> _shareFileOnMobile(List<int> bytes, String fileName, BuildContext context) async {
    try {
      // Get temporary directory to store file for sharing
      final tempDir = await getTemporaryDirectory();
      final filePath = p.join(tempDir.path, fileName);
      final file = File(filePath);
      
      // Write file to temporary location
      await file.writeAsBytes(bytes, flush: true);
      
      print("File prepared for sharing at: $filePath");
      print("File size: ${bytes.length} bytes");

      // Share the file using the share package
      await Share.shareXFiles(
        [XFile(file.path)], 
        text: 'Farmers Data Export - ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
        subject: 'Farmers Data Excel Export',
      );

      // Clean up: delete temporary file after a delay
      Future.delayed(Duration(seconds: 30), () async {
        try {
          if (await file.exists()) {
            await file.delete();
            print("Temporary file cleaned up: $filePath");
          }
        } catch (e) {
          print("Error cleaning up temporary file: $e");
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Excel file shared successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print("Mobile file sharing error: $e");
      rethrow;
    }
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search any field...',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildDataTable() {
    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.grey[300],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 12,
          headingRowHeight: 50,
          dataRowHeight: 60,
          headingRowColor: MaterialStateProperty.resolveWith(
            (states) => Colors.blueGrey[50],
          ),
          columns: _columnDefs.map((col) {
            return DataColumn(
              label: Container(
                constraints: BoxConstraints(minWidth: 120),
                child: Text(
                  col.header,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.blueGrey[800],
                  ),
                  textAlign: col.alignment,
                ),
              ),
            );
          }).toList(),
          rows: _filteredData.map((data) {
            return DataRow(
              color: MaterialStateProperty.resolveWith<Color>(
                (Set<MaterialState> states) {
                  return _filteredData.indexOf(data) % 2 == 0
                      ? Colors.grey[50]!
                      : Colors.white;
                },
              ),
              cells: _columnDefs.map((col) {
                final value = data[col.key]?.toString() ?? '-';
                final displayValue = value.isEmpty ? '-' : value;
                
                return DataCell(
                  Container(
                    constraints: BoxConstraints(minWidth: 120),
                    child: Text(
                      displayValue,
                      style: TextStyle(fontSize: 11),
                      textAlign: col.alignment,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              }).toList(),
            );
          }).toList(),
        ),
      )
      );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'No farmers found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Ensure farmers have both details and expenses records with matching names',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _fetchFirstPage,
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWideScreen = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmers Data'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _exportToExcel(context),
            tooltip: 'Export to Excel',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchFirstPage,
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: Container(
        padding: EdgeInsets.symmetric(horizontal: isWideScreen ? 32 : 8),
        child: Column(
          children: [
            _buildSearchBar(),
            if (_isLoading && _mergedData.isEmpty)
              Expanded(child: Center(child: CircularProgressIndicator())),
            if (_filteredData.isEmpty && !_isLoading)
              Expanded(child: _buildEmptyState()),
            if (_filteredData.isNotEmpty)
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  scrollDirection: Axis.vertical,
                  child: _buildDataTable(),
                ),
              ),
            if (_isLoading && _filteredData.isNotEmpty)
              Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            if (!_hasMore && !_isLoading)
              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No more data available'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }
}

class ColumnDef {
  final String header;
  final String key;
  final TextAlign alignment;

  ColumnDef(this.header, this.key, this.alignment);
}