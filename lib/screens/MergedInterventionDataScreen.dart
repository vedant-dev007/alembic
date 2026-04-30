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

class MergedInterventionDataScreen extends StatefulWidget {
  @override
  _MergedInterventionDataScreenState createState() => _MergedInterventionDataScreenState();
}

class _MergedInterventionDataScreenState extends State<MergedInterventionDataScreen> {
  List<Map<String, dynamic>> _mergedData = [];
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

  final List<String> _mandatoryInterventionFields = [
    'season',
    'seed_given',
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
      // Updated Farmer Details
      ColumnDef('Ration Card No', 'rationCardNo', TextAlign.center),
      ColumnDef('Farmer Name', 'farmerName', TextAlign.left),
      ColumnDef('Aadhar Number', 'aadharNumber', TextAlign.center),
      ColumnDef('Mobile', 'mobile', TextAlign.center),
      ColumnDef('Village', 'village', TextAlign.left),
      ColumnDef('Block', 'block', TextAlign.left),
      ColumnDef('Cluster', 'cluster', TextAlign.left),
      ColumnDef('Unique ID', 'uniqueID', TextAlign.center),
      
      // Intervention basic info
      ColumnDef('Season', 'season', TextAlign.left),
      ColumnDef('Seed Given', 'seedGiven', TextAlign.center),
      ColumnDef('Seed Area', 'seedArea', TextAlign.center),
      ColumnDef('Other Help Given', 'otherHelpGiven', TextAlign.center),
      
      // Interventions list
      ColumnDef('Interventions', 'interventions', TextAlign.left),
      
      // Intervention quantities
      ColumnDef('Halder Seeds Quantity', 'halderSeedsQty', TextAlign.center),
      ColumnDef('Paddy Quantity', 'paddyQty', TextAlign.center),
      ColumnDef('Castor Quantity', 'castorQty', TextAlign.center),
      ColumnDef('Toovar Quantity', 'toovarQty', TextAlign.center),
      ColumnDef('Sweet Corn Quantity', 'sweetCornQty', TextAlign.center),
      ColumnDef('Cow Pea Quantity', 'cowPeaQty', TextAlign.center),
      ColumnDef('Onion Seeds Quantity', 'onionSeedsQty', TextAlign.center),
      ColumnDef('Wheat Quantity', 'wheatQty', TextAlign.center),
      ColumnDef('Green Moong Quantity', 'greenMoongQty', TextAlign.center),
      ColumnDef('Sesame Quantity', 'sesameQty', TextAlign.center),
      
      // Intervention areas
      ColumnDef('Halder Seeds Area', 'halderSeedsArea', TextAlign.center),
      ColumnDef('Paddy Area', 'paddyArea', TextAlign.center),
      ColumnDef('Castor Area', 'castorArea', TextAlign.center),
      ColumnDef('Toovar Area', 'toovarArea', TextAlign.center),
      ColumnDef('Sweet Corn Area', 'sweetCornArea', TextAlign.center),
      ColumnDef('Cow Pea Area', 'cowPeaArea', TextAlign.center),
      ColumnDef('Onion Seeds Area', 'onionSeedsArea', TextAlign.center),
      ColumnDef('Wheat Area', 'wheatArea', TextAlign.center),
      ColumnDef('Green Moong Area', 'greenMoongArea', TextAlign.center),
      ColumnDef('Sesame Area', 'sesameArea', TextAlign.center),
      
      // Other help items
      ColumnDef('Other Help Items', 'otherHelpItems', TextAlign.left),
      
      // Other help quantities
      ColumnDef('Yellow Sticky Trap Qty', 'yellowStickyTrapQty', TextAlign.center),
      ColumnDef('Pheromone Trap Qty', 'pheromoneTrapQty', TextAlign.center),
      ColumnDef('Hydrogel Qty', 'hydrogelQty', TextAlign.center),
      ColumnDef('Trichoderma Qty', 'trichodermaQty', TextAlign.center),
      ColumnDef('Pseudomonas Qty', 'pseudomonasQty', TextAlign.center),
      ColumnDef('Sagarika Qty', 'sagarikaQty', TextAlign.center),
      ColumnDef('Nano Urea Plus Qty', 'nanoUreaPlusQty', TextAlign.center),
      ColumnDef('Organic Fertilizer Qty', 'organicFertilizerQty', TextAlign.center),
      ColumnDef('Mycorrhiza Qty', 'mycorrhizaQty', TextAlign.center),
      
      // Other help areas
      ColumnDef('Yellow Sticky Trap Area', 'yellowStickyTrapArea', TextAlign.center),
      ColumnDef('Pheromone Trap Area', 'pheromoneTrapArea', TextAlign.center),
      ColumnDef('Hydrogel Area', 'hydrogelArea', TextAlign.center),
      ColumnDef('Trichoderma Area', 'trichodermaArea', TextAlign.center),
      ColumnDef('Pseudomonas Area', 'pseudomonasArea', TextAlign.center),
      ColumnDef('Sagarika Area', 'sagarikaArea', TextAlign.center),
      ColumnDef('Nano Urea Plus Area', 'nanoUreaPlusArea', TextAlign.center),
      ColumnDef('Organic Fertilizer Area', 'organicFertilizerArea', TextAlign.center),
      ColumnDef('Mycorrhiza Area', 'mycorrhizaArea', TextAlign.center),
      
      // Custom interventions
      ColumnDef('Custom Interventions', 'customInterventions', TextAlign.left),
      ColumnDef('Custom Interventions Quantities', 'customInterventionsQty', TextAlign.left),
      ColumnDef('Custom Interventions Areas', 'customInterventionsArea', TextAlign.left),
      
      // Custom other help
      ColumnDef('Custom Other Help', 'customOtherHelp', TextAlign.left),
      ColumnDef('Custom Other Help Quantities', 'customOtherHelpQty', TextAlign.left),
      ColumnDef('Custom Other Help Areas', 'customOtherHelpArea', TextAlign.left),
      
      // Timestamps
      ColumnDef('Farmer Timestamp', 'farmerTimestamp', TextAlign.center),
      ColumnDef('Intervention Timestamp', 'interventionTimestamp', TextAlign.center),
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

  String _formatMap(dynamic value) {
    if (value == null) return '-';
    if (value is Map) {
      return value.entries.map((e) => '${e.key}: ${e.value}').join(', ');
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
    print("=== INTERVENTION SCREEN: Starting data fetch ===");
    
    // Fetch paginated intervention records (instead of farmers)
    // This ensures every intervention is shown even if there are thousands of farmers
    Query interventionQuery = FirebaseFirestore.instance
        .collection('interventions')
        .orderBy('timestamp', descending: true)
        .limit(_pageSize);

    if (_lastDocument != null) {
      print("INTERVENTION: Starting after last document");
      interventionQuery = interventionQuery.startAfterDocument(_lastDocument!);
    }

    final interventionSnapshot = await interventionQuery.get();
    print("INTERVENTION: Fetched ${interventionSnapshot.docs.length} intervention records");
    
    if (interventionSnapshot.docs.isEmpty) {
      setState(() {
        _hasMore = false;
        print("INTERVENTION: No more intervention records");
      });
      return;
    }

    _lastDocument = interventionSnapshot.docs.last;
    print("INTERVENTION: Set last document for pagination");

    // Collect unique ration cards from the interventions
    Set<String> allRationCards = Set();
    for (var doc in interventionSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final rationCard = data['ration_card_no']?.toString().trim() ?? '';
      if (rationCard.isNotEmpty) {
        allRationCards.add(rationCard);
      }
    }

    print("INTERVENTION: Unique ration cards in batch: ${allRationCards.length}");

    // Convert Set to List for whereIn query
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
          print("INTERVENTION: Error fetching farmer batch: $e");
        }
      }
    }

