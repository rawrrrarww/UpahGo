import 'package:flutter_map/flutter_map.dart'
    show
        FlutterMap,
        MapController,
        MapOptions,
        Marker,
        MarkerLayer,
        SimpleAttributionWidget,
        TileLayer;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/device_inputs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/flow_widgets.dart';
import '../../../l10n/app_localizations.dart';

/// Pick the work location on a map (PRD F-AI-07 "titik peta", Bab 11).
/// Returns the chosen point, or null when the user backs out.
/// OpenStreetMap tiles instead of Google Maps: no API key or billing account
/// needed. The OSM tile policy requires the attribution and a user agent.
class MapPickerScreen extends ConsumerStatefulWidget {
  const MapPickerScreen({super.key, this.initial});

  final GeoPoint? initial;

  @override
  ConsumerState<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends ConsumerState<MapPickerScreen> {
  final _map = MapController();
  bool _locating = false;
  bool _locationFailed = false;

  /// "Pilih lokasi saat ini": drop the pin where the phone is.
  Future<void> _useCurrent() async {
    setState(() => _locating = true);
    final point = await ref.read(locationReaderProvider).current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _locationFailed = point == null;
      if (point != null) _picked = LatLng(point.latitude, point.longitude);
    });
    if (_picked != null) _map.move(_picked!, 16);
  }

  // Jakarta (Monas) when nothing is known yet.
  static const _fallback = LatLng(-6.1754, 106.8272);

  late LatLng? _picked = widget.initial == null
      ? null
      : LatLng(widget.initial!.latitude, widget.initial!.longitude);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.mapTitle)),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: _picked ?? _fallback,
                initialZoom: _picked == null ? 11 : 16,
                onTap: (_, point) => setState(() => _picked = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.upahgo.app',
                ),
                if (_picked != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _picked!,
                        width: AppSizes.mapPin,
                        height: AppSizes.mapPin,
                        alignment: Alignment.topCenter,
                        child: Icon(
                          Icons.location_on,
                          size: AppSizes.mapPin,
                          color: AppColors.burntOrange,
                          semanticLabel: l10n.mapTitle,
                        ),
                      ),
                    ],
                  ),
                SimpleAttributionWidget(source: Text(l10n.mapAttribution)),
              ],
            ),
          ),
          BottomActionArea(
            children: [
              InlineMessage.info(text: l10n.mapHint),
              if (_locationFailed)
                InlineMessage.warning(text: l10n.obLocationFailed),
              OutlinedButton.icon(
                onPressed: _locating ? null : _useCurrent,
                icon: _locating
                    ? const SizedBox.square(
                        dimension: AppSizes.factIcon,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: Text(l10n.mapUseCurrent),
              ),
              FilledButton(
                onPressed: _picked == null
                    ? null
                    : () => Navigator.pop(
                        context,
                        GeoPoint(_picked!.latitude, _picked!.longitude),
                      ),
                child: Text(l10n.mapUse),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
