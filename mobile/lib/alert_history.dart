import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class AlertHistoryDialog extends StatelessWidget {
  final List<Map<String, dynamic>> history;
  
  const AlertHistoryDialog({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        children: [
          Text('Alert History', style: Theme.of(context).textTheme.titleLarge),
          const Divider(),
          Expanded(
            child: history.isEmpty
                ? const Center(child: Text('No alerts recorded'))
                : ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (context, index) {
                      final alert = history[index];
                      final date = DateTime.parse(alert['timestamp']);
                      return ListTile(
                        leading: const Icon(Icons.warning, color: Colors.red),
                        title: Text(alert['message']),
                        subtitle: Text(
                          DateFormat('MMM dd, HH:mm:ss').format(date),
                        ),
                        trailing: Text(alert['status'] ?? 'Active'),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}