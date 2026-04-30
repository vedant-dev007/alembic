import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddFarmExpenseScreen extends StatefulWidget {
  final String rationCardNo;
  const AddFarmExpenseScreen({super.key, required this.rationCardNo});

  @override
  State<AddFarmExpenseScreen> createState() => _AddFarmExpenseScreenState();
}

class _AddFarmExpenseScreenState extends State<AddFarmExpenseScreen> with TickerProviderStateMixin {
  final firestore = FirebaseFirestore.instance.collection('farm_expenses');
  final farmersCollection = FirebaseFirestore.instance.collection('farmer_details');

  // Add these variables
  List<String> farmerNames = [];
  String? selectedFarmerName;
  // Animation controller
   bool isLoadingFarmers = true; // Track loading state
  late AnimationController _controller;
  late Animation<double> _animation;

  // Land size controllers
  final TextEditingController _landSizeController = TextEditingController();
  final TextEditingController _rentedlandSizeController = TextEditingController();
  final List<TextEditingController> _surveyNumberControllers = [TextEditingController()];

  // English field names mapping
  final Map<String, String> fieldKeys = {
    'શું વાવણી પહેલા જમીન તૈયાર કરી હતી?': 'land_preparation_before_planting',
    'જમીન તૈયારી ખર્ચ': 'land_preparation_cost',
    'બિયારણ/છોડનો ખર્ચ': 'seed_cost',
    'પ્રત્યારોપણ ખર્ચ': 'transplant_cost',
    'ડી.એ.પી. (કિલોગ્રામમાં)': 'dap_quantity',
    'ડી.એ.પી. ખર્ચ': 'dap_cost',
    'યૂરિયા (કિલોગ્રામમાં)': 'urea_quantity',
    'યૂરિયા ખર્ચ': 'urea_cost',
    'SSP (કિલોગ્રામમાં)': 'ssp_quantity',
    'SSP ખર્ચ': 'ssp_cost',
    'NPK (કિલોગ્રામમાં)': 'npk_quantity',
    'NPK ખર્ચ': 'npk_cost',
    'જૈવિક ખાતર (કિલોગ્રામમાં)': 'bio_fertilizer_quantity',
    'જૈવિક ખાતર ખર્ચ': 'bio_fertilizer_cost',
    'નીંદામણ દવા છાંટવા નો ખર્ચ': 'weedicides_cost',
    'રોગનું નામ': 'diseases',
    'જીવાત/કીડાનું નામ': 'pests',
    'રોગ નિયંત્રણ ખર્ચ': 'disease_control_cost',
    'જંતુનાશક દવા ખર્ચ': 'pesticides_cost',
    'કુલ પિયત સંખ્યા': 'irrigation_count',
    'કુલ પિયત ખર્ચ': 'irrigation_cost',
    'પાકની લણણી ખર્ચ': 'harvest_cost',
    'અન્ય મજૂરી ખર્ચ': 'labor_cost',
    'અન્ય કોઈપણ ખર્ચ': 'other_cost',
    'ઋતુ નું કુલ ઉત્પાદન (પ્રતિ મણ)': 'total_production',
    'વેચાણ ભાવ (પ્રતિ મણ)': 'selling_price',
    'ચારો જેવા અન્ય ઉત્પાદન (સંખ્યા)': 'other_products',
    'અન્ય ઉત્પાદનની કુલ કિંમત': 'other_products_value',
    'રોગનું નામ_other': 'diseases_other',
    'જીવાત/કીડાનું નામ_other': 'pests_other',
    'Name of Edible/non edible crop_other': 'edible_other',
    'Name of Vegetable crop for all season_other': 'vegetable_other',
    'Name of Horticulture for all season_other': 'horticulture_other',
    'પાકનો વાવેતર વિસ્તાર': 'Crop cultivation area',
    'ખેતર (સર્વે) નંબર': 'survey_numbers',
  };

  // Calculated fields mapping
  final Map<String, String> calculatedKeys = {
    'કુલ આવક': 'total_income',
    'કુલ ખર્ચ': 'total_expense',
    'ચોખી આવક': 'net_income',
  };

