import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../theme/altiro_tokens.dart';
import '../../discovery/domain/restaurants_repository.dart';
import '../domain/order_models.dart';
import '../domain/orders_repository.dart';

/// Pantalla para valorar un pedido entregado (fiel a `reviewPage()` del HTML V5.2).
class OrderReviewScreen extends StatefulWidget {
  const OrderReviewScreen({
    super.key,
    required this.order,
    required this.authorName,
    required this.restaurantsRepository,
    required this.ordersRepository,
    required this.onBack,
    required this.onSubmitted,
  });

  final AltiroOrder order;
  final String authorName;
  final RestaurantsRepository restaurantsRepository;
  final OrdersRepository ordersRepository;
  final VoidCallback onBack;
  final VoidCallback onSubmitted;

  @override
  State<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends State<OrderReviewScreen> {
  final _commentController = TextEditingController();
  int _stars = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _commentController.text.trim();
    if (text.length < 4) {
      showAltiroToast(context, 'Escribe un comentario breve sobre tu experiencia.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await widget.restaurantsRepository.addReview(
        restaurantId: widget.order.restaurantId,
        orderId: widget.order.id,
        author: widget.authorName,
        stars: _stars,
        text: text,
      );
      await widget.ordersRepository.markOrderReviewed(widget.order.id);
      if (!mounted) return;
      showAltiroToast(context, 'Reseña publicada con el nombre de tu perfil.');
      widget.onSubmitted();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AltiroSpacing.content),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton(
            onPressed: widget.onBack,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: const Text('← Volver al pedido'),
          ),
          const SizedBox(height: 12),
          Text(
            'Tu experiencia en ${widget.order.restaurantName}',
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AltiroColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Reseña firmada como ${widget.authorName}.',
            style: GoogleFonts.nunito(
              fontSize: 12.6,
              color: AltiroColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(5, (index) {
              final starValue = index + 1;
              final active = starValue <= _stars;
              return IconButton(
                onPressed: () => setState(() => _stars = starValue),
                icon: Icon(
                  Icons.star_rounded,
                  size: 32,
                  color: active
                      ? const Color(0xFFECAA2C)
                      : const Color(0xFFC7CEC9),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            '¿Cómo fue la puntualidad, la comida y la atención?',
            style: GoogleFonts.nunito(
              fontSize: 12.6,
              fontWeight: FontWeight.w900,
              color: AltiroColors.ink,
            ),
          ),
          const SizedBox(height: 5),
          TextField(
            controller: _commentController,
            maxLines: 5,
            style: GoogleFonts.nunito(fontSize: 13.5, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'Cuéntanos tu experiencia...',
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _submitting ? 'Publicando...' : 'Publicar reseña',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
