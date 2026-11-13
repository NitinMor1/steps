import 'package:flutter/material.dart';
import '../../../../core/widgets/health_card.dart';

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  final _search = TextEditingController();

  final _indianFoods = [
    {'name': 'Roti (Chapati)', 'cal': 71, 'protein': '2.7g'},
    {'name': 'Dal (Cooked)', 'cal': 116, 'protein': '7.6g'},
    {'name': 'Paneer', 'cal': 265, 'protein': '18.3g'},
    {'name': 'Rice (Cooked)', 'cal': 130, 'protein': '2.7g'},
    {'name': 'Poha', 'cal': 76, 'protein': '1.1g'},
    {'name': 'Idli', 'cal': 39, 'protein': '2.0g'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nutrition & Food Diary')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HealthCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                Column(children: [Text('1,450', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.orange)), Text('Calories')]),
                Column(children: [Text('65.5g', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)), Text('Protein')]),
                Column(children: [Text('180g', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)), Text('Carbs')]),
                Column(children: [Text('42g', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.red)), Text('Fat')]),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            decoration: const InputDecoration(
              hintText: 'Search food (roti, dal, paneer...)',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Indian Food Database', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          ..._indianFoods.map((f) => Card(
            child: ListTile(
              title: Text(f['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Protein: ${f['protein']}'),
              trailing: Text('${f['cal']} kcal', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
            ),
          )),
        ],
      ),
    );
  }
}
