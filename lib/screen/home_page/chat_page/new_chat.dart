import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat.dart';
import 'package:sport_community_finder/repositories/chat_repository.dart';
import 'package:sport_community_finder/services/chat_service.dart';

class NewChatScreen extends StatefulWidget {
  final Function? onChatCreated; // Add this callback

  const NewChatScreen({
    super.key,
    this.onChatCreated, // Add parameter
  });

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<String> _tabs = ['Contacts', 'Communities'];
  int _selectedTabIndex = 0;

  bool _selectionMode = false;
  final Set<String> _selectedContactIds = {};

  List<Map<String, dynamic>> _contacts = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load users and chats from Supabase
      final users = await SupabaseService.getUsers();
      final chats = await SupabaseService.getChats();

      // Convert to the format needed by the UI
      final List<Map<String, dynamic>> contacts = users.map((user) {
        // Find associated community from chats
        final userCommunity = chats.firstWhere(
          (chat) =>
              chat['is_group'] == true &&
              chat['chat_participants'].any((p) => p['user_id'] == user['id']),
          orElse: () => {'name': ''},
        );

        return {
          'id': user['id'],
          'name': user['name'],
          'avatar': user['avatar_url'],
          'lastSeen': user['last_seen'] != null ? 'Online' : 'Offline',
          'community': userCommunity['name'] ?? '',
          'isRecent': false, // Could be determined based on recent interactions
        };
      }).toList();

      // Get group chats
      final List<Map<String, dynamic>> groups =
          chats.where((chat) => chat['is_group'] == true).map((chat) {
        final memberCount = chat['chat_participants'].length;

        return {
          'id': chat['id'],
          'name': chat['name'],
          'avatar': chat['avatar_url'],
          'lastSeen': 'Group • $memberCount members',
          'isGroup': true,
          'community': chat['name'],
          'isRecent': false,
        };
      }).toList();

      setState(() {
        _contacts = [...contacts, ...groups];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading contacts: $e';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredContacts {
    List<Map<String, dynamic>> result = _contacts;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((contact) => contact['name']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()))
          .toList();
    }

    // Apply tab filter
    if (_selectedTabIndex == 1) {
      // Communities (groups only)
      result = result.where((contact) => contact['isGroup'] ?? false).toList();
    } else if (_selectedTabIndex == 0) {
      // Individual contacts
      result =
          result.where((contact) => !(contact['isGroup'] ?? false)).toList();
    }

    return result;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleContactSelection(String contactId) {
    setState(() {
      if (_selectedContactIds.contains(contactId)) {
        _selectedContactIds.remove(contactId);
        if (_selectedContactIds.isEmpty) {
          _selectionMode = false;
        }
      } else {
        _selectedContactIds.add(contactId);
      }
    });
  }

