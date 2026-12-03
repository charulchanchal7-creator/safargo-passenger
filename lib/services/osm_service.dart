import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class OsmPlaceResult {
  final String name;
  final String displayName;
  final LatLng point;
  final double? distanceKm;
  final bool isHistory;
  final bool isLocalLandmark;

  const OsmPlaceResult({
    required this.name,
    required this.displayName,
    required this.point,
    this.distanceKm,
    this.isHistory = false,
    this.isLocalLandmark = false,
  });
}

class OsmRouteResult {
  final double distanceKm;
  final List<LatLng> polyline;

  const OsmRouteResult({
    required this.distanceKm,
    required this.polyline,
  });
}

/// Multi-source Place Search: Google Places (if key set) + Local Landmarks + Photon + Nominatim.
class OsmService {
  OsmService._();

  static const Map<String, String> _headers = {
    'User-Agent': 'GoTurantPassengerApp/2.0 (https://goturant.dpdns.org)',
  };

  static Future<List<OsmPlaceResult>> searchPlaces({
    required String query,
    required LatLng near,
    List<OsmPlaceResult> localPlaces = const [],
    String googlePlacesApiKey = '',
  }) async {
    final clean = query.trim();
    if (clean.length < 2) return [];

    final List<OsmPlaceResult> combined = [];
    final qLower = clean.toLowerCase();

    // 1. Local City Landmarks from Supabase (instant match for parks, colonies, villages)
    for (final lp in localPlaces) {
      if (lp.name.toLowerCase().contains(qLower) ||
          lp.displayName.toLowerCase().contains(qLower)) {
        combined.add(OsmPlaceResult(
          name: lp.name,
          displayName: lp.displayName,
          point: lp.point,
          distanceKm: haversineKm(near, lp.point),
          isLocalLandmark: true,
        ));
      }
    }

    // 2. Google Places API Autocomplete (if configured in Office Admin -> gives full Rapido POI coverage)
    if (googlePlacesApiKey.trim().isNotEmpty) {
      final gResults =
          await _searchGooglePlaces(clean, near, googlePlacesApiKey.trim());
      combined.addAll(gResults);
    }

    // 3. Photon (OpenStreetMap prefix autocomplete tightly biased to ~50km GPS radius)
    if (combined.length < 6) {
      try {
        final dLat = 0.45;
        final dLon = 0.45;
        final uri = Uri.https('photon.komoot.io', '/api/', {
          'q': clean,
          'lat': near.latitude.toString(),
          'lon': near.longitude.toString(),
          'zoom': '14',
          'location_bias_scale': '0.9',
          'bbox':
              '${near.longitude - dLon},${near.latitude - dLat},${near.longitude + dLon},${near.latitude + dLat}',
          'limit': '12',
        });
        final res = await http
            .get(uri, headers: _headers)
            .timeout(const Duration(seconds: 7));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final features = data['features'] as List<dynamic>? ?? [];
          for (final item in features) {
            final f = item as Map<String, dynamic>;
            final props = f['properties'] as Map<String, dynamic>? ?? {};
            final country = (props['countrycode'] ?? '').toString().toUpperCase();
            if (country.isNotEmpty && country != 'IN') continue;
            final coords =
                (f['geometry']?['coordinates'] as List<dynamic>?) ?? [];
            if (coords.length < 2) continue;
            final point = LatLng(
              (coords[1] as num).toDouble(),
              (coords[0] as num).toDouble(),
            );
            final name = (props['name'] ?? props['street'] ?? clean).toString();
            final areaParts = [
              props['street'],
              props['suburb'] ?? props['district'],
              props['city'] ?? props['town'] ?? props['village'],
              props['county'],
              props['state'],
            ].where((e) => e != null && e.toString().isNotEmpty).join(', ');
            combined.add(OsmPlaceResult(
              name: name,
              displayName: areaParts.isEmpty ? name : areaParts,
              point: point,
              distanceKm: haversineKm(near, point),
            ));
          }
        }
      } catch (_) {}
    }

