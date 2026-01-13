import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../features/authentication/login.dart';
import '../features/home/add_new_key.dart';
import '../features/home/home.dart';
import '../features/home/profile.dart';
import '../features/home/scan_key.dart';
import '../features/home/search_keys.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: const BoxDecoration(color: Colors.blue),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Icon(Icons.vpn_key, size: 80, color: Colors.white),
                      Text(
                        "TechKey",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Scan, Label & Identify Keys",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => HomeScreen()),
                    );
                  },
                  leading: Icon(Icons.home),
                  title: Text(
                    "Home",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SearchKeys()),
                    );
                  },
                  leading: Icon(Icons.key),
                  title: Text(
                    "My Keys",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => AddNewKey()),
                    );
                  },
                  leading: Icon(Icons.add_circle_outline_outlined),
                  title: Text(
                    "Add New Key",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => KeyScanScreen()),
                    );
                  },
                  leading: Icon(Icons.screen_lock_landscape_outlined),
                  title: Text(
                    "Scan Key",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                const Divider(),
                const ListTile(
                  leading: Icon(Icons.add_moderator_outlined),
                  title: Text(
                    "Subscription",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Profile()),
                    );
                  },
                  leading: Icon(Icons.account_circle_outlined),
                  title: Text(
                    "Profile",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                const ListTile(
                  leading: Icon(Icons.help_outline),
                  title: Text(
                    "Help & Support",
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                const Divider(),
                ListTile(
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  },
                  leading: Icon(Icons.logout_outlined, color: Colors.red),
                  title: Text(
                    "Logout",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info_outline, color: Colors.grey),
            title: Text("TechKey v1.0.0", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
