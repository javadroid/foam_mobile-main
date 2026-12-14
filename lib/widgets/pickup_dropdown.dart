import 'package:flutter/material.dart';
import 'package:foam_mobile/feature/authentication/controller/provider/authprovider.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:provider/provider.dart';

class PickupDropdown extends StatefulWidget {
  const PickupDropdown({super.key});

  @override
  State<PickupDropdown> createState() => _PickupDropdownState();
}

class _PickupDropdownState extends State<PickupDropdown> {
  //defining the variable for item selected the dropdown
  String? selectedItem;

  @override
  Widget build(BuildContext context) {
    //get the reportType
    final List<String> reportType = [
      Provider.of<AuthProvider>(context, listen: false).addressStreet,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20.0,
      ),
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.primary),
            borderRadius: FoamRadius.all,
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.outlineVariant),
            borderRadius: FoamRadius.all,
          ),
          fillColor: AppColors.surfaceContainerLow,
        ),
        value: selectedItem,
        onChanged: (String? newItem) =>
            setState(() => selectedItem = newItem ?? 'Select Report type'),
        icon: const Icon(Icons.keyboard_arrow_down_rounded),
        iconEnabledColor: AppColors.onSurfaceVariant,
        isExpanded: true,
        borderRadius: FoamRadius.allSm,
        items: [
          for (var item in reportType)
            DropdownMenuItem<String>(
              value: item,
              child: Text(item, style: FoamText.bodyLg()),
            ),
        ],
        hint: Text(
          'Select Pickup Address',
          style: FoamText.bodyLg(color: AppColors.onSurfaceVariant),
        ),
      ),
    );
  }
}