  final Map<String, String> labelTypes = {
    'Name of Edible/non edible crop_other': 'text',
    'Name of Vegetable crop for all season_other': 'text',
    'Name of Horticulture for all season_other': 'text',
    'શું વાવણી પહેલા જમીન તૈયાર કરી હતી?': 'dropdown_yesno',
    'જમીન તૈયારી ખર્ચ': 'number',
    'બિયારણ/છોડનો ખર્ચ': 'number',
    'વાવણી ખર્ચ': 'number',
    'નીંદામણ દવા છાંટવા નો ખર્ચ': 'number',
    'રોગનું નામ': 'multiselect',
    'જીવાત/કીડાનું નામ': 'multiselect',
    'રોગનું નામ_other': 'text',
    'જીવાત/કીડાનું નામ_other': 'text',
    'રોગ નિયંત્રણ  ખર્ચ': 'number',
    'જંતુનાશક દવા ખર્ચ': 'number',
    'કુલ પિયત સંખ્યા': 'number',
    'કુલ પિયત ખર્ચ': 'number',
    'પાકની લણણી ખર્ચ': 'number',
    'કુલ મજૂરી ખર્ચ': 'number',
    'અન્ય કોઈપણ ખર્ચ': 'number',
    'ઋતુ નું કુલ ઉત્પાદન (પ્રતિ મણ)': 'number',
    'વેચાણ ભાવ (પ્રતિ મણ)': 'number',
    'ચારો જેવા અન્ય ઉત્પાદન (સંખ્યા)': 'text',
    'અન્ય ઉત્પાદનની કુલ કિંમત': 'number',
    'પસંદ કરેલ પાકની વિગત': 'text',
    'પાકનો વાવેતર વિસ્તાર': 'text',
    'ડી.એ.પી. (કિલોગ્રામમાં)': 'number',
    'ડી.એ.પી. ખર્ચ': 'number',
    'યૂરિયા (કિલોગ્રામમાં)': 'number',
    'યૂરિયા ખર્ચ': 'number',
    'SSP (કિલોગ્રામમાં)': 'number',
    'SSP ખર્ચ': 'number',
    'NPK (કિલોગ્રામમાં)': 'number',
    'NPK ખર્ચ': 'number',
    'જૈવિક ખાતર (કિલોગ્રામમાં)': 'number',
    'જૈવિક ખાતર ખર્ચ': 'number',
    'કુલ જ્મીન પોતાની મલિકીની (વીઘા)': 'number',
    'ભાડાપેથે લીઘી લી જમીન (વીઘા)': 'number',
  };

   final List<String> expenseFields = [
  'જમીન તૈયારી ખર્ચ',
  'વાવણી ખર્ચ',
  'બિયારણ/છોડનો ખર્ચ',
  'કુલ છાણ/બાયો ખાતર ખર્ચ',
  'પ્રત્યારોપણ ખર્ચ',
  'ડી.એ.પી. ખર્ચ',
  'યૂરિયા ખર્ચ',
  'SSP ખર્ચ',
  'NPK ખર્ચ',
  'જૈવિક ખાતર ખર્ચ',
  'નીંદામણ દવા છાંટવા નો ખર્ચ',
  'રોગ નિયંત્રણ  ખર્ચ',
  'કુલ પિયત ખર્ચ',
  'જંતુનાશક દવા ખર્ચ',
  'પાકની લણણી ખર્ચ',
  'કુલ મજૂરી ખર્ચ',
  'અન્ય કોઈપણ ખર્ચ',
];

  final List<String> diseases = [
    "Balya Tapka Rog",
    "Danani Moj",
    "Danano Gariyo",
    "Dagarna Zhaka Dana no Rog",
    "Dhlo Gariyo",
    "Doshi Rog",
    "Dhumra Rog",
    "Galatyo",
    "Jhal Rog",
    "Fruit no Sado",
    "Kala Dana",
    "Kalvan",
    "Kalo Sado",
    "Kand ane Luno Sado",
    "Kantalyo Rog",
    "Karmod",
    "Kajal Sado",
    "Kokadva",
    "Kunval Rog",
    "Lila Valno Rog",
    "Loo Sado Rog",
    "Paanna Badami Tapka",
    "Paanna Rog",
    "Paanna Tapka",
    "Pachhotalo Kuvaro",
    "Panno Jhal",
    "Pilo Pachrangayo",
    "Pocho Sado",
    "Safed Geru",
    "Sukaro"
    "Tapka Rog",
    "Tapka Tadtadiya",
    "Talchhalo",
    "Taracharo",
    "Ukheda Rog",
    "Vangiyo Rog",
    "other"
  ];

