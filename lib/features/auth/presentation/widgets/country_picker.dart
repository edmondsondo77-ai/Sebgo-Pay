import 'package:material_ui/material_ui.dart';

/// Sélecteur réutilisable de pays avec recherche par nom ou indicatif.
class CountryPicker extends StatefulWidget {
  final Map<String, Map<String, dynamic>> countries;
  final ValueChanged<String> onSelected;

  const CountryPicker({
    super.key,
    required this.countries,
    required this.onSelected,
  });

  /// Ouvre le sélecteur sous forme de fenêtre modale.
  static Future<void> show(
    BuildContext context, {
    required Map<String, Map<String, dynamic>> countries,
    required ValueChanged<String> onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) => CountryPicker(
        countries: countries,
        onSelected: onSelected,
      ),
    );
  }

  @override
  State<CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<CountryPicker> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();

    final filteredCountries = widget.countries.entries.where((entry) {
      final name = entry.value['name'].toString().toLowerCase();
      final dial = entry.value['dial'].toString().toLowerCase();

      return name.contains(query) || dial.contains(query);
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Sélectionnez votre pays',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Rechercher un pays ou indicatif...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF1677FF),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFFD1D5DB),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF1677FF),
                      width: 2,
                    ),
                  ),
                ),
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: filteredCountries.isEmpty
                    ? const Center(
                        child: Text('Aucun pays trouvé.'),
                      )
                    : ListView.separated(
                        itemCount: filteredCountries.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final entry = filteredCountries[index];
                          final data = entry.value;

                          return ListTile(
                            leading: Text(
                              data['flag'].toString(),
                              style: const TextStyle(fontSize: 28),
                            ),
                            title: Text(
                              data['name'].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: Text(
                              data['dial'].toString(),
                              style: const TextStyle(
                                color: Color(0xFF1677FF),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSelected(entry.key);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
