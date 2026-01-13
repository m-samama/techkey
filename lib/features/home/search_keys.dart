import 'package:flutter/material.dart';
import 'package:keyapp/common_widgets/custom_textformfield.dart';
import 'package:keyapp/constants/gap.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

class SearchKeys extends StatefulWidget {
  const SearchKeys({super.key});

  @override
  State<SearchKeys> createState() => _SearchKeysState();
}

class _SearchKeysState extends State<SearchKeys> {
  TextEditingController searchController = TextEditingController();
  String searchQuery = "";

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_sharp,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text('My Keys', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          gapH20,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CustomTextFormField(
              controller: searchController,
              hintText: "Search Keys...",
              prefixIcon: const Icon(Icons.search, color: Colors.blue),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase().trim();
                });
              },
            ),
          ),
          gapH16,
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection(
                        'users',
                      ) 
                      .doc(user.uid)
                      .collection('keys')
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No keys found."));
                }

                final allKeys = snapshot.data!.docs;

                //  Filter logic
                final filteredKeys =
                    searchQuery.isEmpty
                        ? allKeys 
                        : allKeys.where((doc) {
                          final name =
                              (doc['name'] ?? '').toString().toLowerCase();
                          final category =
                              (doc['category'] ?? '').toString().toLowerCase();
                          return name.contains(searchQuery) ||
                              category.contains(searchQuery);
                        }).toList();

                if (filteredKeys.isEmpty) {
                  return const Center(
                    child: Text(
                      "No matching keys found.",
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filteredKeys.length,
                  itemBuilder: (context, index) {
                    final keyDoc = filteredKeys[index];
                    final name = keyDoc['name'] ?? "Unnamed Key";
                    final category = keyDoc['category'] ?? "Uncategorized";
                    final notes = keyDoc['notes'] ?? "";

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.vpn_key,
                          color: Colors.blueAccent,
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text("$category\n$notes"),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
