import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/supabase_service.dart';
import '../../models/product.dart';

class ProductComparisonScreen extends StatefulWidget {
  final Product? currentProduct;

  const ProductComparisonScreen({super.key, this.currentProduct});

  @override
  State<ProductComparisonScreen> createState() => _ProductComparisonScreenState();
}

class _ProductComparisonScreenState extends State<ProductComparisonScreen> {
  List<Product> _similarProducts = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
      _loadSimilarProducts();
  }

  Future<void> _loadSimilarProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final allProducts = await SupabaseService.getProducts();
      
      // Filter similar products (same category, different sellers, excluding current product)
      final similarProducts = allProducts.where((product) {
        if (widget.currentProduct == null) return true;
        return product.category == widget.currentProduct!.category &&
               product.id != widget.currentProduct!.id &&
               product.isAvailable;
      }).toList();

      // Sort by rating and price
      similarProducts.sort((a, b) {
        if (a.rating != b.rating) {
          return b.rating.compareTo(a.rating); // Higher rating first
        }
        return a.price.compareTo(b.price); // Lower price first
      });

      setState(() {
        _similarProducts = similarProducts.take(10).toList(); // Limit to 10 similar products
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load similar products';
        _isLoading = false;
      });
      print('Error loading similar products: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(widget.currentProduct != null 
            ? 'Compare: ${widget.currentProduct!.name}'
            : 'Product Comparison'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSimilarProducts,
            tooltip: 'Refresh',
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
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: AppTheme.errorRed,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.errorRed,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadSimilarProducts,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      // Current Product Section
                      if (widget.currentProduct != null) ...[
                        Text(
                          'Current Product',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildCurrentProductCard(widget.currentProduct!),
                        const SizedBox(height: 32),
                      ],

                      // Similar Products Section
                      Text(
                        widget.currentProduct != null 
                            ? 'Similar Products'
                            : 'All Products',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      if (_similarProducts.isEmpty)
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 64,
                                color: AppTheme.textHint,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                widget.currentProduct != null
                                    ? 'No similar products found'
                                    : 'No products available',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppTheme.textHint,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.currentProduct != null
                                    ? 'Try browsing other categories'
                                    : 'Check back later for new products',
                                style: Theme.of(context).textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        ...(_similarProducts.map((product) => _buildSimilarProductCard(product)).toList()),
                    ],
                  ),
                ),
    );
  }

  Widget _buildCurrentProductCard(Product product) {
                      return Card(
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.primaryBlue, width: 2),
        ),
        child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                  ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 100,
                      height: 100,
                      color: AppTheme.dividerColor,
                                        child: product.images.isNotEmpty
                          ? Image.network(
                                                  product.images.first,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: AppTheme.primaryBlue.withOpacity(0.1),
                                  child: Icon(
                                    Icons.image,
                                                      color: AppTheme.primaryBlue,
                                  ),
                                                    );
                                                  },
                                              )
                                            : Icon(
                              Icons.image,
                              color: AppTheme.textHint,
                            ),
                                              ),
                                      ),
                  const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                          product.name,
                                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'by ${product.sellerName}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.star,
                                                  size: 16,
                                                  color: AppTheme.accentAmber,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${product.rating}',
                                                  style: Theme.of(context).textTheme.bodySmall,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '(${product.reviewCount})',
                                                  style: Theme.of(context).textTheme.bodySmall,
                                                ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                                                Icon(
                                                  Icons.location_on,
                                                  size: 14,
                                                  color: AppTheme.textHint,
                                                ),
                            const SizedBox(width: 4),
                                                Text(
                                                  product.location,
                                                  style: Theme.of(context).textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
              const SizedBox(height: 16),
                                  Text(
                                    product.description,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
              const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                      Text(
                        'Price',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                                              Text(
                                                '\$${product.price.toStringAsFixed(2)}',
                                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Available',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        '${product.quantity}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                    ],
                  ),
                ],
              ),
              if (product.isNegotiable) ...[
                const SizedBox(height: 12),
                                              Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                    color: AppTheme.accentAmber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.accentAmber),
                                                ),
                                                child: Text(
                    'Price Negotiable',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.accentAmber,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSimilarProductCard(Product product) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // Navigate to this product's comparison view
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ProductComparisonScreen(currentProduct: product),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 80,
                  height: 80,
                  color: AppTheme.dividerColor,
                  child: product.images.isNotEmpty
                      ? Image.network(
                          product.images.first,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: AppTheme.primaryBlue.withOpacity(0.1),
                              child: Icon(
                                Icons.image,
                                color: AppTheme.primaryBlue,
                              ),
                            );
                          },
                        )
                      : Icon(
                          Icons.image,
                          color: AppTheme.textHint,
                        ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                    Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                                            ),
                                          const SizedBox(height: 4),
                    Text(
                      'by ${product.sellerName}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          size: 14,
                          color: AppTheme.accentAmber,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${product.rating}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '(${product.reviewCount})',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const Spacer(),
                        Text(
                          '\$${product.price.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                                          ),
                                        ],
                                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 12,
                          color: AppTheme.textHint,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          product.location,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const Spacer(),
                        if (product.isNegotiable)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentAmber.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                              'Negotiable',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.accentAmber,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                      ],
                              ),
                          ],
                  ),
                ),
              ],
          ),
        ),
            ),
    );
  }
}