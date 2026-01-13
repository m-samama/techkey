import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:keyapp/constants/gap.dart';
import 'package:keyapp/features/home/scan_key.dart';
import 'package:keyapp/features/home/search_keys.dart';

class KeyIdentified extends StatelessWidget {
  final Map<String, dynamic> keyData; // 🔹 Key data from Firestore

  const KeyIdentified({super.key, required this.keyData});

  @override
  Widget build(BuildContext context) {
    // 🔹 Handle GeoPoint / String for location
    String locationText = "No Location";
    if (keyData["location"] != null) {
      if (keyData["location"] is GeoPoint) {
        GeoPoint geo = keyData["location"];
        locationText = "Lat: ${geo.latitude}, Lng: ${geo.longitude}";
      } else {
        locationText = keyData["location"].toString();
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
  elevation: 0,
  backgroundColor: Colors.blue,
  leading: IconButton(
    icon: const Icon(Icons.arrow_back_ios_new_sharp, color: Colors.white, size: 20),
    onPressed: () {
      Navigator.pop(context);
    },
  ),
  actions: [
    IconButton(
      icon: const Icon(Icons.search, color: Colors.white),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => SearchKeys()),
        );
      },
    ),
  ],
),
      // appBar: AppBar(
      //   elevation: 0,
      //   backgroundColor: Colors.blue,
      //   // iconTheme: IconThemeData(color: Colors.white),
      //   Icon(Icons.arrow_back_ios_new_sharp, color: Colors.white),
      //   // title: Text("TECH Key", style: TextStyle(color: Colors.white)),
      //   actions: [
      //     const Padding(
      //       padding: EdgeInsets.only(right: 16),
      //       child: Row(
      //         children: [
      //           Icon(Icons.search, color: Colors.white),

      //           SizedBox(width: 8),
      //         ],
      //       ),
      //     ),
      //   ],
      // ),

      body: Column(
        children: [
          // 🔹 Top Blue Buttons
          // Container(
          //   color: Colors.blue,
          //   padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          //   child: Row(
          //     mainAxisAlignment: MainAxisAlignment.center,
          //     children: [
          //       GestureDetector(
          //         onTap: () {
          //           Navigator.push(
          //             context,
          //             MaterialPageRoute(builder: (context) => KeyScanScreen()),
          //           );
          //         },
          //         child: _topButton(Icons.qr_code_scanner, "SCAN +\nLABEL KEY"),
          //       ),
          //       gapW8,
          //       _topButton(Icons.help_outline, "WHAT DOES\nTHIS KEY GO TO?"),
          //       gapW8,
          //       GestureDetector(
          //         onTap: () {
          //           Navigator.push(
          //             context,
          //             MaterialPageRoute(
          //               builder: (context) => FindLocksmithScreen(),
          //             ),
          //           );
          //         },
          //         child: _topButton(Icons.send, "SEND TO\nLOCKSMITH"),
          //       ),
          //     ],
          //   ),
          // ),
          const SizedBox(height: 12),

          // 🔹 Banner
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.cyan,
              borderRadius: BorderRadius.circular(30),
            ),
            alignment: Alignment.center,
            child: const Text(
              "TECH-KEY IDENTIFIED!",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // 🔹 Key Image
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                image:
                    keyData["imageUrl"] != null
                        ? DecorationImage(
                          image: NetworkImage(keyData["imageUrl"]),
                          fit: BoxFit.cover,
                        )
                        : null,
              ),
              child:
                  keyData["imageUrl"] == null
                      ? const Icon(Icons.vpn_key, size: 80, color: Colors.grey)
                      : null,
            ),
          ),

          const SizedBox(height: 15),

          // 🔹 Key Name, Category, Location & Date
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            keyData["name"] ?? "Key Name",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            keyData["category"] ?? "Category",
                            style: const TextStyle(color: Colors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            locationText,
                            style: const TextStyle(color: Colors.cyan),
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    Spacer(),
                    // const SizedBox(width: 10),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          keyData["createdAt"] != null
                              ? "Scanned ${DateFormat('dd MMM yyyy').format((keyData["createdAt"] as Timestamp).toDate())}\n${DateFormat('hh:mm a').format((keyData["createdAt"] as Timestamp).toDate())}"
                              : "Scanned\n00/00/00",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 🔹 About Item (Notes)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text(
                      "About Item",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    gapW8,
                    Expanded(child: Divider(thickness: 4, color: Colors.blue)),
                  ],
                ),
                gapH12,
                Text(keyData["notes"] ?? "No details provided"),
              ],
            ),
          ),
        ],
      ),

      // 🔹 Bottom Buttons
      bottomNavigationBar: Container(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context); // Back action
                  },
                  child: const Text(
                    "BACK",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => KeyScanScreen()),
                    );
                  },
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                  label: const Text(
                    "KEY SCAN",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget _topButton(IconData icon, String title) {
  //   return Container(
  //     decoration: const BoxDecoration(
  //       borderRadius: BorderRadius.all(Radius.circular(8)),
  //       color: Color.fromARGB(255, 33, 132, 212),
  //     ),
  //     child: Padding(
  //       padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
  //       child: Column(
  //         children: [
  //           Icon(icon, color: Colors.white),
  //           const SizedBox(height: 6),
  //           Text(
  //             title,
  //             textAlign: TextAlign.center,
  //             style: const TextStyle(fontSize: 11, color: Colors.white),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

}

// import 'package:flutter/material.dart';
// import 'package:keyapp/constants/app_colors.dart';
// import 'package:keyapp/constants/gap.dart';

// class KeyIdentified extends StatelessWidget {
//   const KeyIdentified({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         elevation: 0,
//         backgroundColor: Colors.blue,
//         leading: Padding(
//           padding: const EdgeInsets.all(8.0),
//           child: Container(
//             width: 38,
//             height: 38,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(19),
//             ),
//             child: const Icon(
//               Icons.person,
//               color: AppColors.secondaryTextColor,
//               size: 30,
//             ),
//           ),
//         ),

//         actions: const [
//           Padding(
//             padding: EdgeInsets.only(right: 16),
//             child: Row(
//               children: [
//                 Icon(Icons.search, color: Colors.white),
//                 gapW8,
//                 Icon(Icons.menu, color: Colors.white),
//               ],
//             ),
//           ),
//         ],
//       ),

//       body: Column(
//         children: [
//           Container(
//             color: Colors.blue,
//             padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 _topButton(Icons.qr_code_scanner, "SCAN +\nLABEL KEY"),
//                 gapW8,
//                 _topButton(Icons.help_outline, "WHAT DOES\nTHIS KEY GO TO?"),
//                 gapW8,
//                 _topButton(Icons.send, "SEND TO\nLOCKSMITH"),
//               ],
//             ),
//           ),

//           const SizedBox(height: 12),

//           Container(
//             margin: const EdgeInsets.symmetric(horizontal: 16),
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             decoration: BoxDecoration(
//               color: Colors.cyan,
//               borderRadius: BorderRadius.circular(30),
//             ),
//             alignment: Alignment.center,
//             child: const Text(
//               "TECH-KEY IDENTIFIED!",
//               style: TextStyle(
//                 fontWeight: FontWeight.bold,
//                 color: Colors.white,
//               ),
//             ),
//           ),

//           const SizedBox(height: 10),

//           // Key Image
//           Padding(
//             padding: const EdgeInsets.all(12.0),
//             child: Container(
//               height: 150,
//               width: double.infinity,
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade200,
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Icon(Icons.vpn_key, size: 80, color: Colors.grey),
//             ),
//           ),

//           const SizedBox(height: 15),

//           // Key Name & Date
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   children: [
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const Text(
//                           "Key Name",
//                           style: TextStyle(
//                             fontWeight: FontWeight.bold,
//                             fontSize: 16,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         const Text(
//                           "Category",
//                           style: TextStyle(color: Colors.grey),
//                         ),
//                         const Text(
//                           "Location/Room Name",
//                           style: TextStyle(color: Colors.cyan),
//                         ),
//                       ],
//                     ),
//                     Spacer(),
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 12,
//                         vertical: 6,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.blue,
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: const Text(
//                         "Scanned 02/07/25",
//                         style: TextStyle(color: Colors.white, fontSize: 12),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 16),

//           // About Item
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: const [
//                 Row(
//                   children: [
//                     Text(
//                       "About Item",
//                       style: TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     gapW8,

//                     Expanded(child: Divider(thickness: 4, color: Colors.blue)),
//                   ],
//                 ),
//                 gapH12,
//                 Text("Mock key for testing"),
//               ],
//             ),
//           ),

//           // Bottom Buttons
//         ],
//       ),
//       bottomNavigationBar: Container(
//         color: Colors.white,
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//           child: Row(
//             children: [
//               Expanded(
//                 child: OutlinedButton(
//                   style: OutlinedButton.styleFrom(
//                     side: const BorderSide(color: Colors.white),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                   ),
//                   onPressed: () {},
//                   child: const Text(
//                     "BACK",
//                     style: TextStyle(color: Colors.grey),
//                   ),
//                 ),
//               ),

//               const SizedBox(width: 16),
//               Expanded(
//                 child: ElevatedButton.icon(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.green,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                   ),
//                   onPressed: () {},
//                   icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
//                   label: const Text(
//                     "KEY SCAN",
//                     style: TextStyle(color: Colors.white),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _topButton(IconData icon, String title) {
//     return Container(
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.all(Radius.circular(8)),
//         color: const Color.fromARGB(255, 33, 132, 212),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
//         child: Column(
//           children: [
//             Icon(icon, color: Colors.white),
//             const SizedBox(height: 6),
//             Text(
//               title,
//               textAlign: TextAlign.center,
//               style: const TextStyle(fontSize: 11, color: Colors.white),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
