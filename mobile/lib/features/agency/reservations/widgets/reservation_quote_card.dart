import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';
import '../display/reservation_format.dart';
import '../models/cancellation_policies.dart';
import '../models/reservation_quote.dart';
import 'reservation_facts.dart';

class const ReservationQuoteCard({
  super.key,
  required final ReservationQuote quote,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rate = quote.serviceFeeRate;
    final sentence = CancellationPolicies.quoteSentence(
      quote.cancellationPolicy,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          ReservationFacts(
            rows: [
              ReservationFact(
                '${ReservationFormat.nights(quote.nights)} × ${quote.nightly.text}',
                quote.subtotal.text,
              ),
              ReservationFact(
                rate == null
                    ? 'Frais de service'
                    : 'Frais de service (${ReservationFormat.percent(rate)} %)',
                quote.serviceFee.text,
              ),
              ReservationFact('Total voyageur', quote.total.text, bold: true),
            ],
          ),
          if (sentence != null) Text(sentence, style: KitText.tiny),
        ],
      ),
    );
  }
}
