import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/product.dart';

class NegotiationChatScreen extends StatefulWidget {
  const NegotiationChatScreen({super.key});

  @override
  State<NegotiationChatScreen> createState() => _NegotiationChatScreenState();
}

class _NegotiationChatScreenState extends State<NegotiationChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  
  Product? _product;
  List<ChatMessage> _messages = [];
  String _selectedDeliveryOption = 'platform';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Product) {
        _product = args;
        _loadMessages();
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadMessages() {
    // Mock chat messages
    _messages = [
      ChatMessage(
        id: '1',
        senderId: _product?.sellerId ?? '',
        senderName: _product?.sellerName ?? '',
        message: 'Hi! Thanks for your interest in the ${_product?.name}. How can I help you?',
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        isFromSeller: true,
      ),
      ChatMessage(
        id: '2',
        senderId: 'buyer1',
        senderName: 'You',
        message: 'Hello! I\'m interested in this product. Is the price negotiable?',
        timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 50)),
        isFromSeller: false,
      ),
      ChatMessage(
        id: '3',
        senderId: _product?.sellerId ?? '',
        senderName: _product?.sellerName ?? '',
        message: 'For bulk orders of 3+ units, I can offer a 5% discount. How many are you looking to buy?',
        timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 45)),
        isFromSeller: true,
        isOffer: true,
        offerDetails: 'Bulk discount: 5% off for 3+ units',
      ),
    ];
    setState(() {});
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: 'buyer1',
      senderName: 'You',
      message: _messageController.text.trim(),
      timestamp: DateTime.now(),
      isFromSeller: false,
    );

    setState(() {
      _messages.add(message);
      _messageController.clear();
    });

    _scrollToBottom();
  }

  void _sendOffer(double offerPrice) {
    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: 'buyer1',
      senderName: 'You',
      message: 'I\'d like to make an offer of \$${offerPrice.toStringAsFixed(2)}',
      timestamp: DateTime.now(),
      isFromSeller: false,
      isOffer: true,
      offerDetails: 'Price offer: \$${offerPrice.toStringAsFixed(2)}',
    );

    setState(() {
      _messages.add(message);
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_product == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_product!.sellerName),
            Text(
              _product!.name,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Product Info Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 60,
                    height: 60,
                    color: AppTheme.primaryBlue.withOpacity(0.1),
                    child: _product!.images.isNotEmpty
                        ? Image.network(
                            _product!.images.first,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.image,
                                color: AppTheme.primaryBlue,
                              );
                            },
                          )
                        : Icon(
                            Icons.image,
                            color: AppTheme.primaryBlue,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _product!.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '\$${_product!.price.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => _showOfferDialog(),
                  style: AppButtonStyles.primaryButton.copyWith(
                    padding: MaterialStateProperty.all(
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                  ),
                  child: const Text('Make Offer'),
                ),
              ],
            ),
          ),

          // Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildMessageBubble(message);
              },
            ),
          ),

          // Message Input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Order Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showOrderDialog(),
                    icon: const Icon(Icons.shopping_cart),
                    label: const Text('Order Now'),
                    style: AppButtonStyles.successButton,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FloatingActionButton.small(
                      onPressed: _sendMessage,
                      backgroundColor: AppTheme.primaryBlue,
                      child: const Icon(Icons.send, color: Colors.white),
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

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: message.isFromSeller
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: [
          if (message.isFromSeller) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primaryBlue.withOpacity(0.1),
              child: Text(
                message.senderName[0].toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.primaryBlue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: message.isFromSeller
                    ? AppTheme.surfaceColor
                    : AppTheme.primaryBlue,
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomLeft: message.isFromSeller
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                  bottomRight: message.isFromSeller
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                ),
                border: message.isFromSeller
                    ? Border.all(color: AppTheme.dividerColor)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.isOffer) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: (message.isFromSeller
                                ? AppTheme.successGreen
                                : Colors.white)
                            .withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '💰 ${message.offerDetails}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: message.isFromSeller
                              ? AppTheme.successGreen
                              : Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    message.message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: message.isFromSeller
                          ? AppTheme.textPrimary
                          : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: message.isFromSeller
                          ? AppTheme.textHint
                          : Colors.white.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!message.isFromSeller) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primaryBlue,
              child: const Text(
                'Y',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showOfferDialog() {
    final offerController = TextEditingController();
    final originalPrice = _product?.price ?? 0;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Make an Offer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Original Price: \$${originalPrice.toStringAsFixed(2)}'),
            const SizedBox(height: 16),
            TextField(
              controller: offerController,
              decoration: const InputDecoration(
                labelText: 'Your Offer (\$)',
                prefixText: '\$',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final offer = double.tryParse(offerController.text);
              if (offer != null && offer > 0) {
                Navigator.pop(context);
                _sendOffer(offer);
              }
            },
            child: const Text('Send Offer'),
          ),
        ],
      ),
    );
  }

  void _showOrderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Product: ${_product?.name}'),
            Text('Price: \$${_product?.price.toStringAsFixed(2)}'),
            const SizedBox(height: 16),
            const Text('Choose delivery option:'),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Platform Driver'),
              subtitle: const Text('Standard delivery'),
              leading: Radio<String>(
                value: 'platform',
                groupValue: _selectedDeliveryOption,
                onChanged: (value) => setState(() => _selectedDeliveryOption = value!),
              ),
            ),
            ListTile(
              title: const Text('My Driver'),
              subtitle: const Text('Custom delivery'),
              leading: Radio<String>(
                value: 'custom',
                groupValue: _selectedDeliveryOption,
                onChanged: (value) => setState(() => _selectedDeliveryOption = value!),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _placeOrder();
            },
            child: const Text('Place Order'),
          ),
        ],
      ),
    );
  }

  void _placeOrder() {
    // Implement order placement logic
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Order placed successfully!'),
        backgroundColor: AppTheme.successGreen,
      ),
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String message;
  final DateTime timestamp;
  final bool isFromSeller;
  final bool isOffer;
  final String? offerDetails;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.timestamp,
    required this.isFromSeller,
    this.isOffer = false,
    this.offerDetails,
  });
}