    // 4. Nominatim Local-Bounded (~50km viewbox first so nearby villages/shops beat Mumbai/Kanpur!)
    if (combined.length < 5) {
      try {
        final dLat = 0.45;
        final dLon = 0.45;
        final viewbox =
            '${near.longitude - dLon},${near.latitude + dLat},${near.longitude + dLon},${near.latitude - dLat}';
        final localUri = Uri.https('nominatim.openstreetmap.org', '/search', {
          'q': clean,
          'format': 'json',
          'countrycodes': 'in',
          'viewbox': viewbox,
          'bounded': '1',
          'addressdetails': '1',
          'limit': '8',
        });
        final localRes = await http
            .get(localUri, headers: _headers)
            .timeout(const Duration(seconds: 7));
        if (localRes.statusCode == 200) {
          final List<dynamic> list = jsonDecode(localRes.body) as List<dynamic>;
          for (final item in list) {
            final map = item as Map<String, dynamic>;
            final display = (map['display_name'] ?? '').toString();
            final shortName = display.split(',').first.trim();
            final point = LatLng(
              double.parse(map['lat'].toString()),
              double.parse(map['lon'].toString()),
            );
            combined.add(OsmPlaceResult(
              name: shortName.isEmpty ? clean : shortName,
              displayName: display,
              point: point,
              distanceKm: haversineKm(near, point),
            ));
          }
        }
      } catch (_) {}
    }

