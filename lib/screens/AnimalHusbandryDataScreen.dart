import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:open_filex/open_filex.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:universal_html/html.dart' as html;

class AnimalHusbandryDataScreen extends StatefulWidget {
  @override
  _AnimalHusbandryDataScreenState createState() => _AnimalHusbandryDataScreenState();
}

class _AnimalHusbandryDataScreenState extends State<AnimalHusbandryDataScreen> {
  List<Map<String, dynamic>> _animalData = [];
  List<Map<String, dynamic>> _filteredData = [];
  bool _isLoading = true;
  bool _hasMore = true;
  DocumentSnapshot? _lastDocument;
  final int _pageSize = 50; // Increased page size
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

  final List<String> _mandatoryAnimalFields = [
    'પ્રોજેક્ટ પછી દૂધ ઉત્પાદન (દરરોજ)',
    'પહેલાં દૂધ ઉત્પાદન (દરરોજ)',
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
      _filteredData = List.from(_animalData);
    } else {
      _filteredData = _animalData.where((entry) {
        return entry.values.any((value) =>
            value.toString().toLowerCase().contains(_searchQuery));
      }).toList();
    }
    print("DEBUG: Filtered to ${_filteredData.length} records");
  }

    void _initializeColumnDefs() {
  _columnDefs.addAll([
    // Farmer Details
    ColumnDef('Ration Card No', 'rationCardNo', TextAlign.center),
    ColumnDef('Farmer Name', 'farmerName', TextAlign.left),
    ColumnDef('Aadhar Number', 'aadharNumber', TextAlign.center),
    ColumnDef('Mobile', 'mobile', TextAlign.center),
    ColumnDef('Village', 'village', TextAlign.left),
    ColumnDef('Block', 'block', TextAlign.left),
    ColumnDef('Cluster', 'cluster', TextAlign.left),
    ColumnDef('Unique ID', 'uniqueID', TextAlign.center),
    
    // Animal Husbandry Specific Fields
    ColumnDef('Milk Production Before', 'milkProductionBefore', TextAlign.center),
    ColumnDef('Milk Production After', 'milkProductionAfter', TextAlign.center),
    ColumnDef('Benefited from AI', 'benefitedFromAI', TextAlign.center),
    ColumnDef('Other Help Received', 'otherAnimals', TextAlign.center),
    ColumnDef('Cows Count', 'cowsCount', TextAlign.center),
    ColumnDef('Heifer Count', 'heiferCount', TextAlign.center),
    ColumnDef('Bull Calf Count', 'bullCalfCount', TextAlign.center),
    ColumnDef('Sheep Count', 'sheepCount', TextAlign.center),
    ColumnDef('Goats Count', 'goatsCount', TextAlign.center),
    ColumnDef('Buffaloes Count', 'buffaloesCount', TextAlign.center),
    ColumnDef('Buffalo Heifer Count', 'buffaloHeiferCount', TextAlign.center),
    ColumnDef('Buffalo Bull Calf Count', 'buffaloBullCalfCount', TextAlign.center),
    ColumnDef('Used Deworming Tablet', 'usedDewormingTablet', TextAlign.center),
    ColumnDef('Used Mineral Mixture', 'usedMineralMixture', TextAlign.center),
    ColumnDef('Other Help Details', 'abortionsOccurred', TextAlign.left),
    ColumnDef('Insemination Happened', 'inseminationHappened', TextAlign.center),
    ColumnDef('Animal Timestamp', 'animalTimestamp', TextAlign.center),
    ColumnDef('Farmer Timestamp', 'farmerTimestamp', TextAlign.center),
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
      _animalData = [];
      _lastDocument = null;
      _hasMore = true;
    });
    await _fetchAnimalData();
    setState(() => _isLoading = false);
  }

  Future<void> _fetchNextPage() async {
    if (!_hasMore || _isLoading) return;
    setState(() => _isLoading = true);
    await _fetchAnimalData();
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

  Future<void> _fetchAnimalData() async {
  try {
    print("=== ANIMAL HUSBANDRY SCREEN: Starting data fetch ===");
    
    // Fetch paginated animal husbandry records (instead of farmers)
    Query animalQuery = FirebaseFirestore.instance
        .collection('animal_husbandry')
        .orderBy('timestamp', descending: true)
        .limit(_pageSize);

    if (_lastDocument != null) {
      print("ANIMAL: Starting after last document");
      animalQuery = animalQuery.startAfterDocument(_lastDocument!);
    }

    final animalSnapshot = await animalQuery.get();
    print("ANIMAL: Fetched ${animalSnapshot.docs.length} animal records");
    
    if (animalSnapshot.docs.isEmpty) {
      setState(() {
        _hasMore = false;
        print("ANIMAL: No more animal records");
      });
      return;
    }

    _lastDocument = animalSnapshot.docs.last;
    print("ANIMAL: Set last document for pagination");

    // Collect unique ration cards
    Set<String> allRationCards = Set();
    for (var doc in animalSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final rationCard = data['rationCardNo']?.toString().trim() ?? '';
      if (rationCard.isNotEmpty) {
        allRationCards.add(rationCard);
      }
    }

    print("ANIMAL: Unique ration cards in batch: ${allRationCards.length}");

    // Convert Set to List for whereIn query
    List<String> rationCardList = allRationCards.toList();
    Map<String, Map<String, dynamic>> farmerDataMap = {};

    if (rationCardList.isNotEmpty) {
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
          print("ANIMAL: Error fetching farmer batch: $e");
        }
      }
    }

    print("ANIMAL: Proceeding to merge with ${farmerDataMap.length} matched farmers");
    List<Map<String, dynamic>> pageData = [];
    int matchCount = 0;
    int noMatchCount = 0;
    int milkIncreaseCount = 0;
    int milkDecreaseCount = 0;
    
    for (var doc in animalSnapshot.docs) {
      final animalData = doc.data() as Map<String, dynamic>;
      final rationCard = animalData['rationCardNo']?.toString().trim() ?? '';
      final farmerName = animalData['farmerName']?.toString().trim() ?? '';
      final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
      
      if (!farmerDataMap.containsKey(compositeKey)) {
        noMatchCount++;
        continue;
      }
      
      matchCount++;
      final farmerData = farmerDataMap[compositeKey]!;

      // Get milk production values with proper null handling
      final milkProductionAfterStr = animalData['પ્રોજેક્ટ પછી દૂધ ઉત્પાદન (દરરોજ)']?.toString() ?? '0';
      final milkProductionBeforeStr = animalData['પહેલાં દૂધ ઉત્પાદન (દરરોજ)']?.toString() ?? '0';
      
      // Convert to numbers for comparison
      final milkProductionAfter = double.tryParse(milkProductionAfterStr) ?? 0;
      final milkProductionBefore = double.tryParse(milkProductionBeforeStr) ?? 0;
      
      // Only include records where milk production after > milk production before
      if (milkProductionAfter <= milkProductionBefore) {
        milkDecreaseCount++;
        continue;
      }
      
      milkIncreaseCount++;

      // Field Mappings
      Map<String, dynamic> mergedData = {
        'rationCardNo': _formatValueForDisplay(rationCard),
        'farmerName': _formatValueForDisplay(farmerName),
        'aadharNumber': _formatValueForDisplay(farmerData['aadharNumber']),
        'mobile': _formatValueForDisplay(farmerData['mobile']),
        'village': _formatValueForDisplay(farmerData['village']),
        'block': _formatValueForDisplay(farmerData['block']),
        'cluster': _formatValueForDisplay(farmerData['cluster']),
        'uniqueID': _formatValueForDisplay(farmerData['uniqueID']),
        
        'milkProductionBefore': _formatValueForDisplay(milkProductionBeforeStr),
        'milkProductionAfter': _formatValueForDisplay(milkProductionAfterStr),
        'benefitedFromAI': _formatValueForDisplay(animalData['AI લાભ મળ્યો છે?']),
        'otherAnimals': _formatValueForDisplay(animalData['અન્ય બીજી કઈ સહાય મળી?']),
        
        'cowsCount': _formatValueForDisplay(animalData['ગાય (સંખ્યા)']),
        'sheepCount': _formatValueForDisplay(animalData['ઘેટાં (સંખ્યા)']),
        'goatsCount': _formatValueForDisplay(animalData['બકરી (સંખ્યા)']),
        'buffaloesCount': _formatValueForDisplay(animalData['ભેંસ (સંખ્યા)']),
        
        'heiferCount': _formatValueForDisplay(_getNestedValue(animalData, 'વિયાણ થયું છે', 'ગાયની વાછડી')),
        'bullCalfCount': _formatValueForDisplay(_getNestedValue(animalData, 'વિયાણ થયું છે', 'ગાયનો વાછડો')),
        'buffaloHeiferCount': _formatValueForDisplay(_getNestedValue(animalData, 'વિયાણ થયું છે', 'ભેંસની પાડી')),
        'buffaloBullCalfCount': _formatValueForDisplay(_getNestedValue(animalData, 'વિયાણ થયું છે', 'ભેંસનો પાડો')),
        
        'usedDewormingTablet': _formatValueForDisplay(animalData['ડિવોર્મિંગ ટેબલેટ વાપર્યું છે?']),
        'usedMineralMixture': _formatValueForDisplay(animalData['મિનરલ મિશ્રણ વાપર્યું છે?']),
        'abortionsOccurred': _formatValueForDisplay(_formatOtherHelp(animalData['અન્ય સહાય'])),
        'inseminationHappened': _formatValueForDisplay(animalData['વ્યાસન થયું છે?']),
        
        'animalTimestamp': _formatTimestamp(animalData['timestamp']),
        'farmerTimestamp': _formatTimestamp(farmerData['timestamp']),
      };

      pageData.add(mergedData);
    }

    print("=== ANIMAL HUSBANDRY SUMMARY ===");
    print("Animals in batch: ${animalSnapshot.docs.length}");
    print("Matched: $matchCount, Milk increase: $milkIncreaseCount, Skipped: $milkDecreaseCount");
    print("New merged records: ${pageData.length}");
    print("Total screen records now: ${_animalData.length + pageData.length}");
    print("=== END SUMMARY ===");

    setState(() {
      _animalData.addAll(pageData);
      _filterData();
      
      if (animalSnapshot.docs.length < _pageSize) {
        _hasMore = false;
      }
    });
  } catch (e) {
    print("Error fetching animal husbandry data: $e");
    setState(() {
      _isLoading = false;
    });
  }
}

