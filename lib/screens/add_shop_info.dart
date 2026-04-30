import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_search/dropdown_search.dart';

class AddShopInfoScreen extends StatefulWidget {
  @override
  _AddShopInfoScreenState createState() => _AddShopInfoScreenState();
}

class _AddShopInfoScreenState extends State<AddShopInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _farmerNameController = TextEditingController();
  final TextEditingController _fieldNameController = TextEditingController();
  final TextEditingController _landSizeController = TextEditingController();
  final TextEditingController _rentedlandSizeController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _rationCardController = TextEditingController();
  final TextEditingController _aadharController = TextEditingController();

  List<TextEditingController> _surveyNumberControllers = [TextEditingController()];

  String? selectedDistrict;
  String? selectedBlock;
  String? selectedVillage;
  String? selectedCluster;

  final firestore = FirebaseFirestore.instance.collection('farmer_details');

  final List<String> districts = ['Vadodara', 'Panchmahal'];
  final List<String> blocks = ['Padra', 'Waghodiya', 'Halol'];
  final List<String> villages = [
    'Jarod', 'Kamrol', 'Haripura', 'Lilora', 'Asoj', 'Abhrampura', 'Paldi',
    'Panchdevla', 'Panelav', 'Ambatalav', 'Tajpura', 'Shivjipura', 'Vaseti',
    'Dariyapura', 'Ujeti', 'Alansi', 'Kumpaliya', 'Khodiyarpura', 'Parekhpura',
    'Gopipura', 'Noorpura', 'Ghodi', 'Bhikhapura', 'Karkhadi', 'Majatan', 'Chokari'
  ];

  // Cluster mapping based on block
  final Map<String, String> blockToCluster = {
    'Halol': 'Panelav',
    'Waghodiya': 'Jarod', 
    'Padra': 'Karkhadi',
  };

  // Village to cluster mapping for specific cases (if needed)
  final Map<String, String> villageClusterMap = {
    'Panelav': 'Panelav',
    'Jarod': 'Jarod',
    'Karkhadi': 'Karkhadi',
    // Add more specific village mappings if needed
  };

  void _addSurveyField() {
    setState(() => _surveyNumberControllers.add(TextEditingController()));
  }

  void _removeSurveyField(int index) {
    setState(() => _surveyNumberControllers.removeAt(index));
  }

  // Generate Unique ID: Cluster (1st alphabet)/Aadhar Last 6 Digits/Village (1st three alphabets)/NA
  String _generateUniqueID() {
    String clusterCode = selectedCluster != null && selectedCluster!.isNotEmpty 
        ? selectedCluster![0].toUpperCase() 
        : 'N';
    
    String aadharLast6 = _aadharController.text.trim().length >= 6
        ? _aadharController.text.trim().substring(_aadharController.text.trim().length - 6)
        : _aadharController.text.trim().padLeft(6, '0');
    
    String villageCode = selectedVillage != null && selectedVillage!.isNotEmpty
        ? selectedVillage!.substring(0, selectedVillage!.length >= 3 ? 3 : selectedVillage!.length).toUpperCase()
        : 'NAN';
    
    return '$clusterCode/$aadharLast6/$villageCode/NA';
  }

  // Update cluster when block changes
  void _updateCluster(String? block) {
    if (block != null && blockToCluster.containsKey(block)) {
      setState(() {
        selectedCluster = blockToCluster[block];
      });
    } else {
      setState(() {
        selectedCluster = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ખેડૂતની માહિતી', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ખેડૂતની માહિતી ઉમેરો',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal)),
                const SizedBox(height: 16),

                // Farmer Name
                TextFormField(
                  controller: _farmerNameController,
                  decoration: _inputDecoration('ખેડૂતનું નામ'),
                  validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                // Field Name
                // TextFormField(
                //   controller: _fieldNameController,
                //   decoration: _inputDecoration('ફળિયાનું નામ'),
                //   validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                // ),
                // const SizedBox(height: 16),

                // Aadhar Number
                TextFormField(
                  controller: _aadharController,
                  decoration: _inputDecoration('આધાર કાર્ડ નંબર'),
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Required';
                    if (!RegExp(r'^\d{12}$').hasMatch(value)) return 'Enter valid 12-digit Aadhar number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // District
                // DropdownButtonFormField<String>(
                //   value: selectedDistrict,
                //   decoration: _inputDecoration('જિલ્લો'),
                //   onChanged: (val) => setState(() => selectedDistrict = val),
                //   validator: (value) => value == null ? 'Required' : null,
                //   items: districts.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                // ),
                // const SizedBox(height: 16),

                // Block
                DropdownButtonFormField<String>(
                  value: selectedBlock,
                  decoration: _inputDecoration('તાલુકો'),
                  onChanged: (val) {
                    setState(() => selectedBlock = val);
                    _updateCluster(val);
                  },
                  validator: (value) => value == null ? 'Required' : null,
                  items: blocks.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                ),
                const SizedBox(height: 16),

                // Cluster (Auto-filled based on block)
                TextFormField(
                  readOnly: true,
                  decoration: _inputDecoration('ક્લસ્ટર (સ્વચાલિત)'),
                  controller: TextEditingController(text: selectedCluster ?? ''),
                  validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                // Village
                DropdownSearch<String>(
                  items: villages,
                  selectedItem: selectedVillage,
                  dropdownDecoratorProps: DropDownDecoratorProps(
                    dropdownSearchDecoration: _inputDecoration('ગામનું નામ'),
                  ),
                  popupProps: PopupProps.menu(
                    showSearchBox: true,
                    constraints: const BoxConstraints(maxHeight: 300),
                  ),
                  onChanged: (val) => setState(() => selectedVillage = val),
                  validator: (value) => value == null ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                // Mobile
                TextFormField(
                  controller: _mobileController,
                  decoration: _inputDecoration('મોબાઈલ નંબર'),
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Required';
                    if (!RegExp(r'^\d{10}$').hasMatch(value)) return 'Enter valid 10-digit number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // // Land Size
                // TextFormField(
                //   controller: _landSizeController,
                //   decoration: _inputDecoration('કુલ જ્મીન પોતાની મલિકીની (વીઘા)'),
                //   keyboardType: TextInputType.number,
                //   validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                // ),
                // const SizedBox(height: 16),

                // TextFormField(
                //   controller: _rentedlandSizeController,
                //   decoration: _inputDecoration('ભાડાપેથે લીઘી લી જમીન (વીઘા)'),
                //   keyboardType: TextInputType.number,
                //   validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                // ),
                // const SizedBox(height: 16),

                // Survey Numbers
                // Column(
                //   children: List.generate(_surveyNumberControllers.length, (index) {
                //     return Padding(
                //       padding: const EdgeInsets.symmetric(vertical: 6.0),
                //       child: Row(
                //         children: [
                //           Expanded(
                //             child: TextFormField(
                //               controller: _surveyNumberControllers[index],
                //               decoration: _inputDecoration('ખેતર (સર્વે) નંબર: ${index + 1}'),
                //               validator: (value) =>
                //                   value == null || value.trim().isEmpty ? 'Required' : null,
                //             ),
                //           ),
                //           const SizedBox(width: 8),
                //           if (_surveyNumberControllers.length > 1)
                //             IconButton(
                //               icon: const Icon(Icons.remove_circle, color: Colors.red),
                //               onPressed: () => _removeSurveyField(index),
                //             ),
                //         ],
                //       ),
                //     );
                //   }),
                // ),

                // TextButton.icon(
                //   onPressed: _addSurveyField,
                //   icon: const Icon(Icons.add, color: Colors.teal),
                //   label: const Text('અધિક સર્વે નં ઉમેરો', style: TextStyle(color: Colors.teal)),
                // ),
                // const SizedBox(height: 16),

                // Ration Card
                TextFormField(
                  controller: _rationCardController,
                  decoration: _inputDecoration('રેશન કાર્ડ નંબર'),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Required';
                    if (value.length < 12 || value.length > 18) {
                      return '12 થી 18 અક્ષરો હોવા જોઈએ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Display Generated Unique ID
                if (selectedCluster != null && _aadharController.text.isNotEmpty && selectedVillage != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.teal[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.teal),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('જનરેટ થયેલ યુનિક આઈડી:',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                        const SizedBox(height: 4),
                        Text(_generateUniqueID(),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Submit
                Center(
                  child: OutlinedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final id = DateTime.now().millisecondsSinceEpoch.toString();
                        final uniqueID = _generateUniqueID();

                        final surveyNumbers = _surveyNumberControllers
                            .map((c) => c.text.trim())
                            .where((text) => text.isNotEmpty)
                            .toList();

                        firestore.doc(id).set({
                          'farmerName': _farmerNameController.text.trim(),
                          // 'fieldName': _fieldNameController.text.trim(),
                          'mobile': _mobileController.text.trim(),
                          // 'landSize': _landSizeController.text.trim(),
                          // 'rentedLandSize': _rentedlandSizeController.text.trim(),
                          'rationCard': _rationCardController.text.trim(),
                          'aadharNumber': _aadharController.text.trim(),
                          // 'district': selectedDistrict,
                          'block': selectedBlock,
                          'village': selectedVillage,
                          'cluster': selectedCluster,
                          'uniqueID': uniqueID,
                          // 'surveyNumbers': surveyNumbers,
                          'timestamp': FieldValue.serverTimestamp(),
                        }).then((_) {
                          _formKey.currentState?.reset();
                          _surveyNumberControllers = [TextEditingController()];
                          _aadharController.clear();
                          setState(() {
                            selectedBlock = null;
                            selectedDistrict = null;
                            selectedVillage = null;
                            selectedCluster = null;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('માહિતી સફળતાપૂર્વક સેવ થઈ ગઈ')),
                          );
                        }).catchError((error) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $error')),
                          );
                        });
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                    ),
                    child: const Text('Save', style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0)),
    );
  }
}