
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/game_provider.dart';

class FilterPanel extends StatelessWidget {
  const FilterPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String>(
            initialValue: provider.selectedGenre,
            decoration: const InputDecoration(
              labelText: 'Жанр',
              border: OutlineInputBorder(),
            ),
            items: [
              'RPG',
              'Action',
              'Adventure',
              'Horror',
              'Sandbox',
            ].map((genre) {
              return DropdownMenuItem(
                value: genre,
                child: Text(genre),
              );
            }).toList(),
            onChanged: provider.setGenre,
          ),
        ),
        SizedBox(
          width: 160,
          child: DropdownButtonFormField<String>(
            initialValue: provider.selectedPlatform,
            decoration: const InputDecoration(
              labelText: 'Платформа',
              border: OutlineInputBorder(),
            ),
            items: ['PC', 'PS5'].map((platform) {
              return DropdownMenuItem(
                value: platform,
                child: Text(platform),
              );
            }).toList(),
            onChanged: provider.setPlatform,
          ),
        ),
        SizedBox(
          width: 130,
          child: TextFormField(
            initialValue: provider.minYear?.toString(),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Год от',
              border: OutlineInputBorder(),
            ),
            onFieldSubmitted: (value) {
              final min = int.tryParse(value);
              provider.setYearRange(min, provider.maxYear);
            },
          ),
        ),
        SizedBox(
          width: 130,
          child: TextFormField(
            initialValue: provider.maxYear?.toString(),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Год до',
              border: OutlineInputBorder(),
            ),
            onFieldSubmitted: (value) {
              final max = int.tryParse(value);
              provider.setYearRange(provider.minYear, max);
            },
          ),
        ),
        OutlinedButton.icon(
          onPressed: provider.clearFilters,
          icon: const Icon(Icons.clear),
          label: const Text('Сбросить'),
        ),
      ],
    );
  }
}
