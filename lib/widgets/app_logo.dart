import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/app_event_model.dart';
import '../services/database_service.dart';

class AppLogo extends StatelessWidget {
  final DatabaseService db;
  final double size;
  final double borderRadius;
  final bool showEventBadge;

  const AppLogo({
    super.key,
    required this.db,
    this.size = 40,
    this.borderRadius = 10,
    this.showEventBadge = true,
  });

  static IconData eventIconFor(String themeKey) {
    switch (themeKey) {
      case 'natal':
        return Icons.ac_unit_rounded;
      case 'ramadhan':
        return Icons.nights_stay_rounded;
      case 'tahun_baru':
        return Icons.celebration_rounded;
      case 'kemerdekaan':
        return Icons.flag_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Widget _buildDefaultAsset() {
    return Image.asset(
      'assets/images/Rasantara Cloche App Icon.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
  }

  Widget _buildImage(AppEventModel? event) {
    final logo = event?.logoData?.trim() ?? '';
    if (logo.isEmpty) {
      return _buildDefaultAsset();
    }

    if (logo.startsWith('data:image')) {
      try {
        final commaIdx = logo.indexOf(',');
        if (commaIdx != -1) {
          final Uint8List bytes = base64Decode(logo.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildDefaultAsset(),
          );
        }
      } catch (_) {
        return _buildDefaultAsset();
      }
    }

    if (logo.startsWith('http://') || logo.startsWith('https://')) {
      return Image.network(
        logo,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildDefaultAsset(),
      );
    }

    return _buildDefaultAsset();
  }

  @override
  Widget build(BuildContext context) {
    final event = db.activeEvent;
    final hasEvent = event != null && event.themeKey != 'default';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: hasEvent
                ? Border.all(
                    color: event.primaryColor,
                    width: size >= 64 ? 2.5 : 1.5,
                  )
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              hasEvent ? (borderRadius - 1.5).clamp(0, borderRadius) : borderRadius,
            ),
            child: _buildImage(event),
          ),
        ),
        if (hasEvent && showEventBadge)
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              padding: EdgeInsets.all(size >= 64 ? 4 : 2.5),
              decoration: BoxDecoration(
                color: event.primaryColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Icon(
                eventIconFor(event.themeKey),
                size: size >= 64 ? 14 : 10,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}
