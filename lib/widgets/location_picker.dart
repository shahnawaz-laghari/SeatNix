import 'package:flutter/material.dart';

import '../services/language.dart';
import '../services/route_service.dart';
import 'auth_style.dart';

/// Opens a searchable city picker and returns the chosen location.
Future<String?> showLocationPicker({
  required BuildContext context,
  required String title,
  String? selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: cardBackground(context),
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _LocationPickerSheet(title: title, selected: selected),
  );
}

class _LocationPickerSheet extends StatefulWidget {
  const _LocationPickerSheet({required this.title, this.selected});

  final String title;
  final String? selected;

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  List<String> get _matches {
    final query = _normalize(_query);
    final cities = supportedLocations.toList()
      ..sort((a, b) => tr(a).compareTo(tr(b)));
    if (query.isEmpty) return cities;
    return cities
        .where(
          (city) =>
              _normalize(city).contains(query) ||
              _normalize(tr(city)).contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final cities = _matches;
    final accent = accentColor(context);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: dividerColor(context)),
    );

    return Padding(
      // Keep the list above the on-screen keyboard while searching.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.location_city_rounded,
                      size: 21,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(widget.title),
                          style: TextStyle(
                            color: primaryText(context),
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Choose a city in Sindh'),
                          style: TextStyle(
                            color: mutedText(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Close'),
                    icon: Icon(Icons.close_rounded, color: mutedText(context)),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                cursorColor: accent,
                style: TextStyle(color: primaryText(context), fontSize: 15),
                decoration: InputDecoration(
                  hintText: tr('Search city'),
                  hintStyle: TextStyle(color: mutedText(context), fontSize: 14),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: accent,
                    size: 21,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: mutedText(context),
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  filled: true,
                  fillColor: subtleFill(context),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: fieldBorder,
                  enabledBorder: fieldBorder,
                  focusedBorder: fieldBorder.copyWith(
                    borderSide: BorderSide(color: accent, width: 1.4),
                  ),
                ),
              ),
            ),
            Flexible(
              child: cities.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_off_outlined,
                            size: 38,
                            color: mutedText(context),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tr('No cities found'),
                            style: TextStyle(
                              color: primaryText(context),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr('Try a different search'),
                            style: TextStyle(
                              color: mutedText(context),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: cities.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 68,
                        endIndent: 20,
                        color: dividerColor(context),
                      ),
                      itemBuilder: (context, index) {
                        final city = cities[index];
                        final isSelected = city == widget.selected;
                        return ListTile(
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accent.withValues(alpha: 0.16)
                                  : subtleFill(context),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isSelected
                                  ? Icons.check_rounded
                                  : Icons.place_outlined,
                              size: 18,
                              color: isSelected ? accent : mutedText(context),
                            ),
                          ),
                          title: Text(
                            tr(city),
                            style: TextStyle(
                              color: isSelected ? accent : primaryText(context),
                              fontSize: 15,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          subtitle: isSelected
                              ? Text(
                                  tr('Selected'),
                                  style: TextStyle(color: accent, fontSize: 11),
                                )
                              : null,
                          trailing: Icon(
                            directionalChevronIcon(context),
                            size: 18,
                            color: mutedText(context),
                          ),
                          onTap: () => Navigator.of(context).pop(city),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