  void _enterSelectionMode(String initialContactId) {
    setState(() {
      _selectionMode = true;
      _selectedContactIds.add(initialContactId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedContactIds.clear();
    });
  }

  Future<void> _createGroupWithSelectedContacts() async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // Get all selected contacts
      final selectedContacts = _contacts
          .where((contact) => _selectedContactIds.contains(contact['id']))
          .toList();

      // Create a group name from selected users (or could prompt for name)
      final String groupName = selectedContacts.length > 1
          ? '${selectedContacts[0]['name']} and ${selectedContacts.length - 1} others'
          : 'New Group';

      // Get avatar for group (placeholder or first user's avatar)
      final String groupAvatar = selectedContacts[0]['avatar'];

      // Get IDs of selected users
      final List<String> memberIds =
          selectedContacts.map<String>((c) => c['id'].toString()).toList();

      // Create the group in Supabase
      await ChatRepository.createGroupChat(groupName, groupAvatar, memberIds);

      // Close loading dialog and screen
      Navigator.pop(context); // Close loading
      Navigator.pop(context); // Close new chat screen

      // Show feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Created group with ${selectedContacts.length} contacts'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      // Close loading dialog
      Navigator.pop(context);

      // Show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create group: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = Colors.blue.shade700; // Telegram-like color

    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: Text(
          _selectionMode
              ? '${_selectedContactIds.length} selected'
              : 'New Message',
          style: const TextStyle(color: Colors.white),
        ),
        elevation: 0,
        actions: [
          if (_selectionMode)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: _exitSelectionMode,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(_errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadContacts,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Search box
                    if (!_selectionMode)
                      Container(
                        color: primaryColor,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search...',
                            hintStyle: TextStyle(
                                color:
                                    const Color.fromRGBO(255, 255, 255, 0.7)),
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.white70),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: const Color.fromRGBO(
                                33, 150, 243, 0.2), // Light blue with opacity
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: const TextStyle(color: Colors.white),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),
                      ),

                    // Tabs - only show when not in selection mode
                    if (!_selectionMode)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: const Color.fromRGBO(
                                  158, 158, 158, 0.2), // Grey with opacity
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: List.generate(_tabs.length, (index) {
                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedTabIndex = index;
                                  });
                                },
                                child: Container(
                                  alignment: Alignment.center,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: index == _selectedTabIndex
                                            ? primaryColor
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    _tabs[index],
                                    style: TextStyle(
                                      color: index == _selectedTabIndex
                                          ? primaryColor
                                          : Colors.grey.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                    // Contact list
                    Expanded(
                      child: _filteredContacts.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              itemCount: _filteredContacts.length,
                              itemBuilder: (context, index) {
                                final contact = _filteredContacts[index];
                                final bool isSelected =
                                    _selectedContactIds.contains(contact['id']);

                                // Skip groups when in selection mode
                                if (_selectionMode &&
                                    (contact['isGroup'] ?? false)) {
                                  return const SizedBox.shrink();
                                }

                                return ListTile(
                                  leading: Stack(
                                    children: [
                                      CircleAvatar(
                                        backgroundImage:
                                            NetworkImage(contact['avatar']),
                                        radius: 25,
                                      ),
                                      if (_selectionMode)
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? primaryColor
                                                  : Colors.grey.shade300,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: Colors.white,
                                                  width: 2),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(2.0),
                                              child: isSelected
                                                  ? const Icon(Icons.check,
                                                      size: 12,
                                                      color: Colors.white)
                                                  : const SizedBox(
                                                      width: 12, height: 12),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  title: Text(
                                    contact['name'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 16,
                                    ),
                                  ),
                                  subtitle: Text(
                                    contact['isGroup'] == true
                                        ? contact['lastSeen']
                                        : contact['community'] ?? '',
                                    style:
                                        TextStyle(color: Colors.grey.shade600),
                                  ),
                                  onTap: () {
                                    if (_selectionMode) {
                                      // In selection mode, toggle selection
                                      if (!(contact['isGroup'] ?? false)) {
                                        _toggleContactSelection(contact['id']);
                                      }
                                    } else {
                                      // Normal mode, start chat
                                      _startNewChat(contact);
                                    }
                                  },
                                  onLongPress: () {
                                    // Long press to enter selection mode (only for individual contacts)
                                    if (!_selectionMode &&
                                        !(contact['isGroup'] ?? false)) {
                                      _enterSelectionMode(contact['id']);
                                    }
                                  },
                                );
                              },
                            ),
                    ),

                    // Bottom bar for selection mode
                    if (_selectionMode)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: const Color.fromRGBO(
                                  158, 158, 158, 0.3), // Grey with opacity
                              blurRadius: 4,
                              offset: const Offset(0, -2),
                            ),
                          ],
                        ),
                        child: SafeArea(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_selectedContactIds.length} contacts selected',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: _selectedContactIds.isNotEmpty
                                    ? _createGroupWithSelectedContacts
                                    : null,
                                icon: const Icon(Icons.check),
                                label: const Text('Create Group'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
      floatingActionButton: _selectionMode
          ? null
          : FloatingActionButton(
              backgroundColor: primaryColor,
              child: const Icon(Icons.group_add, color: Colors.white),
              onPressed: () {
                setState(() {
                  _selectionMode = true;
                });
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 12),
          Text(
            'No results found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startNewChat(Map<String, dynamic> contact) async {
    try {
      // If this is a group chat, just open it
      if (contact['isGroup'] == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(chat: {
              'id': contact['id'],
              'name': contact['name'],
              'avatar': contact['avatar'],
              'isGroup': true,
            }),
          ),
        );
        if (widget.onChatCreated != null) {
          widget.onChatCreated!();
        }
        return;
      }

      // For direct chats, use the centralized method
      await ChatScreen.openChatWithUser(context, contact['id'],
          userName: contact['name'], userAvatar: contact['avatar']);

      // Notify parent if needed
      if (widget.onChatCreated != null) {
        widget.onChatCreated!();
      }

      // Close the selection screen
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting chat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
