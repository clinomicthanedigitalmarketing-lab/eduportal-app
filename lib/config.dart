import 'package:flutter/material.dart';

/// Website address of EduPortal. Change this if the domain changes.
const String kBaseUrl = 'https://onlinecourse.clinomic.in';

const Color kNavy = Color(0xFF1E2A4A);
const Color kBlue = Color(0xFF0D6EFD);
const Color kGold = Color(0xFFC9A227);
const Color kBg = Color(0xFFF4F6FB);

/// Icon names sent by the server -> Flutter icons
IconData iconFor(String? name) {
  switch (name) {
    case 'video':
      return Icons.videocam_rounded;
    case 'exam':
      return Icons.edit_note_rounded;
    case 'assignment':
      return Icons.assignment_rounded;
    case 'attendance':
      return Icons.event_available_rounded;
    case 'progress':
      return Icons.trending_up_rounded;
    case 'folder':
      return Icons.folder_open_rounded;
    case 'mic':
      return Icons.mic_rounded;
    case 'award':
      return Icons.workspace_premium_rounded;
    case 'briefcase':
      return Icons.work_rounded;
    case 'person':
      return Icons.person_rounded;
    case 'people':
      return Icons.groups_rounded;
    case 'batch':
      return Icons.view_module_rounded;
    case 'qr':
      return Icons.qr_code_2_rounded;
    case 'chart':
      return Icons.bar_chart_rounded;
    case 'book':
      return Icons.menu_book_rounded;
    default:
      return Icons.circle_outlined;
  }
}
