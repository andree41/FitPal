import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/explore_page/user_profile.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/widgets/member_list.dart';
import 'package:sport_community_finder/repositories/chat_repository.dart';
import 'package:sport_community_finder/services/chat_service.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat.dart';
import 'package:sport_community_finder/services/notification_settings_service.dart'; // Add this import

class ChatMoreActionsScreen extends StatefulWidget {
  final Map<String, dynamic> chat;
  final Function(String chatId)? onDeleteChat;

  const ChatMoreActionsScreen({
    super.key,
    required this.chat,
    this.onDeleteChat,
  });

  @override
  State<ChatMoreActionsScreen> createState() => _ChatMoreActionsScreenState();
}

class _ChatMoreActionsScreenState extends State<ChatMoreActionsScreen> {
  bool _isLoadingMembers = false;
  bool _isLoadingMedia = false;
  bool _isProcessing = false;
  bool _isMuted = false;
  bool _isLoadingMuteStatus = true;
  List<Map<String, dynamic>> _chatMedia = [];

  @override
  void initState() {
    super.initState();
    _loadChatDetails();
    _loadChatMedia();
    _loadNotificationSettings();
  }

  Future<void> _loadChatDetails() async {
    if (widget.chat['isGroup'] == true &&
        (widget.chat['members'] == null ||
            (widget.chat['members'] is List &&
                (widget.chat['members'] as List).isEmpty))) {
      setState(() {
        _isLoadingMembers = true;
      });

      try {
        final chatDetails =
            await ChatRepository.getChatDetails(widget.chat['id']);
        setState(() {
          widget.chat['members'] = chatDetails['members'];
          _isLoadingMembers = false;
        });
      } catch (e) {
        print('Error loading chat members: $e');
        setState(() {
          _isLoadingMembers = false;
        });
      }
    }
  }

  Future<void> _loadChatMedia() async {
    setState(() {
      _isLoadingMedia = true;
    });

    try {
      final media = await ChatRepository.getChatMedia(widget.chat['id']);
      setState(() {
        _chatMedia = media;
        _isLoadingMedia = false;
      });
    } catch (e) {
      print('Error loading chat media: $e');
      setState(() {
        _isLoadingMedia = false;
      });
    }
  }

  Future<void> _loadNotificationSettings() async {
    setState(() {
      _isLoadingMuteStatus = true;
    });

    try {
      // Replace SupabaseService with NotificationSettingsService
      final isMuted =
          await NotificationSettingsService.isChatMuted(widget.chat['id']);
      if (mounted) {
        setState(() {
          _isMuted = isMuted;
          _isLoadingMuteStatus = false;
        });
      }
    } catch (e) {
      print('Error loading mute status: $e');
      if (mounted) {
        setState(() {
          _isLoadingMuteStatus = false;
        });
      }
    }
  }

  Future<void> _toggleMuteStatus() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Replace SupabaseService with NotificationSettingsService
      final success = await NotificationSettingsService.toggleChatNotifications(
        widget.chat['id'],
        !_isMuted,
      );

