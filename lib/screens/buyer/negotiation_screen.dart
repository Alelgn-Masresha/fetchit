import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/auth_service.dart';
import '../../models/product.dart';

class NegotiationScreen extends StatefulWidget {
  final Product product;

  const NegotiationScreen({super.key, required this.product});

  @override
  State<NegotiationScreen> createState() => _NegotiationScreenState();
}

class _NegotiationScreenState extends State<NegotiationScreen> {
  final _messageController = TextEditingController();
  final _offerController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitialMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _offerController.dispose();
    super.dispose();
  }

  void _loadInitialMessages() {
    // Mock initial messages
    _messages.addAll([
      {
        'id': '1',
        'sender': 'seller',
        'senderName': widget.product.sellerName,
        'message': 'Hello! I see you\'re interested in ${widget.product.name}. The current price is \$${widget.product.price.toStringAsFixed(2)}. What would you like to discuss?',
        'timestamp': DateTime.now().subtract(const Duration(minutes: 5)),
        'isOffer': false,
      },
    ]);
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    setState(() {
      _messages.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'sender': 'buyer',
        'senderName': AuthService().currentUser?.name ?? 'You',
        'message': _messageController.text.trim(),
        'timestamp': DateTime.now(),
        'isOffer': false,
      });
    });

    _messageController.clear();
    _simulateSellerResponse();
  }

  void _sendOffer() {
    if (_offerController.text.trim().isEmpty) return;

    final offerPrice = double.tryParse(_offerController.text.trim());
    if (offerPrice == null || offerPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a valid offer price'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() {
      _messages.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'sender': 'buyer',
        'senderName': AuthService().currentUser?.name ?? 'You',
        'message': 'I\'d like to offer \$${offerPrice.toStringAsFixed(2)} for ${widget.product.name}',
        'timestamp': DateTime.now(),
        'isOffer': true,
        'offerPrice': offerPrice,
      });
    });

    _offerController.clear();
    _simulateSellerResponse();
  }

  void _simulateSellerResponse() {
    // Simulate seller response after a delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _messages.add({
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'sender': 'seller',
            'senderName': widget.product.sellerName,
            'message': 'Thank you for your interest! Let me think about your offer and get back to you soon.',
            'timestamp': DateTime.now(),
            'isOffer': false,
          });
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('Negotiate: ${widget.product.name}'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showProductInfo(),
            tooltip: 'Product Info',
          ),
        ],
      ),
      body: Column(
        children: [
          // Product Info Header
          Container(
            padding: const EdgeInsets.all(16),
            color: AppTheme.surfaceColor,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 50,
                    height: 50,
                    color: AppTheme.dividerColor,
                    child: widget.product.images.isNotEmpty
                        ? Image.network(
                            widget.product.images.first,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.image,
                                color: AppTheme.textHint,
                              );
                            },
                          )
                        : Icon(
                            Icons.image,
                            color: AppTheme.textHint,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'by ${widget.product.sellerName}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        'Current Price: \$${widget.product.price.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Messages
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: AppTheme.textHint,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Start negotiating with the seller',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppTheme.textHint,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Make an offer or ask questions about the product',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return _buildMessageBubble(message);
                    },
                  ),
          ),

          // Input Area
          Container(
            padding: const EdgeInsets.all(16),
            color: AppTheme.surfaceColor,
            child: Column(
              children: [
                // Offer Input
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _offerController,
                        decoration: const InputDecoration(
                          hintText: 'Enter your offer price...',
                          prefixIcon: Icon(Icons.attach_money),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _sendOffer,
                      style: AppButtonStyles.warningButton,
                      child: const Text('Send Offer'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Message Input
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Type your message...',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _sendMessage,
                      style: AppButtonStyles.primaryButton,
                      child: const Icon(Icons.send),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isMe = message['sender'] == 'buyer';
    final isOffer = message['isOffer'] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primaryBlue,
              child: Text(
                message['senderName'][0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? AppTheme.primaryBlue : AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: isOffer
                    ? Border.all(color: AppTheme.accentAmber, width: 2)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isOffer) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.accentAmber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'OFFER',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.accentAmber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    message['message'],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isMe ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimestamp(message['timestamp']),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isMe ? Colors.white70 : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primaryBlue,
              child: Text(
                message['senderName'][0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  void _showProductInfo() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(widget.product.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Price: \$${widget.product.price.toStringAsFixed(2)}'),
              Text('Seller: ${widget.product.sellerName}'),
              Text('Location: ${widget.product.location}'),
              Text('Available: ${widget.product.quantity}'),
              Text('Rating: ${widget.product.rating} (${widget.product.reviewCount} reviews)'),
              const SizedBox(height: 8),
              Text(
                widget.product.description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}



