    print("INTERVENTION: Farmer records found: ${farmerDataMap.length}");

    // Merge data
    List<Map<String, dynamic>> pageData = [];
    int matchCount = 0;
    int noMatchCount = 0;
    
    for (var doc in interventionSnapshot.docs) {
      final interventionData = doc.data() as Map<String, dynamic>;
      final rationCard = interventionData['ration_card_no']?.toString().trim() ?? '';
      final farmerName = interventionData['farmer_name']?.toString().trim() ?? '';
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
      
      bool hasAllInterventionFields = _mandatoryInterventionFields.every(
        (field) => interventionData.containsKey(field) && interventionData[field] != null
      );
      
      if (!hasAllFarmerFields || !hasAllInterventionFields) {
        continue;
      }

      // Extract intervention quantities and areas
      final interventionQuantities = interventionData['intervention_quantities'] ?? {};
      final interventionAreas = interventionData['intervention_areas'] ?? {};
      final otherHelpQuantities = interventionData['other_help_quantities'] ?? {};
      final otherHelpAreas = interventionData['other_help_areas'] ?? {};

      // Extract custom interventions (from "Other" category)
      final interventionsList = _formatArray(interventionData['interventions']);
      final customInterventions = interventionsList.split(', ').where((item) => 
          !['Halder Seeds (kg)', 'Paddy (kg)', 'Castor (kg)', 'Toovar (kg)', 'Sweet Corn (kg)', 
            'Cow Pea (Seed Count)', 'Onion Seeds (kg)', 'Wheat', 'Green Moong (kg)', 'Sesame/Til (kg)']
           .any((standard) => item.contains(standard))).join(', ');

      // Extract custom other help (from "Other" category)
      final otherHelpList = _formatArray(interventionData['other_help_items']);
      final customOtherHelp = otherHelpList.split(', ').where((item) => 
          !['Yellow Sticky Trap', 'Pheromone Trap', 'Hydrogel', 'Trichoderma', 'Pseudomonas',
            'Sagarika (ml/kg)', 'Nano Urea Plus (ml)', 'Organic Fertilizer', 'Mycorrhiza Packet Count']
           .any((standard) => item.contains(standard))).join(', ');

      pageData.add({
        'rationCardNo': _formatValueForDisplay(rationCard),
        'farmerName': _formatValueForDisplay(farmerName),
        'aadharNumber': _formatValueForDisplay(farmerData['aadharNumber']),
        'mobile': _formatValueForDisplay(farmerData['mobile']),
        'village': _formatValueForDisplay(farmerData['village']),
        'block': _formatValueForDisplay(farmerData['block']),
        'cluster': _formatValueForDisplay(farmerData['cluster']),
        'uniqueID': _formatValueForDisplay(farmerData['uniqueID']),
        'farmerTimestamp': _formatTimestamp(farmerData['timestamp']),

        'season': _formatValueForDisplay(interventionData['season']),
        'seedGiven': _formatValueForDisplay(interventionData['seed_given']),
        'seedArea': _formatValueForDisplay(interventionData['seed_area']),
        'otherHelpGiven': _formatValueForDisplay(interventionData['other_help_given']),

        'interventions': _formatValueForDisplay(interventionsList),
        
        'halderSeedsQty': _formatValueForDisplay(interventionQuantities['Halder Seeds (kg)']),
        'paddyQty': _formatValueForDisplay(interventionQuantities['Paddy (kg)']),
        'castorQty': _formatValueForDisplay(interventionQuantities['Castor (kg)']),
        'toovarQty': _formatValueForDisplay(interventionQuantities['Toovar (kg)']),
        'sweetCornQty': _formatValueForDisplay(interventionQuantities['Sweet Corn (kg)']),
        'cowPeaQty': _formatValueForDisplay(interventionQuantities['Cow Pea (Seed Count)']),
        'onionSeedsQty': _formatValueForDisplay(interventionQuantities['Onion Seeds (kg)']),
        'wheatQty': _formatValueForDisplay(interventionQuantities['Wheat']),
        'greenMoongQty': _formatValueForDisplay(interventionQuantities['Green Moong (kg)']),
        'sesameQty': _formatValueForDisplay(interventionQuantities['Sesame/Til (kg)']),
        
        'halderSeedsArea': _formatValueForDisplay(interventionAreas['Halder Seeds (kg)']),
        'paddyArea': _formatValueForDisplay(interventionAreas['Paddy (kg)']),
        'castorArea': _formatValueForDisplay(interventionAreas['Castor (kg)']),
        'toovarArea': _formatValueForDisplay(interventionAreas['Toovar (kg)']),
        'sweetCornArea': _formatValueForDisplay(interventionAreas['Sweet Corn (kg)']),
        'cowPeaArea': _formatValueForDisplay(interventionAreas['Cow Pea (Seed Count)']),
        'onionSeedsArea': _formatValueForDisplay(interventionAreas['Onion Seeds (kg)']),
        'wheatArea': _formatValueForDisplay(interventionAreas['Wheat']),
        'greenMoongArea': _formatValueForDisplay(interventionAreas['Green Moong (kg)']),
        'sesameArea': _formatValueForDisplay(interventionAreas['Sesame/Til (kg)']),
        
        'otherHelpItems': _formatValueForDisplay(otherHelpList),
        
        'yellowStickyTrapQty': _formatValueForDisplay(otherHelpQuantities['Yellow Sticky Trap']),
        'pheromoneTrapQty': _formatValueForDisplay(otherHelpQuantities['Pheromone Trap']),
        'hydrogelQty': _formatValueForDisplay(otherHelpQuantities['Hydrogel']),
        'trichodermaQty': _formatValueForDisplay(otherHelpQuantities['Trichoderma']),
        'pseudomonasQty': _formatValueForDisplay(otherHelpQuantities['Pseudomonas']),
        'sagarikaQty': _formatValueForDisplay(otherHelpQuantities['Sagarika (ml/kg)']),
        'nanoUreaPlusQty': _formatValueForDisplay(otherHelpQuantities['Nano Urea Plus (ml)']),
        'organicFertilizerQty': _formatValueForDisplay(otherHelpQuantities['Organic Fertilizer']),
        'mycorrhizaQty': _formatValueForDisplay(otherHelpQuantities['Mycorrhiza Packet Count']),
        
        'yellowStickyTrapArea': _formatValueForDisplay(otherHelpAreas['Yellow Sticky Trap']),
        'pheromoneTrapArea': _formatValueForDisplay(otherHelpAreas['Pheromone Trap']),
        'hydrogelArea': _formatValueForDisplay(otherHelpAreas['Hydrogel']),
        'trichodermaArea': _formatValueForDisplay(otherHelpAreas['Trichoderma']),
        'pseudomonasArea': _formatValueForDisplay(otherHelpAreas['Pseudomonas']),
        'sagarikaArea': _formatValueForDisplay(otherHelpAreas['Sagarika (ml/kg)']),
        'nanoUreaPlusArea': _formatValueForDisplay(otherHelpAreas['Nano Urea Plus (ml)']),
        'organicFertilizerArea': _formatValueForDisplay(otherHelpAreas['Organic Fertilizer']),
        'mycorrhizaArea': _formatValueForDisplay(otherHelpAreas['Mycorrhiza Packet Count']),
        
        'customInterventions': _formatValueForDisplay(customInterventions),
        'customInterventionsQty': _formatValueForDisplay(
          Map.from(interventionQuantities)..removeWhere((key, value) => 
            ['Halder Seeds (kg)', 'Paddy (kg)', 'Castor (kg)', 'Toovar (kg)', 'Sweet Corn (kg)', 
             'Cow Pea (Seed Count)', 'Onion Seeds (kg)', 'Wheat', 'Green Moong (kg)', 'Sesame/Til (kg)']
             .any((item) => key.contains(item)))
        ),
        'customInterventionsArea': _formatValueForDisplay(
          Map.from(interventionAreas)..removeWhere((key, value) => 
            ['Halder Seeds (kg)', 'Paddy (kg)', 'Castor (kg)', 'Toovar (kg)', 'Sweet Corn (kg)', 
             'Cow Pea (Seed Count)', 'Onion Seeds (kg)', 'Wheat', 'Green Moong (kg)', 'Sesame/Til (kg)']
             .any((item) => key.contains(item)))
        ),
        
        'customOtherHelp': _formatValueForDisplay(customOtherHelp),
        'customOtherHelpQty': _formatValueForDisplay(
          Map.from(otherHelpQuantities)..removeWhere((key, value) => 
            ['Yellow Sticky Trap', 'Pheromone Trap', 'Hydrogel', 'Trichoderma', 'Pseudomonas',
             'Sagarika (ml/kg)', 'Nano Urea Plus (ml)', 'Organic Fertilizer', 'Mycorrhiza Packet Count']
             .any((item) => key.contains(item)))
        ),
        'customOtherHelpArea': _formatValueForDisplay(
          Map.from(otherHelpAreas)..removeWhere((key, value) => 
            ['Yellow Sticky Trap', 'Pheromone Trap', 'Hydrogel', 'Trichoderma', 'Pseudomonas',
             'Sagarika (ml/kg)', 'Nano Urea Plus (ml)', 'Organic Fertilizer', 'Mycorrhiza Packet Count']
             .any((item) => key.contains(item)))
        ),
        
        'interventionTimestamp': _formatTimestamp(interventionData['timestamp']),
      });
    }