// Helper function to get nested map values
String _getNestedValue(Map<String, dynamic> data, String parentKey, String childKey) {
  try {
    if (data[parentKey] is Map) {
      final parentMap = data[parentKey] as Map;
      return parentMap[childKey]?.toString() ?? '';
    }
    return '';
  } catch (e) {
    return '';
  }
}

// Helper function to format other help array
String _formatOtherHelp(dynamic value) {
  if (value == null) return '-';
  if (value is List) {
    return value.map((item) {
      if (item is Map) {
        return '${item['name'] ?? ''}: ${item['qty'] ?? ''}';
      }
      return item.toString();
    }).join(', ');
  }
  return value.toString();
}

  // ✅ COMPOSITE KEY: New function to fetch ALL data for Excel export with composite key
  Future<List<Map<String, dynamic>>> _fetchAllDataForExcel() async {
    List<Map<String, dynamic>> allData = [];
    
    try {
      print("=== ANIMAL EXCEL: Starting data fetch ===");
      
      // Fetch all farmer details
      final farmerSnapshot = await FirebaseFirestore.instance
          .collection('farmer_details')
          .get();

      print("ANIMAL EXCEL: Found ${farmerSnapshot.docs.length} total farmer documents");
      
      // ✅ COMPOSITE KEY: Create a map of composite key to farmer data
      Map<String, Map<String, dynamic>> farmerMap = {};
      for (var doc in farmerSnapshot.docs) {
        final farmerData = doc.data() as Map<String, dynamic>;
        final rationCard = farmerData['rationCard']?.toString().trim() ?? '';
        final farmerName = farmerData['farmerName']?.toString().trim() ?? '';
        
        // ✅ COMPOSITE KEY: rationCard|farmerName
        final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
        
        if (rationCard.isNotEmpty && farmerName.isNotEmpty) {
          farmerMap[compositeKey] = farmerData;
        }
      }

      print("ANIMAL EXCEL: Farmer map has ${farmerMap.length} entries");

      // Fetch all animal husbandry records
      final animalSnapshot = await FirebaseFirestore.instance
          .collection('animal_husbandry')
          .get();

      print("ANIMAL EXCEL: Found ${animalSnapshot.docs.length} total animal records");

      // ✅ COMPOSITE KEY: Process each animal record with composite key matching
      int matchCount = 0;
      int noMatchCount = 0;
      int milkIncreaseCount = 0;
      int milkDecreaseCount = 0;
      
      for (var animalDoc in animalSnapshot.docs) {
        final animalData = animalDoc.data() as Map<String, dynamic>;
        final rationCard = animalData['rationCardNo']?.toString().trim() ?? '';
        final farmerName = animalData['farmerName']?.toString().trim() ?? '';
        
        if (rationCard.isNotEmpty && farmerName.isNotEmpty) {
          // ✅ COMPOSITE KEY: rationCard|farmerName
          final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
          
          if (farmerMap.containsKey(compositeKey)) {
            matchCount++;
            final farmerData = farmerMap[compositeKey]!;
            
            // Get milk production values
            final milkProductionAfterStr = animalData['પ્રોજેક્ટ પછી દૂધ ઉત્પાદન (દરરોજ)']?.toString() ?? '0';
            final milkProductionBeforeStr = animalData['પહેલાં દૂધ ઉત્પાદન (દરરોજ)']?.toString() ?? '0';
            
            // Convert to numbers for comparison
            final milkProductionAfter = double.tryParse(milkProductionAfterStr) ?? 0;
            final milkProductionBefore = double.tryParse(milkProductionBeforeStr) ?? 0;
            
            // Only include records where milk production after > milk production before
            if (milkProductionAfter <= milkProductionBefore) {
              milkDecreaseCount++;
              continue;
            }
            
            milkIncreaseCount++;

            allData.add({
              // Farmer Details
              'rationCardNo': rationCard,
              'farmerName': farmerName,
              'aadharNumber': farmerData['aadharNumber'] ?? '',
              'mobile': farmerData['mobile'] ?? '',
              'village': farmerData['village'] ?? '',
              'block': farmerData['block'] ?? '',
              'cluster': farmerData['cluster'] ?? '',
              'uniqueID': farmerData['uniqueID'] ?? '',
              
              // Animal husbandry data mapping
              'milkProductionBefore': milkProductionBeforeStr,
              'milkProductionAfter': milkProductionAfterStr,
              'benefitedFromAI': animalData['AI લાભ મળ્યો છે?'] ?? '',
              'otherAnimals': animalData['અન્ય બીજી કઈ સહાય મળી?'] ?? '',
              'cowsCount': animalData['ગાય (સંખ્યા)'] ?? '',
              'sheepCount': animalData['ઘેટાં (સંખ્યા)'] ?? '',
              'goatsCount': animalData['બકરી (સંખ્યા)'] ?? '',
              'buffaloesCount': animalData['ભેંસ (સંખ્યા)'] ?? '',
              
              // Animal pregnancy/calving data
              'heiferCount': _getNestedValue(animalData, 'વિયાણ થયું છે', 'ગાયની વાછડી'),
              'bullCalfCount': _getNestedValue(animalData, 'વિયાણ થયું છે', 'ગાયનો વાછડો'),
              'buffaloHeiferCount': _getNestedValue(animalData, 'વિયાણ થયું છે', 'ભેંસની પાડી'),
              'buffaloBullCalfCount': _getNestedValue(animalData, 'વિયાણ થયું છે', 'ભેંસનો પાડો'),
              
              // Health management
              'usedDewormingTablet': animalData['ડિવોર્મિંગ ટેબલેટ વાપર્યું છે?'] ?? '',
              'usedMineralMixture': animalData['મિનરલ મિશ્રણ વાપર્યું છે?'] ?? '',
              
              // Other help
              'abortionsOccurred': _formatOtherHelp(animalData['અન્ય સહાય']),
              'inseminationHappened': animalData['વ્યાસન થયું છે?'] ?? '',
              
              // Timestamps
              'animalTimestamp': _formatTimestamp(animalData['timestamp']),
              'farmerTimestamp': _formatTimestamp(farmerData['timestamp']),
            });
          } else {
            noMatchCount++;
          }
        }
      }

      print("=== ANIMAL EXCEL SUMMARY ===");
      print("Matched records: $matchCount");
      print("Unmatched animal records: $noMatchCount");
      print("Records with milk increase: $milkIncreaseCount");
      print("Records skipped (no milk increase): $milkDecreaseCount");
      print("Total exported records: ${allData.length}");
      print("=== END ANIMAL EXCEL DEBUG ===");

      return allData;
    } catch (e) {
      print("Error fetching all animal husbandry data for Excel: $e");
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
                Text('Exporting animal husbandry data to Excel...'),
              ],
            ),
          );
        },
      );

      // Fetch ALL data for Excel export
      final allData = await _fetchAllDataForExcel();
      
      // Close the initial dialog and show progress dialog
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

      print("Starting Excel export with ${allData.length} animal husbandry records");

      // Create Excel with optimized settings for large datasets
      final excel = Excel.createExcel();
      final sheet = excel['Animal Husbandry Data'];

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
            if (col.key.contains('Count') || 
                col.key.contains('Production')) {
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
          print("Processed $processedRows animal husbandry rows...");
        }
      }

      print("Completed processing $processedRows animal husbandry rows");

      // Encode the Excel file
      final encodedBytes = excel.encode();
      
      if (encodedBytes == null) {
        throw Exception('Failed to encode Excel file');
      }

      final fileName = 'Animal_Husbandry_Data_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';

      // Close the progress dialog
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
        text: 'Animal Husbandry Data Export - ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
        subject: 'Animal Husbandry Data Excel Export',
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

  Future<void> _requestStoragePermission() async {
    if (kIsWeb) return;

    // Request storage permission
    final status = await Permission.storage.status;
    
    if (!status.isGranted) {
      final result = await Permission.storage.request();
      
      if (!result.isGranted) {
        throw Exception('Storage permission is required to export Excel files');
      }
    }

    // Also request manage external storage for newer Android versions
    if (await Permission.manageExternalStorage.isGranted) {
      final manageResult = await Permission.manageExternalStorage.request();
      if (!manageResult.isGranted) {
        print("Manage external storage permission denied, but will try to continue...");
      }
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
            'No animal husbandry data found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Ensure farmers have both details and animal husbandry records with matching ration cards\nand milk production after is greater than before',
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
        title: const Text('Animal Husbandry Data'),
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
            if (_isLoading && _animalData.isEmpty)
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