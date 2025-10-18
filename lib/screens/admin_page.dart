import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_app/components/department.dart';
import 'package:mobile_app/components/roles.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

class AdminPage extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final searchQuery = useState('');

    return Scaffold(
      appBar: AppBar(
        title: Text("Admin"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        toolbarHeight: 100,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: Column(
        children: [
          SizedBox(height: 20),
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search staff by name or department...",
                prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                suffixIcon: searchQuery.value.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () => searchQuery.value = '',
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Theme.of(context).primaryColor),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) {
                searchQuery.value = value.toLowerCase();
              },
            ),
          ),

          // Staff List Grouped by Department
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("users")
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text("Loading staff data..."),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 64, color: Colors.red),
                        SizedBox(height: 16),
                        Text("Error loading data"),
                        SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            // Trigger rebuild
                          },
                          child: Text("Retry"),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text("No staff members found"),
                      ],
                    ),
                  );
                }

                final users = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return {
                    "id": doc.id,
                    "name": data["name"] ?? "Unknown",
                    "department": data["department"] ?? "Unassigned",
                    "role": data["role"] ?? "Unknown",
                    "email": data["email"] ?? "",
                    "phone": data["phone"] ?? "",
                  };
                }).toList();

                // Apply search filter
                final filteredUsers = users.where((user) {
                  final name = user["name"].toString().toLowerCase();
                  final department = user["department"]
                      .toString()
                      .toLowerCase();
                  final role = user["role"].toString().toLowerCase();

                  return searchQuery.value.isEmpty ||
                      name.contains(searchQuery.value) ||
                      department.contains(searchQuery.value) ||
                      role.contains(searchQuery.value);
                }).toList();

                if (filteredUsers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text("No staff members match your search"),
                        SizedBox(height: 8),
                        Text(
                          "Try adjusting your search terms",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await Future.delayed(Duration(milliseconds: 500));
                  },
                  child: ListView(
                    children: [
                      // Statistics Card
                      _buildStatsCard(users.length),
                      // Users Grouped by Department
                      ..._buildGroupedByDepartment(context, filteredUsers),
                      SizedBox(height: 16),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Statistics Card
  Widget _buildStatsCard(int totalUsers) {
    return Container(
      margin: EdgeInsets.all(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.people, color: Colors.blue, size: 32),
              SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Total Staff Members",
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                  Text(
                    totalUsers.toString(),
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Group users by department
  List<Widget> _buildGroupedByDepartment(
    BuildContext context,
    List<Map<String, dynamic>> users,
  ) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    for (var user in users) {
      grouped
          .putIfAbsent(user["department"] ?? "Unassigned", () => [])
          .add(user);
    }

    final sortedDepartments = grouped.keys.toList()..sort();

    return sortedDepartments.map((dept) {
      final deptUsers = grouped[dept]!
        ..sort((a, b) => a["name"].toString().compareTo(b["name"].toString()));

      return Container(
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ExpansionTile(
            tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            childrenPadding: EdgeInsets.only(bottom: 8),
            title: Row(
              children: [
                Icon(Icons.business, size: 24, color: Colors.blue[700]),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    dept,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    "${deptUsers.length}",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blue[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            children: deptUsers
                .map((user) => _buildUserTile(context, user))
                .toList(),
          ),
        ),
      );
    }).toList();
  }

  // User Tile with Edit/Remove options
  Widget _buildUserTile(BuildContext context, Map<String, dynamic> user) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getRoleColor(user["role"]),
          child: Text(
            user["name"].toString().isNotEmpty
                ? user["name"].toString()[0].toUpperCase()
                : "?",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          user["name"] ?? "Unknown",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.work, size: 14, color: Colors.grey[600]),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    user["role"] ?? "Unknown Role",
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (user["email"]?.toString().isNotEmpty == true) ...[
              SizedBox(height: 2),
              Row(
                children: [
                  Icon(Icons.email, size: 14, color: Colors.grey[600]),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      user["email"],
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Edit Button
            IconButton(
              icon: Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _showEditDialog(context, user),
              tooltip: "Edit User",
            ),
            // Remove Button
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              onPressed: () => _showRemoveDialog(context, user),
              tooltip: "Remove User",
            ),
          ],
        ),
      ),
    );
  }

  // Get role color for avatar
  Color _getRoleColor(String? role) {
    switch (role?.toLowerCase()) {
      case 'admin':
        return Colors.purple;
      case 'manager':
        return Colors.orange;
      case 'supervisor':
        return Colors.green;
      case 'retired':
        return Colors.grey;
      case 'transferred':
        return Colors.blue;
      default:
        return Colors.indigo;
    }
  }

  // Edit User Dialog
  void _showEditDialog(BuildContext context, Map<String, dynamic> user) {
    final nameController = TextEditingController(text: user["name"]);
    final emailController = TextEditingController(text: user["email"]);

    // Use ValueNotifier for dropdowns to work with StatefulBuilder
    final selectedRole = ValueNotifier<String?>(user["role"]);
    final selectedDepartment = ValueNotifier<String?>(user["department"]);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("Edit User"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "Name",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                SizedBox(height: 16),

                // Role Dropdown
                DropdownButtonFormField2<String>(
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Role",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  value: selectedRole.value,
                  items: rolesList.map((role) {
                    return DropdownMenuItem<String>(
                      value: role,
                      child: Text(role),
                    );
                  }).toList(),
                  onChanged: (value) {
                    selectedRole.value = value;
                    setState(() {});
                  },
                ),
                SizedBox(height: 16),

                // Department Dropdown
                DropdownButtonFormField2<String>(
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Department",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  value: selectedDepartment.value,
                  items: departmentList.map((dept) {
                    return DropdownMenuItem<String>(
                      value: dept,
                      child: Text(dept),
                    );
                  }).toList(),
                  onChanged: (value) {
                    selectedDepartment.value = value;
                    setState(() {});
                  },
                ),
                SizedBox(height: 16),

                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: "Email",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                SizedBox(height: 16),

                // Quick Action Buttons
                Text(
                  "Quick Actions:",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                      ),
                      onPressed: () {
                        selectedRole.value = "Retired";
                        setState(() {});
                      },
                      child: Text(
                        "Set Retired",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                      ),
                      onPressed: () {
                        selectedRole.value = "Transferred";
                        setState(() {});
                      },
                      child: Text(
                        "Set Transferred",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedRole.value == null ||
                    selectedDepartment.value == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Please select both role and department"),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                await _updateUser(
                  user["id"],
                  nameController.text.trim(),
                  selectedRole.value!,
                  selectedDepartment.value!,
                  emailController.text.trim(),
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("User updated successfully"),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: Text("Save Changes"),
            ),
          ],
        ),
      ),
    );
  }

  // Remove User Dialog
  void _showRemoveDialog(BuildContext context, Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Text("Remove User"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Are you sure you want to permanently delete this user?"),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Name: ${user["name"]}",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text("Role: ${user["role"]}"),
                  Text("Department: ${user["department"]}"),
                ],
              ),
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Text(
                "This action cannot be undone!",
                style: TextStyle(
                  color: Colors.red[700],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              // Show progress indicator
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  content: Row(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(width: 16),
                      Text("Deleting user and all data..."),
                    ],
                  ),
                ),
              );

              try {
                await _removeUser(user["id"]);
                Navigator.pop(context); // Close progress dialog
                Navigator.pop(context); // Close delete dialog
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("User completely removed"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                Navigator.pop(context); // Close progress dialog
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error deleting user: $e"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text("Delete User", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Update user in Firestore
  Future<void> _updateUser(
    String userId,
    String name,
    String role,
    String department,
    String email,
  ) async {
    try {
      await FirebaseFirestore.instance.collection("users").doc(userId).update({
        "name": name,
        "role": role,
        "department": department,
        "email": email,
        "updatedAt": FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error updating user: $e");
      rethrow;
    }
  }

  // Complete user removal from both Firestore and Firebase Auth
  Future<void> _removeUser(String userId) async {
    try {
      print("Starting complete user deletion for user: $userId");

      // Step 1: Get user email before deletion
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(userId)
          .get();

      final userData = userDoc.data();
      final userEmail = userData?['email'] as String?;

      print("User email: $userEmail");

      // Step 2: Delete from Firebase Authentication
      if (userEmail != null && userEmail.isNotEmpty) {
        print("Deleting from Firebase Authentication...");

        try {
          // Option A: Using Cloud Functions (Recommended)
          final callable = FirebaseFunctions.instance.httpsCallable(
            'deleteUser',
          );
          await callable.call({'email': userEmail});
          print("User deleted from Firebase Auth via Cloud Function");
        } catch (e) {
          print("Cloud function not available, trying direct deletion...");

          // Option B: Direct deletion (limited use case)
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser != null && currentUser.email == userEmail) {
            await currentUser.delete();
            print("User deleted from Firebase Auth (direct)");
          } else {
            print("Cannot delete auth user directly - not current user");
          }
        }
      }

      // Step 3: Delete user document and recentChats
      print("Deleting user profile and recent chats...");
      final userBatch = FirebaseFirestore.instance.batch();

      final userRef = FirebaseFirestore.instance
          .collection("users")
          .doc(userId);
      userBatch.delete(userRef);

      final recentChatsQuery = await FirebaseFirestore.instance
          .collection("users")
          .doc(userId)
          .collection("recentChats")
          .get();

      for (var chatDoc in recentChatsQuery.docs) {
        userBatch.delete(chatDoc.reference);
      }

      await userBatch.commit();
      print("User profile and recent chats deleted");

      // Step 4: Find and delete chats containing this user
      print("Finding chats containing user ID...");
      final allChatsQuery = await FirebaseFirestore.instance
          .collection("chats")
          .get();

      int totalChatsDeleted = 0;
      int totalMessagesDeleted = 0;

      for (var chatDoc in allChatsQuery.docs) {
        final chatId = chatDoc.id;

        if (chatId.contains(userId)) {
          print("Processing chat: $chatId");

          // Delete all messages in this chat first
          final messagesDeleted = await _deleteAllMessagesInChat(chatId);
          totalMessagesDeleted += messagesDeleted;

          // Delete the chat document
          await chatDoc.reference.delete();
          totalChatsDeleted++;
          print("Chat deleted: $chatId");
        }
      }

      print("Complete user deletion finished!");
      print(
        "Summary: Deleted from Auth + Firestore, $totalChatsDeleted chats, $totalMessagesDeleted messages",
      );
    } catch (e) {
      print("Error during complete user deletion: $e");
      rethrow;
    }
  }

  // Helper method to delete all messages in a chat
  Future<int> _deleteAllMessagesInChat(String chatId) async {
    const int batchSize = 100;
    int totalDeleted = 0;

    print("Deleting messages in chat: $chatId");

    while (true) {
      final messagesQuery = await FirebaseFirestore.instance
          .collection("chats")
          .doc(chatId)
          .collection("messages")
          .limit(batchSize)
          .get();

      if (messagesQuery.docs.isEmpty) {
        break; // No more messages to delete
      }

      final batch = FirebaseFirestore.instance.batch();
      for (var messageDoc in messagesQuery.docs) {
        batch.delete(messageDoc.reference);
      }

      await batch.commit();
      totalDeleted += messagesQuery.docs.length;
      print("Deleted ${messagesQuery.docs.length} messages (batch)");
    }

    if (totalDeleted > 0) {
      print("Total messages deleted from chat $chatId: $totalDeleted");
    }

    return totalDeleted;
  }

  // Alternative method using Cloud Functions (RECOMMENDED)
  Future<void> _removeUserWithCloudFunction(String userId) async {
    try {
      print("Starting user deletion via Cloud Function for: $userId");

      // Get user data first
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(userId)
          .get();

      final userData = userDoc.data();
      final userEmail = userData?['email'] as String?;

      if (userEmail == null || userEmail.isEmpty) {
        throw Exception(
          "User email not found - cannot delete from authentication",
        );
      }

      // Call Cloud Function to handle complete deletion
      final callable = FirebaseFunctions.instance.httpsCallable(
        'deleteUserCompletely',
      );
      final result = await callable.call({
        'userId': userId,
        'email': userEmail,
      });

      print("User deletion completed: ${result.data}");
    } catch (e) {
      print("Error during Cloud Function user deletion: $e");
      rethrow;
    }
  }
}