    // 5. Broad India Nominatim fallback ONLY if nothing found nearby
    if (combined.isEmpty) {
      try {
        final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
          'q': clean,
          'format': 'json',
          'countrycodes': 'in',
          'limit': '6',
        });
        final res = await http
            .get(uri, headers: _headers)
            .timeout(const Duration(seconds: 7));
        if (res.statusCode == 200) {
          final List<dynamic> list = jsonDecode(res.body) as List<dynamic>;
          for (final item in list) {
            final map = item as Map<String, dynamic>;
            final display = (map['display_name'] ?? '').toString();
            final shortName = display.split(',').first.trim();
            final point = LatLng(
              double.parse(map['lat'].toString()),
              double.parse(map['lon'].toString()),
            );
            combined.add(OsmPlaceResult(
              name: shortName.isEmpty ? clean : shortName,
              displayName: display,
              point: point,
              distanceKm: haversineKm(near, point),
            ));
          }
        }
      } catch (_) {}
    }

    // Deduplicate & sort nearest first
    final Map<String, OsmPlaceResult> unique = {};
    for (final r in combined) {
      final key =
          '${r.name.toLowerCase()}_${r.point.latitude.toStringAsFixed(3)}';
      unique.putIfAbsent(key, () => r);
    }
    final sorted = unique.values.toList();
    sorted.sort((a, b) =>
        (a.distanceKm ?? 9999).compareTo(b.distanceKm ?? 9999));
    return sorted.take(12).toList();
  }

  static Future<List<OsmPlaceResult>> _searchGooglePlaces(
    String query,
    LatLng near,
    String apiKey,
  ) async {
    final List<OsmPlaceResult> out = [];
    try {
      final acUri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/place/autocomplete/json',
        {
          'input': query,
          'components': 'country:in',
          'location': '${near.latitude},${near.longitude}',
          'radius': '30000',
          'key': apiKey,
        },
      );
      final acRes = await http.get(acUri).timeout(const Duration(seconds: 7));
      if (acRes.statusCode != 200) return out;
      final acJson = jsonDecode(acRes.body) as Map<String, dynamic>;
      final preds = (acJson['predictions'] as List<dynamic>? ?? []).take(5);

      for (final p in preds) {
        final pred = p as Map<String, dynamic>;
        final placeId = (pred['place_id'] ?? '').toString();
        if (placeId.isEmpty) continue;
        final detUri = Uri.https(
          'maps.googleapis.com',
          '/maps/api/place/details/json',
          {
            'place_id': placeId,
            'fields': 'name,formatted_address,geometry',
            'key': apiKey,
          },
        );
        final detRes = await http.get(detUri).timeout(const Duration(seconds: 6));
        if (detRes.statusCode != 200) continue;
        final detJson = jsonDecode(detRes.body) as Map<String, dynamic>;
        final res = detJson['result'] as Map<String, dynamic>?;
        final loc = res?['geometry']?['location'] as Map<String, dynamic>?;
        if (loc == null) continue;
        final point = LatLng(
          (loc['lat'] as num).toDouble(),
          (loc['lng'] as num).toDouble(),
        );
        out.add(OsmPlaceResult(
          name: (res?['name'] ?? pred['description']).toString(),
          displayName: (res?['formatted_address'] ?? pred['description']).toString(),
          point: point,
          distanceKm: haversineKm(near, point),
        ));
      }

      // Also try Places API (New) if classic Places API returned empty
      if (out.isEmpty) {
        final v1Res = await http
            .post(
              Uri.https('places.googleapis.com', '/v1/places:autocomplete'),
              headers: {
                'Content-Type': 'application/json',
                'X-Goog-Api-Key': apiKey,
              },
              body: jsonEncode({
                'input': query,
                'includedRegionCodes': ['in'],
                'locationBias': {
                  'circle': {
                    'center': {
                      'latitude': near.latitude,
                      'longitude': near.longitude,
                    },
                    'radius': 40000.0,
                  },
                },
              }),
            )
            .timeout(const Duration(seconds: 7));
        if (v1Res.statusCode == 200) {
          final v1Json = jsonDecode(v1Res.body) as Map<String, dynamic>;
          final suggestions =
              (v1Json['suggestions'] as List<dynamic>? ?? []).take(5);
          for (final s in suggestions) {
            final pred = (s as Map<String, dynamic>)['placePrediction']
                as Map<String, dynamic>?;
            final pid = (pred?['placeId'] ?? '').toString();
            if (pid.isEmpty) continue;
            final det = await http
                .get(
                  Uri.https('places.googleapis.com', '/v1/places/$pid'),
                  headers: {
                    'X-Goog-Api-Key': apiKey,
                    'X-Goog-FieldMask':
                        'displayName,formattedAddress,location',
                  },
                )
                .timeout(const Duration(seconds: 6));
            if (det.statusCode != 200) continue;
            final d = jsonDecode(det.body) as Map<String, dynamic>;
            final loc = d['location'] as Map<String, dynamic>?;
            if (loc == null) continue;
            final pt = LatLng(
              (loc['latitude'] as num).toDouble(),
              (loc['longitude'] as num).toDouble(),
            );
            final disp =
                (d['displayName']?['text'] ?? pred?['text']?['text'] ?? query)
                    .toString();
            out.add(OsmPlaceResult(
              name: disp,
              displayName:
                  (d['formattedAddress'] ?? disp).toString(),
              point: pt,
              distanceKm: haversineKm(near, pt),
            ));
          }
        }
      }
    } catch (_) {}
    return out;
  }

  static Future<String> reverseGeocode(
    LatLng point, {
    String googlePlacesApiKey = '',
  }) async {
    if (googlePlacesApiKey.trim().isNotEmpty) {
      try {
        final gUri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
          'latlng': '${point.latitude},${point.longitude}',
          'key': googlePlacesApiKey.trim(),
        });
        final gRes = await http.get(gUri).timeout(const Duration(seconds: 6));
        if (gRes.statusCode == 200) {
          final data = jsonDecode(gRes.body) as Map<String, dynamic>;
          final results = data['results'] as List<dynamic>? ?? [];
          if (results.isNotEmpty) {
            final addr =
                (results.first['formatted_address'] ?? '').toString();
            if (addr.isNotEmpty) {
              return addr.split(',').take(3).join(', ').trim();
            }
          }
        }
      } catch (_) {}
    }
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'format': 'json',
      });
      final res =
          await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final display = (data['display_name'] ?? '').toString();
        if (display.isNotEmpty) {
          return display.split(',').take(3).join(', ').trim();
        }
      }
    } catch (_) {}
    return '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
  }

  static Future<OsmRouteResult> fetchRoadRoute(LatLng from, LatLng to) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
        '?overview=full&geometries=geojson',
      );
      final res =
          await http.get(url, headers: _headers).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final first = routes[0] as Map<String, dynamic>;
          final double meters = (first['distance'] as num).toDouble();
          final coords = (first['geometry']['coordinates'] as List<dynamic>);
          final points = coords
              .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          final km = double.parse((meters / 1000.0).toStringAsFixed(1));
          return OsmRouteResult(
            distanceKm: km < 0.5 ? 0.5 : km,
            polyline: points,
          );
        }
      }
    } catch (_) {}
    final fallbackKm = haversineKm(from, to);
    return OsmRouteResult(distanceKm: fallbackKm, polyline: [from, to]);
  }

  static double haversineKm(LatLng from, LatLng to) {
    const double r = 6371.0;
    final double dLat = (to.latitude - from.latitude) * (math.pi / 180.0);
    final double dLon = (to.longitude - from.longitude) * (math.pi / 180.0);
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(from.latitude * (math.pi / 180.0)) *
            math.cos(to.latitude * (math.pi / 180.0)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    final double dist = r * c;
    return dist < 0.1 ? 0.1 : double.parse(dist.toStringAsFixed(1));
  }
}
