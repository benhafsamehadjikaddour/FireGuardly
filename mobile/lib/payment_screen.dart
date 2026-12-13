import 'package:material_ui/material_ui.dart';
import 'package:fireguardfrontend/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String? selectedPlan;
  String? selectedMethod;
  bool isLoading = false;

  final Map<String, double> planPrices = {
    'app_subscription': 3500,
    'unlimited_numbers': 1500,
    'cloud_storage': 4000,
  };

  final List<String> methods = [
    'CIB', 'Edahabia', 'Visa/Mastercard', 'PayPal'
  ];

  TextEditingController cardNumberController = TextEditingController();
  TextEditingController expiryController = TextEditingController();
  TextEditingController cvvController = TextEditingController();

  @override
  void dispose() {
    cardNumberController.dispose();
    expiryController.dispose();
    cvvController.dispose();
    super.dispose();
  }

  Future<String> getSystemCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("system_code") ?? "";
  }

  Future<void> _submitPayment() async {
    if (selectedPlan == null || selectedMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select plan and method")),
      );
      return;
    }

    if (cardNumberController.text.length < 8 || cvvController.text.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid card data (simulated check)")),
      );
      return;
    }

    setState(() => isLoading = true);
    bool success = false;
    try {
      final systemCode = await getSystemCode();
      final price = planPrices[selectedPlan]!;
      success = await createPayment(systemCode, selectedPlan!, price);
    } catch (_) {
      success = false;
    }
    if (!mounted) return;
    setState(() => isLoading = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Payment processed!")),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Payment failed")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Subscribe to Plan")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text("Choose a Plan:", style: TextStyle(fontWeight: FontWeight.bold)),
            RadioGroup<String>(
              groupValue: selectedPlan,
              onChanged: (val) => setState(() => selectedPlan = val),
              child: Column(children: planPrices.entries.map((entry) => RadioListTile<String>(
              title: Text("${entry.key} - ${entry.value.toInt()} DA"),
              value: entry.key,
            )).toList()),
            ),
            const Divider(),
            const Text("Choose Payment Method:"),
            DropdownButton<String>(
              value: selectedMethod,
              isExpanded: true,
              items: methods.map((e) => DropdownMenuItem(
                value: e,
                child: Text(e),
              )).toList(),
              onChanged: (val) => setState(() => selectedMethod = val),
            ),
            TextField(
              controller: cardNumberController,
              decoration: const InputDecoration(labelText: "Card Number (Fake)"),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: expiryController,
              decoration: const InputDecoration(labelText: "Expiry Date (MM/YY)"),
            ),
            TextField(
              controller: cvvController,
              decoration: const InputDecoration(labelText: "CVV (Fake)"),
              obscureText: true,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isLoading ? null : _submitPayment,
              child: isLoading
                  ? const CircularProgressIndicator()
                  : const Text("Pay & Activate"),
            )
          ],
        ),
      ),
    );
  }
}