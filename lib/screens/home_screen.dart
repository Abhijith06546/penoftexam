import 'package:flutter/material.dart';
import 'package:penoft_assignment/screens/purchasemanager.dart';
import '../services/api_service.dart';
import '../utils/token_manager.dart';
import 'coursedetailsscreen.dart';
import 'myprofile.dart';
import 'splash_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  Map<String, int> itemQuantities = {};

  // API Data
  List<dynamic> subjects = [];
  String bannerUrl = '';
  List<dynamic> courses = [];
  List<dynamic> materials = [];
  bool isLoading = true;

  // Search variables
  String _searchQuery = '';
  List<dynamic> _filteredCourses = [];
  List<dynamic> _filteredMaterials = [];
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      _isSearching = query.isNotEmpty;

      if (_isSearching) {
        _filteredCourses = courses.where((course) {
          final title = course['title']?.toString().toLowerCase() ?? '';
          final author = course['author']?.toString().toLowerCase() ?? '';
          return title.contains(_searchQuery) || author.contains(_searchQuery);
        }).toList();

        _filteredMaterials = materials.where((material) {
          final title = material['title']?.toString().toLowerCase() ?? '';
          final brand = material['brand']?.toString().toLowerCase() ?? '';
          return title.contains(_searchQuery) || brand.contains(_searchQuery);
        }).toList();
      } else {
        _filteredCourses = [];
        _filteredMaterials = [];
      }
    });
  }

  void _clearSearch() {
    setState(() {
      _searchQuery = '';
      _isSearching = false;
      _filteredCourses = [];
      _filteredMaterials = [];
      _searchController.clear();
    });
    _searchFocusNode.unfocus();
  }

  List<dynamic> get displayCourses => _isSearching ? _filteredCourses : courses;
  List<dynamic> get displayMaterials => _isSearching ? _filteredMaterials : materials;

  Widget _buildEmptySearchState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No results found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try searching with different keywords',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      final token = await TokenManager.getToken();
      if (token == null) {
        _showError('Session expired. Please login again.');
        return;
      }

      final subjectsData = await ApiService.getSubjects(token);
      final bannerData = await ApiService.getBanner(token);
      final coursesData = await ApiService.getCourses(token);
      final materialsData = await ApiService.getMaterials(token);

      setState(() {
        subjects = subjectsData['data'] ?? [];
        bannerUrl = bannerData['data'] ?? '';
        courses = coursesData['data'] ?? [];
        materials = materialsData['data'] ?? [];
        isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        isLoading = false;
      });
      _showError('Failed to load data');
    }
  }

  void _onBottomNavTap(int index) {
    // Unfocus search when navigating
    _searchFocusNode.unfocus();

    setState(() {
      _selectedIndex = index;
    });

    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const MyProfileScreen(),
        ),
      ).then((_) {
        setState(() {
          _selectedIndex = 0;
        });
      });
    }
  }

  void _incrementQuantity(Map<String, dynamic> item) {
    setState(() {
      String key = item['title'];
      itemQuantities[key] = (itemQuantities[key] ?? 0) + 1;
    });
  }

  void _decrementQuantity(Map<String, dynamic> item) {
    setState(() {
      String key = item['title'];
      if ((itemQuantities[key] ?? 0) > 0) {
        itemQuantities[key] = itemQuantities[key]! - 1;
      }
    });
  }

  int _getQuantity(String title) {
    return itemQuantities[title] ?? 0;
  }

  List<Map<String, dynamic>> _getCartItems() {
    List<Map<String, dynamic>> cartList = [];

    for (var material in materials) {
      String title = material['title'] ?? 'Untitled';
      int qty = _getQuantity(title);

      if (qty > 0) {
        cartList.add({
          'title': title,
          'brand': material['brand'] ?? 'Unknown',
          'price': material['price'] ?? '\$0',
          'image': material['image'] ?? '',
          'quantity': qty,
        });
      }
    }

    return cartList;
  }

  int _getTotalItemCount() {
    int total = 0;
    itemQuantities.forEach((key, value) {
      total += value;
    });
    return total;
  }

  double _calculateTotal() {
    double total = 0;
    _getCartItems().forEach((item) {
      String priceStr = item['price'].replaceAll('\$', '').replaceAll(',', '');
      double price = double.tryParse(priceStr) ?? 0;
      total += price * item['quantity'];
    });
    return total;
  }

  IconData _getSubjectIcon(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
        return Icons.calculate;
      case 'architecture':
        return Icons.architecture;
      case 'chemistry':
        return Icons.science;
      case 'physics':
        return Icons.bolt;
      default:
        return Icons.school;
    }
  }

  void _showCartSheet() {
    // Unfocus search when opening cart
    _searchFocusNode.unfocus();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + kBottomNavigationBarHeight,
        ),
        child: CartBottomSheet(
          cartItems: _getCartItems(),
          onIncrement: (item) {
            setState(() {
              _incrementQuantity(item);
            });
            Navigator.pop(context);
            _showCartSheet();
          },
          onDecrement: (item) {
            setState(() {
              _decrementQuantity(item);
            });
            Navigator.pop(context);
            _showCartSheet();
          },
          onCheckout: () {
            setState(() {
              itemQuantities.clear();
            });
          },
          total: _calculateTotal(),
          itemCount: _getTotalItemCount(),
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      await TokenManager.clearAll();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const SplashScreen(),
        ),
            (route) => false,
      );
    }
  }

  Color _parseColor(String colorString) {
    try {
      return Color(int.parse(colorString.replaceAll('#', '0xFF')));
    } catch (e) {
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.black),
          onPressed: () {},
        ),
        title: const Text(
          'Educatory',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Image.asset(
              'images/Notification.png',
              width: 40,
              height: 40,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.notifications_outlined, color: Colors.black);
              },
            ),
            onPressed: () {},
          ),
          Stack(
            children: [
              IconButton(
                padding: const EdgeInsets.only(right: 15),
                icon: Image.asset(
                  'images/Cart.png',
                  width: 40,
                  height: 40,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.shopping_cart_outlined, color: Colors.black);
                  },
                ),
                onPressed: _showCartSheet,
              ),
              if (_getTotalItemCount() > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFF7C4DFF),
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${_getTotalItemCount()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)))
          : RefreshIndicator(
        onRefresh: _loadData,
        child: GestureDetector(
          onTap: () {
            // Unfocus search when tapping outside
            _searchFocusNode.unfocus();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: Colors.grey),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: _performSearch,
                            decoration: InputDecoration(
                              hintText: 'Search courses, materials...',
                              hintStyle: TextStyle(color: Colors.grey[400]),
                              border: InputBorder.none,
                              suffixIcon: _isSearching
                                  ? IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: _clearSearch,
                              )
                                  : null,
                            ),
                          ),
                        ),
                        Icon(Icons.tune, color: Colors.grey[600]),
                      ],
                    ),
                  ),

                  // Search results indicator
                  if (_isSearching) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C4DFF).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search, size: 16, color: Color(0xFF7C4DFF)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Found ${_filteredCourses.length + _filteredMaterials.length} results for "$_searchQuery"',
                              style: const TextStyle(
                                color: Color(0xFF7C4DFF),
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _clearSearch,
                            child: const Text(
                              'Clear',
                              style: TextStyle(color: Color(0xFF7C4DFF)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Subject Tutoring Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Subject Tutoring',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text(
                          'All Subjects',
                          style: TextStyle(color: Color(0xFF7C4DFF)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    height: 125,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: subjects.length,
                      itemBuilder: (context, index) {
                        final subject = subjects[index];

                        return Container(
                          width: 180,
                          margin: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _parseColor(subject['main-color']),
                                _parseColor(subject['gradient-color']),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Image.network(
                                  "${subject['icon']}.png",
                                  height: 30,
                                  width: 31,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.broken_image,
                                      color: Colors.white, size: 40),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  subject['subject'],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Promotional Banner
                  if (bannerUrl.isNotEmpty)
                    Container(
                      width: double.infinity,
                      height: 160,
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        image: DecorationImage(
                          image: NetworkImage(bannerUrl),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                  // All Courses Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'All Courses',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text(
                          'View All',
                          style: TextStyle(color: Color(0xFF7C4DFF)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  displayCourses.isEmpty
                      ? (_isSearching
                      ? _buildEmptySearchState()
                      : const Center(child: Text('No courses available')))
                      : Column(
                    children: displayCourses.map((course) {
                      return _buildCourseCard(
                        course['title'] ?? 'Untitled',
                        course['author'] ?? 'Unknown',
                        course['duration'] ?? '0 hr',
                        course['price'] ?? '\$0',
                        course['originalPrice'] ?? '\$0',
                        (course['rating'] is int)
                            ? (course['rating'] as int).toDouble()
                            : (course['rating'] ?? 0.0),
                        course['reviews'] ?? 0,
                        course['tag'] ?? '',
                        course['image'] ?? '',
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Buy Materials Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Buy Materials',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text(
                          'View All',
                          style: TextStyle(color: Color(0xFF7C4DFF)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  displayMaterials.isEmpty
                      ? (_isSearching
                      ? _buildEmptySearchState()
                      : const Center(child: Text('No materials available')))
                      : Column(
                    children: displayMaterials.map((material) {
                      return _buildMaterialCard(material);
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        currentIndex: _selectedIndex,
        onTap: _onBottomNavTap,
        selectedItemColor: const Color(0xFF7C4DFF),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: ImageIcon(
              AssetImage('images/book.png'),
            ),
            label: 'Courses',
          ),
          BottomNavigationBarItem(
            icon: ImageIcon(
              AssetImage('images/person.png'),
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(
      String title,
      String author,
      String duration,
      String price,
      String originalPrice,
      double rating,
      int reviews,
      String tag,
      String imageUrl,
      ) {
    final courseMap = {
      'title': title,
      'author': author,
      'duration': duration,
      'price': price,
      'originalPrice': originalPrice,
      'rating': rating,
      'reviews': reviews,
      'tag': tag,
      'image': imageUrl,
    };

    return GestureDetector(
      onTap: () {
        // Unfocus search before navigating
        _searchFocusNode.unfocus();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CourseDetailsScreen(course: courseMap),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 4,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 100,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                  image: imageUrl.isNotEmpty
                      ? DecorationImage(
                    image: NetworkImage(imageUrl),
                    fit: BoxFit.cover,
                  )
                      : null,
                ),
                child: imageUrl.isEmpty
                    ? const Icon(Icons.play_circle_outline, size: 40)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$author · $duration',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          price,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF7C4DFF),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          originalPrice,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        Text(
                          ' $rating ($reviews)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    if (tag.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EAF6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            color: Color(0xFF7C4DFF),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMaterialCard(Map<String, dynamic> material) {
    String title = material['title'] ?? 'Untitled';
    String brand = material['brand'] ?? 'Unknown';
    String price = material['price'] ?? '\$0';
    String originalPrice = material['originalPrice'] ?? '\$0';
    double rating = (material['rating'] is int)
        ? (material['rating'] as int).toDouble()
        : (material['rating'] ?? 0.0);
    int reviews = material['reviews'] ?? 0;
    String tag = material['tag'] ?? '';
    String imageUrl = material['image'] ?? '';

    int quantity = _getQuantity(title);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
              image: imageUrl.isNotEmpty
                  ? DecorationImage(
                image: NetworkImage(imageUrl),
                fit: BoxFit.cover,
              )
                  : null,
            ),
            child: imageUrl.isEmpty
                ? const Icon(Icons.shopping_bag_outlined, size: 40)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'by $brand',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      price,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      originalPrice,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    Text(
                      ' $rating ($reviews)',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (tag.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EAF6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            color: Color(0xFF7C4DFF),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const Spacer(),
                    quantity == 0
                        ? ElevatedButton(
                      onPressed: () => _incrementQuantity(material),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE7D5FF),
                        elevation: 0,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(56, 28),
                        maximumSize: const Size(56, 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: const Text(
                        'Add',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF7C4DFF),
                        ),
                      ),
                    )
                        : Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C4DFF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _decrementQuantity(material),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(8),
                                bottomLeft: Radius.circular(8),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                child: const Icon(
                                  Icons.remove,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            child: Text(
                              '$quantity',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _incrementQuantity(material),
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(8),
                                bottomRight: Radius.circular(8),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                child: const Icon(
                                  Icons.add,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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
}

class CartBottomSheet extends StatelessWidget {
  final List<Map<String, dynamic>> cartItems;
  final Function(Map<String, dynamic>) onIncrement;
  final Function(Map<String, dynamic>) onDecrement;
  final VoidCallback onCheckout;
  final double total;
  final int itemCount;

  const CartBottomSheet({
    Key? key,
    required this.cartItems,
    required this.onIncrement,
    required this.onDecrement,
    required this.onCheckout,
    required this.total,
    required this.itemCount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.5,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE7E1EF),
            Color(0xFFE6F0FF),
          ],
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Your cart details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7C4DFF),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Flexible(
            child: cartItems.isEmpty
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'Your cart is empty',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: cartItems.length,
              itemBuilder: (context, index) {
                final item = cartItems[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                          image: item['image'] != null &&
                              item['image'].toString().isNotEmpty
                              ? DecorationImage(
                            image: NetworkImage(item['image']),
                            fit: BoxFit.cover,
                          )
                              : null,
                        ),
                        child: item['image'] == null ||
                            item['image'].toString().isEmpty
                            ? const Icon(Icons.shopping_bag_outlined, size: 24)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (cartItems.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$itemCount Item${itemCount > 1 ? 's' : ''} | \$${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(
                              color: Color(0xFF7C4DFF),
                              width: 2,
                            ),
                            backgroundColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Close',
                            style: TextStyle(
                              color: Color(0xFF7C4DFF),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await PurchaseManager.addPurchase(cartItems);
                            if (context.mounted) {
                              Navigator.pop(context);
                              onCheckout();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Order placed successfully!'),
                                  backgroundColor: Colors.green,
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7C4DFF),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Checkout',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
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
    );
  }
}