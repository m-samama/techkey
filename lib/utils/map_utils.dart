// import 'package:url_launcher/url_launcher.dart';

// class MapUtils {
//   static Future<void> openDirections(double destLat, double destLng) async {
//     final url = Uri.parse(
//       'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng&travelmode=driving',
//     );

//     if (await canLaunchUrl(url)) {
//       await launchUrl(url, mode: LaunchMode.externalApplication);
//     } else {
//       throw 'Could not open Google Maps';
//     }
//   }
// }

// // ElevatedButton(
// //   onPressed: () {
// //     final geo = doc['location']; // GeoPoint firestore se
// //     MapUtils.openDirections(geo.latitude, geo.longitude);
// //   },
// //   child: Text("Get Directions"),
// // )
