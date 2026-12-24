import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Pune city centre: the default view when there is nothing to show yet.
const fsDefaultMapCenter = LatLng(18.5204, 73.8567);

/// OpenStreetMap view with the app's tile source and the required attribution. Pass layers
/// (markers, polylines, circles) as [layers]; the camera fits [fitPoints] when given.
class FsMap extends StatelessWidget {
  final List<Widget> layers;
  final List<LatLng> fitPoints;
  final LatLng center;
  final double zoom;
  final double height;

  const FsMap({
    super.key,
    this.layers = const [],
    this.fitPoints = const [],
    this.center = fsDefaultMapCenter,
    this.zoom = 12,
    this.height = 320,
  });

  @override
  Widget build(BuildContext context) {
    final fit = fitPoints.length >= 2
        ? CameraFit.coordinates(
            coordinates: fitPoints,
            padding: const EdgeInsets.all(AppSpacing.huge),
            maxZoom: 17,
          )
        : null;
    return ClipRRect(
      borderRadius: AppRadius.lgAll,
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: fitPoints.length == 1 ? fitPoints.first : center,
            initialZoom: fitPoints.length == 1 ? 15 : zoom,
            initialCameraFit: fit,
          ),
          children: [
            TileLayer(
              urlTemplate: AppConfig.mapTileUrl,
              userAgentPackageName: AppConfig.mapUserAgentPackage,
            ),
            ...layers,
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
              backgroundColor: AppColors.surface,
            ),
          ],
        ),
      ),
    );
  }
}

/// A round labelled pin for map markers.
class FsMapPin extends StatelessWidget {
  final IconData icon;
  final FsTone tone;
  final String? tooltip;

  const FsMapPin({super.key, required this.icon, this.tone = FsTone.brand, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final pin = DecoratedBox(
      decoration: BoxDecoration(
        color: tone.foreground,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 2),
        boxShadow: const [BoxShadow(color: AppColors.shadowStrong, blurRadius: 4)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Icon(icon, size: 16, color: AppColors.white),
      ),
    );
    return tooltip == null ? pin : Tooltip(message: tooltip!, child: pin);
  }
}

/// Small legend row under a map.
class FsMapLegend extends StatelessWidget {
  final List<(IconData, FsTone, String)> entries;

  const FsMapLegend({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        for (final (icon, tone, label) in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: tone.foreground),
              const SizedBox(width: AppSpacing.xs),
              Text(label, style: AppTextStyles.caption),
            ],
          ),
      ],
    );
  }
}
