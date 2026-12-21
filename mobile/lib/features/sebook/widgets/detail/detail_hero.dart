import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../models/review.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';
import 'detail_style.dart';
import 'listing_photo_image.dart';

/// Visuel de tête : photos défilantes avec compteur, ou vignette sans photo.
/// Toucher une photo ouvre la visionneuse à cette photo.
class const DetailHero({
  super.key,
  required final ListingDetail listing,
  required final ValueChanged<int> onOpen,
}) extends StatefulWidget {
  @override
  State<DetailHero> createState() => _DetailHeroState();
}

class _DetailHeroState() extends State<DetailHero> {
  final PageController _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    if (_pages.hasClients) {
      unawaited(
        _pages.animateToPage(
          index,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.listing.photos;
    if (photos.isEmpty) {
      return const SizedBox(
        height: 230,
        child: ListingPlaceholder(iconFactor: .2),
      );
    }
    return Column(
      children: [
        SizedBox(height: 230, child: _gallery(photos)),
        if (photos.length > 1)
          _Strip(photos: photos, selected: _index, onSelect: _select),
      ],
    );
  }

  Widget _gallery(List<ListingPhoto> photos) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pages,
          itemCount: photos.length,
          onPageChanged: (index) => setState(() => _index = index),
          itemBuilder: (context, index) => Semantics(
            button: true,
            label: 'Ouvrir la photo ${index + 1} sur ${photos.length}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => widget.onOpen(index),
              child: ListingPhotoImage(photo: photos[index]),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x99000000),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Text(
                  '${_index + 1} / ${photos.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class const _Strip({
  required final List<ListingPhoto> photos,
  required final int selected,
  required final ValueChanged<int> onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: DetailColors.border)),
      ),
      child: SizedBox(
        height: 64,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: photos.length,
          separatorBuilder: (context, index) => const SizedBox(width: 6),
          itemBuilder: (context, index) => Semantics(
            button: true,
            selected: index == selected,
            label: 'Photo ${index + 1}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onSelect(index),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: index == selected
                        ? HomeColors.accent
                        : Colors.transparent,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 64,
                    height: 48,
                    child: ListingPhotoImage(photo: photos[index]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
