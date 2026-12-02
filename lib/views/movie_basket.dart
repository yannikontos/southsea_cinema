import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/cart_item.dart';
import 'package:southsea_cinema/repositories/cart_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_btn.dart';

class MovieBasket extends StatefulWidget {
  const MovieBasket({super.key});

  @override
  State<MovieBasket> createState() => _MovieBasketState();
}

class _MovieBasketState extends State<MovieBasket> {
  String _confirmationMessage = '';
  List<Booking> _bookings = [];
  bool _isLoadingBookings = true;
  bool _isCheckingOut = false;
  String _bookingErrorMessage = '';

  String _formatCurrency(double amount) => '£${amount.toStringAsFixed(2)}';

  String _buildSummary(List<CartItem> items) {
    final List<String> parts = [];
    for (final CartItem item in items) {
      final String screeningTime = item.screeningTime ??
          (item.movie.screeningTime.isNotEmpty
              ? item.movie.screeningTime.first
              : '');
      final String screeningDetails =
          screeningTime.isEmpty ? '' : ' ($screeningTime)';
      parts.add(
        '${item.quantity} x ${item.movie.title}$screeningDetails',
      );
    }
    return parts.join(', ');
  }

  String _formatDate(DateTime dateTime) {
    final String day = dateTime.day.toString().padLeft(2, '0');
    final String month = dateTime.month.toString().padLeft(2, '0');
    final String hour = dateTime.hour.toString().padLeft(2, '0');
    final String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/${dateTime.year} $hour:$minute';
  }

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      if (!mounted) {
        return;
      }
      setState(() {
        _bookings = bookings;
        _isLoadingBookings = false;
        _bookingErrorMessage = '';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingBookings = false;
        _bookingErrorMessage = 'Could not load bookings: $error';
      });
    }
  }

  Future<void> _checkout(
    CartRepository cart,
    List<CartItem> items,
  ) async {
    if (_isCheckingOut || items.isEmpty) {
      return;
    }

    final String summary = _buildSummary(items);
    final double total = cart.getTotalDue();
    final String date = _formatDate(DateTime.now());
    setState(() {
      _isCheckingOut = true;
      _confirmationMessage = '';
    });

    try {
      final CinemaDatabase database = CinemaDatabase.instance;
      final int bookingNumber = await database.getNextBookingNumber();
      final Booking booking = Booking(
        bookingNumber: bookingNumber,
        summary: summary,
        total: total,
        date: date,
        items: items.map((CartItem item) {
          final String screeningTime = item.screeningTime ??
              (item.movie.screeningTime.isNotEmpty
                  ? item.movie.screeningTime.first
                  : '');
          return BookingItem(
            movieTitle: item.movie.title,
            screeningTime: screeningTime,
            quantity: item.quantity,
            unitPrice: item.movie.ticketPrice,
            lineTotal: item.itemTotal,
          );
        }).toList(),
      );
      await database.insertBooking(booking);
      cart.clear();
      if (!mounted) {
        return;
      }
      setState(() {
        _confirmationMessage = 'Booking #$bookingNumber saved and confirmed.';
        _isCheckingOut = false;
      });
      await _loadBookings();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _confirmationMessage = 'Could not save your booking: $error';
        _isCheckingOut = false;
      });
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(
          'Your basket is empty',
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildBasket(CartRepository cart, List<CartItem> items) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle itemStyle = TextStyle(
      color: colorScheme.onSurface,
      fontSize: 16,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('MY ORDER', style: cinemaHeaderStyle),
        const SizedBox(height: 28),
        Row(
          children: [
            const Expanded(
                flex: 1, child: Text('Item', style: cinemaHeaderStyle)),
            const SizedBox(width: 12),
            const Expanded(
                flex: 2, child: Text('Details', style: cinemaHeaderStyle)),
            const Expanded(
              flex: 1,
              child: Text('Price',
                  textAlign: TextAlign.right, style: cinemaHeaderStyle),
            ),
            const SizedBox(width: 66),
          ],
        ),
        const SizedBox(height: 16),
        ...items.map((CartItem item) {
          final int index = items.indexOf(item);
          final String screeningTime = item.screeningTime ??
              (item.movie.screeningTime.isNotEmpty
                  ? item.movie.screeningTime.first
                  : '');

          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: Text(
                    '${item.quantity} Tickets',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${item.quantity} Standard', style: itemStyle),
                      Text(item.movie.title.toUpperCase(), style: itemStyle),
                      if (screeningTime.isNotEmpty)
                        Text(screeningTime, style: itemStyle),
                      Text('Southsea Cinema Room', style: itemStyle),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    _formatCurrency(item.itemTotal),
                    textAlign: TextAlign.right,
                    style: itemStyle,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 55,
                  height: 55,
                  child: IconButton(
                    key: ObjectKey(item),
                    tooltip: 'Remove ${item.movie.title} from order',
                    onPressed: _isCheckingOut
                        ? null
                        : () {
                            setState(() {
                              cart.removeItem(index);
                            });
                          },
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 25),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Service Charge', style: itemStyle),
            Text(_formatCurrency(cart.getDeliveryFee()), style: itemStyle),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total Due',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _formatCurrency(cart.getTotalDue()),
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 23),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: PrimaryBtn(
                  label: 'UPDATE ORDER',
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (BuildContext context) => AlertDialog(
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        title: const Text(
                          'Order updated',
                        ),
                        content: Text(
                          'Your order total is '
                          '${_formatCurrency(cart.getTotalDue())}.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: PrimaryBtn(
                  label: _isCheckingOut ? 'SAVING...' : 'BUY TICKETS',
                  onPressed: () {
                    _checkout(cart, items);
                  },
                ),
              ),
            ),
          ],
        ),
        if (_confirmationMessage.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            _confirmationMessage,
            style: TextStyle(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBookingCard(BuildContext context, Booking booking) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<Widget> itemLines;
    if (booking.items.isEmpty) {
      itemLines = <Widget>[
        Text(
          booking.summary,
          style: TextStyle(color: colorScheme.onSurface),
        ),
      ];
    } else {
      itemLines = booking.items.map((BookingItem item) {
        final String screeningDetails =
            item.screeningTime.isEmpty ? '' : ' at ${item.screeningTime}';
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '${item.quantity} x ${item.movieTitle.toUpperCase()}'
            '$screeningDetails - ${_formatCurrency(item.unitPrice)} each: '
            '${_formatCurrency(item.lineTotal)}',
            style: TextStyle(color: colorScheme.onSurface),
          ),
        );
      }).toList();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      color: colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Booking #${booking.bookingNumber}',
                style: cinemaHeaderStyle,
              ),
              Text(
                _formatCurrency(booking.total),
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...itemLines,
          const SizedBox(height: 6),
          Text(
            booking.date,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsSection(BuildContext context) {
    final Widget content;
    if (_isLoadingBookings) {
      content = const Center(child: CircularProgressIndicator());
    } else if (_bookingErrorMessage.isNotEmpty) {
      content = Text(
        _bookingErrorMessage,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
      );
    } else if (_bookings.isEmpty) {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No bookings yet',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    } else {
      content = Column(
        children: _bookings
            .map((Booking booking) => _buildBookingCard(context, booking))
            .toList(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PAST BOOKINGS', style: cinemaHeaderStyle),
        const SizedBox(height: 12),
        content,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final CartRepository cart = CartRepository.instance;
    final List<CartItem> items = cart.getItems();

    final Widget content;
    if (items.isEmpty) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEmptyState(context),
          if (_confirmationMessage.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _confirmationMessage,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ],
      );
    } else {
      content = _buildBasket(cart, items);
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(appTitle, style: cinemaHeaderStyle),
      ),
      drawer: const NavDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            content,
            const SizedBox(height: 32),
            _buildBookingsSection(context),
          ],
        ),
      ),
    );
  }
}
