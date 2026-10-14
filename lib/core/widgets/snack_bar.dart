import 'package:flutter/material.dart';
import '../colors/app_colors.dart';

void showSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(

      elevation: 40,
      shape: RoundedRectangleBorder(borderRadius: BorderRadiusGeometry.all(Radius.circular(14))),
      backgroundColor: AppColors.primary400,
      // margin: EdgeInsets.only(bottom: height(context) / 2 ),
      content: Text(message,style: TextStyle(color: Colors.white)),
    ),
  );
}
