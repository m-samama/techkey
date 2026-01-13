import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keyapp/features/home/key_identified.dart';
import 'package:keyapp/features/home/key_location.dart';
import 'package:keyapp/features/home/profile.dart';
import 'package:keyapp/features/home/scan_key.dart';
import 'package:shimmer/shimmer.dart';

import '../../common_widgets/custom_drawer.dart';
import 'add_new_key.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'search_keys.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  BannerAd? _bannerAdBottom;
  BannerAd? _bannerAdCard;

  bool _isBannerAdBottomLoaded = false;
  bool _isBannerAdCardLoaded = false;

  // ----------------- LOAD BANNER -------------------
  void _loadCardBanner() {
    _bannerAdCard = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          setState(() {
            _isBannerAdCardLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    )..load();
  }

  void _loadBottomBanner() {
    _bannerAdBottom = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          setState(() {
            _isBannerAdBottomLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void initState() {
    super.initState();
    _loadBanners(); // Sirf ek baar load karo
  }

  void _loadBanners() {
    if (_bannerAdBottom == null) {
      _loadBottomBanner();
    }
    if (_bannerAdCard == null) {
      _loadCardBanner();
    }
  }

  @override
  void dispose() {
    _bannerAdBottom?.dispose();
    _bannerAdCard?.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 500));
    return;
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      drawer: const AppDrawer(),

      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.blue,
        // title: const Text("Tech Key", style: TextStyle(color: Colors.white)),
        leadingWidth: 50,

        leading: Padding(
          padding: const EdgeInsets.all(10.0),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => Profile()),
              );
            },
            child: Container(
              width: 10,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(19),
              ),
              child: const Center(
                child: Icon(Icons.person, color: Colors.black54, size: 20),
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(),
            child: IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SearchKeys()),
                );
              },
            ),
          ),
          Builder(
            builder: (context) {
              return IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              );
            },
          ),
        ],
      ),

      // ---------- BODY WITHOUT BANNER (FIXED) ----------
      body: Column(
        children: [
          Expanded(
            child: Column(
              children: [
                // Top Buttons
                Container(
                  color: Colors.blue,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => KeyScanScreen(),
                            ),
                          );
                        },
                        child: _topButton2(Icons.qr_code_scanner, "SCAN \nKEY"),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => FindLocksmithScreen(),
                            ),
                          );
                        },
                        child: _topButton(Icons.send, "SEND TO\nLOCKSMITH"),
                      ),
                    ],
                  ),
                ),

                // StreamBuilder (Keys List)
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream:
                        FirebaseFirestore.instance
                            .collection("users")
                            .doc(uid)
                            .collection("keys")
                            .orderBy("createdAt", descending: true)
                            .snapshots()
                            .asBroadcastStream(),
                    builder: (context, snapshot) {
                      // پہلی بار loading کے لیے
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const _KeysShimmer();
                      }

                      // Error handling
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }

                      // No data
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return _emptyState();
                      }

                      // Data available - connection might still be active
                      final keys = snapshot.data!.docs;

                      return RefreshIndicator(
                        onRefresh: _onRefresh,
                        color: Colors.blue,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // RECENTLY SCANNED LABEL
                              Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Text(
                                  "RECENTLY SCANNED KEYS",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),

                              // RECENTLY SCANNED HORIZONTAL LIST
                              SizedBox(
                                height: 140,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  itemCount:
                                      (keys.length > 5 ? 5 : keys.length) + 1,
                                  itemBuilder: (context, index) {
                                    if (index == 2) {
                                      return _recentAdCard();
                                    }

                                    int dataIndex =
                                        index > 2 ? index - 1 : index;
                                    final keyData =
                                        keys[dataIndex].data()
                                            as Map<String, dynamic>;

                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (context) => KeyIdentified(
                                                  keyData: keyData,
                                                ),
                                          ),
                                        );
                                      },
                                      child: _recentKeyCard(keyData),
                                    );
                                  },
                                ),
                              ),

                              const SizedBox(height: 12),

                              // VERTICAL LIST
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: keys.length,
                                itemBuilder: (context, index) {
                                  final keyData =
                                      keys[index].data()
                                          as Map<String, dynamic>;
                                  return _verticalKeyCard(keyData);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  //  StreamBuilder<QuerySnapshot>(
                  //   stream:
                  //       FirebaseFirestore.instance
                  //           .collection("users")
                  //           .doc(uid)
                  //           .collection("keys")
                  //           .orderBy("createdAt", descending: true)
                  //           .snapshots(),

                  //   builder: (context, snapshot) {
                  //     if (snapshot.connectionState == ConnectionState.waiting) {
                  //       return const _KeysShimmer();
                  //     }

                  //     if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  //       return _emptyState();
                  //     }

                  //     final keys = snapshot.data!.docs;

                  //     return RefreshIndicator(
                  //       onRefresh: _onRefresh,
                  //       color: Colors.blue,
                  //       child: SingleChildScrollView(
                  //         physics: const AlwaysScrollableScrollPhysics(),
                  //         child: Column(
                  //           crossAxisAlignment: CrossAxisAlignment.start,
                  //           children: [
                  //             // Recently scanned label
                  //             Padding(
                  //               padding: const EdgeInsets.all(12.0),
                  //               child: Text(
                  //                 "RECENTLY SCANNED KEYS",
                  //                 style: TextStyle(
                  //                   fontWeight: FontWeight.bold,
                  //                   color: Colors.grey.shade700,
                  //                 ),
                  //               ),
                  //             ),

                  //             // Recently scanned horizontal
                  //             SizedBox(
                  //               height: 140,
                  //               child: ListView.builder(
                  //                 scrollDirection: Axis.horizontal,
                  //                 padding: const EdgeInsets.symmetric(
                  //                   horizontal: 12,
                  //                 ),
                  //                 itemCount:
                  //                     (keys.length > 5 ? 5 : keys.length) +
                  //                     1, // Add 1 for ad
                  //                 itemBuilder: (context, index) {
                  //                   // ----- AD AT INDEX 2 -----
                  //                   if (index == 2) {
                  //                     return _recentAdCard();
                  //                   }

                  //                   // Adjust index after ad is placed
                  //                   int dataIndex =
                  //                       index > 2 ? index - 1 : index;

                  //                   final keyData =
                  //                       keys[dataIndex].data()
                  //                           as Map<String, dynamic>;

                  //                   return GestureDetector(
                  //                     onTap: () {
                  //                       Navigator.push(
                  //                         context,
                  //                         MaterialPageRoute(
                  //                           builder:
                  //                               (context) => KeyIdentified(
                  //                                 keyData: keyData,
                  //                               ),
                  //                         ),
                  //                       );
                  //                     },
                  //                     child: _recentKeyCard(keyData),
                  //                   );
                  //                 },
                  //               ),
                  //             ),

                  //             // SizedBox(
                  //             //   height: 140,
                  //             //   child: ListView.builder(
                  //             //     scrollDirection: Axis.horizontal,
                  //             //     padding: const EdgeInsets.symmetric(horizontal: 12),
                  //             //     itemCount: keys.length > 5 ? 5 : keys.length,
                  //             //     itemBuilder: (context, index) {
                  //             //       final keyData =
                  //             //           keys[index].data() as Map<String, dynamic>;

                  //             //       return GestureDetector(
                  //             //         onTap: () {
                  //             //           Navigator.push(context,
                  //             //             MaterialPageRoute(
                  //             //               builder: (context) =>
                  //             //                   KeyIdentified(keyData: keyData),
                  //             //             ),
                  //             //           );
                  //             //         },
                  //             //         child: _recentKeyCard(keyData),
                  //             //       );
                  //             //     },
                  //             //   ),
                  //             // ),
                  //             const SizedBox(height: 12),

                  //             // Vertical List
                  //             ListView.builder(
                  //               shrinkWrap: true,
                  //               physics: const NeverScrollableScrollPhysics(),
                  //               itemCount: keys.length,
                  //               itemBuilder: (context, index) {
                  //                 final keyData =
                  //                     keys[index].data()
                  //                         as Map<String, dynamic>;

                  //                 return _verticalKeyCard(keyData);
                  //               },
                  //             ),
                  //           ],
                  //         ),
                  //       ),
                  //     );
                  //   },
                  // ),
                ),
              ],
            ),
          ),
        ],
      ),

      // -------------- FIXED: ONLY ONE BANNER HERE -----------------
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isBannerAdBottomLoaded)
            SizedBox(
              height: _bannerAdBottom!.size.height.toDouble(),
              width: _bannerAdBottom!.size.width.toDouble(),
              child: AdWidget(ad: _bannerAdBottom!),
            ),

          BottomAppBar(
            color: Colors.blue,
            elevation: 5,
            child: Container(
              height: 65,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // ADD KEY
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => AddNewKey()),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_scanner,
                                size: 15,
                                color: Colors.white,
                              ),
                              SizedBox(width: 5),
                              Text(
                                "ADD KEY",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 2),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // COLLECTION
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Collection tapped")),
                        );
                      },
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.vpn_key, color: Colors.white, size: 22),
                          SizedBox(height: 3),
                          Text(
                            "COLLECTION",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // LOCKSMITH
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FindLocksmithScreen(),
                          ),
                        );
                      },
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock, color: Colors.white, size: 22),
                          SizedBox(height: 3),
                          Text(
                            "LOCKSMITHS",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------- WIDGETS ------------------------
  Widget _topButton2(IconData icon, String title) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: const Color.fromARGB(255, 33, 132, 212),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 32),
      child: Column(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _topButton(IconData icon, String title) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: const Color.fromARGB(255, 33, 132, 212),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      child: Column(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: Colors.blue,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Column(
            children: [
              Icon(
                Icons.vpn_key_outlined,
                size: 80,
                color: Colors.blue.shade700,
              ),
              const SizedBox(height: 18),
              const Text(
                "No keys found",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Scan your first key to get started",
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => KeyScanScreen()),
                  );
                },
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                label: const Text(
                  "Scan Key",
                  style: TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 120),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentAdCard() {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      width: 100,
      height: 140,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 90,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child:
                _isBannerAdCardLoaded
                    ? ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                        topRight: Radius.circular(10),
                      ),
                      child: AdWidget(ad: _bannerAdCard!),
                    )
                    : const Center(child: CircularProgressIndicator()),
          ),
          const SizedBox(height: 6),
          const Text(
            "Sponsored",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentKeyCard(Map<String, dynamic> keyData) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      width: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 90,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child:
                keyData["imageUrl"] != null
                    ? ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                        topRight: Radius.circular(10),
                      ),
                      child: Image.network(
                        keyData["imageUrl"],
                        fit: BoxFit.cover,
                      ),
                    )
                    : const Icon(
                      Icons.vpn_key,
                      size: 40,
                      color: Colors.black54,
                    ),
          ),
          Padding(
            padding: const EdgeInsets.all(6.0),
            child: Text(
              keyData["name"] ?? "Key Name",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalKeyCard(Map<String, dynamic> keyData) {
    final locationData = keyData["location"];
    String locationText = "";

    if (locationData is GeoPoint) {
      locationText =
          "Lat: ${locationData.latitude}, Lng: ${locationData.longitude}";
    } else if (locationData is String) {
      locationText = locationData;
    } else {
      locationText = "Location not set";
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => KeyIdentified(keyData: keyData),
                ),
              );
            },
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF5F5F5),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      color: Colors.white,
                    ),
                    child:
                        keyData["imageUrl"] != null
                            ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                keyData["imageUrl"],
                                height: 90,
                              ),
                            )
                            : const Icon(Icons.vpn_key, size: 40),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        keyData["name"] ?? "Key Name",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        keyData["category"] ?? "Category",
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        locationText,
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          keyData["createdAt"] != null
                              ? "Scanned ${DateFormat('dd MMM yyyy, hh:mm a').format((keyData["createdAt"] as Timestamp).toDate())}"
                              : "Scanned 00/00/00",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Notes
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            padding: const EdgeInsets.all(12),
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
                    SizedBox(width: 8),
                    Expanded(child: Divider(thickness: 4, color: Colors.blue)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  keyData["notes"] ?? "No details provided",
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeysShimmer extends StatelessWidget {
  const _KeysShimmer();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label shimmer
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 200,
                height: 20,
                color: Colors.grey.shade300,
              ),
            ),
          ),

          // Horizontal shimmer
          SizedBox(
            height: 140,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemBuilder: (_, __) {
                return Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 20),

          // Vertical shimmer
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            itemBuilder: (_, __) {
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
