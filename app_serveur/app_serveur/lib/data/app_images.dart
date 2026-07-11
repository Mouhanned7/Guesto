// Remote image catalog (Unsplash) — same visual language as the web apps.
// A shared [AppImage] widget renders these with graceful loading/error fallbacks.
class Img {
  Img._();

  static String _u(String id, {int w = 500}) =>
      'https://images.unsplash.com/photo-$id?w=$w&q=70&auto=format&fit=crop';

  // Food
  static final biryani = _u('1563379091339-03b21ab4a4f8');
  static final butterChicken = _u('1631452180519-c014fe946bc7');
  static final pizza = _u('1513104890138-7c749659a591');
  static final noodles = _u('1585032226651-759b368d7246');
  static final samosa = _u('1601050690597-df0568f70950');
  static final salad = _u('1512621776951-a57141f2eefd');
  static final dessert = _u('1551024506-0bccd828d307');
  static final burger = _u('1568901346375-23c9450c58cd');
  static final lassi = _u('1553787499-6f9133860278');
  static final tikka = _u('1599487488170-d11ec9c172f0');

  // Portraits (avatars)
  static final man1 = _u('1507003211169-0a1dd7228f2d', w: 200);
  static final man2 = _u('1500648767791-00dcc994a43e', w: 200);
  static final man3 = _u('1472099645785-5658abf4ff4e', w: 200);
  static final woman1 = _u('1494790108377-be9c29b29330', w: 200);
  static final woman2 = _u('1438761681033-6461ffad8d80', w: 200);
  static final woman3 = _u('1544005313-94ddf0286df2', w: 200);

  // Restaurant covers
  static final coverCanari = _u('1517248135467-4c7edcad34c4', w: 700);
  static final coverBistrot = _u('1552566626-52f8b828add9', w: 700);
  static final coverTerrasse = _u('1555396273-367ea4eb4db5', w: 700);
  static final coverSaveur = _u('1414235077428-338989a2e8c0', w: 700);
}