    print("=== INTERVENTION SUMMARY ===");
    print("Interventions in batch: ${interventionSnapshot.docs.length}");
    print("Matched: $matchCount, No match: $noMatchCount");
    print("New merged records: ${pageData.length}");
    print("Total screen records now: ${_mergedData.length + pageData.length}");
    print("=== END SUMMARY ===");

    setState(() {
      _mergedData.addAll(pageData);
      _filterData();
      
      if (interventionSnapshot.docs.length < _pageSize) {
        _hasMore = false;
      }
    });
  } catch (e) {
    print("Error fetching intervention data: $e");
    setState(() {
      _isLoading = false;
    });
  }
}

  // Fetch ALL data for Excel export - Using SAME LOGIC as screen but with original values
  Future<List<Map<String, dynamic>>> _fetchAllDataForExcel() async {
    List<Map<String, dynamic>> allData = [];
    
    try {
      print("=== INTERVENTION EXCEL: Starting data fetch ===");
      
      // Fetch all farmer details
      final farmerSnapshot = await FirebaseFirestore.instance
          .collection('farmer_details')
          .get();

      print("INTERVENTION EXCEL: Found ${farmerSnapshot.docs.length} total farmer documents");
      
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

      print("INTERVENTION EXCEL: Farmer map has ${farmerMap.length} entries");

      // Fetch all intervention records
      final interventionSnapshot = await FirebaseFirestore.instance
          .collection('interventions')
          .get();

      print("INTERVENTION EXCEL: Found ${interventionSnapshot.docs.length} total intervention records");

      // Process each intervention record with NORMALIZED COMPOSITE KEY matching
      int matchCount = 0;
      int noMatchCount = 0;
      
      for (var interventionDoc in interventionSnapshot.docs) {
        final interventionData = interventionDoc.data() as Map<String, dynamic>;
        final rationCard = interventionData['ration_card_no']?.toString().trim() ?? '';
        final farmerName = interventionData['farmer_name']?.toString().trim() ?? '';
        
        if (rationCard.isNotEmpty && farmerName.isNotEmpty) {
          final compositeKey = '${rationCard.toLowerCase()}|${farmerName.toLowerCase()}';
          
          if (farmerMap.containsKey(compositeKey)) {
            matchCount++;
            final farmerData = farmerMap[compositeKey]!;

            // Extract intervention quantities and areas
            final interventionQuantities = interventionData['intervention_quantities'] ?? {};
            final interventionAreas = interventionData['intervention_areas'] ?? {};
            final otherHelpQuantities = interventionData['other_help_quantities'] ?? {};
            final otherHelpAreas = interventionData['other_help_areas'] ?? {};

            // Extract custom interventions (from "Other" category)
            final interventionsList = _formatArray(interventionData['interventions']);
            final customInterventions = interventionsList.split(', ').where((item) => 
                !['Halder Seeds (kg)', 'Paddy (kg)', 'Castor (kg)', 'Toovar (kg)', 'Sweet Corn (kg)', 
                  'Cow Pea (Seed Count)', 'Onion Seeds (kg)', 'Wheat', 'Green Moong (kg)', 'Sesame/Til (kg)']
                 .any((standard) => item.contains(standard))).join(', ');

            // Extract custom other help (from "Other" category)
            final otherHelpList = _formatArray(interventionData['other_help_items']);
            final customOtherHelp = otherHelpList.split(', ').where((item) => 
                !['Yellow Sticky Trap', 'Pheromone Trap', 'Hydrogel', 'Trichoderma', 'Pseudomonas',
                  'Sagarika (ml/kg)', 'Nano Urea Plus (ml)', 'Organic Fertilizer', 'Mycorrhiza Packet Count']
                 .any((standard) => item.contains(standard))).join(', ');

            allData.add({
              'rationCardNo': rationCard,
              'farmerName': farmerName,
              'aadharNumber': farmerData['aadharNumber'] ?? '',
              'mobile': farmerData['mobile'] ?? '',
              'village': farmerData['village'] ?? '',
              'block': farmerData['block'] ?? '',
              'cluster': farmerData['cluster'] ?? '',
              'uniqueID': farmerData['uniqueID'] ?? '',
              'farmerTimestamp': _formatTimestamp(farmerData['timestamp']),

              // Basic intervention info
              'season': interventionData['season'] ?? '',
              'seedGiven': interventionData['seed_given'] ?? '',
              'seedArea': interventionData['seed_area'] ?? '',
              'otherHelpGiven': interventionData['other_help_given'] ?? '',

              // Interventions list
              'interventions': interventionsList,
              
              // Intervention quantities
              'halderSeedsQty': interventionQuantities['Halder Seeds (kg)'] ?? '',
              'paddyQty': interventionQuantities['Paddy (kg)'] ?? '',
              'castorQty': interventionQuantities['Castor (kg)'] ?? '',
              'toovarQty': interventionQuantities['Toovar (kg)'] ?? '',
              'sweetCornQty': interventionQuantities['Sweet Corn (kg)'] ?? '',
              'cowPeaQty': interventionQuantities['Cow Pea (Seed Count)'] ?? '',
              'onionSeedsQty': interventionQuantities['Onion Seeds (kg)'] ?? '',
              'wheatQty': interventionQuantities['Wheat'] ?? '',
              'greenMoongQty': interventionQuantities['Green Moong (kg)'] ?? '',
              'sesameQty': interventionQuantities['Sesame/Til (kg)'] ?? '',
              
              // Intervention areas
              'halderSeedsArea': interventionAreas['Halder Seeds (kg)'] ?? '',
              'paddyArea': interventionAreas['Paddy (kg)'] ?? '',
              'castorArea': interventionAreas['Castor (kg)'] ?? '',
              'toovarArea': interventionAreas['Toovar (kg)'] ?? '',
              'sweetCornArea': interventionAreas['Sweet Corn (kg)'] ?? '',
              'cowPeaArea': interventionAreas['Cow Pea (Seed Count)'] ?? '',
              'onionSeedsArea': interventionAreas['Onion Seeds (kg)'] ?? '',
              'wheatArea': interventionAreas['Wheat'] ?? '',
              'greenMoongArea': interventionAreas['Green Moong (kg)'] ?? '',
              'sesameArea': interventionAreas['Sesame/Til (kg)'] ?? '',
              
              // Other help items
              'otherHelpItems': otherHelpList,
              
              // Other help quantities
              'yellowStickyTrapQty': otherHelpQuantities['Yellow Sticky Trap'] ?? '',
              'pheromoneTrapQty': otherHelpQuantities['Pheromone Trap'] ?? '',
              'hydrogelQty': otherHelpQuantities['Hydrogel'] ?? '',
              'trichodermaQty': otherHelpQuantities['Trichoderma'] ?? '',
              'pseudomonasQty': otherHelpQuantities['Pseudomonas'] ?? '',
              'sagarikaQty': otherHelpQuantities['Sagarika (ml/kg)'] ?? '',
              'nanoUreaPlusQty': otherHelpQuantities['Nano Urea Plus (ml)'] ?? '',
              'organicFertilizerQty': otherHelpQuantities['Organic Fertilizer'] ?? '',
              'mycorrhizaQty': otherHelpQuantities['Mycorrhiza Packet Count'] ?? '',
              
              // Other help areas
              'yellowStickyTrapArea': otherHelpAreas['Yellow Sticky Trap'] ?? '',
              'pheromoneTrapArea': otherHelpAreas['Pheromone Trap'] ?? '',
              'hydrogelArea': otherHelpAreas['Hydrogel'] ?? '',
              'trichodermaArea': otherHelpAreas['Trichoderma'] ?? '',
              'pseudomonasArea': otherHelpAreas['Pseudomonas'] ?? '',
              'sagarikaArea': otherHelpAreas['Sagarika (ml/kg)'] ?? '',
              'nanoUreaPlusArea': otherHelpAreas['Nano Urea Plus (ml)'] ?? '',
              'organicFertilizerArea': otherHelpAreas['Organic Fertilizer'] ?? '',
              'mycorrhizaArea': otherHelpAreas['Mycorrhiza Packet Count'] ?? '',
              
              // Custom interventions
              'customInterventions': customInterventions,
              'customInterventionsQty': _formatMap(
                Map.from(interventionQuantities)..removeWhere((key, value) => 
                  ['Halder Seeds (kg)', 'Paddy (kg)', 'Castor (kg)', 'Toovar (kg)', 'Sweet Corn (kg)', 
                   'Cow Pea (Seed Count)', 'Onion Seeds (kg)', 'Wheat', 'Green Moong (kg)', 'Sesame/Til (kg)']
                   .any((item) => key.contains(item)))
              ),
              'customInterventionsArea': _formatMap(
                Map.from(interventionAreas)..removeWhere((key, value) => 
                  ['Halder Seeds (kg)', 'Paddy (kg)', 'Castor (kg)', 'Toovar (kg)', 'Sweet Corn (kg)', 
                   'Cow Pea (Seed Count)', 'Onion Seeds (kg)', 'Wheat', 'Green Moong (kg)', 'Sesame/Til (kg)']
                   .any((item) => key.contains(item)))
              ),
              
              // Custom other help
              'customOtherHelp': customOtherHelp,
              'customOtherHelpQty': _formatMap(
                Map.from(otherHelpQuantities)..removeWhere((key, value) => 
                  ['Yellow Sticky Trap', 'Pheromone Trap', 'Hydrogel', 'Trichoderma', 'Pseudomonas',
                   'Sagarika (ml/kg)', 'Nano Urea Plus (ml)', 'Organic Fertilizer', 'Mycorrhiza Packet Count']
                   .any((item) => key.contains(item)))
              ),
              'customOtherHelpArea': _formatMap(
                Map.from(otherHelpAreas)..removeWhere((key, value) => 
                  ['Yellow Sticky Trap', 'Pheromone Trap', 'Hydrogel', 'Trichoderma', 'Pseudomonas',
                   'Sagarika (ml/kg)', 'Nano Urea Plus (ml)', 'Organic Fertilizer', 'Mycorrhiza Packet Count']
                   .any((item) => key.contains(item)))
              ),
              
              'interventionTimestamp': _formatTimestamp(interventionData['timestamp']),
            });
          } else {
            noMatchCount++;
          }
        }
      }

      print("=== INTERVENTION EXCEL SUMMARY ===");
      print("Matched records: $matchCount");
      print("Unmatched intervention records: $noMatchCount");
      print("Total exported records: ${allData.length}");
      print("=== END INTERVENTION EXCEL DEBUG ===");

      return allData;
    } catch (e) {
      print("Error fetching all intervention data for Excel: $e");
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
                Text('Exporting intervention data to Excel...'),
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

      print("Starting Excel export with ${allData.length} intervention records");

      // Create Excel with optimized settings for large datasets
      final excel = Excel.createExcel();
      final sheet = excel['Intervention Data'];

      // Add headers
      List<String> headers = _columnDefs.map((col) => col.header).toList();
      sheet.appendRow(headers);

      // Add data rows in batches to avoid memory issues
      final int batchSize = 1000;
      int processedRows = 0;
      
      for (int i = 0; i < allData.length; i += batchSize) {
        final end = (i + batchSize < allData.length) ? i + batchSize : allData.length;
        final batch = allData.sublist(i, end);
        
        for (var data in batch) {
          List<dynamic> row = _columnDefs.map((col) {
            final value = data[col.key] ?? '';
            // Handle numeric values for Excel
            if (col.key.endsWith('Qty') || col.key.endsWith('Area')) {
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
          print("Processed $processedRows intervention rows...");
        }
      }

      print("Completed processing $processedRows rows");

      // Encode the Excel file
      final encodedBytes = excel.encode();
      
      if (encodedBytes == null) {
        throw Exception('Failed to encode Excel file');
      }

      final fileName = 'Intervention_Data_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';

      // Close the progress dialog
      Navigator.of(context).pop();

      // Only share the file (removed download logic)
      await _shareFile(encodedBytes, fileName, context);

      print("Intervention Excel export completed successfully: $fileName");

    } catch (e) {
      // Close any open dialogs on error
      Navigator.of(context).pop();
      print("Error exporting intervention data to Excel: $e");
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
        text: 'Intervention Data Export - ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
        subject: 'Intervention Data Excel Export',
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
            'No intervention data found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Ensure farmers have both details and intervention records with matching ration card numbers',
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
        title: const Text('Intervention Data'),
        backgroundColor: Colors.teal,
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