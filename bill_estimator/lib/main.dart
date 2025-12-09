import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:device_preview/device_preview.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: true,
      isToolbarVisible: false,
      builder: (context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        useInheritedMediaQuery: true,
        locale: DevicePreview.locale(context),
        builder: DevicePreview.appBuilder,
        
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.light),
          scaffoldBackgroundColor: Colors.grey[100],
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.deepPurple, width: 2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
        home: const SmartBillApp(),
      ),
    ),
  );
}

// --- DATA MODELS ---
enum UsagePattern { allDay, dayOnly, peakOnly, nightOnly, custom }

class Appliance {
  String name;
  double watts;
  int quantity;
  double hoursPerDay;
  double hoursDay; 
  double hoursPeak; 
  double hoursOffPeak; 
  IconData icon;
  Color color;
  UsagePattern pattern;

  Appliance({
    required this.name,
    required this.watts,
    required this.quantity,
    this.hoursPerDay = 0,
    this.hoursDay = 0,
    this.hoursPeak = 0,
    this.hoursOffPeak = 0,
    required this.icon,
    this.color = Colors.blue,
    this.pattern = UsagePattern.custom,
  });

  double getMonthlyKwh() {
    double totalDailyHours = hoursPerDay;
    if (totalDailyHours == 0) totalDailyHours = hoursDay + hoursPeak + hoursOffPeak;
    return (watts * quantity * totalDailyHours * 30) / 1000;
  }
}

// --- MAIN APP WIDGET ---
class SmartBillApp extends StatefulWidget {
  const SmartBillApp({super.key});

  @override
  _SmartBillAppState createState() => _SmartBillAppState();
}

class _SmartBillAppState extends State<SmartBillApp> {
  int _currentStep = 0;
  
  // Page 1: User Details
  String _tariffType = "Domestic (Normal)";
  String _connectionType = "30A Single Phase";
  String _solarScheme = "No Solar";
  double _prevSolarUnits = 0;
  String _weatherCondition = "Sunny (Normal)";

  // Page 2: Appliances
  List<Appliance> myAppliances = [
    Appliance(name: "LED Bulb", watts: 9, quantity: 4, hoursPerDay: 5, hoursPeak: 3, hoursOffPeak: 2, icon: Icons.lightbulb, color: Colors.orange, pattern: UsagePattern.nightOnly),
    Appliance(name: "Ceiling Fan", watts: 75, quantity: 2, hoursPerDay: 8, hoursDay: 2, hoursPeak: 2, hoursOffPeak: 4, icon: Icons.wind_power, color: Colors.teal, pattern: UsagePattern.allDay),
  ];

  // Presets
  final List<Appliance> _presets = [
    Appliance(name: "LED Bulb", watts: 9, quantity: 1, icon: Icons.lightbulb, color: Colors.orange, pattern: UsagePattern.nightOnly),
    Appliance(name: "Ceiling Fan", watts: 75, quantity: 1, icon: Icons.wind_power, color: Colors.teal, pattern: UsagePattern.allDay),
    Appliance(name: "Rice Cooker", watts: 700, quantity: 1, icon: Icons.rice_bowl, color: Colors.brown, pattern: UsagePattern.dayOnly),
    Appliance(name: "TV", watts: 60, quantity: 1, icon: Icons.tv, color: Colors.indigo, pattern: UsagePattern.peakOnly),
    Appliance(name: "Fridge", watts: 150, quantity: 1, icon: Icons.kitchen, color: Colors.blue, pattern: UsagePattern.allDay),
    Appliance(name: "Washing Machine", watts: 500, quantity: 1, icon: Icons.local_laundry_service, color: Colors.purple, pattern: UsagePattern.dayOnly),
    Appliance(name: "Iron", watts: 1000, quantity: 1, icon: Icons.iron, color: Colors.redAccent, pattern: UsagePattern.dayOnly),
    Appliance(name: "AC", watts: 1200, quantity: 1, icon: Icons.ac_unit, color: Colors.cyan, pattern: UsagePattern.nightOnly),
    Appliance(name: "Laptop", watts: 65, quantity: 1, icon: Icons.laptop, color: Colors.blueGrey, pattern: UsagePattern.allDay),
  ];