  final List<String> pests = [
    "Dagarna Suiya",
    "Dagarno Dar",
    "Duma ni Iyal",
    "Gabhamarani Iyal",
    "Ghoda ni Iyal",
    "Gidar Jev",
    "Katra",
    "Khor Ukhanar Iyal",
    "Lakad Iyal",
    "Mealy Bug",
    "Pan Khanari Iyal"
    "Ruan Kasiya",
    "Santhani Makhi",
    "Safed Makhi",
    "Shing Makhi",
    "Shinglawali Iyal",
    "Suiya",
    "Uday",
    "other"
  ];

  final List<String> fertilizers = [
    'ડી.એ.પી',
    'યૂરિયા',
    'SSP',
    'NPK',
    'જૈવિક ખાતર'
  ];

  final Map<String, TextEditingController> controllers = {};
  final Map<String, String?> dropdownValues = {};
  final Map<String, List<String>> multiselectValues = {};

  String? selectedSeason;
  String? selectedSeedType;
  String? selectedSeed;
  List<String> selectedFertilizers = [];

  final Map<String, List<String>> seasonWiseEdible = {
    'Monsoon': [
      'Castor',
      'Cotton',
      'Fodder',
      'Great Millet',
      'Maize',
      'Moth Beans',
      'Paddy',
      'Seasme',
      'Soyabean',
      'Sweet Corn',
      'Other'
    ],
    'Winter': [
      'Wheat',
      'Maize',
      'Gram',
      'Mustard',
      'Fennel',
      'Fodder',
      'fennel',
      'Other'
    ],
    'Summer': [
      'Pearl Millet',
      'seasme',
      'Black Gram',
      'Green Gram',
      'Paddy',
      'Fodder',
      'Other'
    ],
  };

  final List<String> vegetables = [
    'Bitter Gourd',
    'Bottle Gourd',
    'Brinjal',
    'Cabbage',
    'Cauliflower',
    'Cluster Bean',
    'Cucumber',
    'Drumstick',
    'Fenugreek leaf',
    'Green Bean',
    'Green Chili',
    'Lady finger',
    'Luffa Gourd',
    'Pumpkin',
    'Radish',
    'Spinach leaf',
    'Spiny Gourd',
    'Sweet potato',
    'Tomato',
    'Turmeric',
    'Onion',
    'Other'
  ];

  final List<String> horticulture = [
    'Mango',
    'Guava',
    'Lemon',
    'Flowers',
    'Sapota',
    'Custard Apple',
    'Other'
  ];

