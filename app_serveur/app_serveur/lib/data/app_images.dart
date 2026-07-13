// Catalogue d'images — assets extraits de la maquette HTML (assets/design/)
// + quelques compléments réseau (Unsplash). [AppImage] gère les deux.
class Img {
  Img._();

  static String _a(String name) => 'assets/design/$name.jpg';
  static String _u(String id, {int w = 500}) =>
      'https://images.unsplash.com/photo-$id?w=$w&q=70&auto=format&fit=crop';

  // Food (maquette)
  static final biryani = _a('food_biryani');
  static final noodles = _a('food_noodles');
  static final papad = _a('food_papad');
  static final butterChicken = _a('food_butter_chicken');
  static final tandooriWrap = _a('food_tandoori_wrap');

  // Catégories du menu (maquette)
  static final catEntrees = _a('cat_entrees');
  static final catPlats = _a('cat_plats');
  static final catBoissons = _a('cat_boissons');
  static final catDesserts = _a('cat_desserts');

  // Portraits (maquette)
  static final avatarOmar = _a('avatar_omar');
  static final avatarLeila = _a('avatar_leila');
  static final avatarYanis = _a('avatar_yanis');
  static final avatarSara = _a('avatar_sara');
  static final avatarLeilaM = _a('avatar_leila_m');
  static final avatarYanisB = _a('avatar_yanis_b');
  static final avatarSofiane = _a('avatar_sofiane');

  // Divers (maquette)
  static final cinRecto = _a('cin_recto');
  static final restoCanari = _a('resto_canari');
  static final cvCover = _a('cv_cover');

  // Compléments réseau (écrans hors maquette)
  static final pizza = _u('1513104890138-7c749659a591');
  static final samosa = _u('1601050690597-df0568f70950');
  static final salad = _u('1512621776951-a57141f2eefd');
  static final dessert = _u('1551024506-0bccd828d307');
  static final burger = _u('1568901346375-23c9450c58cd');
  static final lassi = _u('1553787499-6f9133860278');
  static final tikka = _u('1599487488170-d11ec9c172f0');

  static final man1 = _a('avatar_omar');
  static final man2 = _a('avatar_yanis');
  static final man3 = _a('avatar_yanis_b');
  static final woman1 = _a('avatar_leila');
  static final woman2 = _a('avatar_sara');
  static final woman3 = _a('avatar_leila_m');

  static final coverCanari = _a('cv_cover');
  static final coverBistrot = _u('1552566626-52f8b828add9', w: 700);
  static final coverTerrasse = _u('1555396273-367ea4eb4db5', w: 700);
  static final coverSaveur = _u('1414235077428-338989a2e8c0', w: 700);
}