  // --- LOGIC: ADD ITEM ---
  void _addNewAppliance() {
    TextEditingController nameCtrl = TextEditingController();
    TextEditingController wattCtrl = TextEditingController();
    TextEditingController qtyCtrl = TextEditingController(text: "1");
    TextEditingController totalHrsCtrl = TextEditingController(text: "1");
    TextEditingController dayHrsCtrl = TextEditingController(text: "0");
    TextEditingController peakHrsCtrl = TextEditingController(text: "0");
    TextEditingController offPeakHrsCtrl = TextEditingController(text: "0");

    Appliance? selectedPreset;
    bool isTou = _tariffType == "Time of Use (TOU)";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25.0))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Add Device (${isTou ? 'Time of Use' : 'Normal'})", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                    const SizedBox(height: 15),
                    DropdownButtonFormField<Appliance>(
                      decoration: const InputDecoration(labelText: "Quick Select", prefixIcon: Icon(Icons.touch_app)),
                      items: _presets.map((e) => DropdownMenuItem(value: e, child: Row(children: [Icon(e.icon, size: 18, color: e.color), const SizedBox(width: 10), Text(e.name)]))).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          selectedPreset = val;
                          nameCtrl.text = val.name;
                          wattCtrl.text = val.watts.toString();
                          qtyCtrl.text = "1";
                          if (isTou) {
                            if (val.pattern == UsagePattern.nightOnly || val.name.contains("Bulb")) {
                              dayHrsCtrl.text = "0"; peakHrsCtrl.text = "2"; offPeakHrsCtrl.text = "3";
                            } else if (val.pattern == UsagePattern.dayOnly) {
                              dayHrsCtrl.text = "2"; peakHrsCtrl.text = "0"; offPeakHrsCtrl.text = "0";
                            } else {
                               dayHrsCtrl.text = "2"; peakHrsCtrl.text = "2"; offPeakHrsCtrl.text = "2";
                            }
                          } else {
                            totalHrsCtrl.text = "4"; 
                          }
                          setModalState(() {});
                        }
                      },
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(flex: 2, child: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Name"))),
                        const SizedBox(width: 10),
                        Expanded(flex: 1, child: TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Qty"))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: wattCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Watts (W)", suffixText: "W")),
                    const SizedBox(height: 15),
                    const Text("Usage Hours (Per Day)", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    if (!isTou)
                      TextField(controller: totalHrsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Total Hours", prefixIcon: Icon(Icons.access_time)))
                    else
                      Column(
                        children: [
                          if (selectedPreset?.pattern == UsagePattern.nightOnly)
                             Container(
                               padding: const EdgeInsets.all(8),
                               decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8)),
                               child: const Row(children: [Icon(Icons.lightbulb_outline, size: 16), SizedBox(width: 5), Expanded(child: Text("Light/Night item: Focused on Peak/Off-Peak", style: TextStyle(fontSize: 12)))]),
                             ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Expanded(child: TextField(controller: dayHrsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Day", helperText: "05:30-18:30"))),
                              const SizedBox(width: 5),
                              Expanded(child: TextField(controller: peakHrsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Peak", helperText: "18:30-22:30", labelStyle: TextStyle(color: Colors.red)))),
                              const SizedBox(width: 5),
                              Expanded(child: TextField(controller: offPeakHrsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Off-Peak", helperText: "22:30-05:30", labelStyle: TextStyle(color: Colors.blue)))),
                            ],
                          ),
                        ],
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          if (nameCtrl.text.isNotEmpty && wattCtrl.text.isNotEmpty) {
                            setState(() {
                              myAppliances.add(Appliance(
                                name: nameCtrl.text,
                                watts: double.tryParse(wattCtrl.text) ?? 0,
                                quantity: int.tryParse(qtyCtrl.text) ?? 1,
                                hoursPerDay: double.tryParse(totalHrsCtrl.text) ?? 0,
                                hoursDay: double.tryParse(dayHrsCtrl.text) ?? 0,
                                hoursPeak: double.tryParse(peakHrsCtrl.text) ?? 0,
                                hoursOffPeak: double.tryParse(offPeakHrsCtrl.text) ?? 0,
                                icon: selectedPreset?.icon ?? Icons.electrical_services,
                                color: selectedPreset?.color ?? Colors.grey,
                                pattern: selectedPreset?.pattern ?? UsagePattern.custom,
                              ));
                            });
                            Navigator.pop(context);
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                        child: const Text("Add Device"),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  String getSpecificAdvice(Appliance app) {
    String name = app.name.toLowerCase();
    if (name.contains("rice")) return "Don't use 'Keep Warm'. It wastes power.";
    if (name.contains("iron")) return "Iron in one batch to save heat up energy.";
    if (name.contains("fridge")) return "Check door seals. Keep 4 inches from wall.";
    if (name.contains("ac")) return "Set to 26°C. Use Sleep mode.";
    if (name.contains("kettle")) return "Boil only required water.";
    return "Switch off at plug point when not in use.";
  }

  double getSolarGeneration() {
    if (_solarScheme == "No Solar") return 0;
    double efficiency = _weatherCondition.contains("Rainy") ? 0.70 : 1.0;
    return _prevSolarUnits * efficiency;
  }

  Map<String, dynamic> calculateResults() {
    double totalUnits = 0;
    double unitsDay = 0, unitsPeak = 0, unitsOffPeak = 0;

    for (var app in myAppliances) {
      if (_tariffType == "Time of Use (TOU)") {
        double kwhDay = (app.watts * app.quantity * app.hoursDay * 30) / 1000;
        double kwhPeak = (app.watts * app.quantity * app.hoursPeak * 30) / 1000;
        double kwhOff = (app.watts * app.quantity * app.hoursOffPeak * 30) / 1000;
        unitsDay += kwhDay;
        unitsPeak += kwhPeak;
        unitsOffPeak += kwhOff;
        totalUnits += (kwhDay + kwhPeak + kwhOff);
      } else {
        totalUnits += app.getMonthlyKwh();
      }
    }

    double solarGen = getSolarGeneration();
    double netUnits = totalUnits; 
    double billableUnits = totalUnits;
    double exportIncome = 0;
    
    // SOLAR SCHEME LOGIC
    if (_solarScheme == "Net Metering") {
      netUnits = totalUnits - solarGen;
      if (netUnits < 0) netUnits = 0;
      billableUnits = netUnits;
    } else if (_solarScheme == "Net Accounting") {
      if (solarGen > totalUnits) {
        exportIncome = (solarGen - totalUnits) * 22.0;
        billableUnits = 0;
      } else {
        billableUnits = totalUnits - solarGen;
      }
    } else if (_solarScheme == "Net Plus") {
      // NET PLUS CHANGE: DO NOT REDUCE BILLABLE UNITS
      billableUnits = totalUnits; 
      exportIncome = solarGen * 22.0; // Income is separate
    }

    double energyCharge = 0;
    double fixedCharge = 0;
    List<String> breakdown = [];
    Color blockColor = Colors.green;
    String blockName = "Low Usage";

    if (_tariffType == "Domestic (Normal)") {
      if (billableUnits <= 60) {
        if (billableUnits <= 30) {
          energyCharge = billableUnits * 4.50;
          fixedCharge = 80.00;
          blockName = "Block 1 (0-30)";
          blockColor = Colors.green;
          breakdown.add("Block 1 (0-30): ${billableUnits.toStringAsFixed(1)} units @ 4.50");
        } else {
          energyCharge = (30 * 4.50) + ((billableUnits - 30) * 8.00);
          fixedCharge = 210.00;
          blockName = "Block 2 (31-60)";
          blockColor = Colors.yellow.shade700;
          breakdown.add("Block 1 (0-30): 30 @ 4.50");
          breakdown.add("Block 2 (31-60): ${(billableUnits-30).toStringAsFixed(1)} @ 8.00");
        }
      } else {
        double temp = billableUnits;
        double block1 = 60 * 12.75; energyCharge += block1; temp -= 60;
        breakdown.add("First 60 units @ 12.75 = Rs ${block1.toStringAsFixed(2)}");

        if (temp > 0) {
          double count = temp > 30 ? 30 : temp;
          energyCharge += count * 18.50; temp -= count;
          breakdown.add("Next ${count.toStringAsFixed(1)} units @ 18.50");
        }
        if (temp > 0) {
          double count = temp > 30 ? 30 : temp;
          energyCharge += count * 24.00; temp -= count;
          breakdown.add("Next ${count.toStringAsFixed(1)} units @ 24.00");
        }
        if (temp > 0) {
          double count = temp > 60 ? 60 : temp;
          energyCharge += count * 41.00; temp -= count;
          breakdown.add("Next ${count.toStringAsFixed(1)} units @ 41.00");
        }
        if (temp > 0) {
          energyCharge += temp * 61.00;
          breakdown.add("Remaining ${temp.toStringAsFixed(1)} units @ 61.00");
        }

        if (billableUnits <= 90) { blockName = "Block 3 (61-90)"; blockColor = Colors.orange; fixedCharge = 400; }
        else if (billableUnits <= 120) { blockName = "Block 4 (91-120)"; blockColor = Colors.deepOrange; fixedCharge = 1000; }
        else if (billableUnits <= 180) { blockName = "Block 5 (121-180)"; blockColor = Colors.red; fixedCharge = 1500; }
        else { blockName = "Super Heavy (>180)"; blockColor = Colors.red.shade900; fixedCharge = 2100; }
      }
    } else {
      if (_solarScheme != "No Solar" && _solarScheme != "Net Plus") {
          double ratio = billableUnits / totalUnits;
          if(totalUnits == 0) ratio = 0;
          energyCharge = (unitsDay * ratio * 35.00) + (unitsPeak * ratio * 67.00) + (unitsOffPeak * ratio * 21.00);
          breakdown.add("TOU Adjusted for Solar Net usage");
      } else {
          energyCharge = (unitsDay * 35.00) + (unitsPeak * 67.00) + (unitsOffPeak * 21.00);
          breakdown.add("Day: ${unitsDay.toStringAsFixed(1)} @ 35.00");
          breakdown.add("Peak: ${unitsPeak.toStringAsFixed(1)} @ 67.00");
          breakdown.add("Off-Peak: ${unitsOffPeak.toStringAsFixed(1)} @ 21.00");
      }
      fixedCharge = 2100.00;
      blockName = "Time of Use";
      blockColor = Colors.blue;
    }

    double subTotal = energyCharge + fixedCharge;
    double tax = subTotal * 0.025;
    double finalPayable = subTotal + tax;

    double netPayable;
    if (_solarScheme == "Net Plus") {
      netPayable = finalPayable; // FOR NET PLUS: PAY FULL BILL
    } else {
      netPayable = finalPayable - exportIncome; // FOR OTHERS: NET IT OFF
    }

    return {
      "units": totalUnits,
      "solarGen": solarGen,
      "billable": billableUnits,
      "energy": energyCharge,
      "total": finalPayable,
      "exportIncome": exportIncome,
      "netPayable": netPayable,
      "breakdown": breakdown,
      "fixed": fixedCharge,
      "tax": tax,
      "blockName": blockName,
      "blockColor": blockColor
    };
  }

  // --- UI: STEP 1 (SETUP) ---
  Widget _buildStep1() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Container(
            height: 300,
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.deepPurple, Colors.indigoAccent]),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(50), bottomRight: Radius.circular(50))
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white30, width: 1)),
                      child: Column(
                        children: [
                          const Text("Smart Bill Estimator", textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                          const SizedBox(height: 5),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(8)), child: const Text("2025 CEB RATES", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10)))
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  
                  Expanded(
                    child: ListView(
                      children: [
                         _buildBoxedSection(
                          title: "Connection Details",
                          icon: Icons.electrical_services,
                          color: Colors.blue.shade100,
                          child: Column(
                            children: [
                              _buildDropdown("Tariff Category", _tariffType, ["Domestic (Normal)", "Time of Use (TOU)"], (v) => setState(() => _tariffType = v!)),
                              const SizedBox(height: 15),
                              _buildDropdown("Connection Type", _connectionType, ["15A Single Phase", "30A Single Phase", "30A Three Phase", "60A Single Phase", "60A Three Phase"], (v) => setState(() => _connectionType = v!)),
                            ],
                          )
                        ),
                        const SizedBox(height: 20),
                        _buildBoxedSection(
                          title: "Solar Setup",
                          icon: Icons.wb_sunny_rounded,
                          color: Colors.orange.shade100,
                          child: Column(
                            children: [
                               _buildDropdown("Solar Scheme", _solarScheme, ["No Solar", "Net Metering", "Net Accounting", "Net Plus"], (v) => setState(() => _solarScheme = v!)),
                               if (_solarScheme != "No Solar") ...[
                                 const SizedBox(height: 15),
                                 TextFormField(
                                   keyboardType: TextInputType.number,
                                   decoration: const InputDecoration(labelText: "Gen (kWh)", prefixIcon: Icon(Icons.history)),
                                   onChanged: (v) => _prevSolarUnits = double.tryParse(v) ?? 0,
                                 ),
                                 const SizedBox(height: 15),
                                 _buildDropdown("Weather", _weatherCondition, ["Sunny (Normal)", "Rainy (Low Gen)"], (v) => setState(() => _weatherCondition = v!)),
                               ]
                            ],
                          )
                        )
                      ],
                    ),
                  ),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () => setState(() => _currentStep = 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        elevation: 5,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                      ),
                      child: const Text("Next: Appliances >", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoxedSection({required String title, required IconData icon, required Color color, required Widget child}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 15, offset: const Offset(0, 5))]),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
            child: Row(
              children: [
                Icon(icon, color: Colors.black87),
                const SizedBox(width: 10),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: child)
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, String val, List<String> items, Function(String?) onChange) {
    return DropdownButtonFormField<String>(
      value: val,
      decoration: InputDecoration(labelText: label),
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
      onChanged: onChange,
    );
  }

  // --- UI: STEP 2 (INVENTORY) ---
  Widget _buildStep2() {
    bool isTou = _tariffType == "Time of Use (TOU)";
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        centerTitle: true, // CENTERED
        title: Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8), decoration: BoxDecoration(color: Colors.deepPurple.shade50, borderRadius: BorderRadius.circular(12)), child: const Text("My Appliances", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple, fontSize: 16))),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _currentStep = 0)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNewAppliance,
        label: const Text("Add Device"),
        icon: const Icon(Icons.add),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: myAppliances.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.devices, size: 80, color: Colors.grey[300]), const SizedBox(height: 10), const Text("No devices added yet")]))
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: myAppliances.length + 1,
              itemBuilder: (context, index) {
                if(index == myAppliances.length) return const SizedBox(height: 80);
                final item = myAppliances[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 15),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))]),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: Container(width: 50, height: 50, decoration: BoxDecoration(color: item.color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(item.icon, color: item.color, size: 28)),
                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5.0),
                      child: isTou 
                        ? Text("Day:${item.hoursDay}h | Peak:${item.hoursPeak}h | Off:${item.hoursOffPeak}h", style: TextStyle(color: Colors.grey[600], fontSize: 13))
                        : Text("${item.watts}W x ${item.quantity} | ${item.hoursPerDay}h/day", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                    ),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => myAppliances.removeAt(index))),
                  ),
                );
              },
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        color: Colors.white,
        child: ElevatedButton(
          onPressed: () => setState(() => _currentStep = 2),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: const Text("Calculate Bill", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  // --- UI: STEP 3 (RESULTS) ---
  Widget _buildStep3() {
    final res = calculateResults();
    double billable = res['billable'];
    double netPayable = res['netPayable'];
    myAppliances.sort((a, b) => b.getMonthlyKwh().compareTo(a.getMonthlyKwh())); // Sort by cost
    
    String savingTip = "";
    if (_tariffType == "Domestic (Normal)" && billable > 60) {
      double target = 60;
      if (billable > 90) target = 90;
      if (billable > 120) target = 120;
      double diff = billable - target;
      if (diff > 0 && diff <= 5) {
        savingTip = "⚠️ CRITICAL: You are only ${diff.toStringAsFixed(1)} units above the $target limit. Reduce usage by ${diff.toStringAsFixed(1)} units to drop to a cheaper block!";
      }
    }

    return Scaffold(
      backgroundColor: Colors.deepPurple,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => setState(() => _currentStep = 1)),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const Text("Total Payable", style: TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 15),
            // FLOATING CARD FOR BILL TOTAL
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 30),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 15, offset: Offset(0, 8))]
              ),
              child: Column(
                children: [
                  Text(netPayable < 0 ? "- Rs. ${netPayable.abs().toStringAsFixed(0)}" : "Rs. ${netPayable.toStringAsFixed(0)}", style: const TextStyle(color: Colors.deepPurple, fontSize: 42, fontWeight: FontWeight.w900)),
                  Text(netPayable < 0 ? "Credit Balance" : "Total Bill", style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.bold)),
                  const Divider(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("UNITS", style: TextStyle(fontSize: 10, color: Colors.grey[500], fontWeight: FontWeight.bold)), Text("${res['units'].toStringAsFixed(0)} kWh", style: const TextStyle(fontWeight: FontWeight.bold))]),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text("TARIFF", style: TextStyle(fontSize: 10, color: Colors.grey[500], fontWeight: FontWeight.bold)), Text(_tariffType.contains("Time") ? "TOU" : "Normal", style: const TextStyle(fontWeight: FontWeight.bold))]),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            Container(
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
              padding: const EdgeInsets.all(25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // NET PLUS SEPARATE INCOME CARD
                  if (_solarScheme == "Net Plus" && res['exportIncome'] > 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 25),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.green.shade200)
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.monetization_on, color: Colors.green, size: 30),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("Projected Solar Income", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                                Text("Rs. ${res['exportIncome'].toStringAsFixed(2)}", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.green.shade800)),
                                const Text("(Paid separately by CEB)", style: TextStyle(fontSize: 10, color: Colors.grey))
                              ],
                            ),
                          )
                        ],
                      ),
                    ),

                  // MOVED: Detailed Breakdown Expansion (Calculation Steps) to TOP
                  ExpansionTile(
                    initiallyExpanded: true,
                    tilePadding: EdgeInsets.zero,
                    title: const Text("Unit Calculation Breakdown", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                    children: (res['breakdown'] as List<String>).map((e) => ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.circle, size: 8, color: Colors.grey), title: Text(e))).toList(),
                  ),
                  const Divider(height: 30),

                  // TARIFF VISUALIZER
                  if (_tariffType == "Domestic (Normal)") ...[
                    const Text("Your Tariff Slab", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Container(
                      height: 30,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), color: Colors.grey[200]),
                      child: Row(
                        children: [
                          Expanded(flex: 30, child: Container(decoration: const BoxDecoration(color: Colors.green, borderRadius: BorderRadius.horizontal(left: Radius.circular(15))), child: const Center(child: Text("0-30", style: TextStyle(fontSize: 10, color: Colors.white))))),
                          Expanded(flex: 30, child: Container(color: Colors.yellow[700], child: const Center(child: Text("31-60", style: TextStyle(fontSize: 10, color: Colors.white))))),
                          Expanded(flex: 30, child: Container(color: Colors.orange, child: const Center(child: Text("61-90", style: TextStyle(fontSize: 10, color: Colors.white))))),
                          Expanded(flex: 90, child: Container(decoration: const BoxDecoration(color: Colors.red, borderRadius: BorderRadius.horizontal(right: Radius.circular(15))), child: const Center(child: Text("90+", style: TextStyle(fontSize: 10, color: Colors.white))))),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(left: (billable > 180 ? 1.0 : billable / 180) * (MediaQuery.of(context).size.width - 90).clamp(0, 300)),
                      child: const Column(children: [Icon(Icons.arrow_drop_up, size: 30), Text("You", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))]),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // BILL SUMMARY WITH DYNAMIC ICONS
                  const Text("Bill Summary", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey[200]!)),
                    child: Column(
                      children: [
                        _buildSummaryRow(Icons.flash_on, Colors.amber, "Energy Charge", "Rs ${res['energy'].toStringAsFixed(2)}"),
                        const SizedBox(height: 15),
                        _buildSummaryRow(Icons.home_work, Colors.blue, "Fixed Charge", "Rs ${res['fixed'].toStringAsFixed(2)}"),
                        const SizedBox(height: 15),
                        _buildSummaryRow(Icons.account_balance, Colors.green, "SSCL Tax (2.5%)", "Rs ${res['tax'].toStringAsFixed(2)}"),
                        if(res['exportIncome'] > 0 && _solarScheme != "Net Plus") ...[
                           const SizedBox(height: 15),
                           _buildSummaryRow(Icons.solar_power, Colors.orange, "Solar Credit", "- Rs ${res['exportIncome'].toStringAsFixed(2)}"),
                        ]
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),

                  // ADVICE CARDS
                  if (savingTip.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(15),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.red.shade200)),
                      child: Row(children: [const Icon(Icons.bolt, color: Colors.red), const SizedBox(width: 10), Expanded(child: Text(savingTip, style: TextStyle(color: Colors.red[900], fontWeight: FontWeight.bold)))]),
                    ),

                  const Text("💡 Smart Saving Tips", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  ...myAppliances.take(3).map((app) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Icon(app.icon, color: Colors.blue.shade800),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(app.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(getSpecificAdvice(app), style: TextStyle(fontSize: 12, color: Colors.blue.shade900)),
                      ]))
                    ]),
                  )),
                  
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                         String text = "Bill Est: Rs ${netPayable.toStringAsFixed(2)}\nUnits: ${res['units'].toStringAsFixed(1)}";
                         Clipboard.setData(ClipboardData(text: text));
                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Copied!")));
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                      child: const Text("Copy Summary"),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, Color color, String title, String amount) {
    return Row(
      children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 20)),
        const SizedBox(width: 15),
        Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
        Text(amount, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return _currentStep == 0 ? _buildStep1() : _currentStep == 1 ? _buildStep2() : _buildStep3();
  }
}