  // Helper method to create consistent input decoration
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      isDense: true,
      filled: true,
      fillColor: Colors.grey[50],
    );
  }

  // Method to add survey number field
  void _addSurveyField() {
    setState(() {
      _surveyNumberControllers.add(TextEditingController());
    });
  }

  // Method to remove survey number field
  void _removeSurveyField(int index) {
    if (_surveyNumberControllers.length > 1) {
      setState(() {
        _surveyNumberControllers[index].dispose();
        _surveyNumberControllers.removeAt(index);
      });
    }
  }

  // --- Text field listener
  void _onTextChanged() {
    if (!mounted) return; // only update if widget is alive
    setState(() {});
  }

  @override
  void initState() {
    super.initState();

    // Animation controller
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    // Async fetch with mounted check
    _fetchFarmerNames();

    // Initialize controllers
    for (var label in labelTypes.keys) {
      if (labelTypes[label] == 'text' || labelTypes[label] == 'number') {
        final ctrl = TextEditingController();
        ctrl.addListener(_onTextChanged);
        controllers[label] = ctrl;
      } else if (labelTypes[label] == 'dropdown_yesno') {
        dropdownValues[label] = 'No';
      } else if (labelTypes[label] == 'multiselect') {
        multiselectValues[label] = [];
      }
    }

    // Initialize land size controllers with listeners
    _landSizeController.addListener(_onTextChanged);
    _rentedlandSizeController.addListener(_onTextChanged);
    for (var controller in _surveyNumberControllers) {
      controller.addListener(_onTextChanged);
    }
  }

  bool _isControllerDisposed = false;

  @override
  void dispose() {
    for (var controller in controllers.values) {
      controller.removeListener(_onTextChanged); // ✅ remove safely
      controller.dispose();
    }
    controllers.clear();

    // Dispose land size controllers
    _landSizeController.removeListener(_onTextChanged);
    _rentedlandSizeController.removeListener(_onTextChanged);
    _landSizeController.dispose();
    _rentedlandSizeController.dispose();

    // Dispose survey number controllers
    for (var controller in _surveyNumberControllers) {
      controller.removeListener(_onTextChanged);
      controller.dispose();
    }
    _surveyNumberControllers.clear();

    if (_controller != null && _controller.isAnimating) {
      _controller.stop();
    }
    if (!_isControllerDisposed) {
      _controller.dispose();
      _isControllerDisposed = true;
    }

    super.dispose();
  }

  // Fetch farmer names based on ration card number
  Future<void> _fetchFarmerNames() async {
    if (!mounted) return; // ✅ make sure widget is alive before starting
    setState(() => isLoadingFarmers = true);

    try {
      QuerySnapshot querySnapshot = await farmersCollection
          .where('rationCard', isEqualTo: widget.rationCardNo)
          .get();

      // Extract names
      final names = querySnapshot.docs
          .map((doc) => doc['farmerName']?.toString())
          .where((name) => name != null && name.isNotEmpty)
          .cast<String>()
          .toList();

      if (!mounted) return; // ✅ check again after async work
      setState(() {
        farmerNames = names;
        if (farmerNames.isNotEmpty) {
          selectedFarmerName = farmerNames.first;
        }
        isLoadingFarmers = false;
      });
    } catch (e) {
      print('Error fetching farmer names: $e');
      if (!mounted) return; // ✅ safe check
      setState(() => isLoadingFarmers = false);
    }
  }

  List<String> getAvailableSeeds() {
    if (selectedSeedType == null) return [];
    if (selectedSeedType == 'Name of Edible/non edible crop') {
      return selectedSeason != null
          ? seasonWiseEdible[selectedSeason!] ?? []
          : [];
    } else if (selectedSeedType == 'Name of Vegetable crop for all season') {
      return vegetables;
    } else if (selectedSeedType == 'Name of Horticulture for all season') {
      return horticulture;
    } else {
      return [];
    }
  }

  // Updated field builders to ensure full width
  Widget buildNumberField(String label) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: TextFormField(
          controller: controllers[label],
          keyboardType: TextInputType.number,
          decoration: _inputDecoration(label),
          onChanged: (value) {
            setState(() {});
          },
        ),
      ),
    );
  }

  Widget buildTextField(String label) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: TextFormField(
          controller: controllers[label],
          decoration: _inputDecoration(label),
          onChanged: (value) {
            setState(() {});
          },
        ),
      ),
    );
  }

  Widget buildDropdownYesNo(String label) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: _inputDecoration(label),
          value: dropdownValues[label],
          items: ['Yes', 'No'].map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
          onChanged: (newValue) {
            setState(() {
              dropdownValues[label] = newValue;
            });
          },
        ),
      ),
    );
  }

  Widget buildMultiselectField(String label, List<String> items) {
    final selectedItems = multiselectValues[label] ?? [];

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: InputDecorator(
          decoration: _inputDecoration(label),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () async {
                  final selected = await showDialog<List<String>>(
                    context: context,
                    builder: (context) => MultiSelectDialog(
                      title: label,
                      items: items,
                      initialSelected: selectedItems,
                    ),
                  );
                  if (selected != null) {
                    setState(() {
                      multiselectValues[label] = selected;
                      if (label == 'ખાતરનો પ્રકાર') {
                        selectedFertilizers = selected;
                      }
                    });
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        selectedItems.isEmpty ? 'Select' : selectedItems.join(', '),
                        style: const TextStyle(fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
              if (selectedItems.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: selectedItems
                      .map((item) => Chip(
                            label: Text(item),
                            deleteIcon: const Icon(Icons.close, size: 18),
                            onDeleted: () {
                              setState(() {
                                multiselectValues[label]!.remove(item);
                                if (label == 'ખાતરનો પ્રકાર') {
                                  selectedFertilizers.remove(item);
                                }
                              });
                            },
                          ))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  double calculateTotalExpense() {
    double total = 0.0;
    for (var field in expenseFields) {
      if (controllers.containsKey(field)) {
        final value = controllers[field]!.text.trim();
        if (value.isNotEmpty) {
          total += double.tryParse(value) ?? 0.0;
        }
      }
    }
    return total;
  }

  double calculateTotalIncome() {
    final production = double.tryParse(
            controllers['ઋતુ નું કુલ ઉત્પાદન (પ્રતિ મણ)']?.text.trim() ?? '') ??
        0.0;
    final rate = double.tryParse(
            controllers['વેચાણ ભાવ (પ્રતિ મણ)']?.text.trim() ?? '') ??
        0.0;
    return production * rate;
  }

  double calculateNetIncome(double totalExpense, double totalIncome) {
    final otherProduct = double.tryParse(
            controllers['અન્ય ઉત્પાદનની કુલ કિંમત']?.text.trim() ?? '') ??
        0.0;
    return totalIncome + otherProduct - totalExpense;
  }

  // Widget to display calculated financial metrics
  Widget buildFinancialSummary() {
    final totalExpense = calculateTotalExpense();
    final totalIncome = calculateTotalIncome();
    final netIncome = calculateNetIncome(totalExpense, totalIncome);

    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: 4,
        margin: const EdgeInsets.symmetric(vertical: 16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'આર્થિક સારાંશ',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('કુલ ઉત્પાદન (મણ):', style: TextStyle(fontSize: 16)),
                  Text('${double.tryParse(controllers['ઋતુ નું કુલ ઉત્પાદન (પ્રતિ મણ)']?.text.trim() ?? '')?.toStringAsFixed(2) ?? '0.00'}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('કુલ આવક:', style: TextStyle(fontSize: 16)),
                  Text('₹${totalIncome.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('કુલ ખર્ચ:', style: TextStyle(fontSize: 16)),
                  Text('₹${totalExpense.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Divider(thickness: 1, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('ચોખી આવક:',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text('₹${netIncome.toStringAsFixed(2)}',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: netIncome >= 0 ? Colors.green : Colors.red)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<String> availableSeeds = getAvailableSeeds();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ખેડૂતના પાકની વિગતો ઉમેરો',
            style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: isLoadingFarmers
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScaleTransition(
                    scale: _animation,
                    child: const Icon(
                      Icons.agriculture,
                      size: 80,
                      color: Colors.teal,
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  FadeTransition(
                    opacity: _animation,
                    child: const Text(
                      'ખેડૂતની માહિતી લોડ કરી રહ્યા છીએ...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  SizedBox(
                    width: 200,
                    child: LinearProgressIndicator(
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Farmer Name Dropdown - This is the reference for full width
            if (farmerNames.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: _inputDecoration('ખેડૂતનું નામ પસંદ કરો'),
                    value: selectedFarmerName,
                    items: farmerNames.map((String name) {
                      return DropdownMenuItem<String>(
                        value: name,
                        child: Text(name),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        selectedFarmerName = newValue;
                      });
                    },
                  ),
                ),
              ),
            if (farmerNames.isEmpty)
              SizedBox(
                width: double.infinity,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 16.0),
                  child: Text('કોઈ ખેડૂત મળ્યો નથી',
                      style: TextStyle(color: Colors.red)),
                ),
              ),

            // Land Size Fields
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'જમીનની માહિતી',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextFormField(
                    controller: _landSizeController,
                    decoration: _inputDecoration('કુલ જ્મીન પોતાની મલિકીની (વીઘા)'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextFormField(
                    controller: _rentedlandSizeController,
                    decoration: _inputDecoration('ભાડાપેથે લીઘી લી જમીન (વીઘા)'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Survey Numbers
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ખેતર (સર્વે) નંબર',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(_surveyNumberControllers.length, (index) {
                      return SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _surveyNumberControllers[index],
                                  decoration: _inputDecoration('સર્વે નંબર ${index + 1}'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (_surveyNumberControllers.length > 1)
                                IconButton(
                                  icon: const Icon(Icons.remove_circle, color: Colors.red),
                                  onPressed: () => _removeSurveyField(index),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: _addSurveyField,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('સર્વે નંબર ઉમેરો'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Crop Information
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'પાકની માહિતી',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: _inputDecoration('ઋતુ પસંદ કરો'),
                    value: selectedSeason,
                    items: ['Monsoon', 'Winter', 'Summer'].map((season) {
                      return DropdownMenuItem<String>(
                        value: season, 
                        child: Text(season)
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedSeason = value;
                        selectedSeed = null;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 10),
        
                if (selectedSeason == 'Other') buildTextField('Monsoon_other'),
        
                SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: _inputDecoration('પાક પ્રકાર પસંદ કરો'),
                    value: selectedSeedType,
                    items: [
                      'Name of Edible/non edible crop',
                      'Name of Vegetable crop for all season',
                      'Name of Horticulture for all season'
                    ].map((type) {
                      return DropdownMenuItem<String>(
                        value: type, 
                        child: Text(type)
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedSeedType = value;
                        selectedSeed = null;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 10),
        
                SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: _inputDecoration('પાક પસંદ કરો'),
                    value: selectedSeed,
                    items: availableSeeds.map((seed) {
                      return DropdownMenuItem<String>(
                        value: seed, 
                        child: Text(seed)
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedSeed = value;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 10),
        
                if (selectedSeed == 'Other')
                  buildTextField('${selectedSeedType}_other'),
        
                // Show the selected crop details field after a crop is selected
                if (selectedSeed != null && selectedSeed != 'Other')
                  buildTextField('પાકનો વાવેતર વિસ્તાર'),
              ],
            ),

            const SizedBox(height: 20),

            // Fertilizer Section
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ખાતર અને અન્ય માહિતી',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(height: 12),
                // Fertilizer multiselect
                buildMultiselectField('ખાતરનો પ્રકાર', fertilizers),
        
                // Conditionally show fertilizer fields based on selection
                if (selectedFertilizers.contains('ડી.એ.પી')) ...[
                  buildNumberField('ડી.એ.પી. (કિલોગ્રામમાં)'),
                  buildNumberField('ડી.એ.પી. ખર્ચ'),
                ],
        
                if (selectedFertilizers.contains('યૂરિયા')) ...[
                  buildNumberField('યૂરિયા (કિલોગ્રામમાં)'),
                  buildNumberField('યૂરિયા ખર્ચ'),
                ],
        
                if (selectedFertilizers.contains('SSP')) ...[
                  buildNumberField('SSP (કિલોગ્રામમાં)'),
                  buildNumberField('SSP ખર્ચ'),
                ],
        
                if (selectedFertilizers.contains('NPK')) ...[
                  buildNumberField('NPK (કિલોગ્રામમાં)'),
                  buildNumberField('NPK ખર્ચ'),
                ],
        
                if (selectedFertilizers.contains('જૈવિક ખાતર')) ...[
                  buildNumberField('જૈવિક ખાતર (કિલોગ્રામમાં)'),
                  buildNumberField('જૈવિક ખાતર ખર્ચ'),
                ],
              ],
            ),

            const SizedBox(height: 20),

            // Other Fields
            Column(
              children: [
                const Text(
                  'અન્ય માહિતી',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
                const SizedBox(height: 12),
                ...labelTypes.entries.map((entry) {
                  final label = entry.key;
                  final type = entry.value;
        
                  // Skip fields that are already handled above
                  if (label.startsWith('ડી.એ.પી') ||
                      label.startsWith('યૂરિયા') ||
                      label.startsWith('SSP') ||
                      label.startsWith('NPK') ||
                      label.startsWith('જૈવિક ખાતર') ||
                      label.endsWith('_other') ||
                      label == 'પસંદ કરેલ પાકની વિગત' ||
                      label == 'પાકનો વાવેતર વિસ્તાર') {
                    return const SizedBox();
                  }
        
                  if (label == 'કુલ ટન (છાણ/બાયો ખાતર)' ||
                      label == 'કુલ છાણ/બાયો ખાતર ખર્ચ') {
                    if (dropdownValues[
                            'શું તમે ખાતર/છાણ/અન્ય બાયો ખાતર વાપર્યું?'] !=
                        'Yes') {
                      return const SizedBox();
                    }
                  }
                  if (label == 'જમીન તૈયારી ખર્ચ') {
                    if (dropdownValues['શું વાવણી પહેલા જમીન તૈયાર કરી હતી?'] !=
                        'Yes') {
                      return const SizedBox();
                    }
                  }
        
                  if (type == 'number') return buildNumberField(label);
                  if (type == 'text') return buildTextField(label);
                  if (type == 'dropdown_yesno') return buildDropdownYesNo(label);
                  if (type == 'multiselect') {
                    if (label == 'રોગનું નામ') {
                      return buildMultiselectField(label, diseases);
                    } else if (label == 'જીવાત/કીડાનું નામ') {
                      return buildMultiselectField(label, pests);
                    }
                  }
        
                  return const SizedBox();
                }).toList(),
        
                // Show other fields for multiselect if "other" is selected
                if (multiselectValues['રોગનું નામ']?.contains('other') ?? false)
                  buildTextField('રોગનું નામ_other'),
        
                if (multiselectValues['જીવાત/કીડાનું નામ']?.contains('other') ??
                    false)
                  buildTextField('જીવાત/કીડાનું નામ_other'),
              ],
            ),

            // Display financial summary
            buildFinancialSummary(),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: Center(
                child: ElevatedButton(
                onPressed: () async {
  if (selectedFarmerName == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("ખેડૂતનું નામ પસંદ કરો")),
    );
    return;
  }
  if (selectedSeason == null ||
      selectedSeedType == null ||
      selectedSeed == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text("મોસમ, પાક પ્રકાર અને પાક પસંદ કરો")),
    );
    return;
  }

  Map<String, dynamic> data = {
    'farmer_name': selectedFarmerName,
    'ration_card_no': widget.rationCardNo,
    'season': selectedSeason,
    'crop_type': selectedSeedType,
    'crop': selectedSeed,
    // 'Crop cultivation area' will be added by the loop below
    'own_land_size': _landSizeController.text.isNotEmpty 
        ? double.tryParse(_landSizeController.text) ?? 0.0 
        : 0.0,
    'rented_land_size': _rentedlandSizeController.text.isNotEmpty
        ? double.tryParse(_rentedlandSizeController.text) ?? 0.0
        : 0.0,
    'survey_numbers': _surveyNumberControllers
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList(),
    'timestamp': FieldValue.serverTimestamp(),
  };

  bool isValid = true;

  // Helper function to check if a field should be validated
  bool shouldValidateField(String label) {
    // Skip fields that are conditionally hidden in the form
    if (label.startsWith('ડી.એ.પી') && !selectedFertilizers.contains('ડી.એ.પી')) return false;
    if (label.startsWith('યૂરિયા') && !selectedFertilizers.contains('યૂરિયા')) return false;
    if (label.startsWith('SSP') && !selectedFertilizers.contains('SSP')) return false;
    if (label.startsWith('NPK') && !selectedFertilizers.contains('NPK')) return false;
    if (label.startsWith('જૈવિક ખાતર') && !selectedFertilizers.contains('જૈવિક ખાતર')) return false;
    
    // Skip _other fields unless "other" is selected in parent field
    if (label == 'રોગનું નામ_other' && 
        !(multiselectValues['રોગનું નામ']?.contains('other') ?? false)) return false;
    if (label == 'જીવાત/કીડાનું નામ_other' && 
        !(multiselectValues['જીવાત/કીડાનું નામ']?.contains('other') ?? false)) return false;
    if (label == 'Name of Edible/non edible crop_other' && selectedSeed != 'Other') return false;
    if (label == 'Name of Vegetable crop for all season_other' && selectedSeed != 'Other') return false;
    if (label == 'Name of Horticulture for all season_other' && selectedSeed != 'Other') return false;
    
    // Skip conditional fields based on dropdown values
    if (label == 'જમીન તૈયારી ખર્ચ' && 
        dropdownValues['શું વાવણી પહેલા જમીન તૈયાર કરી હતી?'] != 'Yes') return false;
        
    // Skip fields that are not shown in the current form state
    if (label == 'પાકનો વાવેતર વિસ્તાર' && (selectedSeed == null || selectedSeed == 'Other')) return false;
    
    return true;
  }

  // Process all fields with conditional validation
  for (var label in labelTypes.keys) {
    final type = labelTypes[label];
    final englishKey = fieldKeys[label];

    if (englishKey == null) continue;

    // Skip fields that shouldn't be validated
    if (!shouldValidateField(label)) {
      continue;
    }

    if (type == 'text' || type == 'number') {
      String value = controllers[label]!.text.trim();
      // Only validate non-empty requirement for fields that are visible and not _other fields
      if (value.isEmpty && !label.endsWith('_other')) {
        print('Validation failed for: $label'); // Debug print
        isValid = false;
        break;
      }
      if (value.isNotEmpty) {
        data[englishKey] = type == 'number'
            ? double.tryParse(value) ?? 0.0
            : value;
      }
    } else if (type == 'dropdown_yesno') {
      data[englishKey] = dropdownValues[label];
    } else if (type == 'multiselect') {
      data[englishKey] = multiselectValues[label];
    }
  }

  if (isValid) {
    // Calculate and store financial metrics
    final totalExpense = calculateTotalExpense();
    final totalIncome = calculateTotalIncome();
    final netIncome = calculateNetIncome(totalExpense, totalIncome);

    data[calculatedKeys['કુલ આવક']!] = totalIncome;
    data[calculatedKeys['કુલ ખર્ચ']!] = totalExpense;
    data[calculatedKeys['ચોખી આવક']!] = netIncome;

    String id = DateTime.now().millisecondsSinceEpoch.toString();
    await firestore.doc(id).set(data);

    // Reset form
    for (var controller in controllers.values) {
      controller.clear();
    }
    for (var key in dropdownValues.keys) {
      dropdownValues[key] = 'No';
    }
    for (var key in multiselectValues.keys) {
      multiselectValues[key] = [];
    }
    
    // Reset land size fields
    _landSizeController.clear();
    _rentedlandSizeController.clear();
    for (var controller in _surveyNumberControllers) {
      controller.clear();
    }
    // Keep only one survey field
    while (_surveyNumberControllers.length > 1) {
      _surveyNumberControllers.removeLast().dispose();
    }

    setState(() {
      selectedSeason = null;
      selectedSeed = null;
      selectedSeedType = null;
      selectedFertilizers = [];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("માહિતી સફળતાપૂર્વક સાચવાઈ")),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("કૃપા કરીને બધી જરૂરી માહિતી ભરો")),
    );
  }
},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text("Save",
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class MultiSelectDialog extends StatefulWidget {
  final String title;
  final List<String> items;
  final List<String> initialSelected;

  const MultiSelectDialog({
    super.key,
    required this.title,
    required this.items,
    required this.initialSelected,
  });

  @override
  State<MultiSelectDialog> createState() => _MultiSelectDialogState();
}

class _MultiSelectDialogState extends State<MultiSelectDialog> {
  List<String> selectedItems = [];

  @override
  void initState() {
    super.initState();
    selectedItems = List.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.items.length,
          itemBuilder: (context, index) {
            final item = widget.items[index];
            return CheckboxListTile(
              title: Text(item),
              value: selectedItems.contains(item),
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    selectedItems.add(item);
                  } else {
                    selectedItems.remove(item);
                  }
                });
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, selectedItems),
          child: const Text('OK'),
        ),
      ],
    );
  }
}