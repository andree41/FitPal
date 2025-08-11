import 'package:flutter/material.dart';
import 'package:sport_community_finder/screen/home_page/chat_page/chat_info.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:sport_community_finder/repositories/chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> chat;
  final Function(String chatId)? onChatDeleted;

  const ChatScreen({
    super.key,
    required this.chat,
    this.onChatDeleted,
  });

  // Improved navigation method with better error handling
  static Future<void> openChatWithUser(BuildContext context, String userId,
      {String? userName, String? userAvatar}) async {
    try {
      print('Opening chat with user ID: $userId');

      // Validate user ID
      if (userId.toString().trim().isEmpty) {
        throw Exception('Cannot open chat: Invalid user ID');
      }

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Use the centralized method to prepare the chat with improved error handling
      final chatInfo = await ChatRepository.prepareChat(
        userId,
        userName: userName,
        userAvatar: userAvatar,
      );

      // Verify we got a valid chat ID
      if (chatInfo['id'] == null) {
        throw Exception('Failed to get valid chat information');
      }

      // Close loading dialog
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Navigate to the chat screen consistently
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(chat: chatInfo),
        ),
      );

      // Show a welcome message if this is a new chat
      if (chatInfo['isNew'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('New conversation started'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if open
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error with retry option
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting chat: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
          action: SnackBarAction(
            label: 'RETRY',
            textColor: Colors.white,
            onPressed: () => openChatWithUser(context, userId,
                userName: userName, userAvatar: userAvatar),
          ),
        ),
      );
    }
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isAttachmentSectionVisible = false;
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSending = false;
  final ScrollController _scrollController = ScrollController();

  // Real-time subscription for messages
  RealtimeChannel? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _setupRealtimeSubscription();
    _loadChatDetails();
  }

  void _setupRealtimeSubscription() {
    final client = Supabase.instance.client;
    _messageSubscription = client.channel('public:messages')
        .onPostgresChanges(
          schema: 'public',
          table: 'messages',
          event: PostgresChangeEvent.insert,
          callback: (payload) {
            final message = payload.newRecord;
            if (message['chat_id'] == widget.chat['id']) {
              setState(() {
                _messages.insert(0, message);
              });
            }
          },
        )
        .subscribe();
  }

  Future<void> _loadMessages() async {
    // Don't attempt to load messages if chat ID is invalid
    if (widget.chat['id'] == null) {
      setState(() {
        _errorMessage = 'Invalid chat ID';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // First verify chat exists
      final chatExists =
          await ChatRepository.verifyChatExists(widget.chat['id']);
      if (!chatExists) {
        setState(() {
          _errorMessage = 'This chat no longer exists';
          _isLoading = false;
        });
        return;
      }

      final messages = await ChatRepository.getMessages(widget.chat['id']);

      if (mounted) {
        setState(() {
          _messages = messages;
          _isLoading = false;
        });

        // Scroll to bottom after loading messages
        Future.delayed(Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load messages: $e';
          _isLoading = false;
        });
      }
    }
  }

  // Property to check if this is a group chat
  bool get _isGroupChat => widget.chat['isGroup'] == true;

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final String messageText = _messageController.text.trim();
    _messageController.clear();

    setState(() {
      _isSending = true;
    });

    try {
      // Debug information to help troubleshoot
      print('Attempting to send message to chat with ID: ${widget.chat['id']}');

      if (widget.chat['id'] == null) {
        throw Exception('Chat ID is null or undefined');
      }

      // Verify chat exists before sending
      final chatExists =
          await ChatRepository.verifyChatExists(widget.chat['id']);
      if (!chatExists) {
        throw Exception('Cannot send message: Chat does not exist in database');
      }

      print('Chat verification passed, sending message');
      await ChatRepository.sendMessage(widget.chat['id'], messageText);
      print('Message sent successfully');

      // Immediately add message to UI for responsiveness
      final newMessage = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(), // Temporary ID
        'text': messageText,
        'isMe': true,
        'time': _formatTime(DateTime.now()),
        'sender': 'Me',
        'senderAvatar': Supabase.instance.client.auth.currentUser
                ?.userMetadata?['avatar_url'] ??
            '',
      };

      setState(() {
        _messages = [..._messages, newMessage];
        _isSending = false;
      });
    } catch (e) {
      setState(() {
        _isSending = false;
      });

      // Show more detailed error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
          action: SnackBarAction(
            label: 'RETRY',
            onPressed: _sendMessage,
            textColor: Colors.white,
          ),
        ),
      );
    }
  }

  // Function to format time
  String _formatTime(DateTime dateTime) {
    String hour = dateTime.hour.toString().padLeft(2, '0');
    String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // Toggle attachment section visibility
  void _toggleAttachmentSection() {
    setState(() {
      _isAttachmentSectionVisible = !_isAttachmentSectionVisible;
    });
  }

  // Function to handle image picking from gallery
  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedImage = await _picker.pickImage(source: source);
    if (pickedImage != null) {
      setState(() {
        _isAttachmentSectionVisible = false;
        _isSending = true;
      });

      try {
        // Verify chat exists before uploading an image
        final chatExists =
            await ChatRepository.verifyChatExists(widget.chat['id']);
        if (!chatExists) {
          throw Exception('Cannot send image: Chat does not exist');
        }

        // Upload image to Supabase Storage
        final fileName = path.basename(pickedImage.path);
        final fileExtension = path.extension(fileName);
        final uniqueFileName =
            '${DateTime.now().millisecondsSinceEpoch}$fileExtension';

        final client = Supabase.instance.client;
        final filePath = await client.storage.from('chat_images').upload(
            'chat_${widget.chat['id']}/$uniqueFileName', File(pickedImage.path),
            fileOptions: FileOptions(cacheControl: '3600', upsert: false));

        // Get public URL
        final imageUrl = client.storage
            .from('chat_images')
            .getPublicUrl('chat_${widget.chat['id']}/$uniqueFileName');

        // Send message with image
        await ChatRepository.sendMessage(widget.chat['id'], '📷 Image',
            isImage: true, imagePath: imageUrl);

        // Add message to UI
        final newMessage = {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'text': '📷 Image',
          'isMe': true,
          'time': _formatTime(DateTime.now()),
          'sender': 'Me',
          'senderAvatar':
              client.auth.currentUser?.userMetadata?['avatar_url'] ?? '',
          'isImage': true,
          'imagePath': imageUrl,
        };

        if (mounted) {
          setState(() {
            _messages = [..._messages, newMessage];
            _isSending = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image sent'),
              duration: Duration(seconds: 1),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isSending = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to send image: $e'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  void _openMoreActions() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatMoreActionsScreen(
          chat: widget.chat,
          onDeleteChat: widget.onChatDeleted,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messageSubscription?.unsubscribe();
    super.dispose();
  }

  // Add this method to load chat details
  Future<void> _loadChatDetails() async {
    try {
      // Verify chat exists before loading details
      final chatExists =
          await ChatRepository.verifyChatExists(widget.chat['id']);
      if (!chatExists) {
        setState(() {
          _errorMessage = 'This chat no longer exists';
        });
        return;
      }

      final chatDetails =
          await ChatRepository.getChatDetails(widget.chat['id']);

      // Update chat with details if needed
      if (mounted) {
        setState(() {
          widget.chat['members'] = chatDetails['members'];
          // If this is not a group chat, make sure name and avatar are set correctly
          if (!(widget.chat['isGroup'] ?? false)) {
            // Keep existing values if they're already set correctly
            if (widget.chat['name'] == 'Chat') {
              widget.chat['name'] = chatDetails['name'];
            }
            if (widget.chat['avatar'] == 'https://via.placeholder.com/150') {
              widget.chat['avatar'] = chatDetails['avatar'];
            }
          }
        });
      }
    } catch (e) {
      print('Error loading chat details: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 30,
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: NetworkImage(
                  widget.chat['avatar'] ?? 'https://via.placeholder.com/150'),
              radius: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.chat['name'] ?? 'Chat',
                style: const TextStyle(fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, size: 20),
            onPressed: _openMoreActions,
            constraints: const BoxConstraints(maxWidth: 40),
            padding: EdgeInsets.zero,
          ),
        ],
        titleSpacing: 0,
      ),
      body: Column(
        children: [
          // Messages
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                size: 48, color: Colors.red),
                            const SizedBox(height: 16),
                            Text(_errorMessage!),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadMessages,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _messages.isEmpty
                        ? Center(
                            child: Text(
                              'No messages yet. Start a conversation!',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(8),
                            reverse: true,
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final message =
                                  _messages[_messages.length - 1 - index];
                              return _buildMessageBubble(message);
                            },
                          ),
          ),

          // Attachment section
          if (_isAttachmentSectionVisible)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              color: Colors.grey[100],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildAttachmentOption(
                    icon: Icons.photo,
                    label: 'Gallery',
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                  _buildAttachmentOption(
                    icon: Icons.camera_alt,
                    label: 'Camera',
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                  _buildAttachmentOption(
                    icon: Icons.insert_drive_file,
                    label: 'Document',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Document picker not implemented')),
                      );
                    },
                  ),
                ],
              ),
            ),

          // Message input
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.attach_file,
                    color: _isAttachmentSectionVisible
                        ? Theme.of(context).primaryColor
                        : null,
                  ),
                  onPressed: _toggleAttachmentSection,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Message',
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                _isSending
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        icon: const Icon(Icons.send),
                        color: Theme.of(context).primaryColor,
                        onPressed: _sendMessage,
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Updated message bubble builder to handle image messages
  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final bool isMe = message['isMe'];
    final bool showSender = _isGroupChat && !isMe;
    final bool isImage = message['isImage'] == true;

    // Check if this is a new sender (only relevant for group chats)
    bool isNewSender = true;
    int messageIndex = _messages.indexWhere((m) => m['id'] == message['id']);
    if (messageIndex > 0 && messageIndex < _messages.length - 1) {
      final previousMessage = _messages[messageIndex +
          1]; // +1 because we're showing messages in reverse order
      isNewSender = previousMessage['sender'] != message['sender'];
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Show avatar for others in group chats
          if (showSender && isNewSender)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CircleAvatar(
                radius: 16,
                backgroundImage: NetworkImage(message['senderAvatar'] ??
                    'https://via.placeholder.com/150'),
              ),
            )
          else if (showSender && !isNewSender)
            const SizedBox(width: 40), // Space for alignment when no avatar

          // Message content
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // Show username for group chats
                if (showSender && isNewSender)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 4),
                    child: Text(
                      message['sender'] ?? 'Unknown',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),

                // Message bubble
                Material(
                  elevation: 1,
                  borderRadius: BorderRadius.circular(16),
                  color: isMe
                      ? Theme.of(context).primaryColor.withOpacity(0.2)
                      : Colors.grey[200],
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: isImage
                        ? () {
                            // Show full screen image view when tapped
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => Scaffold(
                                  appBar: AppBar(
                                    title: const Text('Image'),
                                    backgroundColor: Colors.black,
                                  ),
                                  backgroundColor: Colors.black,
                                  body: Center(
                                    child: InteractiveViewer(
                                      child: Image.network(
                                          message['imagePath'] ?? ''),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isImage && message['imagePath'] != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                message['imagePath'],
                                width: 200,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                  width: 200,
                                  height: 100,
                                  color: Colors.grey[300],
                                  child: const Center(
                                    child: Text('Image not available'),
                                  ),
                                ),
                              ),
                            )
                          else
                            Text(message['text'] ?? 'Empty message'),
                          const SizedBox(height: 2),
                          Text(
                            message['time'] ?? '',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
            radius: 25,
            child: Icon(icon, color: Theme.of(context).primaryColor),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
