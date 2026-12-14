import 'package:flutter/material.dart';
import 'citizen_home.dart';
import 'collector_home.dart';
import 'institution_home.dart';
import 'local_body_home.dart';
import 'admin_home.dart';

Widget homeForRole(String role) {
  switch (role) {
    case 'Collector':
      return const CollectorHomePage();
    case 'Institution':
      return const InstitutionHomePage();
    case 'Local Body':
      return const LocalBodyHomePage();
    case 'Admin':
      return const AdminHomePage();
    case 'Citizen':
    default:
      return const CitizenHomePage();
  }
}