      if (success && mounted) {
        setState(() {
          _isMuted = !_isMuted;
          _isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Notifications ${_isMuted ? 'muted' : 'unmuted'}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } else if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update notification settings'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error toggling mute status: $e');
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isGroup = widget.chat['isGroup'] == true;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          isGroup ? 'Group Info' : 'Contact Info',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        elevation: 0,
      ),
      body: ListView(
        children: [
          _buildChatHeader(context),
          const SizedBox(height: 8),
          _buildSectionTitle(context, 'Communication'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isMuted ? Icons.notifications_off : Icons.notifications,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Notifications',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  trailing: _isLoadingMuteStatus
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Switch(
                          value: !_isMuted,
                          onChanged: (_) => _toggleMuteStatus(),
                          activeColor: Theme.of(context).primaryColor,
                        ),
                  onTap: _isLoadingMuteStatus ? null : _toggleMuteStatus,
                ),
                _buildDivider(),
                _buildActionTile(
                  context,
                  icon: Icons.search,
                  title: 'Search Messages',
                  onTap: () {
                    _searchInConversation(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildSectionTitle(context, 'Media & Content'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: _buildActionTile(
              context,
              icon: Icons.photo_library,
              title: 'Media & Files',
              subtitle: 'Photos, videos and documents',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Open Media Gallery')),
                );
              },
            ),
          ),
          if (isGroup) ...[
            const SizedBox(height: 16),
            _buildSectionTitle(context, 'Group Management'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _buildActionTile(
                    context,
                    icon: Icons.edit,
                    title: 'Edit Group Name',
                    subtitle: widget.chat['name'],
                    onTap: () => _showEditGroupNameDialog(context),
                    isDisabled: _isProcessing,
                  ),
                  _buildDivider(),
                  _buildActionTile(
                    context,
                    icon: Icons.person_add,
                    title: 'Add Members',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Add members functionality')),
                      );
                    },
                    isDisabled: _isProcessing,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Danger Zone',
              color: Colors.red.shade700),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.red.shade100),
            ),
            child: Column(
              children: [
                _buildActionTile(
                  context,
                  icon: Icons.block,
                  title: isGroup ? 'Leave Group' : 'Block User',
                  iconColor: Colors.red,
                  textColor: Colors.red,
                  onTap: () {
                    _showBlockOrLeaveDialog(context, isGroup);
                  },
                ),
                _buildDivider(color: Colors.red.shade50),
                _buildActionTile(
                  context,
                  icon: Icons.delete_outline,
                  title: 'Delete Chat',
                  iconColor: Colors.red,
                  textColor: Colors.red,
                  onTap: () {
                    _showDeleteDialog(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title,
      {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color ?? Colors.grey.shade700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildDivider({Color? color}) {
    return Divider(
      height: 1,
      thickness: 0.5,
      indent: 56,
      endIndent: 0,
      color: color ?? Colors.grey.shade200,
    );
  }

  Widget _buildChatHeader(BuildContext context) {
    final bool isGroup = widget.chat['isGroup'] ?? false;

    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context)
                      .primaryColor
                      .withAlpha((0.2 * 255).toInt()),
                  width: 3,
                ),
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundImage: NetworkImage(widget.chat['avatar']),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.chat['name'],
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!isGroup)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    margin: const EdgeInsets.only(right: 6),
                  ),
                Text(
                  isGroup
                      ? 'Group • ${_getGroupMembers().length} members'
                      : 'Last seen recently',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            if (!isGroup)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Center(
                  child: SizedBox(
                    width: 160,
                    child: ElevatedButton.icon(
                      onPressed: () => _navigateToUserProfile(context),
                      icon: const Icon(Icons.person_outline,
                          size: 18, color: Colors.white),
                      label: const Text('View Profile'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                ),
              ),
            if (isGroup)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: _buildGroupMembersPreview(),
              ),
          ],
        ),
      ),
    );
  }

  void _navigateToUserProfile(BuildContext context) {
    try {
      if (widget.chat['participants'] != null) {
        final participants = widget.chat['participants'] as List;
        final currentUserId = SupabaseService.client.auth.currentUser?.id;

        final otherUser = participants.firstWhere(
          (p) => p['user_id'] != currentUserId,
          orElse: () => null,
        );

        if (otherUser != null) {
          _navigateToUserProfileWithData(context, {
            'id': otherUser['user_id'],
            'name': widget.chat['name'],
            'image': widget.chat['avatar'],
            'role': otherUser['role'] ?? 'Sports Enthusiast',
          });
          return;
        }
      }

      _navigateToUserProfileWithData(context, {
        'id': widget.chat['userId'] ?? widget.chat['id'],
        'name': widget.chat['name'],
        'image': widget.chat['avatar'],
        'role': 'Sports Enthusiast',
      });
    } catch (e) {
      print('Error navigating to user profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open user profile at this time'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _navigateToUserProfileWithData(
      BuildContext context, Map<String, dynamic> userData) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfileScreen(user: userData),
      ),
    );
  }

  Widget _buildGroupMembersPreview() {
    final members = _getGroupMembers();
    final int visibleMembers = members.length > 5 ? 5 : members.length;

    return Column(
      children: [
        SizedBox(
          height: 60,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: visibleMembers + (members.length > 5 ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == visibleMembers) {
                return GestureDetector(
                  onTap: () => _showMembersList(context),
                  child: Container(
                    width: 50,
                    height: 50,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '+${members.length - 5}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                );
              }

              final member = members[index];
              return GestureDetector(
                onTap: () => _navigateToUserProfile(context),
                child: Stack(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        image: DecorationImage(
                          image: NetworkImage(member['image']),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    if (member['status'] == 'online')
                      Positioned(
                        right: 4,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        Builder(
          builder: (context) => TextButton(
            onPressed: () => _showMembersList(context),
            child: Text(
              'View all members',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showMembersList(BuildContext context) {
    try {
      List<Map<String, dynamic>> members = _getGroupMembers();

      if (members.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No members found in this group chat'),
          backgroundColor: Colors.red,
        ));
        return;
      }

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) {
          return FractionallySizedBox(
            heightFactor: 0.9,
            child: MemberList(members: members),
          );
        },
      );
    } catch (e) {
      print("Error showing members list: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error loading members: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: Image.network(imageUrl),
            ),
          ),
        ),
      ),
    );
  }

  void _openMediaGallery(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Media & Files'),
          ),
          body: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                TabBar(
                  labelColor: Theme.of(context).primaryColor,
                  tabs: const [
                    Tab(text: 'PHOTOS'),
                    Tab(text: 'VIDEOS'),
                    Tab(text: 'FILES'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildMediaGrid(context, 'photos'),
                      _buildMediaGrid(context, 'videos'),
                      _buildFilesList(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMediaGrid(BuildContext context, String type) {
    final List<String> items = List.generate(
        15,
        (i) =>
            'https://picsum.photos/500/500?random=${i + (type == 'videos' ? 100 : 0)}');

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return InkWell(
          onTap: () => _showFullScreenImage(context, items[index]),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                items[index],
                fit: BoxFit.cover,
              ),
              if (type == 'videos')
                Center(
                  child: Icon(
                    Icons.play_circle_outline,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilesList(BuildContext context) {
    final List<Map<String, dynamic>> files = [
      {'name': 'Document.pdf', 'size': '2.3 MB', 'icon': Icons.picture_as_pdf},
      {'name': 'Presentation.pptx', 'size': '5.1 MB', 'icon': Icons.slideshow},
      {'name': 'Spreadsheet.xlsx', 'size': '1.7 MB', 'icon': Icons.table_chart},
      {'name': 'Notes.txt', 'size': '12 KB', 'icon': Icons.text_snippet},
    ];

    return ListView.builder(
      itemCount: files.length,
      itemBuilder: (context, index) {
        return ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color:
                  Theme.of(context).primaryColor.withAlpha((0.1 * 255).toInt()),
              shape: BoxShape.circle,
            ),
            child: Icon(
              files[index]['icon'],
              color: Theme.of(context).primaryColor,
            ),
          ),
          title: Text(files[index]['name']),
          subtitle: Text(files[index]['size']),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Opening ${files[index]['name']}')),
            );
          },
        );
      },
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    Color? textColor,
    required VoidCallback onTap,
    bool isDisabled = false,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Color.fromRGBO(
            (iconColor ?? Theme.of(context).primaryColor).red,
            (iconColor ?? Theme.of(context).primaryColor).green,
            (iconColor ?? Theme.of(context).primaryColor).blue,
            isDisabled ? 0.05 : 0.1,
          ),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isDisabled
              ? Colors.grey
              : (iconColor ?? Theme.of(context).primaryColor),
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDisabled ? Colors.grey : textColor,
          fontWeight: FontWeight.w500,
          fontSize: 16,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            )
          : null,
      onTap: isDisabled ? null : onTap,
      trailing: Icon(
        Icons.chevron_right,
        size: 22,
        color: isDisabled ? Colors.grey[300] : Colors.grey[400],
      ),
    );
  }

  void _showBlockOrLeaveDialog(BuildContext context, bool isGroup) {
    final title = isGroup ? 'Leave Group' : 'Block User';
    final message = isGroup
        ? 'Are you sure you want to leave this group?'
        : 'Are you sure you want to block this user?';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(isGroup ? 'Left group' : 'User blocked')),
              );
            },
            child: Text(
              isGroup ? 'LEAVE' : 'BLOCK',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _searchInConversation(BuildContext context) {
    showSearch(
      context: context,
      delegate: ChatSearchDelegate(chat: widget.chat),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    final bool isGroup = widget.chat['isGroup'] == true;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isGroup ? 'Leave Group' : 'Delete Chat'),
        content: Text(
          isGroup
              ? 'Are you sure you want to leave this group?'
              : 'Are you sure you want to delete this conversation? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _processChatDeletion(context);
            },
            child: Text(
              isGroup ? 'LEAVE' : 'DELETE',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processChatDeletion(BuildContext context) async {
    setState(() {
      _isProcessing = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 20),
                Text(widget.chat['isGroup'] == true
                    ? "Leaving group..."
                    : "Deleting chat..."),
              ],
            ),
          ),
        );
      },
    );

    try {
      await SupabaseService.deleteChat(widget.chat['id']);

      Navigator.pop(context);

      if (widget.onDeleteChat != null) {
        widget.onDeleteChat!(widget.chat['id'].toString());
      }

      Navigator.of(context).popUntil((route) => route.isFirst);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.chat['isGroup'] == true
                ? 'You have left the group'
                : 'Chat deleted successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );

      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _showEditGroupNameDialog(BuildContext context) {
    final TextEditingController nameController =
        TextEditingController(text: widget.chat['name']);
    bool isProcessing = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Group Name'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Group Name',
              hintText: 'Enter new group name',
            ),
            autofocus: true,
            maxLength: 50,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: isProcessing
                  ? null
                  : () async {
                      if (nameController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Group name cannot be empty'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() {
                        isProcessing = true;
                      });

                      try {
                        await SupabaseService.updateGroupChatName(
                          widget.chat['id'],
                          nameController.text.trim(),
                        );

                        setState(() {
                          widget.chat['name'] = nameController.text.trim();
                        });

                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Group name updated successfully'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        setDialogState(() {
                          isProcessing = false;
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to update group name: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
              child: isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('SAVE'),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToMemberProfile(
      BuildContext context, Map<String, dynamic> member) {
    if (member['id'] == null || member['id'].toString().trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open profile: Invalid user ID')),
      );
      return;
    }

    final currentUserId = SupabaseService.client.auth.currentUser?.id;
    if (member['id'] == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('This is you!')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: NetworkImage(member['image']),
            ),
            title: Text(member['name']),
            subtitle: Text(member['bio'] ?? 'Sports Enthusiast'),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.person),
            title: Text('View Profile'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserProfileScreen(
                    user: {
                      'id': member['id'],
                      'name': member['name'],
                      'image': member['image'],
                      'role': member['bio'] ?? 'Sports Enthusiast',
                    },
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.chat),
            title: Text('Send Message'),
            onTap: () {
              Navigator.pop(context);
              _startChatWithUser(
                  context, member['id'], member['name'], member['image']);
            },
          ),
        ],
      ),
    );
  }

  void _startChatWithUser(
      BuildContext context, String userId, String userName, String userAvatar) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white)),
            SizedBox(width: 16),
            Text('Opening chat...'),
          ],
        ),
        duration: Duration(seconds: 3),
      ),
    );

    try {
      Future.delayed(const Duration(milliseconds: 100), () async {
        try {
          final chatInfo = await ChatRepository.prepareChat(
            userId,
            userName: userName,
            userAvatar: userAvatar,
          );

          print("Chat prepared successfully: ${chatInfo['id']}");

          if (mounted && context.mounted) {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }

            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(
                  chat: {
                    'id': chatInfo['id'],
                    'name': chatInfo['name'],
                    'avatar': chatInfo['avatar'],
                    'isGroup': false,
                  },
                ),
              ),
            );
          }
        } catch (error) {
          if (mounted && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to open chat: $error'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      });
    } catch (e) {
      print('Navigation error: $e');
    }
  }

  List<Map<String, dynamic>> _getGroupMembers() {
    if (widget.chat['isGroup'] != true) {
      return [];
    }

    if (widget.chat['members'] != null &&
        widget.chat['members'] is List &&
        (widget.chat['members'] as List).isNotEmpty) {
      return List<Map<String, dynamic>>.from(widget.chat['members']);
    }

    return [];
  }

  void _showFullMembersList(BuildContext context) {
    try {
      List<Map<String, dynamic>> members = _getGroupMembers();

      if (members.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No members found in this group chat'),
          backgroundColor: Colors.red,
        ));
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(
              title: const Text('Group Members'),
            ),
            body: MemberList(members: members),
          ),
        ),
      );
    } catch (e) {
      print("Error showing members list: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error loading members: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  Widget _buildEmbeddedMemberList(BuildContext context) {
    final members = _getGroupMembers().take(5).toList();

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: members.length,
      itemBuilder: (context, index) {
        final member = members[index];
        final bool isAdmin = member['role'] == 'Admin';
        final bool isOnline = member['status'] == 'online';

        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Stack(
            children: [
              CircleAvatar(
                backgroundImage: NetworkImage(member['image']),
                radius: 20,
              ),
              if (isOnline)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          title: Text(
            member['name'],
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            member['bio'] ?? 'Sports enthusiast',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: isAdmin
              ? Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Admin',
                    style: TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
          onTap: () => _navigateToMemberProfile(context, member),
        );
      },
    );
  }
}

class ChatSearchDelegate extends SearchDelegate<String> {
  final Map<String, dynamic> chat;

  List<Map<String, dynamic>>? _messages;
  bool _isLoading = false;

  ChatSearchDelegate({required this.chat});

  Future<List<Map<String, dynamic>>> _getMessages() async {
    if (_messages != null) {
      return _messages!;
    }

    _isLoading = true;
    try {
      final messages = await ChatRepository.getMessages(chat['id'], limit: 100);
      _messages = messages;
      _isLoading = false;
      return messages;
    } catch (e) {
      print('Error loading messages for search: $e');
      _isLoading = false;
      return [];
    }
  }

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, '');
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults(context);
  }

  Widget _buildSearchResults(BuildContext context) {
    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search,
              size: 64,
              color: Colors.grey.shade400,
            ),
            Text(
              'Type to search in conversation',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getMessages(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting || _isLoading) {
          return Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading messages: ${snapshot.error}'),
          );
        }

        final messages = snapshot.data ?? [];
        final results = messages
            .where((message) => message['text']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();

        if (results.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                Text(
                  'No results found for "$query"',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) {
            final message = results[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: message['isMe']
                    ? null
                    : NetworkImage(message['senderAvatar'] ?? ''),
                child: message['isMe'] ? Icon(Icons.person) : null,
              ),
              title: Text(
                message['sender'] ?? (message['isMe'] ? 'Me' : 'Unknown'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      children: _highlightOccurrences(
                        message['text'],
                        query,
                        DefaultTextStyle.of(context).style,
                        TextStyle(
                          backgroundColor: Colors.yellow.shade200,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    message['time'],
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              onTap: () {
                close(context, message['id']);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Navigating to message')),
                );
              },
            );
          },
        );
      },
    );
  }

  List<TextSpan> _highlightOccurrences(String text, String query,
      TextStyle defaultStyle, TextStyle highlightStyle) {
    final List<TextSpan> spans = [];
    final String lowercaseText = text.toLowerCase();
    final String lowercaseQuery = query.toLowerCase();

    int lastMatchEnd = 0;

    for (int i = 0; i < lowercaseText.length; i++) {
      if (i + lowercaseQuery.length <= lowercaseText.length &&
          lowercaseText.substring(i, i + lowercaseQuery.length) ==
              lowercaseQuery) {
        if (i > lastMatchEnd) {
          spans.add(TextSpan(
            text: text.substring(lastMatchEnd, i),
            style: defaultStyle,
          ));
        }

        spans.add(TextSpan(
          text: text.substring(i, i + query.length),
          style: highlightStyle,
        ));

        lastMatchEnd = i + query.length;
        i = lastMatchEnd - 1;
      }
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: defaultStyle,
      ));
    }

    return spans;
  }
}
