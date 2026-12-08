/// Photos the "add photo" tile on the listing form picks from.
/// Uploading real photos needs Firebase Storage, which is not part of this
/// step, so a listing stores one of these paths/URLs in its imageUrls.
/// This is fixed content (like the category names), not listing data.
class DemoPhotos {
  DemoPhotos._();

  static const String _items = 'assets/images/items';

  static const List<String> all = [
    '$_items/backpack.png',
    '$_items/calculator.png',
    '$_items/calculus_book.png',
    '$_items/desk_lamp.png',
    '$_items/headphones.png',
    '$_items/hoodie.png',
    '$_items/kettle.png',
    '$_items/mini_fridge.png',
    'https://picsum.photos/id/26/800/600',
    'https://picsum.photos/id/96/800/600',
  ];
}
