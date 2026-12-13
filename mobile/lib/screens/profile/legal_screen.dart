import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

class LegalScreen extends StatelessWidget {
  final LegalDocModel doc;

  const LegalScreen({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (doc.lastUpdated.isNotEmpty) ...[
            Text(
              'Last updated: ${doc.lastUpdated}',
              style: const TextStyle(
                fontSize: 12,
                color: EatsquadColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
          ],
          ...doc.sections.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.heading,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: EatsquadColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.body,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: EatsquadColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
