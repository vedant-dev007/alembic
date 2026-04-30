import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// --- Screen 1: List of records for a given Ration Card ---
class EditFarmExpenseListScreen extends StatefulWidget {
  final String rationCardNo;
  const EditFarmExpenseListScreen({super.key, required this.rationCardNo});

  @override
  State<EditFarmExpenseListScreen> createState() => _EditFarmExpenseListScreenState();
}

class _EditFarmExpenseListScreenState extends State<EditFarmExpenseListScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ખેડૂત પાક વિગતો સુધારો/રદ કરો', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('farm_expenses')
            .where('ration_card_no', isEqualTo: widget.rationCardNo)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('આ રેશન કાર્ડ માટે કોઈ રેકોર્ડ મળ્યો નથી.'));
          }

          final docs = snapshot.data!.docs.toList();
          // Sort locally to avoid needing a composite index in Firestore
          docs.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTimestamp = aData['timestamp'] as Timestamp?;
            final bTimestamp = bData['timestamp'] as Timestamp?;
            if (aTimestamp == null && bTimestamp == null) return 0;
            if (aTimestamp == null) return 1;
            if (bTimestamp == null) return -1;
            return bTimestamp.compareTo(aTimestamp); // Descending order
          });

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final timestamp = data['timestamp'] as Timestamp?;
              final dateStr = timestamp != null ? DateFormat('dd/MM/yyyy').format(timestamp.toDate()) : 'No Date';

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.teal,
                    child: Icon(Icons.agriculture, color: Colors.white),
                  ),
                  title: Text(data['farmer_name'] ?? 'No Name', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('પાક: ${data['crop'] ?? '-'} | સીઝન: ${data['season'] ?? '-'} \nઉત્પાદન: ${data['total_production'] ?? '-'} મણ | તારીખ: $dateStr'),
                  trailing: const Icon(Icons.edit, color: Colors.teal),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UpdateFarmExpenseScreen(doc: doc),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- Screen 2: Detailed Edit Form ---
class UpdateFarmExpenseScreen extends StatefulWidget {
  final DocumentSnapshot doc;
  const UpdateFarmExpenseScreen({super.key, required this.doc});

  @override
  State<UpdateFarmExpenseScreen> createState() => _UpdateFarmExpenseScreenState();
}

class _UpdateFarmExpenseScreenState extends State<UpdateFarmExpenseScreen> with TickerProviderStateMixin {
  late Map<String, dynamic> initialData;
  final firestore = FirebaseFirestore.instance.collection('farm_expenses');

  // Fields and mapping (Same as AddFarmExpenseScreen)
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
    'જમીન તૈયારી ખર્ચ', 'વાવણી ખર્ચ', 'બિયારણ/છોડનો ખર્ચ', 'કુલ છાણ/બાયો ખાતર ખર્ચ',
    'પ્રત્યારોપણ ખર્ચ', 'ડી.એ.પી. ખર્ચ', 'યૂરિયા ખર્ચ', 'SSP ખર્ચ', 'NPK ખર્ચ',
    'જૈવિક ખાતર ખર્ચ', 'નીંદામણ દવા છાંટવા નો ખર્ચ', 'રોગ નિયંત્રણ  ખર્ચ',
    'કુલ પિયત ખર્ચ', 'જંતુનાશક દવા ખર્ચ', 'પાકની લણણી ખર્ચ', 'કુલ મજૂરી ખર્ચ', 'અન્ય કોઈપણ ખર્ચ',
  ];

  final List<String> diseases = ["Balya Tapka Rog", "Danani Moj", "Danano Gariyo", "Dagarna Zhaka Dana no Rog", "Dhlo Gariyo", "Doshi Rog", "Dhumra Rog", "Galatyo", "Jhal Rog", "Fruit no Sado", "Kala Dana", "Kalvan", "Kalo Sado", "Kand ane Luno Sado", "Kantalyo Rog", "Karmod", "Kajal Sado", "Kokadva", "Kunval Rog", "Lila Valno Rog", "Loo Sado Rog", "Paanna Badami Tapka", "Paanna Rog", "Paanna Tapka", "Pachhotalo Kuvaro", "Panno Jhal", "Pilo Pachrangayo", "Pocho Sado", "Safed Geru", "Sukaro", "Tapka Rog", "Tapka Tadtadiya", "Talchhalo", "Taracharo", "Ukheda Rog", "Vangiyo Rog", "other"];
  final List<String> pests = ["Dagarna Suiya", "Dagarno Dar", "Duma ni Iyal", "Gabhamarani Iyal", "Ghoda ni Iyal", "Gidar Jev", "Katra", "Khor Ukhanar Iyal", "Lakad Iyal", "Mealy Bug", "Pan Khanari Iyal", "Ruan Kasiya", "Santhani Makhi", "Safed Makhi", "Shing Makhi", "Shinglawali Iyal", "Suiya", "Uday", "other"];
  final List<String> fertilizers = ['ડી.એ.પી', 'યૂરિયા', 'SSP', 'NPK', 'જૈવિક ખાતર'];

  final Map<String, TextEditingController> controllers = {};
  final Map<String, String?> dropdownValues = {};
  final Map<String, List<String>> multiselectValues = {};

  final TextEditingController _landSizeController = TextEditingController();
  final TextEditingController _rentedlandSizeController = TextEditingController();
  List<TextEditingController> _surveyNumberControllers = [];

  String? selectedSeason;
  String? selectedSeedType;
  String? selectedSeed;
  List<String> selectedFertilizers = [];

  final Map<String, List<String>> seasonWiseEdible = {
    'Monsoon': ['Castor', 'Cotton', 'Fodder', 'Great Millet', 'Maize', 'Moth Beans', 'Paddy', 'Seasme', 'Soyabean', 'Sweet Corn', 'Other'],
    'Winter': ['Wheat', 'Maize', 'Gram', 'Mustard', 'Fennel', 'Fodder', 'fennel', 'Other'],
    'Summer': ['Pearl Millet', 'seasme', 'Black Gram', 'Green Gram', 'Paddy', 'Fodder', 'Other'],
  };

  final List<String> vegetables = ['Bitter Gourd', 'Bottle Gourd', 'Brinjal', 'Cabbage', 'Cauliflower', 'Cluster Bean', 'Cucumber', 'Drumstick', 'Fenugreek leaf', 'Green Bean', 'Green Chili', 'Lady finger', 'Luffa Gourd', 'Pumpkin', 'Radish', 'Spinach leaf', 'Spiny Gourd', 'Sweet potato', 'Tomato', 'Turmeric', 'Onion', 'Other'];
  final List<String> horticulture = ['Mango', 'Guava', 'Lemon', 'Flowers', 'Sapota', 'Custard Apple', 'Other'];

  @override
  void initState() {
    super.initState();
    initialData = widget.doc.data() as Map<String, dynamic>;

    // Initialize land sizes
    _landSizeController.text = initialData['own_land_size']?.toString() ?? '';
    _rentedlandSizeController.text = initialData['rented_land_size']?.toString() ?? '';

    // Initialize survey numbers
    final surveys = initialData['survey_numbers'] as List? ?? [];
    if (surveys.isEmpty) {
      _surveyNumberControllers = [TextEditingController()];
    } else {
      _surveyNumberControllers = surveys.map((s) => TextEditingController(text: s.toString())).toList();
    }

    // Initialize crop selections
    selectedSeason = initialData['season'];
    selectedSeedType = initialData['crop_type'];
    selectedSeed = initialData['crop'];

    // Initialize controllers and other values
    for (var label in labelTypes.keys) {
      final type = labelTypes[label];
      final englishKey = fieldKeys[label];
      
      if (type == 'text' || type == 'number') {
        final value = englishKey != null ? initialData[englishKey] : null;
        controllers[label] = TextEditingController(text: value?.toString() ?? '');
        controllers[label]!.addListener(() => setState(() {}));
      } else if (type == 'dropdown_yesno') {
        final value = englishKey != null ? initialData[englishKey] : null;
        dropdownValues[label] = value?.toString() ?? 'No';
      } else if (type == 'multiselect') {
        final value = englishKey != null ? initialData[englishKey] : null;
        multiselectValues[label] = (value as List?)?.map((e) => e.toString()).toList() ?? [];
        if (label == 'ખાતરનો પ્રકાર') {
          selectedFertilizers = multiselectValues[label]!;
        }
      }
    }

    // Initialize Fertilizers correctly
    selectedFertilizers = [];
    if (initialData.containsKey('dap_quantity')) selectedFertilizers.add('ડી.એ.પી');
    if (initialData.containsKey('urea_quantity')) selectedFertilizers.add('યૂરિયા');
    if (initialData.containsKey('ssp_quantity')) selectedFertilizers.add('SSP');
    if (initialData.containsKey('npk_quantity')) selectedFertilizers.add('NPK');
    if (initialData.containsKey('bio_fertilizer_quantity')) selectedFertilizers.add('જૈવિક ખાતર');
    multiselectValues['ખાતરનો પ્રકાર'] = selectedFertilizers;
  }

  @override
  void dispose() {
    for (var c in controllers.values) {
      c.dispose();
    }
    _landSizeController.dispose();
    _rentedlandSizeController.dispose();
    for (var c in _surveyNumberControllers) {
      c.dispose();
    }
    super.dispose();
  }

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

  void _addSurveyField() {
    setState(() {
      _surveyNumberControllers.add(TextEditingController());
    });
  }

  void _removeSurveyField(int index) {
    if (_surveyNumberControllers.length > 1) {
      setState(() {
        _surveyNumberControllers[index].dispose();
        _surveyNumberControllers.removeAt(index);
      });
    }
  }

  List<String> getAvailableSeeds() {
    if (selectedSeedType == null) return [];
    if (selectedSeedType == 'Name of Edible/non edible crop') {
      return selectedSeason != null ? seasonWiseEdible[selectedSeason!] ?? [] : [];
    } else if (selectedSeedType == 'Name of Vegetable crop for all season') {
      return vegetables;
    } else if (selectedSeedType == 'Name of Horticulture for all season') {
      return horticulture;
    }
    return [];
  }

  Widget buildNumberField(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: TextFormField(
        controller: controllers[label],
        keyboardType: TextInputType.number,
        decoration: _inputDecoration(label),
      ),
    );
  }

  Widget buildTextField(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: TextFormField(
        controller: controllers[label],
        decoration: _inputDecoration(label),
      ),
    );
  }

  Widget buildDropdownYesNo(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        decoration: _inputDecoration(label),
        value: dropdownValues[label],
        items: ['Yes', 'No'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) => setState(() => dropdownValues[label] = v),
      ),
    );
  }

  Widget buildMultiselectField(String label, List<String> items) {
    final selectedItems = multiselectValues[label] ?? [];
    return Padding(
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
                    if (label == 'ખાતરનો પ્રકાર') selectedFertilizers = selected;
                  });
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(selectedItems.isEmpty ? 'Select' : selectedItems.join(', '))),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double calculateTotalExpense() {
    double total = 0.0;
    for (var field in expenseFields) {
      if (controllers.containsKey(field)) {
        final val = controllers[field]!.text.trim();
        if (val.isNotEmpty) total += double.tryParse(val) ?? 0.0;
      }
    }
    return total;
  }

  double calculateTotalIncome() {
    final production = double.tryParse(controllers['ઋતુ નું કુલ ઉત્પાદન (પ્રતિ મણ)']?.text.trim() ?? '') ?? 0.0;
    final rate = double.tryParse(controllers['વેચાણ ભાવ (પ્રતિ મણ)']?.text.trim() ?? '') ?? 0.0;
    return production * rate;
  }

  double calculateNetIncome(double totalExpense, double totalIncome) {
    final otherProduct = double.tryParse(controllers['અન્ય ઉત્પાદનની કુલ કિંમત']?.text.trim() ?? '') ?? 0.0;
    return totalIncome + otherProduct - totalExpense;
  }

  @override
  Widget build(BuildContext context) {
    final totalExpense = calculateTotalExpense();
    final totalIncome = calculateTotalIncome();
    final netIncome = calculateNetIncome(totalExpense, totalIncome);

    return Scaffold(
      appBar: AppBar(
        title: const Text('માહિતી સુધારો', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.white),
            onPressed: _showDeleteConfirmation,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildSectionHeader('ખેડૂત: ${initialData['farmer_name']}'),
            const SizedBox(height: 10),
            
            _buildSectionHeader('જમીનની માહિતી'),
            TextFormField(controller: _landSizeController, decoration: _inputDecoration('કુલ જ્મીન પોતાની મલિકીની (વીઘા)'), keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            TextFormField(controller: _rentedlandSizeController, decoration: _inputDecoration('ભાડાપેથે લીઘી લી જમીન (વીઘા)'), keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            
            ..._surveyNumberControllers.asMap().entries.map((e) => Row(children: [
              Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: TextFormField(controller: e.value, decoration: _inputDecoration('સર્વે નંબર ${e.key + 1}')))),
              IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () => _removeSurveyField(e.key)),
            ])),
            TextButton.icon(onPressed: _addSurveyField, icon: const Icon(Icons.add), label: const Text('સર્વે નંબર ઉમેરો')),

            _buildSectionHeader('પાકની માહિતી'),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: _inputDecoration('ઋતુ પસંદ કરો'),
              value: selectedSeason,
              items: ['Monsoon', 'Winter', 'Summer'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() { selectedSeason = v; selectedSeed = null; }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: _inputDecoration('પાક પ્રકાર પસંદ કરો'),
              value: selectedSeedType,
              items: ['Name of Edible/non edible crop', 'Name of Vegetable crop for all season', 'Name of Horticulture for all season'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setState(() { selectedSeedType = v; selectedSeed = null; }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: _inputDecoration('પાક પસંદ કરો'),
              value: selectedSeed,
              items: getAvailableSeeds().map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => selectedSeed = v),
            ),
            const SizedBox(height: 10),
            if (selectedSeed != null && selectedSeed != 'Other') buildTextField('પાકનો વાવેતર વિસ્તાર'),

            _buildSectionHeader('ખાતર અને અન્ય માહિતી'),
            buildMultiselectField('ખાતરનો પ્રકાર', fertilizers),
            if (selectedFertilizers.contains('ડી.એ.પી')) ...[buildNumberField('ડી.એ.પી. (કિલોગ્રામમાં)'), buildNumberField('ડી.એ.પી. ખર્ચ')],
            if (selectedFertilizers.contains('યૂરિયા')) ...[buildNumberField('યૂરિયા (કિલોગ્રામમાં)'), buildNumberField('યૂરિયા ખર્ચ')],
            if (selectedFertilizers.contains('SSP')) ...[buildNumberField('SSP (કિલોગ્રામમાં)'), buildNumberField('SSP ખર્ચ')],
            if (selectedFertilizers.contains('NPK')) ...[buildNumberField('NPK (કિલોગ્રામમાં)'), buildNumberField('NPK ખર્ચ')],
            if (selectedFertilizers.contains('જૈવિક ખાતર')) ...[buildNumberField('જૈવિક ખાતર (કિલોગ્રામમાં)'), buildNumberField('જૈવિક ખાતર ખર્ચ')],

            _buildSectionHeader('અન્ય માહિતી'),
            ...labelTypes.entries.map((e) {
              final label = e.key;
              if (label.startsWith('ડી.એ.પી') || label.startsWith('યૂરિયા') || label.startsWith('SSP') || label.startsWith('NPK') || label.startsWith('જૈવિક ખાતર') || label.endsWith('_other') || label == 'પસંદ કરેલ પાકની વિગત' || label == 'પાકનો વાવેતર વિસ્તાર') return const SizedBox();
              if (e.value == 'number') return buildNumberField(label);
              if (e.value == 'text') return buildTextField(label);
              if (e.value == 'dropdown_yesno') return buildDropdownYesNo(label);
              if (e.value == 'multiselect') return buildMultiselectField(label, label == 'રોગનું નામ' ? diseases : pests);
              return const SizedBox();
            }).toList(),

            const SizedBox(height: 20),
            _buildFinancialCard(totalIncome, totalExpense, netIncome),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _updateData,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, padding: const EdgeInsets.all(15)),
                child: const Text('Update', style: TextStyle(color: Colors.white, fontSize: 18)),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
    );
  }

  Widget _buildFinancialCard(double income, double expense, double net) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          _row('કુલ ઉત્પાદન:', '${double.tryParse(controllers['ઋતુ નું કુલ ઉત્પાદન (પ્રતિ મણ)']?.text.trim() ?? '')?.toStringAsFixed(2) ?? '0.00'} મણ'),
          _row('કુલ આવક:', '₹${income.toStringAsFixed(2)}'),
          _row('કુલ ખર્ચ:', '₹${expense.toStringAsFixed(2)}'),
          const Divider(),
          _row('ચોખી આવક:', '₹${net.toStringAsFixed(2)}', color: net >= 0 ? Colors.green : Colors.red),
        ]),
      ),
    );
  }

  Widget _row(String label, String val, {Color? color}) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label), Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: color))]));
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record?'),
        content: const Text('Are you sure you want to permanently delete this farm expense record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: _deleteData, style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text('Delete')),
        ],
      ),
    );
  }

  Future<void> _deleteData() async {
    await widget.doc.reference.delete();
    if (!mounted) return;
    Navigator.pop(context); // Close dialog
    Navigator.pop(context); // Back to list
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Record deleted successfully')));
  }

  Future<void> _updateData() async {
    Map<String, dynamic> data = {
      'season': selectedSeason,
      'crop_type': selectedSeedType,
      'crop': selectedSeed,
      'own_land_size': double.tryParse(_landSizeController.text) ?? 0.0,
      'rented_land_size': double.tryParse(_rentedlandSizeController.text) ?? 0.0,
      'survey_numbers': _surveyNumberControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList(),
      'timestamp': FieldValue.serverTimestamp(),
    };

    for (var label in labelTypes.keys) {
      final type = labelTypes[label];
      final key = fieldKeys[label];
      if (key == null) continue;
      if (type == 'text' || type == 'number') {
        final val = controllers[label]!.text.trim();
        data[key] = type == 'number' ? (double.tryParse(val) ?? 0.0) : val;
      } else if (type == 'dropdown_yesno') {
        data[key] = dropdownValues[label];
      } else if (type == 'multiselect') {
        data[key] = multiselectValues[label];
      }
    }

    data[calculatedKeys['કુલ આવક']!] = calculateTotalIncome();
    data[calculatedKeys['કુલ ખર્ચ']!] = calculateTotalExpense();
    data[calculatedKeys['ચોખી આવક']!] = calculateNetIncome(data['total_expense'], data['total_income']);

    await widget.doc.reference.update(data);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Record updated successfully')));
  }
}

class MultiSelectDialog extends StatefulWidget {
  final String title;
  final List<String> items;
  final List<String> initialSelected;
  const MultiSelectDialog({super.key, required this.title, required this.items, required this.initialSelected});
  @override
  State<MultiSelectDialog> createState() => _MultiSelectDialogState();
}

class _MultiSelectDialogState extends State<MultiSelectDialog> {
  List<String> selectedItems = [];
  @override
  void initState() { super.initState(); selectedItems = List.from(widget.initialSelected); }
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(width: double.maxFinite, child: ListView.builder(shrinkWrap: true, itemCount: widget.items.length, itemBuilder: (context, index) {
        final item = widget.items[index];
        return CheckboxListTile(title: Text(item), value: selectedItems.contains(item), onChanged: (val) => setState(() => val == true ? selectedItems.add(item) : selectedItems.remove(item)));
      })),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), ElevatedButton(onPressed: () => Navigator.pop(context, selectedItems), child: const Text('OK'))],
    );
  }
}
