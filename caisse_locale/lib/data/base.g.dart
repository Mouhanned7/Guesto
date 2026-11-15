// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base.dart';

// ignore_for_file: type=lint
class $RestaurantsTable extends Restaurants
    with TableInfo<$RestaurantsTable, RestaurantLocal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RestaurantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tvaTauxDefautMeta = const VerificationMeta(
    'tvaTauxDefaut',
  );
  @override
  late final GeneratedColumn<int> tvaTauxDefaut = GeneratedColumn<int>(
    'tva_taux_defaut',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1900),
  );
  static const VerificationMeta _fraisLivraisonDefautMeta =
      const VerificationMeta('fraisLivraisonDefaut');
  @override
  late final GeneratedColumn<int> fraisLivraisonDefaut = GeneratedColumn<int>(
    'frais_livraison_defaut',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _fuseauMeta = const VerificationMeta('fuseau');
  @override
  late final GeneratedColumn<String> fuseau = GeneratedColumn<String>(
    'fuseau',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Africa/Tunis'),
  );
  static const VerificationMeta _sansConfirmationServeurMeta =
      const VerificationMeta('sansConfirmationServeur');
  @override
  late final GeneratedColumn<bool> sansConfirmationServeur =
      GeneratedColumn<bool>(
        'sans_confirmation_serveur',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("sans_confirmation_serveur" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _sansPreparationMeta = const VerificationMeta(
    'sansPreparation',
  );
  @override
  late final GeneratedColumn<bool> sansPreparation = GeneratedColumn<bool>(
    'sans_preparation',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sans_preparation" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sansPreteMeta = const VerificationMeta(
    'sansPrete',
  );
  @override
  late final GeneratedColumn<bool> sansPrete = GeneratedColumn<bool>(
    'sans_prete',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sans_prete" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nom,
    tvaTauxDefaut,
    fraisLivraisonDefaut,
    fuseau,
    sansConfirmationServeur,
    sansPreparation,
    sansPrete,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'restaurants';
  @override
  VerificationContext validateIntegrity(
    Insertable<RestaurantLocal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('tva_taux_defaut')) {
      context.handle(
        _tvaTauxDefautMeta,
        tvaTauxDefaut.isAcceptableOrUnknown(
          data['tva_taux_defaut']!,
          _tvaTauxDefautMeta,
        ),
      );
    }
    if (data.containsKey('frais_livraison_defaut')) {
      context.handle(
        _fraisLivraisonDefautMeta,
        fraisLivraisonDefaut.isAcceptableOrUnknown(
          data['frais_livraison_defaut']!,
          _fraisLivraisonDefautMeta,
        ),
      );
    }
    if (data.containsKey('fuseau')) {
      context.handle(
        _fuseauMeta,
        fuseau.isAcceptableOrUnknown(data['fuseau']!, _fuseauMeta),
      );
    }
    if (data.containsKey('sans_confirmation_serveur')) {
      context.handle(
        _sansConfirmationServeurMeta,
        sansConfirmationServeur.isAcceptableOrUnknown(
          data['sans_confirmation_serveur']!,
          _sansConfirmationServeurMeta,
        ),
      );
    }
    if (data.containsKey('sans_preparation')) {
      context.handle(
        _sansPreparationMeta,
        sansPreparation.isAcceptableOrUnknown(
          data['sans_preparation']!,
          _sansPreparationMeta,
        ),
      );
    }
    if (data.containsKey('sans_prete')) {
      context.handle(
        _sansPreteMeta,
        sansPrete.isAcceptableOrUnknown(data['sans_prete']!, _sansPreteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RestaurantLocal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RestaurantLocal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      tvaTauxDefaut: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tva_taux_defaut'],
      )!,
      fraisLivraisonDefaut: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}frais_livraison_defaut'],
      )!,
      fuseau: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fuseau'],
      )!,
      sansConfirmationServeur: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sans_confirmation_serveur'],
      )!,
      sansPreparation: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sans_preparation'],
      )!,
      sansPrete: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sans_prete'],
      )!,
    );
  }

  @override
  $RestaurantsTable createAlias(String alias) {
    return $RestaurantsTable(attachedDatabase, alias);
  }
}

class RestaurantLocal extends DataClass implements Insertable<RestaurantLocal> {
  final String id;
  final String nom;
  final int tvaTauxDefaut;
  final int fraisLivraisonDefaut;
  final String fuseau;

  /// Parcours de commande (`parcours-commande.sql`).
  final bool sansConfirmationServeur;
  final bool sansPreparation;
  final bool sansPrete;
  const RestaurantLocal({
    required this.id,
    required this.nom,
    required this.tvaTauxDefaut,
    required this.fraisLivraisonDefaut,
    required this.fuseau,
    required this.sansConfirmationServeur,
    required this.sansPreparation,
    required this.sansPrete,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['tva_taux_defaut'] = Variable<int>(tvaTauxDefaut);
    map['frais_livraison_defaut'] = Variable<int>(fraisLivraisonDefaut);
    map['fuseau'] = Variable<String>(fuseau);
    map['sans_confirmation_serveur'] = Variable<bool>(sansConfirmationServeur);
    map['sans_preparation'] = Variable<bool>(sansPreparation);
    map['sans_prete'] = Variable<bool>(sansPrete);
    return map;
  }

  RestaurantsCompanion toCompanion(bool nullToAbsent) {
    return RestaurantsCompanion(
      id: Value(id),
      nom: Value(nom),
      tvaTauxDefaut: Value(tvaTauxDefaut),
      fraisLivraisonDefaut: Value(fraisLivraisonDefaut),
      fuseau: Value(fuseau),
      sansConfirmationServeur: Value(sansConfirmationServeur),
      sansPreparation: Value(sansPreparation),
      sansPrete: Value(sansPrete),
    );
  }

  factory RestaurantLocal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RestaurantLocal(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      tvaTauxDefaut: serializer.fromJson<int>(json['tvaTauxDefaut']),
      fraisLivraisonDefaut: serializer.fromJson<int>(
        json['fraisLivraisonDefaut'],
      ),
      fuseau: serializer.fromJson<String>(json['fuseau']),
      sansConfirmationServeur: serializer.fromJson<bool>(
        json['sansConfirmationServeur'],
      ),
      sansPreparation: serializer.fromJson<bool>(json['sansPreparation']),
      sansPrete: serializer.fromJson<bool>(json['sansPrete']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'tvaTauxDefaut': serializer.toJson<int>(tvaTauxDefaut),
      'fraisLivraisonDefaut': serializer.toJson<int>(fraisLivraisonDefaut),
      'fuseau': serializer.toJson<String>(fuseau),
      'sansConfirmationServeur': serializer.toJson<bool>(
        sansConfirmationServeur,
      ),
      'sansPreparation': serializer.toJson<bool>(sansPreparation),
      'sansPrete': serializer.toJson<bool>(sansPrete),
    };
  }

  RestaurantLocal copyWith({
    String? id,
    String? nom,
    int? tvaTauxDefaut,
    int? fraisLivraisonDefaut,
    String? fuseau,
    bool? sansConfirmationServeur,
    bool? sansPreparation,
    bool? sansPrete,
  }) => RestaurantLocal(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    tvaTauxDefaut: tvaTauxDefaut ?? this.tvaTauxDefaut,
    fraisLivraisonDefaut: fraisLivraisonDefaut ?? this.fraisLivraisonDefaut,
    fuseau: fuseau ?? this.fuseau,
    sansConfirmationServeur:
        sansConfirmationServeur ?? this.sansConfirmationServeur,
    sansPreparation: sansPreparation ?? this.sansPreparation,
    sansPrete: sansPrete ?? this.sansPrete,
  );
  RestaurantLocal copyWithCompanion(RestaurantsCompanion data) {
    return RestaurantLocal(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      tvaTauxDefaut: data.tvaTauxDefaut.present
          ? data.tvaTauxDefaut.value
          : this.tvaTauxDefaut,
      fraisLivraisonDefaut: data.fraisLivraisonDefaut.present
          ? data.fraisLivraisonDefaut.value
          : this.fraisLivraisonDefaut,
      fuseau: data.fuseau.present ? data.fuseau.value : this.fuseau,
      sansConfirmationServeur: data.sansConfirmationServeur.present
          ? data.sansConfirmationServeur.value
          : this.sansConfirmationServeur,
      sansPreparation: data.sansPreparation.present
          ? data.sansPreparation.value
          : this.sansPreparation,
      sansPrete: data.sansPrete.present ? data.sansPrete.value : this.sansPrete,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RestaurantLocal(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('tvaTauxDefaut: $tvaTauxDefaut, ')
          ..write('fraisLivraisonDefaut: $fraisLivraisonDefaut, ')
          ..write('fuseau: $fuseau, ')
          ..write('sansConfirmationServeur: $sansConfirmationServeur, ')
          ..write('sansPreparation: $sansPreparation, ')
          ..write('sansPrete: $sansPrete')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    nom,
    tvaTauxDefaut,
    fraisLivraisonDefaut,
    fuseau,
    sansConfirmationServeur,
    sansPreparation,
    sansPrete,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RestaurantLocal &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.tvaTauxDefaut == this.tvaTauxDefaut &&
          other.fraisLivraisonDefaut == this.fraisLivraisonDefaut &&
          other.fuseau == this.fuseau &&
          other.sansConfirmationServeur == this.sansConfirmationServeur &&
          other.sansPreparation == this.sansPreparation &&
          other.sansPrete == this.sansPrete);
}

class RestaurantsCompanion extends UpdateCompanion<RestaurantLocal> {
  final Value<String> id;
  final Value<String> nom;
  final Value<int> tvaTauxDefaut;
  final Value<int> fraisLivraisonDefaut;
  final Value<String> fuseau;
  final Value<bool> sansConfirmationServeur;
  final Value<bool> sansPreparation;
  final Value<bool> sansPrete;
  final Value<int> rowid;
  const RestaurantsCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.tvaTauxDefaut = const Value.absent(),
    this.fraisLivraisonDefaut = const Value.absent(),
    this.fuseau = const Value.absent(),
    this.sansConfirmationServeur = const Value.absent(),
    this.sansPreparation = const Value.absent(),
    this.sansPrete = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RestaurantsCompanion.insert({
    required String id,
    required String nom,
    this.tvaTauxDefaut = const Value.absent(),
    this.fraisLivraisonDefaut = const Value.absent(),
    this.fuseau = const Value.absent(),
    this.sansConfirmationServeur = const Value.absent(),
    this.sansPreparation = const Value.absent(),
    this.sansPrete = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom);
  static Insertable<RestaurantLocal> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<int>? tvaTauxDefaut,
    Expression<int>? fraisLivraisonDefaut,
    Expression<String>? fuseau,
    Expression<bool>? sansConfirmationServeur,
    Expression<bool>? sansPreparation,
    Expression<bool>? sansPrete,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (tvaTauxDefaut != null) 'tva_taux_defaut': tvaTauxDefaut,
      if (fraisLivraisonDefaut != null)
        'frais_livraison_defaut': fraisLivraisonDefaut,
      if (fuseau != null) 'fuseau': fuseau,
      if (sansConfirmationServeur != null)
        'sans_confirmation_serveur': sansConfirmationServeur,
      if (sansPreparation != null) 'sans_preparation': sansPreparation,
      if (sansPrete != null) 'sans_prete': sansPrete,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RestaurantsCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<int>? tvaTauxDefaut,
    Value<int>? fraisLivraisonDefaut,
    Value<String>? fuseau,
    Value<bool>? sansConfirmationServeur,
    Value<bool>? sansPreparation,
    Value<bool>? sansPrete,
    Value<int>? rowid,
  }) {
    return RestaurantsCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      tvaTauxDefaut: tvaTauxDefaut ?? this.tvaTauxDefaut,
      fraisLivraisonDefaut: fraisLivraisonDefaut ?? this.fraisLivraisonDefaut,
      fuseau: fuseau ?? this.fuseau,
      sansConfirmationServeur:
          sansConfirmationServeur ?? this.sansConfirmationServeur,
      sansPreparation: sansPreparation ?? this.sansPreparation,
      sansPrete: sansPrete ?? this.sansPrete,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (tvaTauxDefaut.present) {
      map['tva_taux_defaut'] = Variable<int>(tvaTauxDefaut.value);
    }
    if (fraisLivraisonDefaut.present) {
      map['frais_livraison_defaut'] = Variable<int>(fraisLivraisonDefaut.value);
    }
    if (fuseau.present) {
      map['fuseau'] = Variable<String>(fuseau.value);
    }
    if (sansConfirmationServeur.present) {
      map['sans_confirmation_serveur'] = Variable<bool>(
        sansConfirmationServeur.value,
      );
    }
    if (sansPreparation.present) {
      map['sans_preparation'] = Variable<bool>(sansPreparation.value);
    }
    if (sansPrete.present) {
      map['sans_prete'] = Variable<bool>(sansPrete.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RestaurantsCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('tvaTauxDefaut: $tvaTauxDefaut, ')
          ..write('fraisLivraisonDefaut: $fraisLivraisonDefaut, ')
          ..write('fuseau: $fuseau, ')
          ..write('sansConfirmationServeur: $sansConfirmationServeur, ')
          ..write('sansPreparation: $sansPreparation, ')
          ..write('sansPrete: $sansPrete, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SalleTablesTable extends SalleTables
    with TableInfo<$SalleTablesTable, TableSalle> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SalleTablesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _placesMeta = const VerificationMeta('places');
  @override
  late final GeneratedColumn<int> places = GeneratedColumn<int>(
    'places',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _ordreMeta = const VerificationMeta('ordre');
  @override
  late final GeneratedColumn<int> ordre = GeneratedColumn<int>(
    'ordre',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, label, places, actif, ordre];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tables';
  @override
  VerificationContext validateIntegrity(
    Insertable<TableSalle> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('places')) {
      context.handle(
        _placesMeta,
        places.isAcceptableOrUnknown(data['places']!, _placesMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    if (data.containsKey('ordre')) {
      context.handle(
        _ordreMeta,
        ordre.isAcceptableOrUnknown(data['ordre']!, _ordreMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TableSalle map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TableSalle(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      places: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}places'],
      )!,
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
      ordre: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordre'],
      )!,
    );
  }

  @override
  $SalleTablesTable createAlias(String alias) {
    return $SalleTablesTable(attachedDatabase, alias);
  }
}

class TableSalle extends DataClass implements Insertable<TableSalle> {
  final String id;
  final String label;
  final int places;
  final bool actif;
  final int ordre;
  const TableSalle({
    required this.id,
    required this.label,
    required this.places,
    required this.actif,
    required this.ordre,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['label'] = Variable<String>(label);
    map['places'] = Variable<int>(places);
    map['actif'] = Variable<bool>(actif);
    map['ordre'] = Variable<int>(ordre);
    return map;
  }

  SalleTablesCompanion toCompanion(bool nullToAbsent) {
    return SalleTablesCompanion(
      id: Value(id),
      label: Value(label),
      places: Value(places),
      actif: Value(actif),
      ordre: Value(ordre),
    );
  }

  factory TableSalle.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TableSalle(
      id: serializer.fromJson<String>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      places: serializer.fromJson<int>(json['places']),
      actif: serializer.fromJson<bool>(json['actif']),
      ordre: serializer.fromJson<int>(json['ordre']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'label': serializer.toJson<String>(label),
      'places': serializer.toJson<int>(places),
      'actif': serializer.toJson<bool>(actif),
      'ordre': serializer.toJson<int>(ordre),
    };
  }

  TableSalle copyWith({
    String? id,
    String? label,
    int? places,
    bool? actif,
    int? ordre,
  }) => TableSalle(
    id: id ?? this.id,
    label: label ?? this.label,
    places: places ?? this.places,
    actif: actif ?? this.actif,
    ordre: ordre ?? this.ordre,
  );
  TableSalle copyWithCompanion(SalleTablesCompanion data) {
    return TableSalle(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      places: data.places.present ? data.places.value : this.places,
      actif: data.actif.present ? data.actif.value : this.actif,
      ordre: data.ordre.present ? data.ordre.value : this.ordre,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TableSalle(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('places: $places, ')
          ..write('actif: $actif, ')
          ..write('ordre: $ordre')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, label, places, actif, ordre);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TableSalle &&
          other.id == this.id &&
          other.label == this.label &&
          other.places == this.places &&
          other.actif == this.actif &&
          other.ordre == this.ordre);
}

class SalleTablesCompanion extends UpdateCompanion<TableSalle> {
  final Value<String> id;
  final Value<String> label;
  final Value<int> places;
  final Value<bool> actif;
  final Value<int> ordre;
  final Value<int> rowid;
  const SalleTablesCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.places = const Value.absent(),
    this.actif = const Value.absent(),
    this.ordre = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SalleTablesCompanion.insert({
    required String id,
    required String label,
    this.places = const Value.absent(),
    this.actif = const Value.absent(),
    this.ordre = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       label = Value(label);
  static Insertable<TableSalle> custom({
    Expression<String>? id,
    Expression<String>? label,
    Expression<int>? places,
    Expression<bool>? actif,
    Expression<int>? ordre,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (places != null) 'places': places,
      if (actif != null) 'actif': actif,
      if (ordre != null) 'ordre': ordre,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SalleTablesCompanion copyWith({
    Value<String>? id,
    Value<String>? label,
    Value<int>? places,
    Value<bool>? actif,
    Value<int>? ordre,
    Value<int>? rowid,
  }) {
    return SalleTablesCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      places: places ?? this.places,
      actif: actif ?? this.actif,
      ordre: ordre ?? this.ordre,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (places.present) {
      map['places'] = Variable<int>(places.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (ordre.present) {
      map['ordre'] = Variable<int>(ordre.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SalleTablesCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('places: $places, ')
          ..write('actif: $actif, ')
          ..write('ordre: $ordre, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Categorie> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordreMeta = const VerificationMeta('ordre');
  @override
  late final GeneratedColumn<int> ordre = GeneratedColumn<int>(
    'ordre',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _couleurMeta = const VerificationMeta(
    'couleur',
  );
  @override
  late final GeneratedColumn<int> couleur = GeneratedColumn<int>(
    'couleur',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, nom, ordre, actif, couleur];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Categorie> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('ordre')) {
      context.handle(
        _ordreMeta,
        ordre.isAcceptableOrUnknown(data['ordre']!, _ordreMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    if (data.containsKey('couleur')) {
      context.handle(
        _couleurMeta,
        couleur.isAcceptableOrUnknown(data['couleur']!, _couleurMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Categorie map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Categorie(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      ordre: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordre'],
      )!,
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
      couleur: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}couleur'],
      ),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Categorie extends DataClass implements Insertable<Categorie> {
  final String id;
  final String nom;
  final int ordre;
  final bool actif;

  /// Couleur de la touche (ARGB), réglable par le restaurant.
  final int? couleur;
  const Categorie({
    required this.id,
    required this.nom,
    required this.ordre,
    required this.actif,
    this.couleur,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['ordre'] = Variable<int>(ordre);
    map['actif'] = Variable<bool>(actif);
    if (!nullToAbsent || couleur != null) {
      map['couleur'] = Variable<int>(couleur);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      nom: Value(nom),
      ordre: Value(ordre),
      actif: Value(actif),
      couleur: couleur == null && nullToAbsent
          ? const Value.absent()
          : Value(couleur),
    );
  }

  factory Categorie.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Categorie(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      ordre: serializer.fromJson<int>(json['ordre']),
      actif: serializer.fromJson<bool>(json['actif']),
      couleur: serializer.fromJson<int?>(json['couleur']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'ordre': serializer.toJson<int>(ordre),
      'actif': serializer.toJson<bool>(actif),
      'couleur': serializer.toJson<int?>(couleur),
    };
  }

  Categorie copyWith({
    String? id,
    String? nom,
    int? ordre,
    bool? actif,
    Value<int?> couleur = const Value.absent(),
  }) => Categorie(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    ordre: ordre ?? this.ordre,
    actif: actif ?? this.actif,
    couleur: couleur.present ? couleur.value : this.couleur,
  );
  Categorie copyWithCompanion(CategoriesCompanion data) {
    return Categorie(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      ordre: data.ordre.present ? data.ordre.value : this.ordre,
      actif: data.actif.present ? data.actif.value : this.actif,
      couleur: data.couleur.present ? data.couleur.value : this.couleur,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Categorie(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('ordre: $ordre, ')
          ..write('actif: $actif, ')
          ..write('couleur: $couleur')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nom, ordre, actif, couleur);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Categorie &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.ordre == this.ordre &&
          other.actif == this.actif &&
          other.couleur == this.couleur);
}

class CategoriesCompanion extends UpdateCompanion<Categorie> {
  final Value<String> id;
  final Value<String> nom;
  final Value<int> ordre;
  final Value<bool> actif;
  final Value<int?> couleur;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.ordre = const Value.absent(),
    this.actif = const Value.absent(),
    this.couleur = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String nom,
    this.ordre = const Value.absent(),
    this.actif = const Value.absent(),
    this.couleur = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom);
  static Insertable<Categorie> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<int>? ordre,
    Expression<bool>? actif,
    Expression<int>? couleur,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (ordre != null) 'ordre': ordre,
      if (actif != null) 'actif': actif,
      if (couleur != null) 'couleur': couleur,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<int>? ordre,
    Value<bool>? actif,
    Value<int?>? couleur,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      ordre: ordre ?? this.ordre,
      actif: actif ?? this.actif,
      couleur: couleur ?? this.couleur,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (ordre.present) {
      map['ordre'] = Variable<int>(ordre.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (couleur.present) {
      map['couleur'] = Variable<int>(couleur.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('ordre: $ordre, ')
          ..write('actif: $actif, ')
          ..write('couleur: $couleur, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductsTable extends Products with TableInfo<$ProductsTable, Produit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categorieIdMeta = const VerificationMeta(
    'categorieId',
  );
  @override
  late final GeneratedColumn<String> categorieId = GeneratedColumn<String>(
    'categorie_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prixMeta = const VerificationMeta('prix');
  @override
  late final GeneratedColumn<int> prix = GeneratedColumn<int>(
    'prix',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prixPromoMeta = const VerificationMeta(
    'prixPromo',
  );
  @override
  late final GeneratedColumn<int> prixPromo = GeneratedColumn<int>(
    'prix_promo',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tauxTvaMeta = const VerificationMeta(
    'tauxTva',
  );
  @override
  late final GeneratedColumn<int> tauxTva = GeneratedColumn<int>(
    'taux_tva',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _disponibleMeta = const VerificationMeta(
    'disponible',
  );
  @override
  late final GeneratedColumn<bool> disponible = GeneratedColumn<bool>(
    'disponible',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("disponible" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _ordreMeta = const VerificationMeta('ordre');
  @override
  late final GeneratedColumn<int> ordre = GeneratedColumn<int>(
    'ordre',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _variantesMeta = const VerificationMeta(
    'variantes',
  );
  @override
  late final GeneratedColumn<String> variantes = GeneratedColumn<String>(
    'variantes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _supplementsMeta = const VerificationMeta(
    'supplements',
  );
  @override
  late final GeneratedColumn<String> supplements = GeneratedColumn<String>(
    'supplements',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    categorieId,
    nom,
    prix,
    prixPromo,
    tauxTva,
    disponible,
    ordre,
    variantes,
    supplements,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'products';
  @override
  VerificationContext validateIntegrity(
    Insertable<Produit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('categorie_id')) {
      context.handle(
        _categorieIdMeta,
        categorieId.isAcceptableOrUnknown(
          data['categorie_id']!,
          _categorieIdMeta,
        ),
      );
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('prix')) {
      context.handle(
        _prixMeta,
        prix.isAcceptableOrUnknown(data['prix']!, _prixMeta),
      );
    } else if (isInserting) {
      context.missing(_prixMeta);
    }
    if (data.containsKey('prix_promo')) {
      context.handle(
        _prixPromoMeta,
        prixPromo.isAcceptableOrUnknown(data['prix_promo']!, _prixPromoMeta),
      );
    }
    if (data.containsKey('taux_tva')) {
      context.handle(
        _tauxTvaMeta,
        tauxTva.isAcceptableOrUnknown(data['taux_tva']!, _tauxTvaMeta),
      );
    }
    if (data.containsKey('disponible')) {
      context.handle(
        _disponibleMeta,
        disponible.isAcceptableOrUnknown(data['disponible']!, _disponibleMeta),
      );
    }
    if (data.containsKey('ordre')) {
      context.handle(
        _ordreMeta,
        ordre.isAcceptableOrUnknown(data['ordre']!, _ordreMeta),
      );
    }
    if (data.containsKey('variantes')) {
      context.handle(
        _variantesMeta,
        variantes.isAcceptableOrUnknown(data['variantes']!, _variantesMeta),
      );
    }
    if (data.containsKey('supplements')) {
      context.handle(
        _supplementsMeta,
        supplements.isAcceptableOrUnknown(
          data['supplements']!,
          _supplementsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Produit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Produit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      categorieId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categorie_id'],
      ),
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      prix: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prix'],
      )!,
      prixPromo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prix_promo'],
      ),
      tauxTva: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}taux_tva'],
      ),
      disponible: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}disponible'],
      )!,
      ordre: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordre'],
      )!,
      variantes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variantes'],
      )!,
      supplements: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supplements'],
      )!,
    );
  }

  @override
  $ProductsTable createAlias(String alias) {
    return $ProductsTable(attachedDatabase, alias);
  }
}

class Produit extends DataClass implements Insertable<Produit> {
  final String id;
  final String? categorieId;
  final String nom;
  final int prix;

  /// `promo_price` : prix d'offre, ignoré s'il n'est pas strictement inférieur.
  final int? prixPromo;

  /// `tva_taux` : NULL = taux par défaut du restaurant.
  final int? tauxTva;
  final bool disponible;
  final int ordre;

  /// Types au choix (`products.variants`) : liste JSON de libellés. Le choix
  /// s'écrit dans la note de la ligne, sans effet sur le prix.
  final String variantes;

  /// Suppléments (`products.supplements`) : JSON `[{"name": "Nutella", "price": 2}]`.
  /// Leur prix s'ajoute au prix unitaire, leur nom rejoint la note.
  final String supplements;
  const Produit({
    required this.id,
    this.categorieId,
    required this.nom,
    required this.prix,
    this.prixPromo,
    this.tauxTva,
    required this.disponible,
    required this.ordre,
    required this.variantes,
    required this.supplements,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || categorieId != null) {
      map['categorie_id'] = Variable<String>(categorieId);
    }
    map['nom'] = Variable<String>(nom);
    map['prix'] = Variable<int>(prix);
    if (!nullToAbsent || prixPromo != null) {
      map['prix_promo'] = Variable<int>(prixPromo);
    }
    if (!nullToAbsent || tauxTva != null) {
      map['taux_tva'] = Variable<int>(tauxTva);
    }
    map['disponible'] = Variable<bool>(disponible);
    map['ordre'] = Variable<int>(ordre);
    map['variantes'] = Variable<String>(variantes);
    map['supplements'] = Variable<String>(supplements);
    return map;
  }

  ProductsCompanion toCompanion(bool nullToAbsent) {
    return ProductsCompanion(
      id: Value(id),
      categorieId: categorieId == null && nullToAbsent
          ? const Value.absent()
          : Value(categorieId),
      nom: Value(nom),
      prix: Value(prix),
      prixPromo: prixPromo == null && nullToAbsent
          ? const Value.absent()
          : Value(prixPromo),
      tauxTva: tauxTva == null && nullToAbsent
          ? const Value.absent()
          : Value(tauxTva),
      disponible: Value(disponible),
      ordre: Value(ordre),
      variantes: Value(variantes),
      supplements: Value(supplements),
    );
  }

  factory Produit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Produit(
      id: serializer.fromJson<String>(json['id']),
      categorieId: serializer.fromJson<String?>(json['categorieId']),
      nom: serializer.fromJson<String>(json['nom']),
      prix: serializer.fromJson<int>(json['prix']),
      prixPromo: serializer.fromJson<int?>(json['prixPromo']),
      tauxTva: serializer.fromJson<int?>(json['tauxTva']),
      disponible: serializer.fromJson<bool>(json['disponible']),
      ordre: serializer.fromJson<int>(json['ordre']),
      variantes: serializer.fromJson<String>(json['variantes']),
      supplements: serializer.fromJson<String>(json['supplements']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'categorieId': serializer.toJson<String?>(categorieId),
      'nom': serializer.toJson<String>(nom),
      'prix': serializer.toJson<int>(prix),
      'prixPromo': serializer.toJson<int?>(prixPromo),
      'tauxTva': serializer.toJson<int?>(tauxTva),
      'disponible': serializer.toJson<bool>(disponible),
      'ordre': serializer.toJson<int>(ordre),
      'variantes': serializer.toJson<String>(variantes),
      'supplements': serializer.toJson<String>(supplements),
    };
  }

  Produit copyWith({
    String? id,
    Value<String?> categorieId = const Value.absent(),
    String? nom,
    int? prix,
    Value<int?> prixPromo = const Value.absent(),
    Value<int?> tauxTva = const Value.absent(),
    bool? disponible,
    int? ordre,
    String? variantes,
    String? supplements,
  }) => Produit(
    id: id ?? this.id,
    categorieId: categorieId.present ? categorieId.value : this.categorieId,
    nom: nom ?? this.nom,
    prix: prix ?? this.prix,
    prixPromo: prixPromo.present ? prixPromo.value : this.prixPromo,
    tauxTva: tauxTva.present ? tauxTva.value : this.tauxTva,
    disponible: disponible ?? this.disponible,
    ordre: ordre ?? this.ordre,
    variantes: variantes ?? this.variantes,
    supplements: supplements ?? this.supplements,
  );
  Produit copyWithCompanion(ProductsCompanion data) {
    return Produit(
      id: data.id.present ? data.id.value : this.id,
      categorieId: data.categorieId.present
          ? data.categorieId.value
          : this.categorieId,
      nom: data.nom.present ? data.nom.value : this.nom,
      prix: data.prix.present ? data.prix.value : this.prix,
      prixPromo: data.prixPromo.present ? data.prixPromo.value : this.prixPromo,
      tauxTva: data.tauxTva.present ? data.tauxTva.value : this.tauxTva,
      disponible: data.disponible.present
          ? data.disponible.value
          : this.disponible,
      ordre: data.ordre.present ? data.ordre.value : this.ordre,
      variantes: data.variantes.present ? data.variantes.value : this.variantes,
      supplements: data.supplements.present
          ? data.supplements.value
          : this.supplements,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Produit(')
          ..write('id: $id, ')
          ..write('categorieId: $categorieId, ')
          ..write('nom: $nom, ')
          ..write('prix: $prix, ')
          ..write('prixPromo: $prixPromo, ')
          ..write('tauxTva: $tauxTva, ')
          ..write('disponible: $disponible, ')
          ..write('ordre: $ordre, ')
          ..write('variantes: $variantes, ')
          ..write('supplements: $supplements')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    categorieId,
    nom,
    prix,
    prixPromo,
    tauxTva,
    disponible,
    ordre,
    variantes,
    supplements,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Produit &&
          other.id == this.id &&
          other.categorieId == this.categorieId &&
          other.nom == this.nom &&
          other.prix == this.prix &&
          other.prixPromo == this.prixPromo &&
          other.tauxTva == this.tauxTva &&
          other.disponible == this.disponible &&
          other.ordre == this.ordre &&
          other.variantes == this.variantes &&
          other.supplements == this.supplements);
}

class ProductsCompanion extends UpdateCompanion<Produit> {
  final Value<String> id;
  final Value<String?> categorieId;
  final Value<String> nom;
  final Value<int> prix;
  final Value<int?> prixPromo;
  final Value<int?> tauxTva;
  final Value<bool> disponible;
  final Value<int> ordre;
  final Value<String> variantes;
  final Value<String> supplements;
  final Value<int> rowid;
  const ProductsCompanion({
    this.id = const Value.absent(),
    this.categorieId = const Value.absent(),
    this.nom = const Value.absent(),
    this.prix = const Value.absent(),
    this.prixPromo = const Value.absent(),
    this.tauxTva = const Value.absent(),
    this.disponible = const Value.absent(),
    this.ordre = const Value.absent(),
    this.variantes = const Value.absent(),
    this.supplements = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductsCompanion.insert({
    required String id,
    this.categorieId = const Value.absent(),
    required String nom,
    required int prix,
    this.prixPromo = const Value.absent(),
    this.tauxTva = const Value.absent(),
    this.disponible = const Value.absent(),
    this.ordre = const Value.absent(),
    this.variantes = const Value.absent(),
    this.supplements = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom),
       prix = Value(prix);
  static Insertable<Produit> custom({
    Expression<String>? id,
    Expression<String>? categorieId,
    Expression<String>? nom,
    Expression<int>? prix,
    Expression<int>? prixPromo,
    Expression<int>? tauxTva,
    Expression<bool>? disponible,
    Expression<int>? ordre,
    Expression<String>? variantes,
    Expression<String>? supplements,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (categorieId != null) 'categorie_id': categorieId,
      if (nom != null) 'nom': nom,
      if (prix != null) 'prix': prix,
      if (prixPromo != null) 'prix_promo': prixPromo,
      if (tauxTva != null) 'taux_tva': tauxTva,
      if (disponible != null) 'disponible': disponible,
      if (ordre != null) 'ordre': ordre,
      if (variantes != null) 'variantes': variantes,
      if (supplements != null) 'supplements': supplements,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductsCompanion copyWith({
    Value<String>? id,
    Value<String?>? categorieId,
    Value<String>? nom,
    Value<int>? prix,
    Value<int?>? prixPromo,
    Value<int?>? tauxTva,
    Value<bool>? disponible,
    Value<int>? ordre,
    Value<String>? variantes,
    Value<String>? supplements,
    Value<int>? rowid,
  }) {
    return ProductsCompanion(
      id: id ?? this.id,
      categorieId: categorieId ?? this.categorieId,
      nom: nom ?? this.nom,
      prix: prix ?? this.prix,
      prixPromo: prixPromo ?? this.prixPromo,
      tauxTva: tauxTva ?? this.tauxTva,
      disponible: disponible ?? this.disponible,
      ordre: ordre ?? this.ordre,
      variantes: variantes ?? this.variantes,
      supplements: supplements ?? this.supplements,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (categorieId.present) {
      map['categorie_id'] = Variable<String>(categorieId.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (prix.present) {
      map['prix'] = Variable<int>(prix.value);
    }
    if (prixPromo.present) {
      map['prix_promo'] = Variable<int>(prixPromo.value);
    }
    if (tauxTva.present) {
      map['taux_tva'] = Variable<int>(tauxTva.value);
    }
    if (disponible.present) {
      map['disponible'] = Variable<bool>(disponible.value);
    }
    if (ordre.present) {
      map['ordre'] = Variable<int>(ordre.value);
    }
    if (variantes.present) {
      map['variantes'] = Variable<String>(variantes.value);
    }
    if (supplements.present) {
      map['supplements'] = Variable<String>(supplements.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsCompanion(')
          ..write('id: $id, ')
          ..write('categorieId: $categorieId, ')
          ..write('nom: $nom, ')
          ..write('prix: $prix, ')
          ..write('prixPromo: $prixPromo, ')
          ..write('tauxTva: $tauxTva, ')
          ..write('disponible: $disponible, ')
          ..write('ordre: $ordre, ')
          ..write('variantes: $variantes, ')
          ..write('supplements: $supplements, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ServersTable extends Servers with TableInfo<$ServersTable, Personnel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('serveur'),
  );
  static const VerificationMeta _pinHashMeta = const VerificationMeta(
    'pinHash',
  );
  @override
  late final GeneratedColumn<String> pinHash = GeneratedColumn<String>(
    'pin_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [id, nom, role, pinHash, actif];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'servers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Personnel> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    }
    if (data.containsKey('pin_hash')) {
      context.handle(
        _pinHashMeta,
        pinHash.isAcceptableOrUnknown(data['pin_hash']!, _pinHashMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Personnel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Personnel(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      pinHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pin_hash'],
      ),
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
    );
  }

  @override
  $ServersTable createAlias(String alias) {
    return $ServersTable(attachedDatabase, alias);
  }
}

class Personnel extends DataClass implements Insertable<Personnel> {
  final String id;
  final String nom;
  final String role;
  final String? pinHash;
  final bool actif;
  const Personnel({
    required this.id,
    required this.nom,
    required this.role,
    this.pinHash,
    required this.actif,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['role'] = Variable<String>(role);
    if (!nullToAbsent || pinHash != null) {
      map['pin_hash'] = Variable<String>(pinHash);
    }
    map['actif'] = Variable<bool>(actif);
    return map;
  }

  ServersCompanion toCompanion(bool nullToAbsent) {
    return ServersCompanion(
      id: Value(id),
      nom: Value(nom),
      role: Value(role),
      pinHash: pinHash == null && nullToAbsent
          ? const Value.absent()
          : Value(pinHash),
      actif: Value(actif),
    );
  }

  factory Personnel.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Personnel(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      role: serializer.fromJson<String>(json['role']),
      pinHash: serializer.fromJson<String?>(json['pinHash']),
      actif: serializer.fromJson<bool>(json['actif']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'role': serializer.toJson<String>(role),
      'pinHash': serializer.toJson<String?>(pinHash),
      'actif': serializer.toJson<bool>(actif),
    };
  }

  Personnel copyWith({
    String? id,
    String? nom,
    String? role,
    Value<String?> pinHash = const Value.absent(),
    bool? actif,
  }) => Personnel(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    role: role ?? this.role,
    pinHash: pinHash.present ? pinHash.value : this.pinHash,
    actif: actif ?? this.actif,
  );
  Personnel copyWithCompanion(ServersCompanion data) {
    return Personnel(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      role: data.role.present ? data.role.value : this.role,
      pinHash: data.pinHash.present ? data.pinHash.value : this.pinHash,
      actif: data.actif.present ? data.actif.value : this.actif,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Personnel(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('role: $role, ')
          ..write('pinHash: $pinHash, ')
          ..write('actif: $actif')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nom, role, pinHash, actif);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Personnel &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.role == this.role &&
          other.pinHash == this.pinHash &&
          other.actif == this.actif);
}

class ServersCompanion extends UpdateCompanion<Personnel> {
  final Value<String> id;
  final Value<String> nom;
  final Value<String> role;
  final Value<String?> pinHash;
  final Value<bool> actif;
  final Value<int> rowid;
  const ServersCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.role = const Value.absent(),
    this.pinHash = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ServersCompanion.insert({
    required String id,
    required String nom,
    this.role = const Value.absent(),
    this.pinHash = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom);
  static Insertable<Personnel> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<String>? role,
    Expression<String>? pinHash,
    Expression<bool>? actif,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (role != null) 'role': role,
      if (pinHash != null) 'pin_hash': pinHash,
      if (actif != null) 'actif': actif,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ServersCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<String>? role,
    Value<String?>? pinHash,
    Value<bool>? actif,
    Value<int>? rowid,
  }) {
    return ServersCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      role: role ?? this.role,
      pinHash: pinHash ?? this.pinHash,
      actif: actif ?? this.actif,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (pinHash.present) {
      map['pin_hash'] = Variable<String>(pinHash.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServersCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('role: $role, ')
          ..write('pinHash: $pinHash, ')
          ..write('actif: $actif, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HappyHoursTable extends HappyHours
    with TableInfo<$HappyHoursTable, PlageHappyHourLocale> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HappyHoursTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _joursMeta = const VerificationMeta('jours');
  @override
  late final GeneratedColumn<String> jours = GeneratedColumn<String>(
    'jours',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _debutMeta = const VerificationMeta('debut');
  @override
  late final GeneratedColumn<String> debut = GeneratedColumn<String>(
    'debut',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finMeta = const VerificationMeta('fin');
  @override
  late final GeneratedColumn<String> fin = GeneratedColumn<String>(
    'fin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pourcentMeta = const VerificationMeta(
    'pourcent',
  );
  @override
  late final GeneratedColumn<int> pourcent = GeneratedColumn<int>(
    'pourcent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriesMeta = const VerificationMeta(
    'categories',
  );
  @override
  late final GeneratedColumn<String> categories = GeneratedColumn<String>(
    'categories',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nom,
    jours,
    debut,
    fin,
    pourcent,
    categories,
    actif,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'happy_hours';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlageHappyHourLocale> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('jours')) {
      context.handle(
        _joursMeta,
        jours.isAcceptableOrUnknown(data['jours']!, _joursMeta),
      );
    }
    if (data.containsKey('debut')) {
      context.handle(
        _debutMeta,
        debut.isAcceptableOrUnknown(data['debut']!, _debutMeta),
      );
    } else if (isInserting) {
      context.missing(_debutMeta);
    }
    if (data.containsKey('fin')) {
      context.handle(
        _finMeta,
        fin.isAcceptableOrUnknown(data['fin']!, _finMeta),
      );
    } else if (isInserting) {
      context.missing(_finMeta);
    }
    if (data.containsKey('pourcent')) {
      context.handle(
        _pourcentMeta,
        pourcent.isAcceptableOrUnknown(data['pourcent']!, _pourcentMeta),
      );
    } else if (isInserting) {
      context.missing(_pourcentMeta);
    }
    if (data.containsKey('categories')) {
      context.handle(
        _categoriesMeta,
        categories.isAcceptableOrUnknown(data['categories']!, _categoriesMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlageHappyHourLocale map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlageHappyHourLocale(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      jours: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jours'],
      )!,
      debut: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}debut'],
      )!,
      fin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fin'],
      )!,
      pourcent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pourcent'],
      )!,
      categories: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categories'],
      )!,
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
    );
  }

  @override
  $HappyHoursTable createAlias(String alias) {
    return $HappyHoursTable(attachedDatabase, alias);
  }
}

class PlageHappyHourLocale extends DataClass
    implements Insertable<PlageHappyHourLocale> {
  final String id;
  final String nom;

  /// Jours 0 (dimanche) … 6, séparés par des virgules. Vide = tous les jours.
  final String jours;
  final String debut;
  final String fin;
  final int pourcent;

  /// Identifiants de catégories séparés par des virgules. Vide = toutes.
  final String categories;
  final bool actif;
  const PlageHappyHourLocale({
    required this.id,
    required this.nom,
    required this.jours,
    required this.debut,
    required this.fin,
    required this.pourcent,
    required this.categories,
    required this.actif,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['jours'] = Variable<String>(jours);
    map['debut'] = Variable<String>(debut);
    map['fin'] = Variable<String>(fin);
    map['pourcent'] = Variable<int>(pourcent);
    map['categories'] = Variable<String>(categories);
    map['actif'] = Variable<bool>(actif);
    return map;
  }

  HappyHoursCompanion toCompanion(bool nullToAbsent) {
    return HappyHoursCompanion(
      id: Value(id),
      nom: Value(nom),
      jours: Value(jours),
      debut: Value(debut),
      fin: Value(fin),
      pourcent: Value(pourcent),
      categories: Value(categories),
      actif: Value(actif),
    );
  }

  factory PlageHappyHourLocale.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlageHappyHourLocale(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      jours: serializer.fromJson<String>(json['jours']),
      debut: serializer.fromJson<String>(json['debut']),
      fin: serializer.fromJson<String>(json['fin']),
      pourcent: serializer.fromJson<int>(json['pourcent']),
      categories: serializer.fromJson<String>(json['categories']),
      actif: serializer.fromJson<bool>(json['actif']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'jours': serializer.toJson<String>(jours),
      'debut': serializer.toJson<String>(debut),
      'fin': serializer.toJson<String>(fin),
      'pourcent': serializer.toJson<int>(pourcent),
      'categories': serializer.toJson<String>(categories),
      'actif': serializer.toJson<bool>(actif),
    };
  }

  PlageHappyHourLocale copyWith({
    String? id,
    String? nom,
    String? jours,
    String? debut,
    String? fin,
    int? pourcent,
    String? categories,
    bool? actif,
  }) => PlageHappyHourLocale(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    jours: jours ?? this.jours,
    debut: debut ?? this.debut,
    fin: fin ?? this.fin,
    pourcent: pourcent ?? this.pourcent,
    categories: categories ?? this.categories,
    actif: actif ?? this.actif,
  );
  PlageHappyHourLocale copyWithCompanion(HappyHoursCompanion data) {
    return PlageHappyHourLocale(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      jours: data.jours.present ? data.jours.value : this.jours,
      debut: data.debut.present ? data.debut.value : this.debut,
      fin: data.fin.present ? data.fin.value : this.fin,
      pourcent: data.pourcent.present ? data.pourcent.value : this.pourcent,
      categories: data.categories.present
          ? data.categories.value
          : this.categories,
      actif: data.actif.present ? data.actif.value : this.actif,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlageHappyHourLocale(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('jours: $jours, ')
          ..write('debut: $debut, ')
          ..write('fin: $fin, ')
          ..write('pourcent: $pourcent, ')
          ..write('categories: $categories, ')
          ..write('actif: $actif')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, nom, jours, debut, fin, pourcent, categories, actif);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlageHappyHourLocale &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.jours == this.jours &&
          other.debut == this.debut &&
          other.fin == this.fin &&
          other.pourcent == this.pourcent &&
          other.categories == this.categories &&
          other.actif == this.actif);
}

class HappyHoursCompanion extends UpdateCompanion<PlageHappyHourLocale> {
  final Value<String> id;
  final Value<String> nom;
  final Value<String> jours;
  final Value<String> debut;
  final Value<String> fin;
  final Value<int> pourcent;
  final Value<String> categories;
  final Value<bool> actif;
  final Value<int> rowid;
  const HappyHoursCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.jours = const Value.absent(),
    this.debut = const Value.absent(),
    this.fin = const Value.absent(),
    this.pourcent = const Value.absent(),
    this.categories = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HappyHoursCompanion.insert({
    required String id,
    required String nom,
    this.jours = const Value.absent(),
    required String debut,
    required String fin,
    required int pourcent,
    this.categories = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom),
       debut = Value(debut),
       fin = Value(fin),
       pourcent = Value(pourcent);
  static Insertable<PlageHappyHourLocale> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<String>? jours,
    Expression<String>? debut,
    Expression<String>? fin,
    Expression<int>? pourcent,
    Expression<String>? categories,
    Expression<bool>? actif,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (jours != null) 'jours': jours,
      if (debut != null) 'debut': debut,
      if (fin != null) 'fin': fin,
      if (pourcent != null) 'pourcent': pourcent,
      if (categories != null) 'categories': categories,
      if (actif != null) 'actif': actif,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HappyHoursCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<String>? jours,
    Value<String>? debut,
    Value<String>? fin,
    Value<int>? pourcent,
    Value<String>? categories,
    Value<bool>? actif,
    Value<int>? rowid,
  }) {
    return HappyHoursCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      jours: jours ?? this.jours,
      debut: debut ?? this.debut,
      fin: fin ?? this.fin,
      pourcent: pourcent ?? this.pourcent,
      categories: categories ?? this.categories,
      actif: actif ?? this.actif,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (jours.present) {
      map['jours'] = Variable<String>(jours.value);
    }
    if (debut.present) {
      map['debut'] = Variable<String>(debut.value);
    }
    if (fin.present) {
      map['fin'] = Variable<String>(fin.value);
    }
    if (pourcent.present) {
      map['pourcent'] = Variable<int>(pourcent.value);
    }
    if (categories.present) {
      map['categories'] = Variable<String>(categories.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HappyHoursCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('jours: $jours, ')
          ..write('debut: $debut, ')
          ..write('fin: $fin, ')
          ..write('pourcent: $pourcent, ')
          ..write('categories: $categories, ')
          ..write('actif: $actif, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrdersTable extends Orders with TableInfo<$OrdersTable, Commande> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrdersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tableIdMeta = const VerificationMeta(
    'tableId',
  );
  @override
  late final GeneratedColumn<String> tableId = GeneratedColumn<String>(
    'table_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tables (id)',
    ),
  );
  static const VerificationMeta _serveurIdMeta = const VerificationMeta(
    'serveurId',
  );
  @override
  late final GeneratedColumn<String> serveurId = GeneratedColumn<String>(
    'serveur_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES servers (id)',
    ),
  );
  static const VerificationMeta _numeroMeta = const VerificationMeta('numero');
  @override
  late final GeneratedColumn<int> numero = GeneratedColumn<int>(
    'numero',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statutMeta = const VerificationMeta('statut');
  @override
  late final GeneratedColumn<String> statut = GeneratedColumn<String>(
    'statut',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('confirmed'),
  );
  static const VerificationMeta _statutPaiementMeta = const VerificationMeta(
    'statutPaiement',
  );
  @override
  late final GeneratedColumn<String> statutPaiement = GeneratedColumn<String>(
    'statut_paiement',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unpaid'),
  );
  static const VerificationMeta _canalMeta = const VerificationMeta('canal');
  @override
  late final GeneratedColumn<String> canal = GeneratedColumn<String>(
    'canal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('sur_place'),
  );
  static const VerificationMeta _couvertsMeta = const VerificationMeta(
    'couverts',
  );
  @override
  late final GeneratedColumn<int> couverts = GeneratedColumn<int>(
    'couverts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _remiseMontantMeta = const VerificationMeta(
    'remiseMontant',
  );
  @override
  late final GeneratedColumn<int> remiseMontant = GeneratedColumn<int>(
    'remise_montant',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _remiseMotifMeta = const VerificationMeta(
    'remiseMotif',
  );
  @override
  late final GeneratedColumn<String> remiseMotif = GeneratedColumn<String>(
    'remise_motif',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fraisLivraisonMeta = const VerificationMeta(
    'fraisLivraison',
  );
  @override
  late final GeneratedColumn<int> fraisLivraison = GeneratedColumn<int>(
    'frais_livraison',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _adresseLivraisonMeta = const VerificationMeta(
    'adresseLivraison',
  );
  @override
  late final GeneratedColumn<String> adresseLivraison = GeneratedColumn<String>(
    'adresse_livraison',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _origineMeta = const VerificationMeta(
    'origine',
  );
  @override
  late final GeneratedColumn<String> origine = GeneratedColumn<String>(
    'origine',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('caisse'),
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soumisLeMeta = const VerificationMeta(
    'soumisLe',
  );
  @override
  late final GeneratedColumn<DateTime> soumisLe = GeneratedColumn<DateTime>(
    'soumis_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confirmeLeMeta = const VerificationMeta(
    'confirmeLe',
  );
  @override
  late final GeneratedColumn<DateTime> confirmeLe = GeneratedColumn<DateTime>(
    'confirme_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preparationLeMeta = const VerificationMeta(
    'preparationLe',
  );
  @override
  late final GeneratedColumn<DateTime> preparationLe =
      GeneratedColumn<DateTime>(
        'preparation_le',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _serviLeMeta = const VerificationMeta(
    'serviLe',
  );
  @override
  late final GeneratedColumn<DateTime> serviLe = GeneratedColumn<DateTime>(
    'servi_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payeLeMeta = const VerificationMeta('payeLe');
  @override
  late final GeneratedColumn<DateTime> payeLe = GeneratedColumn<DateTime>(
    'paye_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _annuleLeMeta = const VerificationMeta(
    'annuleLe',
  );
  @override
  late final GeneratedColumn<DateTime> annuleLe = GeneratedColumn<DateTime>(
    'annule_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tableId,
    serveurId,
    numero,
    statut,
    statutPaiement,
    canal,
    couverts,
    remiseMontant,
    remiseMotif,
    fraisLivraison,
    adresseLivraison,
    origine,
    total,
    creeLe,
    soumisLe,
    confirmeLe,
    preparationLe,
    serviLe,
    payeLe,
    annuleLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'orders';
  @override
  VerificationContext validateIntegrity(
    Insertable<Commande> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('table_id')) {
      context.handle(
        _tableIdMeta,
        tableId.isAcceptableOrUnknown(data['table_id']!, _tableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tableIdMeta);
    }
    if (data.containsKey('serveur_id')) {
      context.handle(
        _serveurIdMeta,
        serveurId.isAcceptableOrUnknown(data['serveur_id']!, _serveurIdMeta),
      );
    }
    if (data.containsKey('numero')) {
      context.handle(
        _numeroMeta,
        numero.isAcceptableOrUnknown(data['numero']!, _numeroMeta),
      );
    } else if (isInserting) {
      context.missing(_numeroMeta);
    }
    if (data.containsKey('statut')) {
      context.handle(
        _statutMeta,
        statut.isAcceptableOrUnknown(data['statut']!, _statutMeta),
      );
    }
    if (data.containsKey('statut_paiement')) {
      context.handle(
        _statutPaiementMeta,
        statutPaiement.isAcceptableOrUnknown(
          data['statut_paiement']!,
          _statutPaiementMeta,
        ),
      );
    }
    if (data.containsKey('canal')) {
      context.handle(
        _canalMeta,
        canal.isAcceptableOrUnknown(data['canal']!, _canalMeta),
      );
    }
    if (data.containsKey('couverts')) {
      context.handle(
        _couvertsMeta,
        couverts.isAcceptableOrUnknown(data['couverts']!, _couvertsMeta),
      );
    }
    if (data.containsKey('remise_montant')) {
      context.handle(
        _remiseMontantMeta,
        remiseMontant.isAcceptableOrUnknown(
          data['remise_montant']!,
          _remiseMontantMeta,
        ),
      );
    }
    if (data.containsKey('remise_motif')) {
      context.handle(
        _remiseMotifMeta,
        remiseMotif.isAcceptableOrUnknown(
          data['remise_motif']!,
          _remiseMotifMeta,
        ),
      );
    }
    if (data.containsKey('frais_livraison')) {
      context.handle(
        _fraisLivraisonMeta,
        fraisLivraison.isAcceptableOrUnknown(
          data['frais_livraison']!,
          _fraisLivraisonMeta,
        ),
      );
    }
    if (data.containsKey('adresse_livraison')) {
      context.handle(
        _adresseLivraisonMeta,
        adresseLivraison.isAcceptableOrUnknown(
          data['adresse_livraison']!,
          _adresseLivraisonMeta,
        ),
      );
    }
    if (data.containsKey('origine')) {
      context.handle(
        _origineMeta,
        origine.isAcceptableOrUnknown(data['origine']!, _origineMeta),
      );
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    if (data.containsKey('soumis_le')) {
      context.handle(
        _soumisLeMeta,
        soumisLe.isAcceptableOrUnknown(data['soumis_le']!, _soumisLeMeta),
      );
    }
    if (data.containsKey('confirme_le')) {
      context.handle(
        _confirmeLeMeta,
        confirmeLe.isAcceptableOrUnknown(data['confirme_le']!, _confirmeLeMeta),
      );
    }
    if (data.containsKey('preparation_le')) {
      context.handle(
        _preparationLeMeta,
        preparationLe.isAcceptableOrUnknown(
          data['preparation_le']!,
          _preparationLeMeta,
        ),
      );
    }
    if (data.containsKey('servi_le')) {
      context.handle(
        _serviLeMeta,
        serviLe.isAcceptableOrUnknown(data['servi_le']!, _serviLeMeta),
      );
    }
    if (data.containsKey('paye_le')) {
      context.handle(
        _payeLeMeta,
        payeLe.isAcceptableOrUnknown(data['paye_le']!, _payeLeMeta),
      );
    }
    if (data.containsKey('annule_le')) {
      context.handle(
        _annuleLeMeta,
        annuleLe.isAcceptableOrUnknown(data['annule_le']!, _annuleLeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Commande map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Commande(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_id'],
      )!,
      serveurId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serveur_id'],
      ),
      numero: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}numero'],
      )!,
      statut: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statut'],
      )!,
      statutPaiement: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}statut_paiement'],
      )!,
      canal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}canal'],
      )!,
      couverts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}couverts'],
      )!,
      remiseMontant: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remise_montant'],
      )!,
      remiseMotif: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remise_motif'],
      ),
      fraisLivraison: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}frais_livraison'],
      )!,
      adresseLivraison: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adresse_livraison'],
      ),
      origine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origine'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
      soumisLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}soumis_le'],
      ),
      confirmeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}confirme_le'],
      ),
      preparationLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}preparation_le'],
      ),
      serviLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}servi_le'],
      ),
      payeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paye_le'],
      ),
      annuleLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}annule_le'],
      ),
    );
  }

  @override
  $OrdersTable createAlias(String alias) {
    return $OrdersTable(attachedDatabase, alias);
  }
}

class Commande extends DataClass implements Insertable<Commande> {
  final String id;
  final String tableId;
  final String? serveurId;

  /// Numéro de ticket, continu sur cette caisse.
  final int numero;
  final String statut;
  final String statutPaiement;
  final String canal;
  final int couverts;
  final int remiseMontant;
  final String? remiseMotif;
  final int fraisLivraison;
  final String? adresseLivraison;
  final String origine;

  /// Maintenu par [totalCommande] de guesto_core après chaque geste.
  final int total;
  final DateTime creeLe;
  final DateTime? soumisLe;
  final DateTime? confirmeLe;
  final DateTime? preparationLe;
  final DateTime? serviLe;
  final DateTime? payeLe;
  final DateTime? annuleLe;
  const Commande({
    required this.id,
    required this.tableId,
    this.serveurId,
    required this.numero,
    required this.statut,
    required this.statutPaiement,
    required this.canal,
    required this.couverts,
    required this.remiseMontant,
    this.remiseMotif,
    required this.fraisLivraison,
    this.adresseLivraison,
    required this.origine,
    required this.total,
    required this.creeLe,
    this.soumisLe,
    this.confirmeLe,
    this.preparationLe,
    this.serviLe,
    this.payeLe,
    this.annuleLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['table_id'] = Variable<String>(tableId);
    if (!nullToAbsent || serveurId != null) {
      map['serveur_id'] = Variable<String>(serveurId);
    }
    map['numero'] = Variable<int>(numero);
    map['statut'] = Variable<String>(statut);
    map['statut_paiement'] = Variable<String>(statutPaiement);
    map['canal'] = Variable<String>(canal);
    map['couverts'] = Variable<int>(couverts);
    map['remise_montant'] = Variable<int>(remiseMontant);
    if (!nullToAbsent || remiseMotif != null) {
      map['remise_motif'] = Variable<String>(remiseMotif);
    }
    map['frais_livraison'] = Variable<int>(fraisLivraison);
    if (!nullToAbsent || adresseLivraison != null) {
      map['adresse_livraison'] = Variable<String>(adresseLivraison);
    }
    map['origine'] = Variable<String>(origine);
    map['total'] = Variable<int>(total);
    map['cree_le'] = Variable<DateTime>(creeLe);
    if (!nullToAbsent || soumisLe != null) {
      map['soumis_le'] = Variable<DateTime>(soumisLe);
    }
    if (!nullToAbsent || confirmeLe != null) {
      map['confirme_le'] = Variable<DateTime>(confirmeLe);
    }
    if (!nullToAbsent || preparationLe != null) {
      map['preparation_le'] = Variable<DateTime>(preparationLe);
    }
    if (!nullToAbsent || serviLe != null) {
      map['servi_le'] = Variable<DateTime>(serviLe);
    }
    if (!nullToAbsent || payeLe != null) {
      map['paye_le'] = Variable<DateTime>(payeLe);
    }
    if (!nullToAbsent || annuleLe != null) {
      map['annule_le'] = Variable<DateTime>(annuleLe);
    }
    return map;
  }

  OrdersCompanion toCompanion(bool nullToAbsent) {
    return OrdersCompanion(
      id: Value(id),
      tableId: Value(tableId),
      serveurId: serveurId == null && nullToAbsent
          ? const Value.absent()
          : Value(serveurId),
      numero: Value(numero),
      statut: Value(statut),
      statutPaiement: Value(statutPaiement),
      canal: Value(canal),
      couverts: Value(couverts),
      remiseMontant: Value(remiseMontant),
      remiseMotif: remiseMotif == null && nullToAbsent
          ? const Value.absent()
          : Value(remiseMotif),
      fraisLivraison: Value(fraisLivraison),
      adresseLivraison: adresseLivraison == null && nullToAbsent
          ? const Value.absent()
          : Value(adresseLivraison),
      origine: Value(origine),
      total: Value(total),
      creeLe: Value(creeLe),
      soumisLe: soumisLe == null && nullToAbsent
          ? const Value.absent()
          : Value(soumisLe),
      confirmeLe: confirmeLe == null && nullToAbsent
          ? const Value.absent()
          : Value(confirmeLe),
      preparationLe: preparationLe == null && nullToAbsent
          ? const Value.absent()
          : Value(preparationLe),
      serviLe: serviLe == null && nullToAbsent
          ? const Value.absent()
          : Value(serviLe),
      payeLe: payeLe == null && nullToAbsent
          ? const Value.absent()
          : Value(payeLe),
      annuleLe: annuleLe == null && nullToAbsent
          ? const Value.absent()
          : Value(annuleLe),
    );
  }

  factory Commande.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Commande(
      id: serializer.fromJson<String>(json['id']),
      tableId: serializer.fromJson<String>(json['tableId']),
      serveurId: serializer.fromJson<String?>(json['serveurId']),
      numero: serializer.fromJson<int>(json['numero']),
      statut: serializer.fromJson<String>(json['statut']),
      statutPaiement: serializer.fromJson<String>(json['statutPaiement']),
      canal: serializer.fromJson<String>(json['canal']),
      couverts: serializer.fromJson<int>(json['couverts']),
      remiseMontant: serializer.fromJson<int>(json['remiseMontant']),
      remiseMotif: serializer.fromJson<String?>(json['remiseMotif']),
      fraisLivraison: serializer.fromJson<int>(json['fraisLivraison']),
      adresseLivraison: serializer.fromJson<String?>(json['adresseLivraison']),
      origine: serializer.fromJson<String>(json['origine']),
      total: serializer.fromJson<int>(json['total']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
      soumisLe: serializer.fromJson<DateTime?>(json['soumisLe']),
      confirmeLe: serializer.fromJson<DateTime?>(json['confirmeLe']),
      preparationLe: serializer.fromJson<DateTime?>(json['preparationLe']),
      serviLe: serializer.fromJson<DateTime?>(json['serviLe']),
      payeLe: serializer.fromJson<DateTime?>(json['payeLe']),
      annuleLe: serializer.fromJson<DateTime?>(json['annuleLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tableId': serializer.toJson<String>(tableId),
      'serveurId': serializer.toJson<String?>(serveurId),
      'numero': serializer.toJson<int>(numero),
      'statut': serializer.toJson<String>(statut),
      'statutPaiement': serializer.toJson<String>(statutPaiement),
      'canal': serializer.toJson<String>(canal),
      'couverts': serializer.toJson<int>(couverts),
      'remiseMontant': serializer.toJson<int>(remiseMontant),
      'remiseMotif': serializer.toJson<String?>(remiseMotif),
      'fraisLivraison': serializer.toJson<int>(fraisLivraison),
      'adresseLivraison': serializer.toJson<String?>(adresseLivraison),
      'origine': serializer.toJson<String>(origine),
      'total': serializer.toJson<int>(total),
      'creeLe': serializer.toJson<DateTime>(creeLe),
      'soumisLe': serializer.toJson<DateTime?>(soumisLe),
      'confirmeLe': serializer.toJson<DateTime?>(confirmeLe),
      'preparationLe': serializer.toJson<DateTime?>(preparationLe),
      'serviLe': serializer.toJson<DateTime?>(serviLe),
      'payeLe': serializer.toJson<DateTime?>(payeLe),
      'annuleLe': serializer.toJson<DateTime?>(annuleLe),
    };
  }

  Commande copyWith({
    String? id,
    String? tableId,
    Value<String?> serveurId = const Value.absent(),
    int? numero,
    String? statut,
    String? statutPaiement,
    String? canal,
    int? couverts,
    int? remiseMontant,
    Value<String?> remiseMotif = const Value.absent(),
    int? fraisLivraison,
    Value<String?> adresseLivraison = const Value.absent(),
    String? origine,
    int? total,
    DateTime? creeLe,
    Value<DateTime?> soumisLe = const Value.absent(),
    Value<DateTime?> confirmeLe = const Value.absent(),
    Value<DateTime?> preparationLe = const Value.absent(),
    Value<DateTime?> serviLe = const Value.absent(),
    Value<DateTime?> payeLe = const Value.absent(),
    Value<DateTime?> annuleLe = const Value.absent(),
  }) => Commande(
    id: id ?? this.id,
    tableId: tableId ?? this.tableId,
    serveurId: serveurId.present ? serveurId.value : this.serveurId,
    numero: numero ?? this.numero,
    statut: statut ?? this.statut,
    statutPaiement: statutPaiement ?? this.statutPaiement,
    canal: canal ?? this.canal,
    couverts: couverts ?? this.couverts,
    remiseMontant: remiseMontant ?? this.remiseMontant,
    remiseMotif: remiseMotif.present ? remiseMotif.value : this.remiseMotif,
    fraisLivraison: fraisLivraison ?? this.fraisLivraison,
    adresseLivraison: adresseLivraison.present
        ? adresseLivraison.value
        : this.adresseLivraison,
    origine: origine ?? this.origine,
    total: total ?? this.total,
    creeLe: creeLe ?? this.creeLe,
    soumisLe: soumisLe.present ? soumisLe.value : this.soumisLe,
    confirmeLe: confirmeLe.present ? confirmeLe.value : this.confirmeLe,
    preparationLe: preparationLe.present
        ? preparationLe.value
        : this.preparationLe,
    serviLe: serviLe.present ? serviLe.value : this.serviLe,
    payeLe: payeLe.present ? payeLe.value : this.payeLe,
    annuleLe: annuleLe.present ? annuleLe.value : this.annuleLe,
  );
  Commande copyWithCompanion(OrdersCompanion data) {
    return Commande(
      id: data.id.present ? data.id.value : this.id,
      tableId: data.tableId.present ? data.tableId.value : this.tableId,
      serveurId: data.serveurId.present ? data.serveurId.value : this.serveurId,
      numero: data.numero.present ? data.numero.value : this.numero,
      statut: data.statut.present ? data.statut.value : this.statut,
      statutPaiement: data.statutPaiement.present
          ? data.statutPaiement.value
          : this.statutPaiement,
      canal: data.canal.present ? data.canal.value : this.canal,
      couverts: data.couverts.present ? data.couverts.value : this.couverts,
      remiseMontant: data.remiseMontant.present
          ? data.remiseMontant.value
          : this.remiseMontant,
      remiseMotif: data.remiseMotif.present
          ? data.remiseMotif.value
          : this.remiseMotif,
      fraisLivraison: data.fraisLivraison.present
          ? data.fraisLivraison.value
          : this.fraisLivraison,
      adresseLivraison: data.adresseLivraison.present
          ? data.adresseLivraison.value
          : this.adresseLivraison,
      origine: data.origine.present ? data.origine.value : this.origine,
      total: data.total.present ? data.total.value : this.total,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
      soumisLe: data.soumisLe.present ? data.soumisLe.value : this.soumisLe,
      confirmeLe: data.confirmeLe.present
          ? data.confirmeLe.value
          : this.confirmeLe,
      preparationLe: data.preparationLe.present
          ? data.preparationLe.value
          : this.preparationLe,
      serviLe: data.serviLe.present ? data.serviLe.value : this.serviLe,
      payeLe: data.payeLe.present ? data.payeLe.value : this.payeLe,
      annuleLe: data.annuleLe.present ? data.annuleLe.value : this.annuleLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Commande(')
          ..write('id: $id, ')
          ..write('tableId: $tableId, ')
          ..write('serveurId: $serveurId, ')
          ..write('numero: $numero, ')
          ..write('statut: $statut, ')
          ..write('statutPaiement: $statutPaiement, ')
          ..write('canal: $canal, ')
          ..write('couverts: $couverts, ')
          ..write('remiseMontant: $remiseMontant, ')
          ..write('remiseMotif: $remiseMotif, ')
          ..write('fraisLivraison: $fraisLivraison, ')
          ..write('adresseLivraison: $adresseLivraison, ')
          ..write('origine: $origine, ')
          ..write('total: $total, ')
          ..write('creeLe: $creeLe, ')
          ..write('soumisLe: $soumisLe, ')
          ..write('confirmeLe: $confirmeLe, ')
          ..write('preparationLe: $preparationLe, ')
          ..write('serviLe: $serviLe, ')
          ..write('payeLe: $payeLe, ')
          ..write('annuleLe: $annuleLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    tableId,
    serveurId,
    numero,
    statut,
    statutPaiement,
    canal,
    couverts,
    remiseMontant,
    remiseMotif,
    fraisLivraison,
    adresseLivraison,
    origine,
    total,
    creeLe,
    soumisLe,
    confirmeLe,
    preparationLe,
    serviLe,
    payeLe,
    annuleLe,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Commande &&
          other.id == this.id &&
          other.tableId == this.tableId &&
          other.serveurId == this.serveurId &&
          other.numero == this.numero &&
          other.statut == this.statut &&
          other.statutPaiement == this.statutPaiement &&
          other.canal == this.canal &&
          other.couverts == this.couverts &&
          other.remiseMontant == this.remiseMontant &&
          other.remiseMotif == this.remiseMotif &&
          other.fraisLivraison == this.fraisLivraison &&
          other.adresseLivraison == this.adresseLivraison &&
          other.origine == this.origine &&
          other.total == this.total &&
          other.creeLe == this.creeLe &&
          other.soumisLe == this.soumisLe &&
          other.confirmeLe == this.confirmeLe &&
          other.preparationLe == this.preparationLe &&
          other.serviLe == this.serviLe &&
          other.payeLe == this.payeLe &&
          other.annuleLe == this.annuleLe);
}

class OrdersCompanion extends UpdateCompanion<Commande> {
  final Value<String> id;
  final Value<String> tableId;
  final Value<String?> serveurId;
  final Value<int> numero;
  final Value<String> statut;
  final Value<String> statutPaiement;
  final Value<String> canal;
  final Value<int> couverts;
  final Value<int> remiseMontant;
  final Value<String?> remiseMotif;
  final Value<int> fraisLivraison;
  final Value<String?> adresseLivraison;
  final Value<String> origine;
  final Value<int> total;
  final Value<DateTime> creeLe;
  final Value<DateTime?> soumisLe;
  final Value<DateTime?> confirmeLe;
  final Value<DateTime?> preparationLe;
  final Value<DateTime?> serviLe;
  final Value<DateTime?> payeLe;
  final Value<DateTime?> annuleLe;
  final Value<int> rowid;
  const OrdersCompanion({
    this.id = const Value.absent(),
    this.tableId = const Value.absent(),
    this.serveurId = const Value.absent(),
    this.numero = const Value.absent(),
    this.statut = const Value.absent(),
    this.statutPaiement = const Value.absent(),
    this.canal = const Value.absent(),
    this.couverts = const Value.absent(),
    this.remiseMontant = const Value.absent(),
    this.remiseMotif = const Value.absent(),
    this.fraisLivraison = const Value.absent(),
    this.adresseLivraison = const Value.absent(),
    this.origine = const Value.absent(),
    this.total = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.soumisLe = const Value.absent(),
    this.confirmeLe = const Value.absent(),
    this.preparationLe = const Value.absent(),
    this.serviLe = const Value.absent(),
    this.payeLe = const Value.absent(),
    this.annuleLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrdersCompanion.insert({
    required String id,
    required String tableId,
    this.serveurId = const Value.absent(),
    required int numero,
    this.statut = const Value.absent(),
    this.statutPaiement = const Value.absent(),
    this.canal = const Value.absent(),
    this.couverts = const Value.absent(),
    this.remiseMontant = const Value.absent(),
    this.remiseMotif = const Value.absent(),
    this.fraisLivraison = const Value.absent(),
    this.adresseLivraison = const Value.absent(),
    this.origine = const Value.absent(),
    this.total = const Value.absent(),
    required DateTime creeLe,
    this.soumisLe = const Value.absent(),
    this.confirmeLe = const Value.absent(),
    this.preparationLe = const Value.absent(),
    this.serviLe = const Value.absent(),
    this.payeLe = const Value.absent(),
    this.annuleLe = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tableId = Value(tableId),
       numero = Value(numero),
       creeLe = Value(creeLe);
  static Insertable<Commande> custom({
    Expression<String>? id,
    Expression<String>? tableId,
    Expression<String>? serveurId,
    Expression<int>? numero,
    Expression<String>? statut,
    Expression<String>? statutPaiement,
    Expression<String>? canal,
    Expression<int>? couverts,
    Expression<int>? remiseMontant,
    Expression<String>? remiseMotif,
    Expression<int>? fraisLivraison,
    Expression<String>? adresseLivraison,
    Expression<String>? origine,
    Expression<int>? total,
    Expression<DateTime>? creeLe,
    Expression<DateTime>? soumisLe,
    Expression<DateTime>? confirmeLe,
    Expression<DateTime>? preparationLe,
    Expression<DateTime>? serviLe,
    Expression<DateTime>? payeLe,
    Expression<DateTime>? annuleLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tableId != null) 'table_id': tableId,
      if (serveurId != null) 'serveur_id': serveurId,
      if (numero != null) 'numero': numero,
      if (statut != null) 'statut': statut,
      if (statutPaiement != null) 'statut_paiement': statutPaiement,
      if (canal != null) 'canal': canal,
      if (couverts != null) 'couverts': couverts,
      if (remiseMontant != null) 'remise_montant': remiseMontant,
      if (remiseMotif != null) 'remise_motif': remiseMotif,
      if (fraisLivraison != null) 'frais_livraison': fraisLivraison,
      if (adresseLivraison != null) 'adresse_livraison': adresseLivraison,
      if (origine != null) 'origine': origine,
      if (total != null) 'total': total,
      if (creeLe != null) 'cree_le': creeLe,
      if (soumisLe != null) 'soumis_le': soumisLe,
      if (confirmeLe != null) 'confirme_le': confirmeLe,
      if (preparationLe != null) 'preparation_le': preparationLe,
      if (serviLe != null) 'servi_le': serviLe,
      if (payeLe != null) 'paye_le': payeLe,
      if (annuleLe != null) 'annule_le': annuleLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrdersCompanion copyWith({
    Value<String>? id,
    Value<String>? tableId,
    Value<String?>? serveurId,
    Value<int>? numero,
    Value<String>? statut,
    Value<String>? statutPaiement,
    Value<String>? canal,
    Value<int>? couverts,
    Value<int>? remiseMontant,
    Value<String?>? remiseMotif,
    Value<int>? fraisLivraison,
    Value<String?>? adresseLivraison,
    Value<String>? origine,
    Value<int>? total,
    Value<DateTime>? creeLe,
    Value<DateTime?>? soumisLe,
    Value<DateTime?>? confirmeLe,
    Value<DateTime?>? preparationLe,
    Value<DateTime?>? serviLe,
    Value<DateTime?>? payeLe,
    Value<DateTime?>? annuleLe,
    Value<int>? rowid,
  }) {
    return OrdersCompanion(
      id: id ?? this.id,
      tableId: tableId ?? this.tableId,
      serveurId: serveurId ?? this.serveurId,
      numero: numero ?? this.numero,
      statut: statut ?? this.statut,
      statutPaiement: statutPaiement ?? this.statutPaiement,
      canal: canal ?? this.canal,
      couverts: couverts ?? this.couverts,
      remiseMontant: remiseMontant ?? this.remiseMontant,
      remiseMotif: remiseMotif ?? this.remiseMotif,
      fraisLivraison: fraisLivraison ?? this.fraisLivraison,
      adresseLivraison: adresseLivraison ?? this.adresseLivraison,
      origine: origine ?? this.origine,
      total: total ?? this.total,
      creeLe: creeLe ?? this.creeLe,
      soumisLe: soumisLe ?? this.soumisLe,
      confirmeLe: confirmeLe ?? this.confirmeLe,
      preparationLe: preparationLe ?? this.preparationLe,
      serviLe: serviLe ?? this.serviLe,
      payeLe: payeLe ?? this.payeLe,
      annuleLe: annuleLe ?? this.annuleLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tableId.present) {
      map['table_id'] = Variable<String>(tableId.value);
    }
    if (serveurId.present) {
      map['serveur_id'] = Variable<String>(serveurId.value);
    }
    if (numero.present) {
      map['numero'] = Variable<int>(numero.value);
    }
    if (statut.present) {
      map['statut'] = Variable<String>(statut.value);
    }
    if (statutPaiement.present) {
      map['statut_paiement'] = Variable<String>(statutPaiement.value);
    }
    if (canal.present) {
      map['canal'] = Variable<String>(canal.value);
    }
    if (couverts.present) {
      map['couverts'] = Variable<int>(couverts.value);
    }
    if (remiseMontant.present) {
      map['remise_montant'] = Variable<int>(remiseMontant.value);
    }
    if (remiseMotif.present) {
      map['remise_motif'] = Variable<String>(remiseMotif.value);
    }
    if (fraisLivraison.present) {
      map['frais_livraison'] = Variable<int>(fraisLivraison.value);
    }
    if (adresseLivraison.present) {
      map['adresse_livraison'] = Variable<String>(adresseLivraison.value);
    }
    if (origine.present) {
      map['origine'] = Variable<String>(origine.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (soumisLe.present) {
      map['soumis_le'] = Variable<DateTime>(soumisLe.value);
    }
    if (confirmeLe.present) {
      map['confirme_le'] = Variable<DateTime>(confirmeLe.value);
    }
    if (preparationLe.present) {
      map['preparation_le'] = Variable<DateTime>(preparationLe.value);
    }
    if (serviLe.present) {
      map['servi_le'] = Variable<DateTime>(serviLe.value);
    }
    if (payeLe.present) {
      map['paye_le'] = Variable<DateTime>(payeLe.value);
    }
    if (annuleLe.present) {
      map['annule_le'] = Variable<DateTime>(annuleLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrdersCompanion(')
          ..write('id: $id, ')
          ..write('tableId: $tableId, ')
          ..write('serveurId: $serveurId, ')
          ..write('numero: $numero, ')
          ..write('statut: $statut, ')
          ..write('statutPaiement: $statutPaiement, ')
          ..write('canal: $canal, ')
          ..write('couverts: $couverts, ')
          ..write('remiseMontant: $remiseMontant, ')
          ..write('remiseMotif: $remiseMotif, ')
          ..write('fraisLivraison: $fraisLivraison, ')
          ..write('adresseLivraison: $adresseLivraison, ')
          ..write('origine: $origine, ')
          ..write('total: $total, ')
          ..write('creeLe: $creeLe, ')
          ..write('soumisLe: $soumisLe, ')
          ..write('confirmeLe: $confirmeLe, ')
          ..write('preparationLe: $preparationLe, ')
          ..write('serviLe: $serviLe, ')
          ..write('payeLe: $payeLe, ')
          ..write('annuleLe: $annuleLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrderItemsTable extends OrderItems
    with TableInfo<$OrderItemsTable, LigneCommandeLocale> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrderItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandeIdMeta = const VerificationMeta(
    'commandeId',
  );
  @override
  late final GeneratedColumn<String> commandeId = GeneratedColumn<String>(
    'commande_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id)',
    ),
  );
  static const VerificationMeta _produitIdMeta = const VerificationMeta(
    'produitId',
  );
  @override
  late final GeneratedColumn<String> produitId = GeneratedColumn<String>(
    'produit_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prixUnitaireMeta = const VerificationMeta(
    'prixUnitaire',
  );
  @override
  late final GeneratedColumn<int> prixUnitaire = GeneratedColumn<int>(
    'prix_unitaire',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tauxTvaMeta = const VerificationMeta(
    'tauxTva',
  );
  @override
  late final GeneratedColumn<int> tauxTva = GeneratedColumn<int>(
    'taux_tva',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1900),
  );
  static const VerificationMeta _quantiteMeta = const VerificationMeta(
    'quantite',
  );
  @override
  late final GeneratedColumn<int> quantite = GeneratedColumn<int>(
    'quantite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remiseMeta = const VerificationMeta('remise');
  @override
  late final GeneratedColumn<int> remise = GeneratedColumn<int>(
    'remise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _offertMeta = const VerificationMeta('offert');
  @override
  late final GeneratedColumn<bool> offert = GeneratedColumn<bool>(
    'offert',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("offert" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rejeteeMeta = const VerificationMeta(
    'rejetee',
  );
  @override
  late final GeneratedColumn<bool> rejetee = GeneratedColumn<bool>(
    'rejetee',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("rejetee" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _motifAnnulationMeta = const VerificationMeta(
    'motifAnnulation',
  );
  @override
  late final GeneratedColumn<String> motifAnnulation = GeneratedColumn<String>(
    'motif_annulation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conviveMeta = const VerificationMeta(
    'convive',
  );
  @override
  late final GeneratedColumn<String> convive = GeneratedColumn<String>(
    'convive',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantiteEnvoyeeMeta = const VerificationMeta(
    'quantiteEnvoyee',
  );
  @override
  late final GeneratedColumn<int> quantiteEnvoyee = GeneratedColumn<int>(
    'quantite_envoyee',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _quantitePreteMeta = const VerificationMeta(
    'quantitePrete',
  );
  @override
  late final GeneratedColumn<int> quantitePrete = GeneratedColumn<int>(
    'quantite_prete',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    commandeId,
    produitId,
    nom,
    prixUnitaire,
    tauxTva,
    quantite,
    note,
    remise,
    offert,
    rejetee,
    motifAnnulation,
    convive,
    quantiteEnvoyee,
    quantitePrete,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'order_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LigneCommandeLocale> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('commande_id')) {
      context.handle(
        _commandeIdMeta,
        commandeId.isAcceptableOrUnknown(data['commande_id']!, _commandeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandeIdMeta);
    }
    if (data.containsKey('produit_id')) {
      context.handle(
        _produitIdMeta,
        produitId.isAcceptableOrUnknown(data['produit_id']!, _produitIdMeta),
      );
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('prix_unitaire')) {
      context.handle(
        _prixUnitaireMeta,
        prixUnitaire.isAcceptableOrUnknown(
          data['prix_unitaire']!,
          _prixUnitaireMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_prixUnitaireMeta);
    }
    if (data.containsKey('taux_tva')) {
      context.handle(
        _tauxTvaMeta,
        tauxTva.isAcceptableOrUnknown(data['taux_tva']!, _tauxTvaMeta),
      );
    }
    if (data.containsKey('quantite')) {
      context.handle(
        _quantiteMeta,
        quantite.isAcceptableOrUnknown(data['quantite']!, _quantiteMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('remise')) {
      context.handle(
        _remiseMeta,
        remise.isAcceptableOrUnknown(data['remise']!, _remiseMeta),
      );
    }
    if (data.containsKey('offert')) {
      context.handle(
        _offertMeta,
        offert.isAcceptableOrUnknown(data['offert']!, _offertMeta),
      );
    }
    if (data.containsKey('rejetee')) {
      context.handle(
        _rejeteeMeta,
        rejetee.isAcceptableOrUnknown(data['rejetee']!, _rejeteeMeta),
      );
    }
    if (data.containsKey('motif_annulation')) {
      context.handle(
        _motifAnnulationMeta,
        motifAnnulation.isAcceptableOrUnknown(
          data['motif_annulation']!,
          _motifAnnulationMeta,
        ),
      );
    }
    if (data.containsKey('convive')) {
      context.handle(
        _conviveMeta,
        convive.isAcceptableOrUnknown(data['convive']!, _conviveMeta),
      );
    }
    if (data.containsKey('quantite_envoyee')) {
      context.handle(
        _quantiteEnvoyeeMeta,
        quantiteEnvoyee.isAcceptableOrUnknown(
          data['quantite_envoyee']!,
          _quantiteEnvoyeeMeta,
        ),
      );
    }
    if (data.containsKey('quantite_prete')) {
      context.handle(
        _quantitePreteMeta,
        quantitePrete.isAcceptableOrUnknown(
          data['quantite_prete']!,
          _quantitePreteMeta,
        ),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LigneCommandeLocale map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LigneCommandeLocale(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      commandeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}commande_id'],
      )!,
      produitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}produit_id'],
      ),
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      prixUnitaire: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prix_unitaire'],
      )!,
      tauxTva: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}taux_tva'],
      )!,
      quantite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantite'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      remise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remise'],
      )!,
      offert: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}offert'],
      )!,
      rejetee: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}rejetee'],
      )!,
      motifAnnulation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motif_annulation'],
      ),
      convive: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}convive'],
      ),
      quantiteEnvoyee: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantite_envoyee'],
      )!,
      quantitePrete: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantite_prete'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $OrderItemsTable createAlias(String alias) {
    return $OrderItemsTable(attachedDatabase, alias);
  }
}

class LigneCommandeLocale extends DataClass
    implements Insertable<LigneCommandeLocale> {
  final String id;
  final String commandeId;
  final String? produitId;

  /// Instantanés pris à l'ajout : libellé, prix et taux ne se recalculent pas.
  final String nom;
  final int prixUnitaire;
  final int tauxTva;
  final int quantite;
  final String? note;
  final int remise;
  final bool offert;

  /// `item_status = 'rejected'` : la ligne reste en base, hors total.
  final bool rejetee;
  final String? motifAnnulation;
  final String? convive;

  /// Quantité déjà imprimée sur un bon de cuisine / bar. Ce qui reste à
  /// envoyer = `quantite - quantiteEnvoyee` : un plat ajouté APRÈS l'envoi ne
  /// réimprime que la différence.
  final int quantiteEnvoyee;

  /// Unités signalées PRÊTES par l'écran du poste (cuisine, bar…). Quand toutes
  /// les lignes sont prêtes, la commande passe « Prête ».
  final int quantitePrete;
  final DateTime creeLe;
  const LigneCommandeLocale({
    required this.id,
    required this.commandeId,
    this.produitId,
    required this.nom,
    required this.prixUnitaire,
    required this.tauxTva,
    required this.quantite,
    this.note,
    required this.remise,
    required this.offert,
    required this.rejetee,
    this.motifAnnulation,
    this.convive,
    required this.quantiteEnvoyee,
    required this.quantitePrete,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['commande_id'] = Variable<String>(commandeId);
    if (!nullToAbsent || produitId != null) {
      map['produit_id'] = Variable<String>(produitId);
    }
    map['nom'] = Variable<String>(nom);
    map['prix_unitaire'] = Variable<int>(prixUnitaire);
    map['taux_tva'] = Variable<int>(tauxTva);
    map['quantite'] = Variable<int>(quantite);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['remise'] = Variable<int>(remise);
    map['offert'] = Variable<bool>(offert);
    map['rejetee'] = Variable<bool>(rejetee);
    if (!nullToAbsent || motifAnnulation != null) {
      map['motif_annulation'] = Variable<String>(motifAnnulation);
    }
    if (!nullToAbsent || convive != null) {
      map['convive'] = Variable<String>(convive);
    }
    map['quantite_envoyee'] = Variable<int>(quantiteEnvoyee);
    map['quantite_prete'] = Variable<int>(quantitePrete);
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  OrderItemsCompanion toCompanion(bool nullToAbsent) {
    return OrderItemsCompanion(
      id: Value(id),
      commandeId: Value(commandeId),
      produitId: produitId == null && nullToAbsent
          ? const Value.absent()
          : Value(produitId),
      nom: Value(nom),
      prixUnitaire: Value(prixUnitaire),
      tauxTva: Value(tauxTva),
      quantite: Value(quantite),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      remise: Value(remise),
      offert: Value(offert),
      rejetee: Value(rejetee),
      motifAnnulation: motifAnnulation == null && nullToAbsent
          ? const Value.absent()
          : Value(motifAnnulation),
      convive: convive == null && nullToAbsent
          ? const Value.absent()
          : Value(convive),
      quantiteEnvoyee: Value(quantiteEnvoyee),
      quantitePrete: Value(quantitePrete),
      creeLe: Value(creeLe),
    );
  }

  factory LigneCommandeLocale.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LigneCommandeLocale(
      id: serializer.fromJson<String>(json['id']),
      commandeId: serializer.fromJson<String>(json['commandeId']),
      produitId: serializer.fromJson<String?>(json['produitId']),
      nom: serializer.fromJson<String>(json['nom']),
      prixUnitaire: serializer.fromJson<int>(json['prixUnitaire']),
      tauxTva: serializer.fromJson<int>(json['tauxTva']),
      quantite: serializer.fromJson<int>(json['quantite']),
      note: serializer.fromJson<String?>(json['note']),
      remise: serializer.fromJson<int>(json['remise']),
      offert: serializer.fromJson<bool>(json['offert']),
      rejetee: serializer.fromJson<bool>(json['rejetee']),
      motifAnnulation: serializer.fromJson<String?>(json['motifAnnulation']),
      convive: serializer.fromJson<String?>(json['convive']),
      quantiteEnvoyee: serializer.fromJson<int>(json['quantiteEnvoyee']),
      quantitePrete: serializer.fromJson<int>(json['quantitePrete']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'commandeId': serializer.toJson<String>(commandeId),
      'produitId': serializer.toJson<String?>(produitId),
      'nom': serializer.toJson<String>(nom),
      'prixUnitaire': serializer.toJson<int>(prixUnitaire),
      'tauxTva': serializer.toJson<int>(tauxTva),
      'quantite': serializer.toJson<int>(quantite),
      'note': serializer.toJson<String?>(note),
      'remise': serializer.toJson<int>(remise),
      'offert': serializer.toJson<bool>(offert),
      'rejetee': serializer.toJson<bool>(rejetee),
      'motifAnnulation': serializer.toJson<String?>(motifAnnulation),
      'convive': serializer.toJson<String?>(convive),
      'quantiteEnvoyee': serializer.toJson<int>(quantiteEnvoyee),
      'quantitePrete': serializer.toJson<int>(quantitePrete),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  LigneCommandeLocale copyWith({
    String? id,
    String? commandeId,
    Value<String?> produitId = const Value.absent(),
    String? nom,
    int? prixUnitaire,
    int? tauxTva,
    int? quantite,
    Value<String?> note = const Value.absent(),
    int? remise,
    bool? offert,
    bool? rejetee,
    Value<String?> motifAnnulation = const Value.absent(),
    Value<String?> convive = const Value.absent(),
    int? quantiteEnvoyee,
    int? quantitePrete,
    DateTime? creeLe,
  }) => LigneCommandeLocale(
    id: id ?? this.id,
    commandeId: commandeId ?? this.commandeId,
    produitId: produitId.present ? produitId.value : this.produitId,
    nom: nom ?? this.nom,
    prixUnitaire: prixUnitaire ?? this.prixUnitaire,
    tauxTva: tauxTva ?? this.tauxTva,
    quantite: quantite ?? this.quantite,
    note: note.present ? note.value : this.note,
    remise: remise ?? this.remise,
    offert: offert ?? this.offert,
    rejetee: rejetee ?? this.rejetee,
    motifAnnulation: motifAnnulation.present
        ? motifAnnulation.value
        : this.motifAnnulation,
    convive: convive.present ? convive.value : this.convive,
    quantiteEnvoyee: quantiteEnvoyee ?? this.quantiteEnvoyee,
    quantitePrete: quantitePrete ?? this.quantitePrete,
    creeLe: creeLe ?? this.creeLe,
  );
  LigneCommandeLocale copyWithCompanion(OrderItemsCompanion data) {
    return LigneCommandeLocale(
      id: data.id.present ? data.id.value : this.id,
      commandeId: data.commandeId.present
          ? data.commandeId.value
          : this.commandeId,
      produitId: data.produitId.present ? data.produitId.value : this.produitId,
      nom: data.nom.present ? data.nom.value : this.nom,
      prixUnitaire: data.prixUnitaire.present
          ? data.prixUnitaire.value
          : this.prixUnitaire,
      tauxTva: data.tauxTva.present ? data.tauxTva.value : this.tauxTva,
      quantite: data.quantite.present ? data.quantite.value : this.quantite,
      note: data.note.present ? data.note.value : this.note,
      remise: data.remise.present ? data.remise.value : this.remise,
      offert: data.offert.present ? data.offert.value : this.offert,
      rejetee: data.rejetee.present ? data.rejetee.value : this.rejetee,
      motifAnnulation: data.motifAnnulation.present
          ? data.motifAnnulation.value
          : this.motifAnnulation,
      convive: data.convive.present ? data.convive.value : this.convive,
      quantiteEnvoyee: data.quantiteEnvoyee.present
          ? data.quantiteEnvoyee.value
          : this.quantiteEnvoyee,
      quantitePrete: data.quantitePrete.present
          ? data.quantitePrete.value
          : this.quantitePrete,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LigneCommandeLocale(')
          ..write('id: $id, ')
          ..write('commandeId: $commandeId, ')
          ..write('produitId: $produitId, ')
          ..write('nom: $nom, ')
          ..write('prixUnitaire: $prixUnitaire, ')
          ..write('tauxTva: $tauxTva, ')
          ..write('quantite: $quantite, ')
          ..write('note: $note, ')
          ..write('remise: $remise, ')
          ..write('offert: $offert, ')
          ..write('rejetee: $rejetee, ')
          ..write('motifAnnulation: $motifAnnulation, ')
          ..write('convive: $convive, ')
          ..write('quantiteEnvoyee: $quantiteEnvoyee, ')
          ..write('quantitePrete: $quantitePrete, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    commandeId,
    produitId,
    nom,
    prixUnitaire,
    tauxTva,
    quantite,
    note,
    remise,
    offert,
    rejetee,
    motifAnnulation,
    convive,
    quantiteEnvoyee,
    quantitePrete,
    creeLe,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LigneCommandeLocale &&
          other.id == this.id &&
          other.commandeId == this.commandeId &&
          other.produitId == this.produitId &&
          other.nom == this.nom &&
          other.prixUnitaire == this.prixUnitaire &&
          other.tauxTva == this.tauxTva &&
          other.quantite == this.quantite &&
          other.note == this.note &&
          other.remise == this.remise &&
          other.offert == this.offert &&
          other.rejetee == this.rejetee &&
          other.motifAnnulation == this.motifAnnulation &&
          other.convive == this.convive &&
          other.quantiteEnvoyee == this.quantiteEnvoyee &&
          other.quantitePrete == this.quantitePrete &&
          other.creeLe == this.creeLe);
}

class OrderItemsCompanion extends UpdateCompanion<LigneCommandeLocale> {
  final Value<String> id;
  final Value<String> commandeId;
  final Value<String?> produitId;
  final Value<String> nom;
  final Value<int> prixUnitaire;
  final Value<int> tauxTva;
  final Value<int> quantite;
  final Value<String?> note;
  final Value<int> remise;
  final Value<bool> offert;
  final Value<bool> rejetee;
  final Value<String?> motifAnnulation;
  final Value<String?> convive;
  final Value<int> quantiteEnvoyee;
  final Value<int> quantitePrete;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const OrderItemsCompanion({
    this.id = const Value.absent(),
    this.commandeId = const Value.absent(),
    this.produitId = const Value.absent(),
    this.nom = const Value.absent(),
    this.prixUnitaire = const Value.absent(),
    this.tauxTva = const Value.absent(),
    this.quantite = const Value.absent(),
    this.note = const Value.absent(),
    this.remise = const Value.absent(),
    this.offert = const Value.absent(),
    this.rejetee = const Value.absent(),
    this.motifAnnulation = const Value.absent(),
    this.convive = const Value.absent(),
    this.quantiteEnvoyee = const Value.absent(),
    this.quantitePrete = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrderItemsCompanion.insert({
    required String id,
    required String commandeId,
    this.produitId = const Value.absent(),
    required String nom,
    required int prixUnitaire,
    this.tauxTva = const Value.absent(),
    this.quantite = const Value.absent(),
    this.note = const Value.absent(),
    this.remise = const Value.absent(),
    this.offert = const Value.absent(),
    this.rejetee = const Value.absent(),
    this.motifAnnulation = const Value.absent(),
    this.convive = const Value.absent(),
    this.quantiteEnvoyee = const Value.absent(),
    this.quantitePrete = const Value.absent(),
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       commandeId = Value(commandeId),
       nom = Value(nom),
       prixUnitaire = Value(prixUnitaire),
       creeLe = Value(creeLe);
  static Insertable<LigneCommandeLocale> custom({
    Expression<String>? id,
    Expression<String>? commandeId,
    Expression<String>? produitId,
    Expression<String>? nom,
    Expression<int>? prixUnitaire,
    Expression<int>? tauxTva,
    Expression<int>? quantite,
    Expression<String>? note,
    Expression<int>? remise,
    Expression<bool>? offert,
    Expression<bool>? rejetee,
    Expression<String>? motifAnnulation,
    Expression<String>? convive,
    Expression<int>? quantiteEnvoyee,
    Expression<int>? quantitePrete,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (commandeId != null) 'commande_id': commandeId,
      if (produitId != null) 'produit_id': produitId,
      if (nom != null) 'nom': nom,
      if (prixUnitaire != null) 'prix_unitaire': prixUnitaire,
      if (tauxTva != null) 'taux_tva': tauxTva,
      if (quantite != null) 'quantite': quantite,
      if (note != null) 'note': note,
      if (remise != null) 'remise': remise,
      if (offert != null) 'offert': offert,
      if (rejetee != null) 'rejetee': rejetee,
      if (motifAnnulation != null) 'motif_annulation': motifAnnulation,
      if (convive != null) 'convive': convive,
      if (quantiteEnvoyee != null) 'quantite_envoyee': quantiteEnvoyee,
      if (quantitePrete != null) 'quantite_prete': quantitePrete,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrderItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? commandeId,
    Value<String?>? produitId,
    Value<String>? nom,
    Value<int>? prixUnitaire,
    Value<int>? tauxTva,
    Value<int>? quantite,
    Value<String?>? note,
    Value<int>? remise,
    Value<bool>? offert,
    Value<bool>? rejetee,
    Value<String?>? motifAnnulation,
    Value<String?>? convive,
    Value<int>? quantiteEnvoyee,
    Value<int>? quantitePrete,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return OrderItemsCompanion(
      id: id ?? this.id,
      commandeId: commandeId ?? this.commandeId,
      produitId: produitId ?? this.produitId,
      nom: nom ?? this.nom,
      prixUnitaire: prixUnitaire ?? this.prixUnitaire,
      tauxTva: tauxTva ?? this.tauxTva,
      quantite: quantite ?? this.quantite,
      note: note ?? this.note,
      remise: remise ?? this.remise,
      offert: offert ?? this.offert,
      rejetee: rejetee ?? this.rejetee,
      motifAnnulation: motifAnnulation ?? this.motifAnnulation,
      convive: convive ?? this.convive,
      quantiteEnvoyee: quantiteEnvoyee ?? this.quantiteEnvoyee,
      quantitePrete: quantitePrete ?? this.quantitePrete,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (commandeId.present) {
      map['commande_id'] = Variable<String>(commandeId.value);
    }
    if (produitId.present) {
      map['produit_id'] = Variable<String>(produitId.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (prixUnitaire.present) {
      map['prix_unitaire'] = Variable<int>(prixUnitaire.value);
    }
    if (tauxTva.present) {
      map['taux_tva'] = Variable<int>(tauxTva.value);
    }
    if (quantite.present) {
      map['quantite'] = Variable<int>(quantite.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (remise.present) {
      map['remise'] = Variable<int>(remise.value);
    }
    if (offert.present) {
      map['offert'] = Variable<bool>(offert.value);
    }
    if (rejetee.present) {
      map['rejetee'] = Variable<bool>(rejetee.value);
    }
    if (motifAnnulation.present) {
      map['motif_annulation'] = Variable<String>(motifAnnulation.value);
    }
    if (convive.present) {
      map['convive'] = Variable<String>(convive.value);
    }
    if (quantiteEnvoyee.present) {
      map['quantite_envoyee'] = Variable<int>(quantiteEnvoyee.value);
    }
    if (quantitePrete.present) {
      map['quantite_prete'] = Variable<int>(quantitePrete.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrderItemsCompanion(')
          ..write('id: $id, ')
          ..write('commandeId: $commandeId, ')
          ..write('produitId: $produitId, ')
          ..write('nom: $nom, ')
          ..write('prixUnitaire: $prixUnitaire, ')
          ..write('tauxTva: $tauxTva, ')
          ..write('quantite: $quantite, ')
          ..write('note: $note, ')
          ..write('remise: $remise, ')
          ..write('offert: $offert, ')
          ..write('rejetee: $rejetee, ')
          ..write('motifAnnulation: $motifAnnulation, ')
          ..write('convive: $convive, ')
          ..write('quantiteEnvoyee: $quantiteEnvoyee, ')
          ..write('quantitePrete: $quantitePrete, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentsTable extends Payments
    with TableInfo<$PaymentsTable, Reglement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandeIdMeta = const VerificationMeta(
    'commandeId',
  );
  @override
  late final GeneratedColumn<String> commandeId = GeneratedColumn<String>(
    'commande_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id)',
    ),
  );
  static const VerificationMeta _moyenMeta = const VerificationMeta('moyen');
  @override
  late final GeneratedColumn<String> moyen = GeneratedColumn<String>(
    'moyen',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _etatMeta = const VerificationMeta('etat');
  @override
  late final GeneratedColumn<String> etat = GeneratedColumn<String>(
    'etat',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('succeeded'),
  );
  static const VerificationMeta _montantMeta = const VerificationMeta(
    'montant',
  );
  @override
  late final GeneratedColumn<int> montant = GeneratedColumn<int>(
    'montant',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pourboireMeta = const VerificationMeta(
    'pourboire',
  );
  @override
  late final GeneratedColumn<int> pourboire = GeneratedColumn<int>(
    'pourboire',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _conviveMeta = const VerificationMeta(
    'convive',
  );
  @override
  late final GeneratedColumn<String> convive = GeneratedColumn<String>(
    'convive',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _encaisseParIdMeta = const VerificationMeta(
    'encaisseParId',
  );
  @override
  late final GeneratedColumn<String> encaisseParId = GeneratedColumn<String>(
    'encaisse_par_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES servers (id)',
    ),
  );
  static const VerificationMeta _nomEncaisseurMeta = const VerificationMeta(
    'nomEncaisseur',
  );
  @override
  late final GeneratedColumn<String> nomEncaisseur = GeneratedColumn<String>(
    'nom_encaisseur',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    commandeId,
    moyen,
    etat,
    montant,
    pourboire,
    convive,
    encaisseParId,
    nomEncaisseur,
    note,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reglement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('commande_id')) {
      context.handle(
        _commandeIdMeta,
        commandeId.isAcceptableOrUnknown(data['commande_id']!, _commandeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandeIdMeta);
    }
    if (data.containsKey('moyen')) {
      context.handle(
        _moyenMeta,
        moyen.isAcceptableOrUnknown(data['moyen']!, _moyenMeta),
      );
    } else if (isInserting) {
      context.missing(_moyenMeta);
    }
    if (data.containsKey('etat')) {
      context.handle(
        _etatMeta,
        etat.isAcceptableOrUnknown(data['etat']!, _etatMeta),
      );
    }
    if (data.containsKey('montant')) {
      context.handle(
        _montantMeta,
        montant.isAcceptableOrUnknown(data['montant']!, _montantMeta),
      );
    } else if (isInserting) {
      context.missing(_montantMeta);
    }
    if (data.containsKey('pourboire')) {
      context.handle(
        _pourboireMeta,
        pourboire.isAcceptableOrUnknown(data['pourboire']!, _pourboireMeta),
      );
    }
    if (data.containsKey('convive')) {
      context.handle(
        _conviveMeta,
        convive.isAcceptableOrUnknown(data['convive']!, _conviveMeta),
      );
    }
    if (data.containsKey('encaisse_par_id')) {
      context.handle(
        _encaisseParIdMeta,
        encaisseParId.isAcceptableOrUnknown(
          data['encaisse_par_id']!,
          _encaisseParIdMeta,
        ),
      );
    }
    if (data.containsKey('nom_encaisseur')) {
      context.handle(
        _nomEncaisseurMeta,
        nomEncaisseur.isAcceptableOrUnknown(
          data['nom_encaisseur']!,
          _nomEncaisseurMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reglement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reglement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      commandeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}commande_id'],
      )!,
      moyen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}moyen'],
      )!,
      etat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etat'],
      )!,
      montant: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}montant'],
      )!,
      pourboire: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pourboire'],
      )!,
      convive: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}convive'],
      ),
      encaisseParId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encaisse_par_id'],
      ),
      nomEncaisseur: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom_encaisseur'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $PaymentsTable createAlias(String alias) {
    return $PaymentsTable(attachedDatabase, alias);
  }
}

class Reglement extends DataClass implements Insertable<Reglement> {
  final String id;
  final String commandeId;
  final String moyen;
  final String etat;
  final int montant;
  final int pourboire;
  final String? convive;
  final String? encaisseParId;
  final String? nomEncaisseur;
  final String? note;
  final DateTime creeLe;
  const Reglement({
    required this.id,
    required this.commandeId,
    required this.moyen,
    required this.etat,
    required this.montant,
    required this.pourboire,
    this.convive,
    this.encaisseParId,
    this.nomEncaisseur,
    this.note,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['commande_id'] = Variable<String>(commandeId);
    map['moyen'] = Variable<String>(moyen);
    map['etat'] = Variable<String>(etat);
    map['montant'] = Variable<int>(montant);
    map['pourboire'] = Variable<int>(pourboire);
    if (!nullToAbsent || convive != null) {
      map['convive'] = Variable<String>(convive);
    }
    if (!nullToAbsent || encaisseParId != null) {
      map['encaisse_par_id'] = Variable<String>(encaisseParId);
    }
    if (!nullToAbsent || nomEncaisseur != null) {
      map['nom_encaisseur'] = Variable<String>(nomEncaisseur);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  PaymentsCompanion toCompanion(bool nullToAbsent) {
    return PaymentsCompanion(
      id: Value(id),
      commandeId: Value(commandeId),
      moyen: Value(moyen),
      etat: Value(etat),
      montant: Value(montant),
      pourboire: Value(pourboire),
      convive: convive == null && nullToAbsent
          ? const Value.absent()
          : Value(convive),
      encaisseParId: encaisseParId == null && nullToAbsent
          ? const Value.absent()
          : Value(encaisseParId),
      nomEncaisseur: nomEncaisseur == null && nullToAbsent
          ? const Value.absent()
          : Value(nomEncaisseur),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      creeLe: Value(creeLe),
    );
  }

  factory Reglement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reglement(
      id: serializer.fromJson<String>(json['id']),
      commandeId: serializer.fromJson<String>(json['commandeId']),
      moyen: serializer.fromJson<String>(json['moyen']),
      etat: serializer.fromJson<String>(json['etat']),
      montant: serializer.fromJson<int>(json['montant']),
      pourboire: serializer.fromJson<int>(json['pourboire']),
      convive: serializer.fromJson<String?>(json['convive']),
      encaisseParId: serializer.fromJson<String?>(json['encaisseParId']),
      nomEncaisseur: serializer.fromJson<String?>(json['nomEncaisseur']),
      note: serializer.fromJson<String?>(json['note']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'commandeId': serializer.toJson<String>(commandeId),
      'moyen': serializer.toJson<String>(moyen),
      'etat': serializer.toJson<String>(etat),
      'montant': serializer.toJson<int>(montant),
      'pourboire': serializer.toJson<int>(pourboire),
      'convive': serializer.toJson<String?>(convive),
      'encaisseParId': serializer.toJson<String?>(encaisseParId),
      'nomEncaisseur': serializer.toJson<String?>(nomEncaisseur),
      'note': serializer.toJson<String?>(note),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  Reglement copyWith({
    String? id,
    String? commandeId,
    String? moyen,
    String? etat,
    int? montant,
    int? pourboire,
    Value<String?> convive = const Value.absent(),
    Value<String?> encaisseParId = const Value.absent(),
    Value<String?> nomEncaisseur = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? creeLe,
  }) => Reglement(
    id: id ?? this.id,
    commandeId: commandeId ?? this.commandeId,
    moyen: moyen ?? this.moyen,
    etat: etat ?? this.etat,
    montant: montant ?? this.montant,
    pourboire: pourboire ?? this.pourboire,
    convive: convive.present ? convive.value : this.convive,
    encaisseParId: encaisseParId.present
        ? encaisseParId.value
        : this.encaisseParId,
    nomEncaisseur: nomEncaisseur.present
        ? nomEncaisseur.value
        : this.nomEncaisseur,
    note: note.present ? note.value : this.note,
    creeLe: creeLe ?? this.creeLe,
  );
  Reglement copyWithCompanion(PaymentsCompanion data) {
    return Reglement(
      id: data.id.present ? data.id.value : this.id,
      commandeId: data.commandeId.present
          ? data.commandeId.value
          : this.commandeId,
      moyen: data.moyen.present ? data.moyen.value : this.moyen,
      etat: data.etat.present ? data.etat.value : this.etat,
      montant: data.montant.present ? data.montant.value : this.montant,
      pourboire: data.pourboire.present ? data.pourboire.value : this.pourboire,
      convive: data.convive.present ? data.convive.value : this.convive,
      encaisseParId: data.encaisseParId.present
          ? data.encaisseParId.value
          : this.encaisseParId,
      nomEncaisseur: data.nomEncaisseur.present
          ? data.nomEncaisseur.value
          : this.nomEncaisseur,
      note: data.note.present ? data.note.value : this.note,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reglement(')
          ..write('id: $id, ')
          ..write('commandeId: $commandeId, ')
          ..write('moyen: $moyen, ')
          ..write('etat: $etat, ')
          ..write('montant: $montant, ')
          ..write('pourboire: $pourboire, ')
          ..write('convive: $convive, ')
          ..write('encaisseParId: $encaisseParId, ')
          ..write('nomEncaisseur: $nomEncaisseur, ')
          ..write('note: $note, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    commandeId,
    moyen,
    etat,
    montant,
    pourboire,
    convive,
    encaisseParId,
    nomEncaisseur,
    note,
    creeLe,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reglement &&
          other.id == this.id &&
          other.commandeId == this.commandeId &&
          other.moyen == this.moyen &&
          other.etat == this.etat &&
          other.montant == this.montant &&
          other.pourboire == this.pourboire &&
          other.convive == this.convive &&
          other.encaisseParId == this.encaisseParId &&
          other.nomEncaisseur == this.nomEncaisseur &&
          other.note == this.note &&
          other.creeLe == this.creeLe);
}

class PaymentsCompanion extends UpdateCompanion<Reglement> {
  final Value<String> id;
  final Value<String> commandeId;
  final Value<String> moyen;
  final Value<String> etat;
  final Value<int> montant;
  final Value<int> pourboire;
  final Value<String?> convive;
  final Value<String?> encaisseParId;
  final Value<String?> nomEncaisseur;
  final Value<String?> note;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const PaymentsCompanion({
    this.id = const Value.absent(),
    this.commandeId = const Value.absent(),
    this.moyen = const Value.absent(),
    this.etat = const Value.absent(),
    this.montant = const Value.absent(),
    this.pourboire = const Value.absent(),
    this.convive = const Value.absent(),
    this.encaisseParId = const Value.absent(),
    this.nomEncaisseur = const Value.absent(),
    this.note = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentsCompanion.insert({
    required String id,
    required String commandeId,
    required String moyen,
    this.etat = const Value.absent(),
    required int montant,
    this.pourboire = const Value.absent(),
    this.convive = const Value.absent(),
    this.encaisseParId = const Value.absent(),
    this.nomEncaisseur = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       commandeId = Value(commandeId),
       moyen = Value(moyen),
       montant = Value(montant),
       creeLe = Value(creeLe);
  static Insertable<Reglement> custom({
    Expression<String>? id,
    Expression<String>? commandeId,
    Expression<String>? moyen,
    Expression<String>? etat,
    Expression<int>? montant,
    Expression<int>? pourboire,
    Expression<String>? convive,
    Expression<String>? encaisseParId,
    Expression<String>? nomEncaisseur,
    Expression<String>? note,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (commandeId != null) 'commande_id': commandeId,
      if (moyen != null) 'moyen': moyen,
      if (etat != null) 'etat': etat,
      if (montant != null) 'montant': montant,
      if (pourboire != null) 'pourboire': pourboire,
      if (convive != null) 'convive': convive,
      if (encaisseParId != null) 'encaisse_par_id': encaisseParId,
      if (nomEncaisseur != null) 'nom_encaisseur': nomEncaisseur,
      if (note != null) 'note': note,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? commandeId,
    Value<String>? moyen,
    Value<String>? etat,
    Value<int>? montant,
    Value<int>? pourboire,
    Value<String?>? convive,
    Value<String?>? encaisseParId,
    Value<String?>? nomEncaisseur,
    Value<String?>? note,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return PaymentsCompanion(
      id: id ?? this.id,
      commandeId: commandeId ?? this.commandeId,
      moyen: moyen ?? this.moyen,
      etat: etat ?? this.etat,
      montant: montant ?? this.montant,
      pourboire: pourboire ?? this.pourboire,
      convive: convive ?? this.convive,
      encaisseParId: encaisseParId ?? this.encaisseParId,
      nomEncaisseur: nomEncaisseur ?? this.nomEncaisseur,
      note: note ?? this.note,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (commandeId.present) {
      map['commande_id'] = Variable<String>(commandeId.value);
    }
    if (moyen.present) {
      map['moyen'] = Variable<String>(moyen.value);
    }
    if (etat.present) {
      map['etat'] = Variable<String>(etat.value);
    }
    if (montant.present) {
      map['montant'] = Variable<int>(montant.value);
    }
    if (pourboire.present) {
      map['pourboire'] = Variable<int>(pourboire.value);
    }
    if (convive.present) {
      map['convive'] = Variable<String>(convive.value);
    }
    if (encaisseParId.present) {
      map['encaisse_par_id'] = Variable<String>(encaisseParId.value);
    }
    if (nomEncaisseur.present) {
      map['nom_encaisseur'] = Variable<String>(nomEncaisseur.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentsCompanion(')
          ..write('id: $id, ')
          ..write('commandeId: $commandeId, ')
          ..write('moyen: $moyen, ')
          ..write('etat: $etat, ')
          ..write('montant: $montant, ')
          ..write('pourboire: $pourboire, ')
          ..write('convive: $convive, ')
          ..write('encaisseParId: $encaisseParId, ')
          ..write('nomEncaisseur: $nomEncaisseur, ')
          ..write('note: $note, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaisseSessionsTable extends CaisseSessions
    with TableInfo<$CaisseSessionsTable, SessionCaisse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaisseSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numeroZMeta = const VerificationMeta(
    'numeroZ',
  );
  @override
  late final GeneratedColumn<int> numeroZ = GeneratedColumn<int>(
    'numero_z',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ouverteLeMeta = const VerificationMeta(
    'ouverteLe',
  );
  @override
  late final GeneratedColumn<DateTime> ouverteLe = GeneratedColumn<DateTime>(
    'ouverte_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ouverteParMeta = const VerificationMeta(
    'ouvertePar',
  );
  @override
  late final GeneratedColumn<String> ouvertePar = GeneratedColumn<String>(
    'ouverte_par',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES servers (id)',
    ),
  );
  static const VerificationMeta _fondInitialMeta = const VerificationMeta(
    'fondInitial',
  );
  @override
  late final GeneratedColumn<int> fondInitial = GeneratedColumn<int>(
    'fond_initial',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _fermeeLeMeta = const VerificationMeta(
    'fermeeLe',
  );
  @override
  late final GeneratedColumn<DateTime> fermeeLe = GeneratedColumn<DateTime>(
    'fermee_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fermeeParMeta = const VerificationMeta(
    'fermeePar',
  );
  @override
  late final GeneratedColumn<String> fermeePar = GeneratedColumn<String>(
    'fermee_par',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _especesCompteesMeta = const VerificationMeta(
    'especesComptees',
  );
  @override
  late final GeneratedColumn<int> especesComptees = GeneratedColumn<int>(
    'especes_comptees',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rapportFigeMeta = const VerificationMeta(
    'rapportFige',
  );
  @override
  late final GeneratedColumn<String> rapportFige = GeneratedColumn<String>(
    'rapport_fige',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    numeroZ,
    ouverteLe,
    ouvertePar,
    fondInitial,
    fermeeLe,
    fermeePar,
    especesComptees,
    note,
    rapportFige,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'caisse_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionCaisse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('numero_z')) {
      context.handle(
        _numeroZMeta,
        numeroZ.isAcceptableOrUnknown(data['numero_z']!, _numeroZMeta),
      );
    }
    if (data.containsKey('ouverte_le')) {
      context.handle(
        _ouverteLeMeta,
        ouverteLe.isAcceptableOrUnknown(data['ouverte_le']!, _ouverteLeMeta),
      );
    } else if (isInserting) {
      context.missing(_ouverteLeMeta);
    }
    if (data.containsKey('ouverte_par')) {
      context.handle(
        _ouverteParMeta,
        ouvertePar.isAcceptableOrUnknown(data['ouverte_par']!, _ouverteParMeta),
      );
    }
    if (data.containsKey('fond_initial')) {
      context.handle(
        _fondInitialMeta,
        fondInitial.isAcceptableOrUnknown(
          data['fond_initial']!,
          _fondInitialMeta,
        ),
      );
    }
    if (data.containsKey('fermee_le')) {
      context.handle(
        _fermeeLeMeta,
        fermeeLe.isAcceptableOrUnknown(data['fermee_le']!, _fermeeLeMeta),
      );
    }
    if (data.containsKey('fermee_par')) {
      context.handle(
        _fermeeParMeta,
        fermeePar.isAcceptableOrUnknown(data['fermee_par']!, _fermeeParMeta),
      );
    }
    if (data.containsKey('especes_comptees')) {
      context.handle(
        _especesCompteesMeta,
        especesComptees.isAcceptableOrUnknown(
          data['especes_comptees']!,
          _especesCompteesMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('rapport_fige')) {
      context.handle(
        _rapportFigeMeta,
        rapportFige.isAcceptableOrUnknown(
          data['rapport_fige']!,
          _rapportFigeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionCaisse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionCaisse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      numeroZ: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}numero_z'],
      ),
      ouverteLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ouverte_le'],
      )!,
      ouvertePar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ouverte_par'],
      ),
      fondInitial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fond_initial'],
      )!,
      fermeeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fermee_le'],
      ),
      fermeePar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fermee_par'],
      ),
      especesComptees: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}especes_comptees'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      rapportFige: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rapport_fige'],
      ),
    );
  }

  @override
  $CaisseSessionsTable createAlias(String alias) {
    return $CaisseSessionsTable(attachedDatabase, alias);
  }
}

class SessionCaisse extends DataClass implements Insertable<SessionCaisse> {
  final String id;
  final int? numeroZ;
  final DateTime ouverteLe;
  final String? ouvertePar;
  final int fondInitial;
  final DateTime? fermeeLe;
  final String? fermeePar;
  final int? especesComptees;
  final String? note;

  /// Le Z FIGÉ : le rapport complet (JSON) écrit à la clôture. Il ne se
  /// recalcule JAMAIS — un rapport de caisse qui bouge n'en est pas un
  /// (`caisse-sessions.sql`, trouvaille n° 12).
  final String? rapportFige;
  const SessionCaisse({
    required this.id,
    this.numeroZ,
    required this.ouverteLe,
    this.ouvertePar,
    required this.fondInitial,
    this.fermeeLe,
    this.fermeePar,
    this.especesComptees,
    this.note,
    this.rapportFige,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || numeroZ != null) {
      map['numero_z'] = Variable<int>(numeroZ);
    }
    map['ouverte_le'] = Variable<DateTime>(ouverteLe);
    if (!nullToAbsent || ouvertePar != null) {
      map['ouverte_par'] = Variable<String>(ouvertePar);
    }
    map['fond_initial'] = Variable<int>(fondInitial);
    if (!nullToAbsent || fermeeLe != null) {
      map['fermee_le'] = Variable<DateTime>(fermeeLe);
    }
    if (!nullToAbsent || fermeePar != null) {
      map['fermee_par'] = Variable<String>(fermeePar);
    }
    if (!nullToAbsent || especesComptees != null) {
      map['especes_comptees'] = Variable<int>(especesComptees);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || rapportFige != null) {
      map['rapport_fige'] = Variable<String>(rapportFige);
    }
    return map;
  }

  CaisseSessionsCompanion toCompanion(bool nullToAbsent) {
    return CaisseSessionsCompanion(
      id: Value(id),
      numeroZ: numeroZ == null && nullToAbsent
          ? const Value.absent()
          : Value(numeroZ),
      ouverteLe: Value(ouverteLe),
      ouvertePar: ouvertePar == null && nullToAbsent
          ? const Value.absent()
          : Value(ouvertePar),
      fondInitial: Value(fondInitial),
      fermeeLe: fermeeLe == null && nullToAbsent
          ? const Value.absent()
          : Value(fermeeLe),
      fermeePar: fermeePar == null && nullToAbsent
          ? const Value.absent()
          : Value(fermeePar),
      especesComptees: especesComptees == null && nullToAbsent
          ? const Value.absent()
          : Value(especesComptees),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      rapportFige: rapportFige == null && nullToAbsent
          ? const Value.absent()
          : Value(rapportFige),
    );
  }

  factory SessionCaisse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionCaisse(
      id: serializer.fromJson<String>(json['id']),
      numeroZ: serializer.fromJson<int?>(json['numeroZ']),
      ouverteLe: serializer.fromJson<DateTime>(json['ouverteLe']),
      ouvertePar: serializer.fromJson<String?>(json['ouvertePar']),
      fondInitial: serializer.fromJson<int>(json['fondInitial']),
      fermeeLe: serializer.fromJson<DateTime?>(json['fermeeLe']),
      fermeePar: serializer.fromJson<String?>(json['fermeePar']),
      especesComptees: serializer.fromJson<int?>(json['especesComptees']),
      note: serializer.fromJson<String?>(json['note']),
      rapportFige: serializer.fromJson<String?>(json['rapportFige']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'numeroZ': serializer.toJson<int?>(numeroZ),
      'ouverteLe': serializer.toJson<DateTime>(ouverteLe),
      'ouvertePar': serializer.toJson<String?>(ouvertePar),
      'fondInitial': serializer.toJson<int>(fondInitial),
      'fermeeLe': serializer.toJson<DateTime?>(fermeeLe),
      'fermeePar': serializer.toJson<String?>(fermeePar),
      'especesComptees': serializer.toJson<int?>(especesComptees),
      'note': serializer.toJson<String?>(note),
      'rapportFige': serializer.toJson<String?>(rapportFige),
    };
  }

  SessionCaisse copyWith({
    String? id,
    Value<int?> numeroZ = const Value.absent(),
    DateTime? ouverteLe,
    Value<String?> ouvertePar = const Value.absent(),
    int? fondInitial,
    Value<DateTime?> fermeeLe = const Value.absent(),
    Value<String?> fermeePar = const Value.absent(),
    Value<int?> especesComptees = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> rapportFige = const Value.absent(),
  }) => SessionCaisse(
    id: id ?? this.id,
    numeroZ: numeroZ.present ? numeroZ.value : this.numeroZ,
    ouverteLe: ouverteLe ?? this.ouverteLe,
    ouvertePar: ouvertePar.present ? ouvertePar.value : this.ouvertePar,
    fondInitial: fondInitial ?? this.fondInitial,
    fermeeLe: fermeeLe.present ? fermeeLe.value : this.fermeeLe,
    fermeePar: fermeePar.present ? fermeePar.value : this.fermeePar,
    especesComptees: especesComptees.present
        ? especesComptees.value
        : this.especesComptees,
    note: note.present ? note.value : this.note,
    rapportFige: rapportFige.present ? rapportFige.value : this.rapportFige,
  );
  SessionCaisse copyWithCompanion(CaisseSessionsCompanion data) {
    return SessionCaisse(
      id: data.id.present ? data.id.value : this.id,
      numeroZ: data.numeroZ.present ? data.numeroZ.value : this.numeroZ,
      ouverteLe: data.ouverteLe.present ? data.ouverteLe.value : this.ouverteLe,
      ouvertePar: data.ouvertePar.present
          ? data.ouvertePar.value
          : this.ouvertePar,
      fondInitial: data.fondInitial.present
          ? data.fondInitial.value
          : this.fondInitial,
      fermeeLe: data.fermeeLe.present ? data.fermeeLe.value : this.fermeeLe,
      fermeePar: data.fermeePar.present ? data.fermeePar.value : this.fermeePar,
      especesComptees: data.especesComptees.present
          ? data.especesComptees.value
          : this.especesComptees,
      note: data.note.present ? data.note.value : this.note,
      rapportFige: data.rapportFige.present
          ? data.rapportFige.value
          : this.rapportFige,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionCaisse(')
          ..write('id: $id, ')
          ..write('numeroZ: $numeroZ, ')
          ..write('ouverteLe: $ouverteLe, ')
          ..write('ouvertePar: $ouvertePar, ')
          ..write('fondInitial: $fondInitial, ')
          ..write('fermeeLe: $fermeeLe, ')
          ..write('fermeePar: $fermeePar, ')
          ..write('especesComptees: $especesComptees, ')
          ..write('note: $note, ')
          ..write('rapportFige: $rapportFige')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    numeroZ,
    ouverteLe,
    ouvertePar,
    fondInitial,
    fermeeLe,
    fermeePar,
    especesComptees,
    note,
    rapportFige,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionCaisse &&
          other.id == this.id &&
          other.numeroZ == this.numeroZ &&
          other.ouverteLe == this.ouverteLe &&
          other.ouvertePar == this.ouvertePar &&
          other.fondInitial == this.fondInitial &&
          other.fermeeLe == this.fermeeLe &&
          other.fermeePar == this.fermeePar &&
          other.especesComptees == this.especesComptees &&
          other.note == this.note &&
          other.rapportFige == this.rapportFige);
}

class CaisseSessionsCompanion extends UpdateCompanion<SessionCaisse> {
  final Value<String> id;
  final Value<int?> numeroZ;
  final Value<DateTime> ouverteLe;
  final Value<String?> ouvertePar;
  final Value<int> fondInitial;
  final Value<DateTime?> fermeeLe;
  final Value<String?> fermeePar;
  final Value<int?> especesComptees;
  final Value<String?> note;
  final Value<String?> rapportFige;
  final Value<int> rowid;
  const CaisseSessionsCompanion({
    this.id = const Value.absent(),
    this.numeroZ = const Value.absent(),
    this.ouverteLe = const Value.absent(),
    this.ouvertePar = const Value.absent(),
    this.fondInitial = const Value.absent(),
    this.fermeeLe = const Value.absent(),
    this.fermeePar = const Value.absent(),
    this.especesComptees = const Value.absent(),
    this.note = const Value.absent(),
    this.rapportFige = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaisseSessionsCompanion.insert({
    required String id,
    this.numeroZ = const Value.absent(),
    required DateTime ouverteLe,
    this.ouvertePar = const Value.absent(),
    this.fondInitial = const Value.absent(),
    this.fermeeLe = const Value.absent(),
    this.fermeePar = const Value.absent(),
    this.especesComptees = const Value.absent(),
    this.note = const Value.absent(),
    this.rapportFige = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ouverteLe = Value(ouverteLe);
  static Insertable<SessionCaisse> custom({
    Expression<String>? id,
    Expression<int>? numeroZ,
    Expression<DateTime>? ouverteLe,
    Expression<String>? ouvertePar,
    Expression<int>? fondInitial,
    Expression<DateTime>? fermeeLe,
    Expression<String>? fermeePar,
    Expression<int>? especesComptees,
    Expression<String>? note,
    Expression<String>? rapportFige,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (numeroZ != null) 'numero_z': numeroZ,
      if (ouverteLe != null) 'ouverte_le': ouverteLe,
      if (ouvertePar != null) 'ouverte_par': ouvertePar,
      if (fondInitial != null) 'fond_initial': fondInitial,
      if (fermeeLe != null) 'fermee_le': fermeeLe,
      if (fermeePar != null) 'fermee_par': fermeePar,
      if (especesComptees != null) 'especes_comptees': especesComptees,
      if (note != null) 'note': note,
      if (rapportFige != null) 'rapport_fige': rapportFige,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaisseSessionsCompanion copyWith({
    Value<String>? id,
    Value<int?>? numeroZ,
    Value<DateTime>? ouverteLe,
    Value<String?>? ouvertePar,
    Value<int>? fondInitial,
    Value<DateTime?>? fermeeLe,
    Value<String?>? fermeePar,
    Value<int?>? especesComptees,
    Value<String?>? note,
    Value<String?>? rapportFige,
    Value<int>? rowid,
  }) {
    return CaisseSessionsCompanion(
      id: id ?? this.id,
      numeroZ: numeroZ ?? this.numeroZ,
      ouverteLe: ouverteLe ?? this.ouverteLe,
      ouvertePar: ouvertePar ?? this.ouvertePar,
      fondInitial: fondInitial ?? this.fondInitial,
      fermeeLe: fermeeLe ?? this.fermeeLe,
      fermeePar: fermeePar ?? this.fermeePar,
      especesComptees: especesComptees ?? this.especesComptees,
      note: note ?? this.note,
      rapportFige: rapportFige ?? this.rapportFige,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (numeroZ.present) {
      map['numero_z'] = Variable<int>(numeroZ.value);
    }
    if (ouverteLe.present) {
      map['ouverte_le'] = Variable<DateTime>(ouverteLe.value);
    }
    if (ouvertePar.present) {
      map['ouverte_par'] = Variable<String>(ouvertePar.value);
    }
    if (fondInitial.present) {
      map['fond_initial'] = Variable<int>(fondInitial.value);
    }
    if (fermeeLe.present) {
      map['fermee_le'] = Variable<DateTime>(fermeeLe.value);
    }
    if (fermeePar.present) {
      map['fermee_par'] = Variable<String>(fermeePar.value);
    }
    if (especesComptees.present) {
      map['especes_comptees'] = Variable<int>(especesComptees.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rapportFige.present) {
      map['rapport_fige'] = Variable<String>(rapportFige.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaisseSessionsCompanion(')
          ..write('id: $id, ')
          ..write('numeroZ: $numeroZ, ')
          ..write('ouverteLe: $ouverteLe, ')
          ..write('ouvertePar: $ouvertePar, ')
          ..write('fondInitial: $fondInitial, ')
          ..write('fermeeLe: $fermeeLe, ')
          ..write('fermeePar: $fermeePar, ')
          ..write('especesComptees: $especesComptees, ')
          ..write('note: $note, ')
          ..write('rapportFige: $rapportFige, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaisseMouvementsTable extends CaisseMouvements
    with TableInfo<$CaisseMouvementsTable, MouvementCaisse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaisseMouvementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES caisse_sessions (id)',
    ),
  );
  static const VerificationMeta _sensMeta = const VerificationMeta('sens');
  @override
  late final GeneratedColumn<String> sens = GeneratedColumn<String>(
    'sens',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _montantMeta = const VerificationMeta(
    'montant',
  );
  @override
  late final GeneratedColumn<int> montant = GeneratedColumn<int>(
    'montant',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _motifMeta = const VerificationMeta('motif');
  @override
  late final GeneratedColumn<String> motif = GeneratedColumn<String>(
    'motif',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    sens,
    montant,
    motif,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'caisse_mouvements';
  @override
  VerificationContext validateIntegrity(
    Insertable<MouvementCaisse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('sens')) {
      context.handle(
        _sensMeta,
        sens.isAcceptableOrUnknown(data['sens']!, _sensMeta),
      );
    } else if (isInserting) {
      context.missing(_sensMeta);
    }
    if (data.containsKey('montant')) {
      context.handle(
        _montantMeta,
        montant.isAcceptableOrUnknown(data['montant']!, _montantMeta),
      );
    } else if (isInserting) {
      context.missing(_montantMeta);
    }
    if (data.containsKey('motif')) {
      context.handle(
        _motifMeta,
        motif.isAcceptableOrUnknown(data['motif']!, _motifMeta),
      );
    } else if (isInserting) {
      context.missing(_motifMeta);
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MouvementCaisse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MouvementCaisse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      sens: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sens'],
      )!,
      montant: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}montant'],
      )!,
      motif: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motif'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $CaisseMouvementsTable createAlias(String alias) {
    return $CaisseMouvementsTable(attachedDatabase, alias);
  }
}

class MouvementCaisse extends DataClass implements Insertable<MouvementCaisse> {
  final String id;
  final String sessionId;

  /// `entree` ou `sortie`.
  final String sens;
  final int montant;
  final String motif;
  final DateTime creeLe;
  const MouvementCaisse({
    required this.id,
    required this.sessionId,
    required this.sens,
    required this.montant,
    required this.motif,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['sens'] = Variable<String>(sens);
    map['montant'] = Variable<int>(montant);
    map['motif'] = Variable<String>(motif);
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  CaisseMouvementsCompanion toCompanion(bool nullToAbsent) {
    return CaisseMouvementsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      sens: Value(sens),
      montant: Value(montant),
      motif: Value(motif),
      creeLe: Value(creeLe),
    );
  }

  factory MouvementCaisse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MouvementCaisse(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      sens: serializer.fromJson<String>(json['sens']),
      montant: serializer.fromJson<int>(json['montant']),
      motif: serializer.fromJson<String>(json['motif']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'sens': serializer.toJson<String>(sens),
      'montant': serializer.toJson<int>(montant),
      'motif': serializer.toJson<String>(motif),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  MouvementCaisse copyWith({
    String? id,
    String? sessionId,
    String? sens,
    int? montant,
    String? motif,
    DateTime? creeLe,
  }) => MouvementCaisse(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    sens: sens ?? this.sens,
    montant: montant ?? this.montant,
    motif: motif ?? this.motif,
    creeLe: creeLe ?? this.creeLe,
  );
  MouvementCaisse copyWithCompanion(CaisseMouvementsCompanion data) {
    return MouvementCaisse(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      sens: data.sens.present ? data.sens.value : this.sens,
      montant: data.montant.present ? data.montant.value : this.montant,
      motif: data.motif.present ? data.motif.value : this.motif,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MouvementCaisse(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('sens: $sens, ')
          ..write('montant: $montant, ')
          ..write('motif: $motif, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionId, sens, montant, motif, creeLe);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MouvementCaisse &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.sens == this.sens &&
          other.montant == this.montant &&
          other.motif == this.motif &&
          other.creeLe == this.creeLe);
}

class CaisseMouvementsCompanion extends UpdateCompanion<MouvementCaisse> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> sens;
  final Value<int> montant;
  final Value<String> motif;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const CaisseMouvementsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.sens = const Value.absent(),
    this.montant = const Value.absent(),
    this.motif = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaisseMouvementsCompanion.insert({
    required String id,
    required String sessionId,
    required String sens,
    required int montant,
    required String motif,
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       sens = Value(sens),
       montant = Value(montant),
       motif = Value(motif),
       creeLe = Value(creeLe);
  static Insertable<MouvementCaisse> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? sens,
    Expression<int>? montant,
    Expression<String>? motif,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (sens != null) 'sens': sens,
      if (montant != null) 'montant': montant,
      if (motif != null) 'motif': motif,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaisseMouvementsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? sens,
    Value<int>? montant,
    Value<String>? motif,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return CaisseMouvementsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      sens: sens ?? this.sens,
      montant: montant ?? this.montant,
      motif: motif ?? this.motif,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (sens.present) {
      map['sens'] = Variable<String>(sens.value);
    }
    if (montant.present) {
      map['montant'] = Variable<int>(montant.value);
    }
    if (motif.present) {
      map['motif'] = Variable<String>(motif.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaisseMouvementsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('sens: $sens, ')
          ..write('montant: $montant, ')
          ..write('motif: $motif, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaisseOperationsTable extends CaisseOperations
    with TableInfo<$CaisseOperationsTable, OperationCaisse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaisseOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serveurIdMeta = const VerificationMeta(
    'serveurId',
  );
  @override
  late final GeneratedColumn<String> serveurId = GeneratedColumn<String>(
    'serveur_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nomAfficheMeta = const VerificationMeta(
    'nomAffiche',
  );
  @override
  late final GeneratedColumn<String> nomAffiche = GeneratedColumn<String>(
    'nom_affiche',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandeIdMeta = const VerificationMeta(
    'commandeId',
  );
  @override
  late final GeneratedColumn<String> commandeId = GeneratedColumn<String>(
    'commande_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _montantMeta = const VerificationMeta(
    'montant',
  );
  @override
  late final GeneratedColumn<int> montant = GeneratedColumn<int>(
    'montant',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _motifMeta = const VerificationMeta('motif');
  @override
  late final GeneratedColumn<String> motif = GeneratedColumn<String>(
    'motif',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    type,
    serveurId,
    nomAffiche,
    commandeId,
    montant,
    motif,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'caisse_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OperationCaisse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('serveur_id')) {
      context.handle(
        _serveurIdMeta,
        serveurId.isAcceptableOrUnknown(data['serveur_id']!, _serveurIdMeta),
      );
    }
    if (data.containsKey('nom_affiche')) {
      context.handle(
        _nomAfficheMeta,
        nomAffiche.isAcceptableOrUnknown(data['nom_affiche']!, _nomAfficheMeta),
      );
    } else if (isInserting) {
      context.missing(_nomAfficheMeta);
    }
    if (data.containsKey('commande_id')) {
      context.handle(
        _commandeIdMeta,
        commandeId.isAcceptableOrUnknown(data['commande_id']!, _commandeIdMeta),
      );
    }
    if (data.containsKey('montant')) {
      context.handle(
        _montantMeta,
        montant.isAcceptableOrUnknown(data['montant']!, _montantMeta),
      );
    }
    if (data.containsKey('motif')) {
      context.handle(
        _motifMeta,
        motif.isAcceptableOrUnknown(data['motif']!, _motifMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OperationCaisse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OperationCaisse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      serveurId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serveur_id'],
      ),
      nomAffiche: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom_affiche'],
      )!,
      commandeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}commande_id'],
      ),
      montant: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}montant'],
      ),
      motif: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motif'],
      ),
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $CaisseOperationsTable createAlias(String alias) {
    return $CaisseOperationsTable(attachedDatabase, alias);
  }
}

class OperationCaisse extends DataClass implements Insertable<OperationCaisse> {
  final String id;
  final String? sessionId;
  final String type;
  final String? serveurId;
  final String nomAffiche;
  final String? commandeId;
  final int? montant;
  final String? motif;
  final DateTime creeLe;
  const OperationCaisse({
    required this.id,
    this.sessionId,
    required this.type,
    this.serveurId,
    required this.nomAffiche,
    this.commandeId,
    this.montant,
    this.motif,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<String>(sessionId);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || serveurId != null) {
      map['serveur_id'] = Variable<String>(serveurId);
    }
    map['nom_affiche'] = Variable<String>(nomAffiche);
    if (!nullToAbsent || commandeId != null) {
      map['commande_id'] = Variable<String>(commandeId);
    }
    if (!nullToAbsent || montant != null) {
      map['montant'] = Variable<int>(montant);
    }
    if (!nullToAbsent || motif != null) {
      map['motif'] = Variable<String>(motif);
    }
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  CaisseOperationsCompanion toCompanion(bool nullToAbsent) {
    return CaisseOperationsCompanion(
      id: Value(id),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      type: Value(type),
      serveurId: serveurId == null && nullToAbsent
          ? const Value.absent()
          : Value(serveurId),
      nomAffiche: Value(nomAffiche),
      commandeId: commandeId == null && nullToAbsent
          ? const Value.absent()
          : Value(commandeId),
      montant: montant == null && nullToAbsent
          ? const Value.absent()
          : Value(montant),
      motif: motif == null && nullToAbsent
          ? const Value.absent()
          : Value(motif),
      creeLe: Value(creeLe),
    );
  }

  factory OperationCaisse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OperationCaisse(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String?>(json['sessionId']),
      type: serializer.fromJson<String>(json['type']),
      serveurId: serializer.fromJson<String?>(json['serveurId']),
      nomAffiche: serializer.fromJson<String>(json['nomAffiche']),
      commandeId: serializer.fromJson<String?>(json['commandeId']),
      montant: serializer.fromJson<int?>(json['montant']),
      motif: serializer.fromJson<String?>(json['motif']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String?>(sessionId),
      'type': serializer.toJson<String>(type),
      'serveurId': serializer.toJson<String?>(serveurId),
      'nomAffiche': serializer.toJson<String>(nomAffiche),
      'commandeId': serializer.toJson<String?>(commandeId),
      'montant': serializer.toJson<int?>(montant),
      'motif': serializer.toJson<String?>(motif),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  OperationCaisse copyWith({
    String? id,
    Value<String?> sessionId = const Value.absent(),
    String? type,
    Value<String?> serveurId = const Value.absent(),
    String? nomAffiche,
    Value<String?> commandeId = const Value.absent(),
    Value<int?> montant = const Value.absent(),
    Value<String?> motif = const Value.absent(),
    DateTime? creeLe,
  }) => OperationCaisse(
    id: id ?? this.id,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    type: type ?? this.type,
    serveurId: serveurId.present ? serveurId.value : this.serveurId,
    nomAffiche: nomAffiche ?? this.nomAffiche,
    commandeId: commandeId.present ? commandeId.value : this.commandeId,
    montant: montant.present ? montant.value : this.montant,
    motif: motif.present ? motif.value : this.motif,
    creeLe: creeLe ?? this.creeLe,
  );
  OperationCaisse copyWithCompanion(CaisseOperationsCompanion data) {
    return OperationCaisse(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      type: data.type.present ? data.type.value : this.type,
      serveurId: data.serveurId.present ? data.serveurId.value : this.serveurId,
      nomAffiche: data.nomAffiche.present
          ? data.nomAffiche.value
          : this.nomAffiche,
      commandeId: data.commandeId.present
          ? data.commandeId.value
          : this.commandeId,
      montant: data.montant.present ? data.montant.value : this.montant,
      motif: data.motif.present ? data.motif.value : this.motif,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OperationCaisse(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('type: $type, ')
          ..write('serveurId: $serveurId, ')
          ..write('nomAffiche: $nomAffiche, ')
          ..write('commandeId: $commandeId, ')
          ..write('montant: $montant, ')
          ..write('motif: $motif, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    type,
    serveurId,
    nomAffiche,
    commandeId,
    montant,
    motif,
    creeLe,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OperationCaisse &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.type == this.type &&
          other.serveurId == this.serveurId &&
          other.nomAffiche == this.nomAffiche &&
          other.commandeId == this.commandeId &&
          other.montant == this.montant &&
          other.motif == this.motif &&
          other.creeLe == this.creeLe);
}

class CaisseOperationsCompanion extends UpdateCompanion<OperationCaisse> {
  final Value<String> id;
  final Value<String?> sessionId;
  final Value<String> type;
  final Value<String?> serveurId;
  final Value<String> nomAffiche;
  final Value<String?> commandeId;
  final Value<int?> montant;
  final Value<String?> motif;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const CaisseOperationsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.type = const Value.absent(),
    this.serveurId = const Value.absent(),
    this.nomAffiche = const Value.absent(),
    this.commandeId = const Value.absent(),
    this.montant = const Value.absent(),
    this.motif = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CaisseOperationsCompanion.insert({
    required String id,
    this.sessionId = const Value.absent(),
    required String type,
    this.serveurId = const Value.absent(),
    required String nomAffiche,
    this.commandeId = const Value.absent(),
    this.montant = const Value.absent(),
    this.motif = const Value.absent(),
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       nomAffiche = Value(nomAffiche),
       creeLe = Value(creeLe);
  static Insertable<OperationCaisse> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? type,
    Expression<String>? serveurId,
    Expression<String>? nomAffiche,
    Expression<String>? commandeId,
    Expression<int>? montant,
    Expression<String>? motif,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (type != null) 'type': type,
      if (serveurId != null) 'serveur_id': serveurId,
      if (nomAffiche != null) 'nom_affiche': nomAffiche,
      if (commandeId != null) 'commande_id': commandeId,
      if (montant != null) 'montant': montant,
      if (motif != null) 'motif': motif,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CaisseOperationsCompanion copyWith({
    Value<String>? id,
    Value<String?>? sessionId,
    Value<String>? type,
    Value<String?>? serveurId,
    Value<String>? nomAffiche,
    Value<String?>? commandeId,
    Value<int?>? montant,
    Value<String?>? motif,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return CaisseOperationsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      type: type ?? this.type,
      serveurId: serveurId ?? this.serveurId,
      nomAffiche: nomAffiche ?? this.nomAffiche,
      commandeId: commandeId ?? this.commandeId,
      montant: montant ?? this.montant,
      motif: motif ?? this.motif,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (serveurId.present) {
      map['serveur_id'] = Variable<String>(serveurId.value);
    }
    if (nomAffiche.present) {
      map['nom_affiche'] = Variable<String>(nomAffiche.value);
    }
    if (commandeId.present) {
      map['commande_id'] = Variable<String>(commandeId.value);
    }
    if (montant.present) {
      map['montant'] = Variable<int>(montant.value);
    }
    if (motif.present) {
      map['motif'] = Variable<String>(motif.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaisseOperationsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('type: $type, ')
          ..write('serveurId: $serveurId, ')
          ..write('nomAffiche: $nomAffiche, ')
          ..write('commandeId: $commandeId, ')
          ..write('montant: $montant, ')
          ..write('motif: $motif, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, EnvoiEnAttente> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _entiteMeta = const VerificationMeta('entite');
  @override
  late final GeneratedColumn<String> entite = GeneratedColumn<String>(
    'entite',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entiteIdMeta = const VerificationMeta(
    'entiteId',
  );
  @override
  late final GeneratedColumn<String> entiteId = GeneratedColumn<String>(
    'entite_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tentativesMeta = const VerificationMeta(
    'tentatives',
  );
  @override
  late final GeneratedColumn<int> tentatives = GeneratedColumn<int>(
    'tentatives',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _derniereErreurMeta = const VerificationMeta(
    'derniereErreur',
  );
  @override
  late final GeneratedColumn<String> derniereErreur = GeneratedColumn<String>(
    'derniere_erreur',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entite,
    entiteId,
    op,
    creeLe,
    tentatives,
    derniereErreur,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<EnvoiEnAttente> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entite')) {
      context.handle(
        _entiteMeta,
        entite.isAcceptableOrUnknown(data['entite']!, _entiteMeta),
      );
    } else if (isInserting) {
      context.missing(_entiteMeta);
    }
    if (data.containsKey('entite_id')) {
      context.handle(
        _entiteIdMeta,
        entiteId.isAcceptableOrUnknown(data['entite_id']!, _entiteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entiteIdMeta);
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    if (data.containsKey('tentatives')) {
      context.handle(
        _tentativesMeta,
        tentatives.isAcceptableOrUnknown(data['tentatives']!, _tentativesMeta),
      );
    }
    if (data.containsKey('derniere_erreur')) {
      context.handle(
        _derniereErreurMeta,
        derniereErreur.isAcceptableOrUnknown(
          data['derniere_erreur']!,
          _derniereErreurMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EnvoiEnAttente map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EnvoiEnAttente(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entite: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entite'],
      )!,
      entiteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entite_id'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
      tentatives: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tentatives'],
      )!,
      derniereErreur: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}derniere_erreur'],
      ),
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class EnvoiEnAttente extends DataClass implements Insertable<EnvoiEnAttente> {
  final int id;
  final String entite;
  final String entiteId;

  /// `upsert` ou `delete`.
  final String op;
  final DateTime creeLe;
  final int tentatives;
  final String? derniereErreur;
  const EnvoiEnAttente({
    required this.id,
    required this.entite,
    required this.entiteId,
    required this.op,
    required this.creeLe,
    required this.tentatives,
    this.derniereErreur,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entite'] = Variable<String>(entite);
    map['entite_id'] = Variable<String>(entiteId);
    map['op'] = Variable<String>(op);
    map['cree_le'] = Variable<DateTime>(creeLe);
    map['tentatives'] = Variable<int>(tentatives);
    if (!nullToAbsent || derniereErreur != null) {
      map['derniere_erreur'] = Variable<String>(derniereErreur);
    }
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      id: Value(id),
      entite: Value(entite),
      entiteId: Value(entiteId),
      op: Value(op),
      creeLe: Value(creeLe),
      tentatives: Value(tentatives),
      derniereErreur: derniereErreur == null && nullToAbsent
          ? const Value.absent()
          : Value(derniereErreur),
    );
  }

  factory EnvoiEnAttente.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EnvoiEnAttente(
      id: serializer.fromJson<int>(json['id']),
      entite: serializer.fromJson<String>(json['entite']),
      entiteId: serializer.fromJson<String>(json['entiteId']),
      op: serializer.fromJson<String>(json['op']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
      tentatives: serializer.fromJson<int>(json['tentatives']),
      derniereErreur: serializer.fromJson<String?>(json['derniereErreur']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entite': serializer.toJson<String>(entite),
      'entiteId': serializer.toJson<String>(entiteId),
      'op': serializer.toJson<String>(op),
      'creeLe': serializer.toJson<DateTime>(creeLe),
      'tentatives': serializer.toJson<int>(tentatives),
      'derniereErreur': serializer.toJson<String?>(derniereErreur),
    };
  }

  EnvoiEnAttente copyWith({
    int? id,
    String? entite,
    String? entiteId,
    String? op,
    DateTime? creeLe,
    int? tentatives,
    Value<String?> derniereErreur = const Value.absent(),
  }) => EnvoiEnAttente(
    id: id ?? this.id,
    entite: entite ?? this.entite,
    entiteId: entiteId ?? this.entiteId,
    op: op ?? this.op,
    creeLe: creeLe ?? this.creeLe,
    tentatives: tentatives ?? this.tentatives,
    derniereErreur: derniereErreur.present
        ? derniereErreur.value
        : this.derniereErreur,
  );
  EnvoiEnAttente copyWithCompanion(SyncOutboxCompanion data) {
    return EnvoiEnAttente(
      id: data.id.present ? data.id.value : this.id,
      entite: data.entite.present ? data.entite.value : this.entite,
      entiteId: data.entiteId.present ? data.entiteId.value : this.entiteId,
      op: data.op.present ? data.op.value : this.op,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
      tentatives: data.tentatives.present
          ? data.tentatives.value
          : this.tentatives,
      derniereErreur: data.derniereErreur.present
          ? data.derniereErreur.value
          : this.derniereErreur,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EnvoiEnAttente(')
          ..write('id: $id, ')
          ..write('entite: $entite, ')
          ..write('entiteId: $entiteId, ')
          ..write('op: $op, ')
          ..write('creeLe: $creeLe, ')
          ..write('tentatives: $tentatives, ')
          ..write('derniereErreur: $derniereErreur')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entite, entiteId, op, creeLe, tentatives, derniereErreur);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EnvoiEnAttente &&
          other.id == this.id &&
          other.entite == this.entite &&
          other.entiteId == this.entiteId &&
          other.op == this.op &&
          other.creeLe == this.creeLe &&
          other.tentatives == this.tentatives &&
          other.derniereErreur == this.derniereErreur);
}

class SyncOutboxCompanion extends UpdateCompanion<EnvoiEnAttente> {
  final Value<int> id;
  final Value<String> entite;
  final Value<String> entiteId;
  final Value<String> op;
  final Value<DateTime> creeLe;
  final Value<int> tentatives;
  final Value<String?> derniereErreur;
  const SyncOutboxCompanion({
    this.id = const Value.absent(),
    this.entite = const Value.absent(),
    this.entiteId = const Value.absent(),
    this.op = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.tentatives = const Value.absent(),
    this.derniereErreur = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    this.id = const Value.absent(),
    required String entite,
    required String entiteId,
    required String op,
    required DateTime creeLe,
    this.tentatives = const Value.absent(),
    this.derniereErreur = const Value.absent(),
  }) : entite = Value(entite),
       entiteId = Value(entiteId),
       op = Value(op),
       creeLe = Value(creeLe);
  static Insertable<EnvoiEnAttente> custom({
    Expression<int>? id,
    Expression<String>? entite,
    Expression<String>? entiteId,
    Expression<String>? op,
    Expression<DateTime>? creeLe,
    Expression<int>? tentatives,
    Expression<String>? derniereErreur,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entite != null) 'entite': entite,
      if (entiteId != null) 'entite_id': entiteId,
      if (op != null) 'op': op,
      if (creeLe != null) 'cree_le': creeLe,
      if (tentatives != null) 'tentatives': tentatives,
      if (derniereErreur != null) 'derniere_erreur': derniereErreur,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<int>? id,
    Value<String>? entite,
    Value<String>? entiteId,
    Value<String>? op,
    Value<DateTime>? creeLe,
    Value<int>? tentatives,
    Value<String?>? derniereErreur,
  }) {
    return SyncOutboxCompanion(
      id: id ?? this.id,
      entite: entite ?? this.entite,
      entiteId: entiteId ?? this.entiteId,
      op: op ?? this.op,
      creeLe: creeLe ?? this.creeLe,
      tentatives: tentatives ?? this.tentatives,
      derniereErreur: derniereErreur ?? this.derniereErreur,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entite.present) {
      map['entite'] = Variable<String>(entite.value);
    }
    if (entiteId.present) {
      map['entite_id'] = Variable<String>(entiteId.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (tentatives.present) {
      map['tentatives'] = Variable<int>(tentatives.value);
    }
    if (derniereErreur.present) {
      map['derniere_erreur'] = Variable<String>(derniereErreur.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('id: $id, ')
          ..write('entite: $entite, ')
          ..write('entiteId: $entiteId, ')
          ..write('op: $op, ')
          ..write('creeLe: $creeLe, ')
          ..write('tentatives: $tentatives, ')
          ..write('derniereErreur: $derniereErreur')
          ..write(')'))
        .toString();
  }
}

class $StationsTable extends Stations
    with TableInfo<$StationsTable, StationLocale> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('printer'),
  );
  static const VerificationMeta _categoriesMeta = const VerificationMeta(
    'categories',
  );
  @override
  late final GeneratedColumn<String> categories = GeneratedColumn<String>(
    'categories',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _imprimanteMeta = const VerificationMeta(
    'imprimante',
  );
  @override
  late final GeneratedColumn<String> imprimante = GeneratedColumn<String>(
    'imprimante',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _ordreMeta = const VerificationMeta('ordre');
  @override
  late final GeneratedColumn<int> ordre = GeneratedColumn<int>(
    'ordre',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nom,
    genre,
    categories,
    imprimante,
    actif,
    ordre,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stations';
  @override
  VerificationContext validateIntegrity(
    Insertable<StationLocale> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    if (data.containsKey('categories')) {
      context.handle(
        _categoriesMeta,
        categories.isAcceptableOrUnknown(data['categories']!, _categoriesMeta),
      );
    }
    if (data.containsKey('imprimante')) {
      context.handle(
        _imprimanteMeta,
        imprimante.isAcceptableOrUnknown(data['imprimante']!, _imprimanteMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    if (data.containsKey('ordre')) {
      context.handle(
        _ordreMeta,
        ordre.isAcceptableOrUnknown(data['ordre']!, _ordreMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StationLocale map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StationLocale(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      )!,
      categories: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categories'],
      )!,
      imprimante: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}imprimante'],
      )!,
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
      ordre: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordre'],
      )!,
    );
  }

  @override
  $StationsTable createAlias(String alias) {
    return $StationsTable(attachedDatabase, alias);
  }
}

class StationLocale extends DataClass implements Insertable<StationLocale> {
  final String id;
  final String nom;

  /// `printer` ou `display` (écran de poste : rien à imprimer ici).
  final String genre;

  /// Catégories couvertes, séparées par des virgules. VIDE = tout le menu.
  final String categories;
  final String imprimante;
  final bool actif;
  final int ordre;
  const StationLocale({
    required this.id,
    required this.nom,
    required this.genre,
    required this.categories,
    required this.imprimante,
    required this.actif,
    required this.ordre,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['genre'] = Variable<String>(genre);
    map['categories'] = Variable<String>(categories);
    map['imprimante'] = Variable<String>(imprimante);
    map['actif'] = Variable<bool>(actif);
    map['ordre'] = Variable<int>(ordre);
    return map;
  }

  StationsCompanion toCompanion(bool nullToAbsent) {
    return StationsCompanion(
      id: Value(id),
      nom: Value(nom),
      genre: Value(genre),
      categories: Value(categories),
      imprimante: Value(imprimante),
      actif: Value(actif),
      ordre: Value(ordre),
    );
  }

  factory StationLocale.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StationLocale(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      genre: serializer.fromJson<String>(json['genre']),
      categories: serializer.fromJson<String>(json['categories']),
      imprimante: serializer.fromJson<String>(json['imprimante']),
      actif: serializer.fromJson<bool>(json['actif']),
      ordre: serializer.fromJson<int>(json['ordre']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'genre': serializer.toJson<String>(genre),
      'categories': serializer.toJson<String>(categories),
      'imprimante': serializer.toJson<String>(imprimante),
      'actif': serializer.toJson<bool>(actif),
      'ordre': serializer.toJson<int>(ordre),
    };
  }

  StationLocale copyWith({
    String? id,
    String? nom,
    String? genre,
    String? categories,
    String? imprimante,
    bool? actif,
    int? ordre,
  }) => StationLocale(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    genre: genre ?? this.genre,
    categories: categories ?? this.categories,
    imprimante: imprimante ?? this.imprimante,
    actif: actif ?? this.actif,
    ordre: ordre ?? this.ordre,
  );
  StationLocale copyWithCompanion(StationsCompanion data) {
    return StationLocale(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      genre: data.genre.present ? data.genre.value : this.genre,
      categories: data.categories.present
          ? data.categories.value
          : this.categories,
      imprimante: data.imprimante.present
          ? data.imprimante.value
          : this.imprimante,
      actif: data.actif.present ? data.actif.value : this.actif,
      ordre: data.ordre.present ? data.ordre.value : this.ordre,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StationLocale(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('genre: $genre, ')
          ..write('categories: $categories, ')
          ..write('imprimante: $imprimante, ')
          ..write('actif: $actif, ')
          ..write('ordre: $ordre')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, nom, genre, categories, imprimante, actif, ordre);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StationLocale &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.genre == this.genre &&
          other.categories == this.categories &&
          other.imprimante == this.imprimante &&
          other.actif == this.actif &&
          other.ordre == this.ordre);
}

class StationsCompanion extends UpdateCompanion<StationLocale> {
  final Value<String> id;
  final Value<String> nom;
  final Value<String> genre;
  final Value<String> categories;
  final Value<String> imprimante;
  final Value<bool> actif;
  final Value<int> ordre;
  final Value<int> rowid;
  const StationsCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.genre = const Value.absent(),
    this.categories = const Value.absent(),
    this.imprimante = const Value.absent(),
    this.actif = const Value.absent(),
    this.ordre = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StationsCompanion.insert({
    required String id,
    required String nom,
    this.genre = const Value.absent(),
    this.categories = const Value.absent(),
    this.imprimante = const Value.absent(),
    this.actif = const Value.absent(),
    this.ordre = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom);
  static Insertable<StationLocale> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<String>? genre,
    Expression<String>? categories,
    Expression<String>? imprimante,
    Expression<bool>? actif,
    Expression<int>? ordre,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (genre != null) 'genre': genre,
      if (categories != null) 'categories': categories,
      if (imprimante != null) 'imprimante': imprimante,
      if (actif != null) 'actif': actif,
      if (ordre != null) 'ordre': ordre,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StationsCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<String>? genre,
    Value<String>? categories,
    Value<String>? imprimante,
    Value<bool>? actif,
    Value<int>? ordre,
    Value<int>? rowid,
  }) {
    return StationsCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      genre: genre ?? this.genre,
      categories: categories ?? this.categories,
      imprimante: imprimante ?? this.imprimante,
      actif: actif ?? this.actif,
      ordre: ordre ?? this.ordre,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (categories.present) {
      map['categories'] = Variable<String>(categories.value);
    }
    if (imprimante.present) {
      map['imprimante'] = Variable<String>(imprimante.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (ordre.present) {
      map['ordre'] = Variable<int>(ordre.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StationsCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('genre: $genre, ')
          ..write('categories: $categories, ')
          ..write('imprimante: $imprimante, ')
          ..write('actif: $actif, ')
          ..write('ordre: $ordre, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrintJobsTable extends PrintJobs
    with TableInfo<$PrintJobsTable, TravailImpression> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrintJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cibleMeta = const VerificationMeta('cible');
  @override
  late final GeneratedColumn<String> cible = GeneratedColumn<String>(
    'cible',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titreMeta = const VerificationMeta('titre');
  @override
  late final GeneratedColumn<String> titre = GeneratedColumn<String>(
    'titre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contenuMeta = const VerificationMeta(
    'contenu',
  );
  @override
  late final GeneratedColumn<Uint8List> contenu = GeneratedColumn<Uint8List>(
    'contenu',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _apercuMeta = const VerificationMeta('apercu');
  @override
  late final GeneratedColumn<String> apercu = GeneratedColumn<String>(
    'apercu',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _etatMeta = const VerificationMeta('etat');
  @override
  late final GeneratedColumn<String> etat = GeneratedColumn<String>(
    'etat',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en_attente'),
  );
  static const VerificationMeta _tentativesMeta = const VerificationMeta(
    'tentatives',
  );
  @override
  late final GeneratedColumn<int> tentatives = GeneratedColumn<int>(
    'tentatives',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _derniereErreurMeta = const VerificationMeta(
    'derniereErreur',
  );
  @override
  late final GeneratedColumn<String> derniereErreur = GeneratedColumn<String>(
    'derniere_erreur',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prochaineTentativeMeta =
      const VerificationMeta('prochaineTentative');
  @override
  late final GeneratedColumn<DateTime> prochaineTentative =
      GeneratedColumn<DateTime>(
        'prochaine_tentative',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _imprimeLeMeta = const VerificationMeta(
    'imprimeLe',
  );
  @override
  late final GeneratedColumn<DateTime> imprimeLe = GeneratedColumn<DateTime>(
    'imprime_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    genre,
    cible,
    titre,
    contenu,
    apercu,
    etat,
    tentatives,
    derniereErreur,
    creeLe,
    prochaineTentative,
    imprimeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'print_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<TravailImpression> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    } else if (isInserting) {
      context.missing(_genreMeta);
    }
    if (data.containsKey('cible')) {
      context.handle(
        _cibleMeta,
        cible.isAcceptableOrUnknown(data['cible']!, _cibleMeta),
      );
    } else if (isInserting) {
      context.missing(_cibleMeta);
    }
    if (data.containsKey('titre')) {
      context.handle(
        _titreMeta,
        titre.isAcceptableOrUnknown(data['titre']!, _titreMeta),
      );
    } else if (isInserting) {
      context.missing(_titreMeta);
    }
    if (data.containsKey('contenu')) {
      context.handle(
        _contenuMeta,
        contenu.isAcceptableOrUnknown(data['contenu']!, _contenuMeta),
      );
    } else if (isInserting) {
      context.missing(_contenuMeta);
    }
    if (data.containsKey('apercu')) {
      context.handle(
        _apercuMeta,
        apercu.isAcceptableOrUnknown(data['apercu']!, _apercuMeta),
      );
    }
    if (data.containsKey('etat')) {
      context.handle(
        _etatMeta,
        etat.isAcceptableOrUnknown(data['etat']!, _etatMeta),
      );
    }
    if (data.containsKey('tentatives')) {
      context.handle(
        _tentativesMeta,
        tentatives.isAcceptableOrUnknown(data['tentatives']!, _tentativesMeta),
      );
    }
    if (data.containsKey('derniere_erreur')) {
      context.handle(
        _derniereErreurMeta,
        derniereErreur.isAcceptableOrUnknown(
          data['derniere_erreur']!,
          _derniereErreurMeta,
        ),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    if (data.containsKey('prochaine_tentative')) {
      context.handle(
        _prochaineTentativeMeta,
        prochaineTentative.isAcceptableOrUnknown(
          data['prochaine_tentative']!,
          _prochaineTentativeMeta,
        ),
      );
    }
    if (data.containsKey('imprime_le')) {
      context.handle(
        _imprimeLeMeta,
        imprimeLe.isAcceptableOrUnknown(data['imprime_le']!, _imprimeLeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TravailImpression map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TravailImpression(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      )!,
      cible: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cible'],
      )!,
      titre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titre'],
      )!,
      contenu: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}contenu'],
      )!,
      apercu: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}apercu'],
      )!,
      etat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etat'],
      )!,
      tentatives: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tentatives'],
      )!,
      derniereErreur: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}derniere_erreur'],
      ),
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
      prochaineTentative: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}prochaine_tentative'],
      ),
      imprimeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}imprime_le'],
      ),
    );
  }

  @override
  $PrintJobsTable createAlias(String alias) {
    return $PrintJobsTable(attachedDatabase, alias);
  }
}

class TravailImpression extends DataClass
    implements Insertable<TravailImpression> {
  final String id;

  /// `bon`, `addition`, `rapport`, `tiroir`, `test`.
  final String genre;

  /// Où l'envoyer : `caisse` (imprimante du tiroir) ou l'identifiant d'une station.
  final String cible;
  final String titre;

  /// Octets ESC/POS déjà encodés : le contenu est FIGÉ à la création.
  final Uint8List contenu;

  /// Aperçu texte (écran de contrôle, journal).
  final String apercu;

  /// `en_attente`, `imprime` ou `abandonne`.
  final String etat;
  final int tentatives;
  final String? derniereErreur;
  final DateTime creeLe;
  final DateTime? prochaineTentative;
  final DateTime? imprimeLe;
  const TravailImpression({
    required this.id,
    required this.genre,
    required this.cible,
    required this.titre,
    required this.contenu,
    required this.apercu,
    required this.etat,
    required this.tentatives,
    this.derniereErreur,
    required this.creeLe,
    this.prochaineTentative,
    this.imprimeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['genre'] = Variable<String>(genre);
    map['cible'] = Variable<String>(cible);
    map['titre'] = Variable<String>(titre);
    map['contenu'] = Variable<Uint8List>(contenu);
    map['apercu'] = Variable<String>(apercu);
    map['etat'] = Variable<String>(etat);
    map['tentatives'] = Variable<int>(tentatives);
    if (!nullToAbsent || derniereErreur != null) {
      map['derniere_erreur'] = Variable<String>(derniereErreur);
    }
    map['cree_le'] = Variable<DateTime>(creeLe);
    if (!nullToAbsent || prochaineTentative != null) {
      map['prochaine_tentative'] = Variable<DateTime>(prochaineTentative);
    }
    if (!nullToAbsent || imprimeLe != null) {
      map['imprime_le'] = Variable<DateTime>(imprimeLe);
    }
    return map;
  }

  PrintJobsCompanion toCompanion(bool nullToAbsent) {
    return PrintJobsCompanion(
      id: Value(id),
      genre: Value(genre),
      cible: Value(cible),
      titre: Value(titre),
      contenu: Value(contenu),
      apercu: Value(apercu),
      etat: Value(etat),
      tentatives: Value(tentatives),
      derniereErreur: derniereErreur == null && nullToAbsent
          ? const Value.absent()
          : Value(derniereErreur),
      creeLe: Value(creeLe),
      prochaineTentative: prochaineTentative == null && nullToAbsent
          ? const Value.absent()
          : Value(prochaineTentative),
      imprimeLe: imprimeLe == null && nullToAbsent
          ? const Value.absent()
          : Value(imprimeLe),
    );
  }

  factory TravailImpression.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TravailImpression(
      id: serializer.fromJson<String>(json['id']),
      genre: serializer.fromJson<String>(json['genre']),
      cible: serializer.fromJson<String>(json['cible']),
      titre: serializer.fromJson<String>(json['titre']),
      contenu: serializer.fromJson<Uint8List>(json['contenu']),
      apercu: serializer.fromJson<String>(json['apercu']),
      etat: serializer.fromJson<String>(json['etat']),
      tentatives: serializer.fromJson<int>(json['tentatives']),
      derniereErreur: serializer.fromJson<String?>(json['derniereErreur']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
      prochaineTentative: serializer.fromJson<DateTime?>(
        json['prochaineTentative'],
      ),
      imprimeLe: serializer.fromJson<DateTime?>(json['imprimeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'genre': serializer.toJson<String>(genre),
      'cible': serializer.toJson<String>(cible),
      'titre': serializer.toJson<String>(titre),
      'contenu': serializer.toJson<Uint8List>(contenu),
      'apercu': serializer.toJson<String>(apercu),
      'etat': serializer.toJson<String>(etat),
      'tentatives': serializer.toJson<int>(tentatives),
      'derniereErreur': serializer.toJson<String?>(derniereErreur),
      'creeLe': serializer.toJson<DateTime>(creeLe),
      'prochaineTentative': serializer.toJson<DateTime?>(prochaineTentative),
      'imprimeLe': serializer.toJson<DateTime?>(imprimeLe),
    };
  }

  TravailImpression copyWith({
    String? id,
    String? genre,
    String? cible,
    String? titre,
    Uint8List? contenu,
    String? apercu,
    String? etat,
    int? tentatives,
    Value<String?> derniereErreur = const Value.absent(),
    DateTime? creeLe,
    Value<DateTime?> prochaineTentative = const Value.absent(),
    Value<DateTime?> imprimeLe = const Value.absent(),
  }) => TravailImpression(
    id: id ?? this.id,
    genre: genre ?? this.genre,
    cible: cible ?? this.cible,
    titre: titre ?? this.titre,
    contenu: contenu ?? this.contenu,
    apercu: apercu ?? this.apercu,
    etat: etat ?? this.etat,
    tentatives: tentatives ?? this.tentatives,
    derniereErreur: derniereErreur.present
        ? derniereErreur.value
        : this.derniereErreur,
    creeLe: creeLe ?? this.creeLe,
    prochaineTentative: prochaineTentative.present
        ? prochaineTentative.value
        : this.prochaineTentative,
    imprimeLe: imprimeLe.present ? imprimeLe.value : this.imprimeLe,
  );
  TravailImpression copyWithCompanion(PrintJobsCompanion data) {
    return TravailImpression(
      id: data.id.present ? data.id.value : this.id,
      genre: data.genre.present ? data.genre.value : this.genre,
      cible: data.cible.present ? data.cible.value : this.cible,
      titre: data.titre.present ? data.titre.value : this.titre,
      contenu: data.contenu.present ? data.contenu.value : this.contenu,
      apercu: data.apercu.present ? data.apercu.value : this.apercu,
      etat: data.etat.present ? data.etat.value : this.etat,
      tentatives: data.tentatives.present
          ? data.tentatives.value
          : this.tentatives,
      derniereErreur: data.derniereErreur.present
          ? data.derniereErreur.value
          : this.derniereErreur,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
      prochaineTentative: data.prochaineTentative.present
          ? data.prochaineTentative.value
          : this.prochaineTentative,
      imprimeLe: data.imprimeLe.present ? data.imprimeLe.value : this.imprimeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TravailImpression(')
          ..write('id: $id, ')
          ..write('genre: $genre, ')
          ..write('cible: $cible, ')
          ..write('titre: $titre, ')
          ..write('contenu: $contenu, ')
          ..write('apercu: $apercu, ')
          ..write('etat: $etat, ')
          ..write('tentatives: $tentatives, ')
          ..write('derniereErreur: $derniereErreur, ')
          ..write('creeLe: $creeLe, ')
          ..write('prochaineTentative: $prochaineTentative, ')
          ..write('imprimeLe: $imprimeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    genre,
    cible,
    titre,
    $driftBlobEquality.hash(contenu),
    apercu,
    etat,
    tentatives,
    derniereErreur,
    creeLe,
    prochaineTentative,
    imprimeLe,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TravailImpression &&
          other.id == this.id &&
          other.genre == this.genre &&
          other.cible == this.cible &&
          other.titre == this.titre &&
          $driftBlobEquality.equals(other.contenu, this.contenu) &&
          other.apercu == this.apercu &&
          other.etat == this.etat &&
          other.tentatives == this.tentatives &&
          other.derniereErreur == this.derniereErreur &&
          other.creeLe == this.creeLe &&
          other.prochaineTentative == this.prochaineTentative &&
          other.imprimeLe == this.imprimeLe);
}

class PrintJobsCompanion extends UpdateCompanion<TravailImpression> {
  final Value<String> id;
  final Value<String> genre;
  final Value<String> cible;
  final Value<String> titre;
  final Value<Uint8List> contenu;
  final Value<String> apercu;
  final Value<String> etat;
  final Value<int> tentatives;
  final Value<String?> derniereErreur;
  final Value<DateTime> creeLe;
  final Value<DateTime?> prochaineTentative;
  final Value<DateTime?> imprimeLe;
  final Value<int> rowid;
  const PrintJobsCompanion({
    this.id = const Value.absent(),
    this.genre = const Value.absent(),
    this.cible = const Value.absent(),
    this.titre = const Value.absent(),
    this.contenu = const Value.absent(),
    this.apercu = const Value.absent(),
    this.etat = const Value.absent(),
    this.tentatives = const Value.absent(),
    this.derniereErreur = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.prochaineTentative = const Value.absent(),
    this.imprimeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrintJobsCompanion.insert({
    required String id,
    required String genre,
    required String cible,
    required String titre,
    required Uint8List contenu,
    this.apercu = const Value.absent(),
    this.etat = const Value.absent(),
    this.tentatives = const Value.absent(),
    this.derniereErreur = const Value.absent(),
    required DateTime creeLe,
    this.prochaineTentative = const Value.absent(),
    this.imprimeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       genre = Value(genre),
       cible = Value(cible),
       titre = Value(titre),
       contenu = Value(contenu),
       creeLe = Value(creeLe);
  static Insertable<TravailImpression> custom({
    Expression<String>? id,
    Expression<String>? genre,
    Expression<String>? cible,
    Expression<String>? titre,
    Expression<Uint8List>? contenu,
    Expression<String>? apercu,
    Expression<String>? etat,
    Expression<int>? tentatives,
    Expression<String>? derniereErreur,
    Expression<DateTime>? creeLe,
    Expression<DateTime>? prochaineTentative,
    Expression<DateTime>? imprimeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (genre != null) 'genre': genre,
      if (cible != null) 'cible': cible,
      if (titre != null) 'titre': titre,
      if (contenu != null) 'contenu': contenu,
      if (apercu != null) 'apercu': apercu,
      if (etat != null) 'etat': etat,
      if (tentatives != null) 'tentatives': tentatives,
      if (derniereErreur != null) 'derniere_erreur': derniereErreur,
      if (creeLe != null) 'cree_le': creeLe,
      if (prochaineTentative != null) 'prochaine_tentative': prochaineTentative,
      if (imprimeLe != null) 'imprime_le': imprimeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrintJobsCompanion copyWith({
    Value<String>? id,
    Value<String>? genre,
    Value<String>? cible,
    Value<String>? titre,
    Value<Uint8List>? contenu,
    Value<String>? apercu,
    Value<String>? etat,
    Value<int>? tentatives,
    Value<String?>? derniereErreur,
    Value<DateTime>? creeLe,
    Value<DateTime?>? prochaineTentative,
    Value<DateTime?>? imprimeLe,
    Value<int>? rowid,
  }) {
    return PrintJobsCompanion(
      id: id ?? this.id,
      genre: genre ?? this.genre,
      cible: cible ?? this.cible,
      titre: titre ?? this.titre,
      contenu: contenu ?? this.contenu,
      apercu: apercu ?? this.apercu,
      etat: etat ?? this.etat,
      tentatives: tentatives ?? this.tentatives,
      derniereErreur: derniereErreur ?? this.derniereErreur,
      creeLe: creeLe ?? this.creeLe,
      prochaineTentative: prochaineTentative ?? this.prochaineTentative,
      imprimeLe: imprimeLe ?? this.imprimeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (cible.present) {
      map['cible'] = Variable<String>(cible.value);
    }
    if (titre.present) {
      map['titre'] = Variable<String>(titre.value);
    }
    if (contenu.present) {
      map['contenu'] = Variable<Uint8List>(contenu.value);
    }
    if (apercu.present) {
      map['apercu'] = Variable<String>(apercu.value);
    }
    if (etat.present) {
      map['etat'] = Variable<String>(etat.value);
    }
    if (tentatives.present) {
      map['tentatives'] = Variable<int>(tentatives.value);
    }
    if (derniereErreur.present) {
      map['derniere_erreur'] = Variable<String>(derniereErreur.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (prochaineTentative.present) {
      map['prochaine_tentative'] = Variable<DateTime>(prochaineTentative.value);
    }
    if (imprimeLe.present) {
      map['imprime_le'] = Variable<DateTime>(imprimeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrintJobsCompanion(')
          ..write('id: $id, ')
          ..write('genre: $genre, ')
          ..write('cible: $cible, ')
          ..write('titre: $titre, ')
          ..write('contenu: $contenu, ')
          ..write('apercu: $apercu, ')
          ..write('etat: $etat, ')
          ..write('tentatives: $tentatives, ')
          ..write('derniereErreur: $derniereErreur, ')
          ..write('creeLe: $creeLe, ')
          ..write('prochaineTentative: $prochaineTentative, ')
          ..write('imprimeLe: $imprimeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReglagesTable extends Reglages
    with TableInfo<$ReglagesTable, ReglageLocal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReglagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cleMeta = const VerificationMeta('cle');
  @override
  late final GeneratedColumn<String> cle = GeneratedColumn<String>(
    'cle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valeurMeta = const VerificationMeta('valeur');
  @override
  late final GeneratedColumn<String> valeur = GeneratedColumn<String>(
    'valeur',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [cle, valeur];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reglages';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReglageLocal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cle')) {
      context.handle(
        _cleMeta,
        cle.isAcceptableOrUnknown(data['cle']!, _cleMeta),
      );
    } else if (isInserting) {
      context.missing(_cleMeta);
    }
    if (data.containsKey('valeur')) {
      context.handle(
        _valeurMeta,
        valeur.isAcceptableOrUnknown(data['valeur']!, _valeurMeta),
      );
    } else if (isInserting) {
      context.missing(_valeurMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cle};
  @override
  ReglageLocal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReglageLocal(
      cle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cle'],
      )!,
      valeur: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}valeur'],
      )!,
    );
  }

  @override
  $ReglagesTable createAlias(String alias) {
    return $ReglagesTable(attachedDatabase, alias);
  }
}

class ReglageLocal extends DataClass implements Insertable<ReglageLocal> {
  final String cle;
  final String valeur;
  const ReglageLocal({required this.cle, required this.valeur});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cle'] = Variable<String>(cle);
    map['valeur'] = Variable<String>(valeur);
    return map;
  }

  ReglagesCompanion toCompanion(bool nullToAbsent) {
    return ReglagesCompanion(cle: Value(cle), valeur: Value(valeur));
  }

  factory ReglageLocal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReglageLocal(
      cle: serializer.fromJson<String>(json['cle']),
      valeur: serializer.fromJson<String>(json['valeur']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cle': serializer.toJson<String>(cle),
      'valeur': serializer.toJson<String>(valeur),
    };
  }

  ReglageLocal copyWith({String? cle, String? valeur}) =>
      ReglageLocal(cle: cle ?? this.cle, valeur: valeur ?? this.valeur);
  ReglageLocal copyWithCompanion(ReglagesCompanion data) {
    return ReglageLocal(
      cle: data.cle.present ? data.cle.value : this.cle,
      valeur: data.valeur.present ? data.valeur.value : this.valeur,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReglageLocal(')
          ..write('cle: $cle, ')
          ..write('valeur: $valeur')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cle, valeur);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReglageLocal &&
          other.cle == this.cle &&
          other.valeur == this.valeur);
}

class ReglagesCompanion extends UpdateCompanion<ReglageLocal> {
  final Value<String> cle;
  final Value<String> valeur;
  final Value<int> rowid;
  const ReglagesCompanion({
    this.cle = const Value.absent(),
    this.valeur = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReglagesCompanion.insert({
    required String cle,
    required String valeur,
    this.rowid = const Value.absent(),
  }) : cle = Value(cle),
       valeur = Value(valeur);
  static Insertable<ReglageLocal> custom({
    Expression<String>? cle,
    Expression<String>? valeur,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cle != null) 'cle': cle,
      if (valeur != null) 'valeur': valeur,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReglagesCompanion copyWith({
    Value<String>? cle,
    Value<String>? valeur,
    Value<int>? rowid,
  }) {
    return ReglagesCompanion(
      cle: cle ?? this.cle,
      valeur: valeur ?? this.valeur,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cle.present) {
      map['cle'] = Variable<String>(cle.value);
    }
    if (valeur.present) {
      map['valeur'] = Variable<String>(valeur.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReglagesCompanion(')
          ..write('cle: $cle, ')
          ..write('valeur: $valeur, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RemboursementsTable extends Remboursements
    with TableInfo<$RemboursementsTable, RemboursementLocal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemboursementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandeIdMeta = const VerificationMeta(
    'commandeId',
  );
  @override
  late final GeneratedColumn<String> commandeId = GeneratedColumn<String>(
    'commande_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id)',
    ),
  );
  static const VerificationMeta _montantMeta = const VerificationMeta(
    'montant',
  );
  @override
  late final GeneratedColumn<int> montant = GeneratedColumn<int>(
    'montant',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moyenMeta = const VerificationMeta('moyen');
  @override
  late final GeneratedColumn<String> moyen = GeneratedColumn<String>(
    'moyen',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _motifMeta = const VerificationMeta('motif');
  @override
  late final GeneratedColumn<String> motif = GeneratedColumn<String>(
    'motif',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acteurIdMeta = const VerificationMeta(
    'acteurId',
  );
  @override
  late final GeneratedColumn<String> acteurId = GeneratedColumn<String>(
    'acteur_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nomActeurMeta = const VerificationMeta(
    'nomActeur',
  );
  @override
  late final GeneratedColumn<String> nomActeur = GeneratedColumn<String>(
    'nom_acteur',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    commandeId,
    montant,
    moyen,
    motif,
    acteurId,
    nomActeur,
    sessionId,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'remboursements';
  @override
  VerificationContext validateIntegrity(
    Insertable<RemboursementLocal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('commande_id')) {
      context.handle(
        _commandeIdMeta,
        commandeId.isAcceptableOrUnknown(data['commande_id']!, _commandeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_commandeIdMeta);
    }
    if (data.containsKey('montant')) {
      context.handle(
        _montantMeta,
        montant.isAcceptableOrUnknown(data['montant']!, _montantMeta),
      );
    } else if (isInserting) {
      context.missing(_montantMeta);
    }
    if (data.containsKey('moyen')) {
      context.handle(
        _moyenMeta,
        moyen.isAcceptableOrUnknown(data['moyen']!, _moyenMeta),
      );
    } else if (isInserting) {
      context.missing(_moyenMeta);
    }
    if (data.containsKey('motif')) {
      context.handle(
        _motifMeta,
        motif.isAcceptableOrUnknown(data['motif']!, _motifMeta),
      );
    } else if (isInserting) {
      context.missing(_motifMeta);
    }
    if (data.containsKey('acteur_id')) {
      context.handle(
        _acteurIdMeta,
        acteurId.isAcceptableOrUnknown(data['acteur_id']!, _acteurIdMeta),
      );
    }
    if (data.containsKey('nom_acteur')) {
      context.handle(
        _nomActeurMeta,
        nomActeur.isAcceptableOrUnknown(data['nom_acteur']!, _nomActeurMeta),
      );
    } else if (isInserting) {
      context.missing(_nomActeurMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RemboursementLocal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RemboursementLocal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      commandeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}commande_id'],
      )!,
      montant: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}montant'],
      )!,
      moyen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}moyen'],
      )!,
      motif: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motif'],
      )!,
      acteurId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acteur_id'],
      ),
      nomActeur: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom_acteur'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      ),
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $RemboursementsTable createAlias(String alias) {
    return $RemboursementsTable(attachedDatabase, alias);
  }
}

class RemboursementLocal extends DataClass
    implements Insertable<RemboursementLocal> {
  final String id;
  final String commandeId;
  final int montant;
  final String moyen;
  final String motif;
  final String? acteurId;
  final String nomActeur;
  final String? sessionId;
  final DateTime creeLe;
  const RemboursementLocal({
    required this.id,
    required this.commandeId,
    required this.montant,
    required this.moyen,
    required this.motif,
    this.acteurId,
    required this.nomActeur,
    this.sessionId,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['commande_id'] = Variable<String>(commandeId);
    map['montant'] = Variable<int>(montant);
    map['moyen'] = Variable<String>(moyen);
    map['motif'] = Variable<String>(motif);
    if (!nullToAbsent || acteurId != null) {
      map['acteur_id'] = Variable<String>(acteurId);
    }
    map['nom_acteur'] = Variable<String>(nomActeur);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<String>(sessionId);
    }
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  RemboursementsCompanion toCompanion(bool nullToAbsent) {
    return RemboursementsCompanion(
      id: Value(id),
      commandeId: Value(commandeId),
      montant: Value(montant),
      moyen: Value(moyen),
      motif: Value(motif),
      acteurId: acteurId == null && nullToAbsent
          ? const Value.absent()
          : Value(acteurId),
      nomActeur: Value(nomActeur),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      creeLe: Value(creeLe),
    );
  }

  factory RemboursementLocal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RemboursementLocal(
      id: serializer.fromJson<String>(json['id']),
      commandeId: serializer.fromJson<String>(json['commandeId']),
      montant: serializer.fromJson<int>(json['montant']),
      moyen: serializer.fromJson<String>(json['moyen']),
      motif: serializer.fromJson<String>(json['motif']),
      acteurId: serializer.fromJson<String?>(json['acteurId']),
      nomActeur: serializer.fromJson<String>(json['nomActeur']),
      sessionId: serializer.fromJson<String?>(json['sessionId']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'commandeId': serializer.toJson<String>(commandeId),
      'montant': serializer.toJson<int>(montant),
      'moyen': serializer.toJson<String>(moyen),
      'motif': serializer.toJson<String>(motif),
      'acteurId': serializer.toJson<String?>(acteurId),
      'nomActeur': serializer.toJson<String>(nomActeur),
      'sessionId': serializer.toJson<String?>(sessionId),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  RemboursementLocal copyWith({
    String? id,
    String? commandeId,
    int? montant,
    String? moyen,
    String? motif,
    Value<String?> acteurId = const Value.absent(),
    String? nomActeur,
    Value<String?> sessionId = const Value.absent(),
    DateTime? creeLe,
  }) => RemboursementLocal(
    id: id ?? this.id,
    commandeId: commandeId ?? this.commandeId,
    montant: montant ?? this.montant,
    moyen: moyen ?? this.moyen,
    motif: motif ?? this.motif,
    acteurId: acteurId.present ? acteurId.value : this.acteurId,
    nomActeur: nomActeur ?? this.nomActeur,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    creeLe: creeLe ?? this.creeLe,
  );
  RemboursementLocal copyWithCompanion(RemboursementsCompanion data) {
    return RemboursementLocal(
      id: data.id.present ? data.id.value : this.id,
      commandeId: data.commandeId.present
          ? data.commandeId.value
          : this.commandeId,
      montant: data.montant.present ? data.montant.value : this.montant,
      moyen: data.moyen.present ? data.moyen.value : this.moyen,
      motif: data.motif.present ? data.motif.value : this.motif,
      acteurId: data.acteurId.present ? data.acteurId.value : this.acteurId,
      nomActeur: data.nomActeur.present ? data.nomActeur.value : this.nomActeur,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RemboursementLocal(')
          ..write('id: $id, ')
          ..write('commandeId: $commandeId, ')
          ..write('montant: $montant, ')
          ..write('moyen: $moyen, ')
          ..write('motif: $motif, ')
          ..write('acteurId: $acteurId, ')
          ..write('nomActeur: $nomActeur, ')
          ..write('sessionId: $sessionId, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    commandeId,
    montant,
    moyen,
    motif,
    acteurId,
    nomActeur,
    sessionId,
    creeLe,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RemboursementLocal &&
          other.id == this.id &&
          other.commandeId == this.commandeId &&
          other.montant == this.montant &&
          other.moyen == this.moyen &&
          other.motif == this.motif &&
          other.acteurId == this.acteurId &&
          other.nomActeur == this.nomActeur &&
          other.sessionId == this.sessionId &&
          other.creeLe == this.creeLe);
}

class RemboursementsCompanion extends UpdateCompanion<RemboursementLocal> {
  final Value<String> id;
  final Value<String> commandeId;
  final Value<int> montant;
  final Value<String> moyen;
  final Value<String> motif;
  final Value<String?> acteurId;
  final Value<String> nomActeur;
  final Value<String?> sessionId;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const RemboursementsCompanion({
    this.id = const Value.absent(),
    this.commandeId = const Value.absent(),
    this.montant = const Value.absent(),
    this.moyen = const Value.absent(),
    this.motif = const Value.absent(),
    this.acteurId = const Value.absent(),
    this.nomActeur = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RemboursementsCompanion.insert({
    required String id,
    required String commandeId,
    required int montant,
    required String moyen,
    required String motif,
    this.acteurId = const Value.absent(),
    required String nomActeur,
    this.sessionId = const Value.absent(),
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       commandeId = Value(commandeId),
       montant = Value(montant),
       moyen = Value(moyen),
       motif = Value(motif),
       nomActeur = Value(nomActeur),
       creeLe = Value(creeLe);
  static Insertable<RemboursementLocal> custom({
    Expression<String>? id,
    Expression<String>? commandeId,
    Expression<int>? montant,
    Expression<String>? moyen,
    Expression<String>? motif,
    Expression<String>? acteurId,
    Expression<String>? nomActeur,
    Expression<String>? sessionId,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (commandeId != null) 'commande_id': commandeId,
      if (montant != null) 'montant': montant,
      if (moyen != null) 'moyen': moyen,
      if (motif != null) 'motif': motif,
      if (acteurId != null) 'acteur_id': acteurId,
      if (nomActeur != null) 'nom_acteur': nomActeur,
      if (sessionId != null) 'session_id': sessionId,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RemboursementsCompanion copyWith({
    Value<String>? id,
    Value<String>? commandeId,
    Value<int>? montant,
    Value<String>? moyen,
    Value<String>? motif,
    Value<String?>? acteurId,
    Value<String>? nomActeur,
    Value<String?>? sessionId,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return RemboursementsCompanion(
      id: id ?? this.id,
      commandeId: commandeId ?? this.commandeId,
      montant: montant ?? this.montant,
      moyen: moyen ?? this.moyen,
      motif: motif ?? this.motif,
      acteurId: acteurId ?? this.acteurId,
      nomActeur: nomActeur ?? this.nomActeur,
      sessionId: sessionId ?? this.sessionId,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (commandeId.present) {
      map['commande_id'] = Variable<String>(commandeId.value);
    }
    if (montant.present) {
      map['montant'] = Variable<int>(montant.value);
    }
    if (moyen.present) {
      map['moyen'] = Variable<String>(moyen.value);
    }
    if (motif.present) {
      map['motif'] = Variable<String>(motif.value);
    }
    if (acteurId.present) {
      map['acteur_id'] = Variable<String>(acteurId.value);
    }
    if (nomActeur.present) {
      map['nom_acteur'] = Variable<String>(nomActeur.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemboursementsCompanion(')
          ..write('id: $id, ')
          ..write('commandeId: $commandeId, ')
          ..write('montant: $montant, ')
          ..write('moyen: $moyen, ')
          ..write('motif: $motif, ')
          ..write('acteurId: $acteurId, ')
          ..write('nomActeur: $nomActeur, ')
          ..write('sessionId: $sessionId, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IngredientsTable extends Ingredients
    with TableInfo<$IngredientsTable, Ingredient> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IngredientsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uniteMeta = const VerificationMeta('unite');
  @override
  late final GeneratedColumn<String> unite = GeneratedColumn<String>(
    'unite',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pièce'),
  );
  static const VerificationMeta _stockMeta = const VerificationMeta('stock');
  @override
  late final GeneratedColumn<int> stock = GeneratedColumn<int>(
    'stock',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _seuilMeta = const VerificationMeta('seuil');
  @override
  late final GeneratedColumn<int> seuil = GeneratedColumn<int>(
    'seuil',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _coutMoyenMeta = const VerificationMeta(
    'coutMoyen',
  );
  @override
  late final GeneratedColumn<int> coutMoyen = GeneratedColumn<int>(
    'cout_moyen',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _fournisseurIdMeta = const VerificationMeta(
    'fournisseurId',
  );
  @override
  late final GeneratedColumn<String> fournisseurId = GeneratedColumn<String>(
    'fournisseur_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nom,
    unite,
    stock,
    seuil,
    coutMoyen,
    fournisseurId,
    actif,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ingredients';
  @override
  VerificationContext validateIntegrity(
    Insertable<Ingredient> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('unite')) {
      context.handle(
        _uniteMeta,
        unite.isAcceptableOrUnknown(data['unite']!, _uniteMeta),
      );
    }
    if (data.containsKey('stock')) {
      context.handle(
        _stockMeta,
        stock.isAcceptableOrUnknown(data['stock']!, _stockMeta),
      );
    }
    if (data.containsKey('seuil')) {
      context.handle(
        _seuilMeta,
        seuil.isAcceptableOrUnknown(data['seuil']!, _seuilMeta),
      );
    }
    if (data.containsKey('cout_moyen')) {
      context.handle(
        _coutMoyenMeta,
        coutMoyen.isAcceptableOrUnknown(data['cout_moyen']!, _coutMoyenMeta),
      );
    }
    if (data.containsKey('fournisseur_id')) {
      context.handle(
        _fournisseurIdMeta,
        fournisseurId.isAcceptableOrUnknown(
          data['fournisseur_id']!,
          _fournisseurIdMeta,
        ),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Ingredient map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Ingredient(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      unite: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unite'],
      )!,
      stock: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stock'],
      )!,
      seuil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seuil'],
      )!,
      coutMoyen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cout_moyen'],
      )!,
      fournisseurId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fournisseur_id'],
      ),
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
    );
  }

  @override
  $IngredientsTable createAlias(String alias) {
    return $IngredientsTable(attachedDatabase, alias);
  }
}

class Ingredient extends DataClass implements Insertable<Ingredient> {
  final String id;
  final String nom;

  /// `kg`, `L`, `pièce`…
  final String unite;
  final int stock;

  /// En dessous (ou égal), l'ingrédient est signalé.
  final int seuil;

  /// Coût moyen pondéré, millimes par unité.
  final int coutMoyen;
  final String? fournisseurId;
  final bool actif;
  const Ingredient({
    required this.id,
    required this.nom,
    required this.unite,
    required this.stock,
    required this.seuil,
    required this.coutMoyen,
    this.fournisseurId,
    required this.actif,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['unite'] = Variable<String>(unite);
    map['stock'] = Variable<int>(stock);
    map['seuil'] = Variable<int>(seuil);
    map['cout_moyen'] = Variable<int>(coutMoyen);
    if (!nullToAbsent || fournisseurId != null) {
      map['fournisseur_id'] = Variable<String>(fournisseurId);
    }
    map['actif'] = Variable<bool>(actif);
    return map;
  }

  IngredientsCompanion toCompanion(bool nullToAbsent) {
    return IngredientsCompanion(
      id: Value(id),
      nom: Value(nom),
      unite: Value(unite),
      stock: Value(stock),
      seuil: Value(seuil),
      coutMoyen: Value(coutMoyen),
      fournisseurId: fournisseurId == null && nullToAbsent
          ? const Value.absent()
          : Value(fournisseurId),
      actif: Value(actif),
    );
  }

  factory Ingredient.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Ingredient(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      unite: serializer.fromJson<String>(json['unite']),
      stock: serializer.fromJson<int>(json['stock']),
      seuil: serializer.fromJson<int>(json['seuil']),
      coutMoyen: serializer.fromJson<int>(json['coutMoyen']),
      fournisseurId: serializer.fromJson<String?>(json['fournisseurId']),
      actif: serializer.fromJson<bool>(json['actif']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'unite': serializer.toJson<String>(unite),
      'stock': serializer.toJson<int>(stock),
      'seuil': serializer.toJson<int>(seuil),
      'coutMoyen': serializer.toJson<int>(coutMoyen),
      'fournisseurId': serializer.toJson<String?>(fournisseurId),
      'actif': serializer.toJson<bool>(actif),
    };
  }

  Ingredient copyWith({
    String? id,
    String? nom,
    String? unite,
    int? stock,
    int? seuil,
    int? coutMoyen,
    Value<String?> fournisseurId = const Value.absent(),
    bool? actif,
  }) => Ingredient(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    unite: unite ?? this.unite,
    stock: stock ?? this.stock,
    seuil: seuil ?? this.seuil,
    coutMoyen: coutMoyen ?? this.coutMoyen,
    fournisseurId: fournisseurId.present
        ? fournisseurId.value
        : this.fournisseurId,
    actif: actif ?? this.actif,
  );
  Ingredient copyWithCompanion(IngredientsCompanion data) {
    return Ingredient(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      unite: data.unite.present ? data.unite.value : this.unite,
      stock: data.stock.present ? data.stock.value : this.stock,
      seuil: data.seuil.present ? data.seuil.value : this.seuil,
      coutMoyen: data.coutMoyen.present ? data.coutMoyen.value : this.coutMoyen,
      fournisseurId: data.fournisseurId.present
          ? data.fournisseurId.value
          : this.fournisseurId,
      actif: data.actif.present ? data.actif.value : this.actif,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Ingredient(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('unite: $unite, ')
          ..write('stock: $stock, ')
          ..write('seuil: $seuil, ')
          ..write('coutMoyen: $coutMoyen, ')
          ..write('fournisseurId: $fournisseurId, ')
          ..write('actif: $actif')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    nom,
    unite,
    stock,
    seuil,
    coutMoyen,
    fournisseurId,
    actif,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Ingredient &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.unite == this.unite &&
          other.stock == this.stock &&
          other.seuil == this.seuil &&
          other.coutMoyen == this.coutMoyen &&
          other.fournisseurId == this.fournisseurId &&
          other.actif == this.actif);
}

class IngredientsCompanion extends UpdateCompanion<Ingredient> {
  final Value<String> id;
  final Value<String> nom;
  final Value<String> unite;
  final Value<int> stock;
  final Value<int> seuil;
  final Value<int> coutMoyen;
  final Value<String?> fournisseurId;
  final Value<bool> actif;
  final Value<int> rowid;
  const IngredientsCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.unite = const Value.absent(),
    this.stock = const Value.absent(),
    this.seuil = const Value.absent(),
    this.coutMoyen = const Value.absent(),
    this.fournisseurId = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IngredientsCompanion.insert({
    required String id,
    required String nom,
    this.unite = const Value.absent(),
    this.stock = const Value.absent(),
    this.seuil = const Value.absent(),
    this.coutMoyen = const Value.absent(),
    this.fournisseurId = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom);
  static Insertable<Ingredient> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<String>? unite,
    Expression<int>? stock,
    Expression<int>? seuil,
    Expression<int>? coutMoyen,
    Expression<String>? fournisseurId,
    Expression<bool>? actif,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (unite != null) 'unite': unite,
      if (stock != null) 'stock': stock,
      if (seuil != null) 'seuil': seuil,
      if (coutMoyen != null) 'cout_moyen': coutMoyen,
      if (fournisseurId != null) 'fournisseur_id': fournisseurId,
      if (actif != null) 'actif': actif,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IngredientsCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<String>? unite,
    Value<int>? stock,
    Value<int>? seuil,
    Value<int>? coutMoyen,
    Value<String?>? fournisseurId,
    Value<bool>? actif,
    Value<int>? rowid,
  }) {
    return IngredientsCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      unite: unite ?? this.unite,
      stock: stock ?? this.stock,
      seuil: seuil ?? this.seuil,
      coutMoyen: coutMoyen ?? this.coutMoyen,
      fournisseurId: fournisseurId ?? this.fournisseurId,
      actif: actif ?? this.actif,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (unite.present) {
      map['unite'] = Variable<String>(unite.value);
    }
    if (stock.present) {
      map['stock'] = Variable<int>(stock.value);
    }
    if (seuil.present) {
      map['seuil'] = Variable<int>(seuil.value);
    }
    if (coutMoyen.present) {
      map['cout_moyen'] = Variable<int>(coutMoyen.value);
    }
    if (fournisseurId.present) {
      map['fournisseur_id'] = Variable<String>(fournisseurId.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IngredientsCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('unite: $unite, ')
          ..write('stock: $stock, ')
          ..write('seuil: $seuil, ')
          ..write('coutMoyen: $coutMoyen, ')
          ..write('fournisseurId: $fournisseurId, ')
          ..write('actif: $actif, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecettesTable extends Recettes
    with TableInfo<$RecettesTable, LigneRecette> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecettesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _produitIdMeta = const VerificationMeta(
    'produitId',
  );
  @override
  late final GeneratedColumn<String> produitId = GeneratedColumn<String>(
    'produit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _ingredientIdMeta = const VerificationMeta(
    'ingredientId',
  );
  @override
  late final GeneratedColumn<String> ingredientId = GeneratedColumn<String>(
    'ingredient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ingredients (id)',
    ),
  );
  static const VerificationMeta _quantiteMeta = const VerificationMeta(
    'quantite',
  );
  @override
  late final GeneratedColumn<int> quantite = GeneratedColumn<int>(
    'quantite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, produitId, ingredientId, quantite];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recettes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LigneRecette> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('produit_id')) {
      context.handle(
        _produitIdMeta,
        produitId.isAcceptableOrUnknown(data['produit_id']!, _produitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_produitIdMeta);
    }
    if (data.containsKey('ingredient_id')) {
      context.handle(
        _ingredientIdMeta,
        ingredientId.isAcceptableOrUnknown(
          data['ingredient_id']!,
          _ingredientIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ingredientIdMeta);
    }
    if (data.containsKey('quantite')) {
      context.handle(
        _quantiteMeta,
        quantite.isAcceptableOrUnknown(data['quantite']!, _quantiteMeta),
      );
    } else if (isInserting) {
      context.missing(_quantiteMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LigneRecette map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LigneRecette(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      produitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}produit_id'],
      )!,
      ingredientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ingredient_id'],
      )!,
      quantite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantite'],
      )!,
    );
  }

  @override
  $RecettesTable createAlias(String alias) {
    return $RecettesTable(attachedDatabase, alias);
  }
}

class LigneRecette extends DataClass implements Insertable<LigneRecette> {
  final String id;
  final String produitId;
  final String ingredientId;
  final int quantite;
  const LigneRecette({
    required this.id,
    required this.produitId,
    required this.ingredientId,
    required this.quantite,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['produit_id'] = Variable<String>(produitId);
    map['ingredient_id'] = Variable<String>(ingredientId);
    map['quantite'] = Variable<int>(quantite);
    return map;
  }

  RecettesCompanion toCompanion(bool nullToAbsent) {
    return RecettesCompanion(
      id: Value(id),
      produitId: Value(produitId),
      ingredientId: Value(ingredientId),
      quantite: Value(quantite),
    );
  }

  factory LigneRecette.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LigneRecette(
      id: serializer.fromJson<String>(json['id']),
      produitId: serializer.fromJson<String>(json['produitId']),
      ingredientId: serializer.fromJson<String>(json['ingredientId']),
      quantite: serializer.fromJson<int>(json['quantite']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'produitId': serializer.toJson<String>(produitId),
      'ingredientId': serializer.toJson<String>(ingredientId),
      'quantite': serializer.toJson<int>(quantite),
    };
  }

  LigneRecette copyWith({
    String? id,
    String? produitId,
    String? ingredientId,
    int? quantite,
  }) => LigneRecette(
    id: id ?? this.id,
    produitId: produitId ?? this.produitId,
    ingredientId: ingredientId ?? this.ingredientId,
    quantite: quantite ?? this.quantite,
  );
  LigneRecette copyWithCompanion(RecettesCompanion data) {
    return LigneRecette(
      id: data.id.present ? data.id.value : this.id,
      produitId: data.produitId.present ? data.produitId.value : this.produitId,
      ingredientId: data.ingredientId.present
          ? data.ingredientId.value
          : this.ingredientId,
      quantite: data.quantite.present ? data.quantite.value : this.quantite,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LigneRecette(')
          ..write('id: $id, ')
          ..write('produitId: $produitId, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('quantite: $quantite')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, produitId, ingredientId, quantite);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LigneRecette &&
          other.id == this.id &&
          other.produitId == this.produitId &&
          other.ingredientId == this.ingredientId &&
          other.quantite == this.quantite);
}

class RecettesCompanion extends UpdateCompanion<LigneRecette> {
  final Value<String> id;
  final Value<String> produitId;
  final Value<String> ingredientId;
  final Value<int> quantite;
  final Value<int> rowid;
  const RecettesCompanion({
    this.id = const Value.absent(),
    this.produitId = const Value.absent(),
    this.ingredientId = const Value.absent(),
    this.quantite = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecettesCompanion.insert({
    required String id,
    required String produitId,
    required String ingredientId,
    required int quantite,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       produitId = Value(produitId),
       ingredientId = Value(ingredientId),
       quantite = Value(quantite);
  static Insertable<LigneRecette> custom({
    Expression<String>? id,
    Expression<String>? produitId,
    Expression<String>? ingredientId,
    Expression<int>? quantite,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (produitId != null) 'produit_id': produitId,
      if (ingredientId != null) 'ingredient_id': ingredientId,
      if (quantite != null) 'quantite': quantite,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecettesCompanion copyWith({
    Value<String>? id,
    Value<String>? produitId,
    Value<String>? ingredientId,
    Value<int>? quantite,
    Value<int>? rowid,
  }) {
    return RecettesCompanion(
      id: id ?? this.id,
      produitId: produitId ?? this.produitId,
      ingredientId: ingredientId ?? this.ingredientId,
      quantite: quantite ?? this.quantite,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (produitId.present) {
      map['produit_id'] = Variable<String>(produitId.value);
    }
    if (ingredientId.present) {
      map['ingredient_id'] = Variable<String>(ingredientId.value);
    }
    if (quantite.present) {
      map['quantite'] = Variable<int>(quantite.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecettesCompanion(')
          ..write('id: $id, ')
          ..write('produitId: $produitId, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('quantite: $quantite, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MouvementsStockTable extends MouvementsStock
    with TableInfo<$MouvementsStockTable, MouvementStock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MouvementsStockTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ingredientIdMeta = const VerificationMeta(
    'ingredientId',
  );
  @override
  late final GeneratedColumn<String> ingredientId = GeneratedColumn<String>(
    'ingredient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ingredients (id)',
    ),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantiteMeta = const VerificationMeta(
    'quantite',
  );
  @override
  late final GeneratedColumn<int> quantite = GeneratedColumn<int>(
    'quantite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coutUnitaireMeta = const VerificationMeta(
    'coutUnitaire',
  );
  @override
  late final GeneratedColumn<int> coutUnitaire = GeneratedColumn<int>(
    'cout_unitaire',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _acteurNomMeta = const VerificationMeta(
    'acteurNom',
  );
  @override
  late final GeneratedColumn<String> acteurNom = GeneratedColumn<String>(
    'acteur_nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ingredientId,
    type,
    quantite,
    coutUnitaire,
    reference,
    note,
    acteurNom,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mouvements_stock';
  @override
  VerificationContext validateIntegrity(
    Insertable<MouvementStock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ingredient_id')) {
      context.handle(
        _ingredientIdMeta,
        ingredientId.isAcceptableOrUnknown(
          data['ingredient_id']!,
          _ingredientIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ingredientIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('quantite')) {
      context.handle(
        _quantiteMeta,
        quantite.isAcceptableOrUnknown(data['quantite']!, _quantiteMeta),
      );
    } else if (isInserting) {
      context.missing(_quantiteMeta);
    }
    if (data.containsKey('cout_unitaire')) {
      context.handle(
        _coutUnitaireMeta,
        coutUnitaire.isAcceptableOrUnknown(
          data['cout_unitaire']!,
          _coutUnitaireMeta,
        ),
      );
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('acteur_nom')) {
      context.handle(
        _acteurNomMeta,
        acteurNom.isAcceptableOrUnknown(data['acteur_nom']!, _acteurNomMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MouvementStock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MouvementStock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ingredientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ingredient_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      quantite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantite'],
      )!,
      coutUnitaire: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cout_unitaire'],
      ),
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      acteurNom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acteur_nom'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $MouvementsStockTable createAlias(String alias) {
    return $MouvementsStockTable(attachedDatabase, alias);
  }
}

class MouvementStock extends DataClass implements Insertable<MouvementStock> {
  final String id;
  final String ingredientId;
  final String type;

  /// Signé : négatif = sortie.
  final int quantite;
  final int? coutUnitaire;

  /// Commande, achat ou inventaire à l'origine.
  final String? reference;
  final String? note;
  final String acteurNom;
  final DateTime creeLe;
  const MouvementStock({
    required this.id,
    required this.ingredientId,
    required this.type,
    required this.quantite,
    this.coutUnitaire,
    this.reference,
    this.note,
    required this.acteurNom,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['ingredient_id'] = Variable<String>(ingredientId);
    map['type'] = Variable<String>(type);
    map['quantite'] = Variable<int>(quantite);
    if (!nullToAbsent || coutUnitaire != null) {
      map['cout_unitaire'] = Variable<int>(coutUnitaire);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['acteur_nom'] = Variable<String>(acteurNom);
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  MouvementsStockCompanion toCompanion(bool nullToAbsent) {
    return MouvementsStockCompanion(
      id: Value(id),
      ingredientId: Value(ingredientId),
      type: Value(type),
      quantite: Value(quantite),
      coutUnitaire: coutUnitaire == null && nullToAbsent
          ? const Value.absent()
          : Value(coutUnitaire),
      reference: reference == null && nullToAbsent
          ? const Value.absent()
          : Value(reference),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      acteurNom: Value(acteurNom),
      creeLe: Value(creeLe),
    );
  }

  factory MouvementStock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MouvementStock(
      id: serializer.fromJson<String>(json['id']),
      ingredientId: serializer.fromJson<String>(json['ingredientId']),
      type: serializer.fromJson<String>(json['type']),
      quantite: serializer.fromJson<int>(json['quantite']),
      coutUnitaire: serializer.fromJson<int?>(json['coutUnitaire']),
      reference: serializer.fromJson<String?>(json['reference']),
      note: serializer.fromJson<String?>(json['note']),
      acteurNom: serializer.fromJson<String>(json['acteurNom']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ingredientId': serializer.toJson<String>(ingredientId),
      'type': serializer.toJson<String>(type),
      'quantite': serializer.toJson<int>(quantite),
      'coutUnitaire': serializer.toJson<int?>(coutUnitaire),
      'reference': serializer.toJson<String?>(reference),
      'note': serializer.toJson<String?>(note),
      'acteurNom': serializer.toJson<String>(acteurNom),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  MouvementStock copyWith({
    String? id,
    String? ingredientId,
    String? type,
    int? quantite,
    Value<int?> coutUnitaire = const Value.absent(),
    Value<String?> reference = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? acteurNom,
    DateTime? creeLe,
  }) => MouvementStock(
    id: id ?? this.id,
    ingredientId: ingredientId ?? this.ingredientId,
    type: type ?? this.type,
    quantite: quantite ?? this.quantite,
    coutUnitaire: coutUnitaire.present ? coutUnitaire.value : this.coutUnitaire,
    reference: reference.present ? reference.value : this.reference,
    note: note.present ? note.value : this.note,
    acteurNom: acteurNom ?? this.acteurNom,
    creeLe: creeLe ?? this.creeLe,
  );
  MouvementStock copyWithCompanion(MouvementsStockCompanion data) {
    return MouvementStock(
      id: data.id.present ? data.id.value : this.id,
      ingredientId: data.ingredientId.present
          ? data.ingredientId.value
          : this.ingredientId,
      type: data.type.present ? data.type.value : this.type,
      quantite: data.quantite.present ? data.quantite.value : this.quantite,
      coutUnitaire: data.coutUnitaire.present
          ? data.coutUnitaire.value
          : this.coutUnitaire,
      reference: data.reference.present ? data.reference.value : this.reference,
      note: data.note.present ? data.note.value : this.note,
      acteurNom: data.acteurNom.present ? data.acteurNom.value : this.acteurNom,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MouvementStock(')
          ..write('id: $id, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('type: $type, ')
          ..write('quantite: $quantite, ')
          ..write('coutUnitaire: $coutUnitaire, ')
          ..write('reference: $reference, ')
          ..write('note: $note, ')
          ..write('acteurNom: $acteurNom, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ingredientId,
    type,
    quantite,
    coutUnitaire,
    reference,
    note,
    acteurNom,
    creeLe,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MouvementStock &&
          other.id == this.id &&
          other.ingredientId == this.ingredientId &&
          other.type == this.type &&
          other.quantite == this.quantite &&
          other.coutUnitaire == this.coutUnitaire &&
          other.reference == this.reference &&
          other.note == this.note &&
          other.acteurNom == this.acteurNom &&
          other.creeLe == this.creeLe);
}

class MouvementsStockCompanion extends UpdateCompanion<MouvementStock> {
  final Value<String> id;
  final Value<String> ingredientId;
  final Value<String> type;
  final Value<int> quantite;
  final Value<int?> coutUnitaire;
  final Value<String?> reference;
  final Value<String?> note;
  final Value<String> acteurNom;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const MouvementsStockCompanion({
    this.id = const Value.absent(),
    this.ingredientId = const Value.absent(),
    this.type = const Value.absent(),
    this.quantite = const Value.absent(),
    this.coutUnitaire = const Value.absent(),
    this.reference = const Value.absent(),
    this.note = const Value.absent(),
    this.acteurNom = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MouvementsStockCompanion.insert({
    required String id,
    required String ingredientId,
    required String type,
    required int quantite,
    this.coutUnitaire = const Value.absent(),
    this.reference = const Value.absent(),
    this.note = const Value.absent(),
    this.acteurNom = const Value.absent(),
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ingredientId = Value(ingredientId),
       type = Value(type),
       quantite = Value(quantite),
       creeLe = Value(creeLe);
  static Insertable<MouvementStock> custom({
    Expression<String>? id,
    Expression<String>? ingredientId,
    Expression<String>? type,
    Expression<int>? quantite,
    Expression<int>? coutUnitaire,
    Expression<String>? reference,
    Expression<String>? note,
    Expression<String>? acteurNom,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ingredientId != null) 'ingredient_id': ingredientId,
      if (type != null) 'type': type,
      if (quantite != null) 'quantite': quantite,
      if (coutUnitaire != null) 'cout_unitaire': coutUnitaire,
      if (reference != null) 'reference': reference,
      if (note != null) 'note': note,
      if (acteurNom != null) 'acteur_nom': acteurNom,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MouvementsStockCompanion copyWith({
    Value<String>? id,
    Value<String>? ingredientId,
    Value<String>? type,
    Value<int>? quantite,
    Value<int?>? coutUnitaire,
    Value<String?>? reference,
    Value<String?>? note,
    Value<String>? acteurNom,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return MouvementsStockCompanion(
      id: id ?? this.id,
      ingredientId: ingredientId ?? this.ingredientId,
      type: type ?? this.type,
      quantite: quantite ?? this.quantite,
      coutUnitaire: coutUnitaire ?? this.coutUnitaire,
      reference: reference ?? this.reference,
      note: note ?? this.note,
      acteurNom: acteurNom ?? this.acteurNom,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ingredientId.present) {
      map['ingredient_id'] = Variable<String>(ingredientId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (quantite.present) {
      map['quantite'] = Variable<int>(quantite.value);
    }
    if (coutUnitaire.present) {
      map['cout_unitaire'] = Variable<int>(coutUnitaire.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (acteurNom.present) {
      map['acteur_nom'] = Variable<String>(acteurNom.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MouvementsStockCompanion(')
          ..write('id: $id, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('type: $type, ')
          ..write('quantite: $quantite, ')
          ..write('coutUnitaire: $coutUnitaire, ')
          ..write('reference: $reference, ')
          ..write('note: $note, ')
          ..write('acteurNom: $acteurNom, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FournisseursTable extends Fournisseurs
    with TableInfo<$FournisseursTable, Fournisseur> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FournisseursTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _telephoneMeta = const VerificationMeta(
    'telephone',
  );
  @override
  late final GeneratedColumn<String> telephone = GeneratedColumn<String>(
    'telephone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [id, nom, telephone, actif];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fournisseurs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Fournisseur> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('telephone')) {
      context.handle(
        _telephoneMeta,
        telephone.isAcceptableOrUnknown(data['telephone']!, _telephoneMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Fournisseur map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Fournisseur(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      telephone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}telephone'],
      ),
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
    );
  }

  @override
  $FournisseursTable createAlias(String alias) {
    return $FournisseursTable(attachedDatabase, alias);
  }
}

class Fournisseur extends DataClass implements Insertable<Fournisseur> {
  final String id;
  final String nom;
  final String? telephone;
  final bool actif;
  const Fournisseur({
    required this.id,
    required this.nom,
    this.telephone,
    required this.actif,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    if (!nullToAbsent || telephone != null) {
      map['telephone'] = Variable<String>(telephone);
    }
    map['actif'] = Variable<bool>(actif);
    return map;
  }

  FournisseursCompanion toCompanion(bool nullToAbsent) {
    return FournisseursCompanion(
      id: Value(id),
      nom: Value(nom),
      telephone: telephone == null && nullToAbsent
          ? const Value.absent()
          : Value(telephone),
      actif: Value(actif),
    );
  }

  factory Fournisseur.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Fournisseur(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      telephone: serializer.fromJson<String?>(json['telephone']),
      actif: serializer.fromJson<bool>(json['actif']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'telephone': serializer.toJson<String?>(telephone),
      'actif': serializer.toJson<bool>(actif),
    };
  }

  Fournisseur copyWith({
    String? id,
    String? nom,
    Value<String?> telephone = const Value.absent(),
    bool? actif,
  }) => Fournisseur(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    telephone: telephone.present ? telephone.value : this.telephone,
    actif: actif ?? this.actif,
  );
  Fournisseur copyWithCompanion(FournisseursCompanion data) {
    return Fournisseur(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      telephone: data.telephone.present ? data.telephone.value : this.telephone,
      actif: data.actif.present ? data.actif.value : this.actif,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Fournisseur(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('telephone: $telephone, ')
          ..write('actif: $actif')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nom, telephone, actif);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Fournisseur &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.telephone == this.telephone &&
          other.actif == this.actif);
}

class FournisseursCompanion extends UpdateCompanion<Fournisseur> {
  final Value<String> id;
  final Value<String> nom;
  final Value<String?> telephone;
  final Value<bool> actif;
  final Value<int> rowid;
  const FournisseursCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.telephone = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FournisseursCompanion.insert({
    required String id,
    required String nom,
    this.telephone = const Value.absent(),
    this.actif = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom);
  static Insertable<Fournisseur> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<String>? telephone,
    Expression<bool>? actif,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (telephone != null) 'telephone': telephone,
      if (actif != null) 'actif': actif,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FournisseursCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<String?>? telephone,
    Value<bool>? actif,
    Value<int>? rowid,
  }) {
    return FournisseursCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      telephone: telephone ?? this.telephone,
      actif: actif ?? this.actif,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (telephone.present) {
      map['telephone'] = Variable<String>(telephone.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FournisseursCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('telephone: $telephone, ')
          ..write('actif: $actif, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AchatsTable extends Achats with TableInfo<$AchatsTable, Achat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AchatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fournisseurIdMeta = const VerificationMeta(
    'fournisseurId',
  );
  @override
  late final GeneratedColumn<String> fournisseurId = GeneratedColumn<String>(
    'fournisseur_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _acteurNomMeta = const VerificationMeta(
    'acteurNom',
  );
  @override
  late final GeneratedColumn<String> acteurNom = GeneratedColumn<String>(
    'acteur_nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fournisseurId,
    reference,
    total,
    acteurNom,
    creeLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'achats';
  @override
  VerificationContext validateIntegrity(
    Insertable<Achat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('fournisseur_id')) {
      context.handle(
        _fournisseurIdMeta,
        fournisseurId.isAcceptableOrUnknown(
          data['fournisseur_id']!,
          _fournisseurIdMeta,
        ),
      );
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    }
    if (data.containsKey('acteur_nom')) {
      context.handle(
        _acteurNomMeta,
        acteurNom.isAcceptableOrUnknown(data['acteur_nom']!, _acteurNomMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Achat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Achat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fournisseurId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fournisseur_id'],
      ),
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      ),
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      acteurNom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acteur_nom'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
    );
  }

  @override
  $AchatsTable createAlias(String alias) {
    return $AchatsTable(attachedDatabase, alias);
  }
}

class Achat extends DataClass implements Insertable<Achat> {
  final String id;
  final String? fournisseurId;
  final String? reference;
  final int total;
  final String acteurNom;
  final DateTime creeLe;
  const Achat({
    required this.id,
    this.fournisseurId,
    this.reference,
    required this.total,
    required this.acteurNom,
    required this.creeLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || fournisseurId != null) {
      map['fournisseur_id'] = Variable<String>(fournisseurId);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    map['total'] = Variable<int>(total);
    map['acteur_nom'] = Variable<String>(acteurNom);
    map['cree_le'] = Variable<DateTime>(creeLe);
    return map;
  }

  AchatsCompanion toCompanion(bool nullToAbsent) {
    return AchatsCompanion(
      id: Value(id),
      fournisseurId: fournisseurId == null && nullToAbsent
          ? const Value.absent()
          : Value(fournisseurId),
      reference: reference == null && nullToAbsent
          ? const Value.absent()
          : Value(reference),
      total: Value(total),
      acteurNom: Value(acteurNom),
      creeLe: Value(creeLe),
    );
  }

  factory Achat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Achat(
      id: serializer.fromJson<String>(json['id']),
      fournisseurId: serializer.fromJson<String?>(json['fournisseurId']),
      reference: serializer.fromJson<String?>(json['reference']),
      total: serializer.fromJson<int>(json['total']),
      acteurNom: serializer.fromJson<String>(json['acteurNom']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'fournisseurId': serializer.toJson<String?>(fournisseurId),
      'reference': serializer.toJson<String?>(reference),
      'total': serializer.toJson<int>(total),
      'acteurNom': serializer.toJson<String>(acteurNom),
      'creeLe': serializer.toJson<DateTime>(creeLe),
    };
  }

  Achat copyWith({
    String? id,
    Value<String?> fournisseurId = const Value.absent(),
    Value<String?> reference = const Value.absent(),
    int? total,
    String? acteurNom,
    DateTime? creeLe,
  }) => Achat(
    id: id ?? this.id,
    fournisseurId: fournisseurId.present
        ? fournisseurId.value
        : this.fournisseurId,
    reference: reference.present ? reference.value : this.reference,
    total: total ?? this.total,
    acteurNom: acteurNom ?? this.acteurNom,
    creeLe: creeLe ?? this.creeLe,
  );
  Achat copyWithCompanion(AchatsCompanion data) {
    return Achat(
      id: data.id.present ? data.id.value : this.id,
      fournisseurId: data.fournisseurId.present
          ? data.fournisseurId.value
          : this.fournisseurId,
      reference: data.reference.present ? data.reference.value : this.reference,
      total: data.total.present ? data.total.value : this.total,
      acteurNom: data.acteurNom.present ? data.acteurNom.value : this.acteurNom,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Achat(')
          ..write('id: $id, ')
          ..write('fournisseurId: $fournisseurId, ')
          ..write('reference: $reference, ')
          ..write('total: $total, ')
          ..write('acteurNom: $acteurNom, ')
          ..write('creeLe: $creeLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, fournisseurId, reference, total, acteurNom, creeLe);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Achat &&
          other.id == this.id &&
          other.fournisseurId == this.fournisseurId &&
          other.reference == this.reference &&
          other.total == this.total &&
          other.acteurNom == this.acteurNom &&
          other.creeLe == this.creeLe);
}

class AchatsCompanion extends UpdateCompanion<Achat> {
  final Value<String> id;
  final Value<String?> fournisseurId;
  final Value<String?> reference;
  final Value<int> total;
  final Value<String> acteurNom;
  final Value<DateTime> creeLe;
  final Value<int> rowid;
  const AchatsCompanion({
    this.id = const Value.absent(),
    this.fournisseurId = const Value.absent(),
    this.reference = const Value.absent(),
    this.total = const Value.absent(),
    this.acteurNom = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AchatsCompanion.insert({
    required String id,
    this.fournisseurId = const Value.absent(),
    this.reference = const Value.absent(),
    this.total = const Value.absent(),
    this.acteurNom = const Value.absent(),
    required DateTime creeLe,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       creeLe = Value(creeLe);
  static Insertable<Achat> custom({
    Expression<String>? id,
    Expression<String>? fournisseurId,
    Expression<String>? reference,
    Expression<int>? total,
    Expression<String>? acteurNom,
    Expression<DateTime>? creeLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fournisseurId != null) 'fournisseur_id': fournisseurId,
      if (reference != null) 'reference': reference,
      if (total != null) 'total': total,
      if (acteurNom != null) 'acteur_nom': acteurNom,
      if (creeLe != null) 'cree_le': creeLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AchatsCompanion copyWith({
    Value<String>? id,
    Value<String?>? fournisseurId,
    Value<String?>? reference,
    Value<int>? total,
    Value<String>? acteurNom,
    Value<DateTime>? creeLe,
    Value<int>? rowid,
  }) {
    return AchatsCompanion(
      id: id ?? this.id,
      fournisseurId: fournisseurId ?? this.fournisseurId,
      reference: reference ?? this.reference,
      total: total ?? this.total,
      acteurNom: acteurNom ?? this.acteurNom,
      creeLe: creeLe ?? this.creeLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fournisseurId.present) {
      map['fournisseur_id'] = Variable<String>(fournisseurId.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (acteurNom.present) {
      map['acteur_nom'] = Variable<String>(acteurNom.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AchatsCompanion(')
          ..write('id: $id, ')
          ..write('fournisseurId: $fournisseurId, ')
          ..write('reference: $reference, ')
          ..write('total: $total, ')
          ..write('acteurNom: $acteurNom, ')
          ..write('creeLe: $creeLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AchatLignesTable extends AchatLignes
    with TableInfo<$AchatLignesTable, LigneAchat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AchatLignesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _achatIdMeta = const VerificationMeta(
    'achatId',
  );
  @override
  late final GeneratedColumn<String> achatId = GeneratedColumn<String>(
    'achat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES achats (id)',
    ),
  );
  static const VerificationMeta _ingredientIdMeta = const VerificationMeta(
    'ingredientId',
  );
  @override
  late final GeneratedColumn<String> ingredientId = GeneratedColumn<String>(
    'ingredient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES ingredients (id)',
    ),
  );
  static const VerificationMeta _quantiteMeta = const VerificationMeta(
    'quantite',
  );
  @override
  late final GeneratedColumn<int> quantite = GeneratedColumn<int>(
    'quantite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coutUnitaireMeta = const VerificationMeta(
    'coutUnitaire',
  );
  @override
  late final GeneratedColumn<int> coutUnitaire = GeneratedColumn<int>(
    'cout_unitaire',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    achatId,
    ingredientId,
    quantite,
    coutUnitaire,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'achat_lignes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LigneAchat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('achat_id')) {
      context.handle(
        _achatIdMeta,
        achatId.isAcceptableOrUnknown(data['achat_id']!, _achatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_achatIdMeta);
    }
    if (data.containsKey('ingredient_id')) {
      context.handle(
        _ingredientIdMeta,
        ingredientId.isAcceptableOrUnknown(
          data['ingredient_id']!,
          _ingredientIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ingredientIdMeta);
    }
    if (data.containsKey('quantite')) {
      context.handle(
        _quantiteMeta,
        quantite.isAcceptableOrUnknown(data['quantite']!, _quantiteMeta),
      );
    } else if (isInserting) {
      context.missing(_quantiteMeta);
    }
    if (data.containsKey('cout_unitaire')) {
      context.handle(
        _coutUnitaireMeta,
        coutUnitaire.isAcceptableOrUnknown(
          data['cout_unitaire']!,
          _coutUnitaireMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_coutUnitaireMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LigneAchat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LigneAchat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      achatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}achat_id'],
      )!,
      ingredientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ingredient_id'],
      )!,
      quantite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantite'],
      )!,
      coutUnitaire: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cout_unitaire'],
      )!,
    );
  }

  @override
  $AchatLignesTable createAlias(String alias) {
    return $AchatLignesTable(attachedDatabase, alias);
  }
}

class LigneAchat extends DataClass implements Insertable<LigneAchat> {
  final String id;
  final String achatId;
  final String ingredientId;
  final int quantite;
  final int coutUnitaire;
  const LigneAchat({
    required this.id,
    required this.achatId,
    required this.ingredientId,
    required this.quantite,
    required this.coutUnitaire,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['achat_id'] = Variable<String>(achatId);
    map['ingredient_id'] = Variable<String>(ingredientId);
    map['quantite'] = Variable<int>(quantite);
    map['cout_unitaire'] = Variable<int>(coutUnitaire);
    return map;
  }

  AchatLignesCompanion toCompanion(bool nullToAbsent) {
    return AchatLignesCompanion(
      id: Value(id),
      achatId: Value(achatId),
      ingredientId: Value(ingredientId),
      quantite: Value(quantite),
      coutUnitaire: Value(coutUnitaire),
    );
  }

  factory LigneAchat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LigneAchat(
      id: serializer.fromJson<String>(json['id']),
      achatId: serializer.fromJson<String>(json['achatId']),
      ingredientId: serializer.fromJson<String>(json['ingredientId']),
      quantite: serializer.fromJson<int>(json['quantite']),
      coutUnitaire: serializer.fromJson<int>(json['coutUnitaire']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'achatId': serializer.toJson<String>(achatId),
      'ingredientId': serializer.toJson<String>(ingredientId),
      'quantite': serializer.toJson<int>(quantite),
      'coutUnitaire': serializer.toJson<int>(coutUnitaire),
    };
  }

  LigneAchat copyWith({
    String? id,
    String? achatId,
    String? ingredientId,
    int? quantite,
    int? coutUnitaire,
  }) => LigneAchat(
    id: id ?? this.id,
    achatId: achatId ?? this.achatId,
    ingredientId: ingredientId ?? this.ingredientId,
    quantite: quantite ?? this.quantite,
    coutUnitaire: coutUnitaire ?? this.coutUnitaire,
  );
  LigneAchat copyWithCompanion(AchatLignesCompanion data) {
    return LigneAchat(
      id: data.id.present ? data.id.value : this.id,
      achatId: data.achatId.present ? data.achatId.value : this.achatId,
      ingredientId: data.ingredientId.present
          ? data.ingredientId.value
          : this.ingredientId,
      quantite: data.quantite.present ? data.quantite.value : this.quantite,
      coutUnitaire: data.coutUnitaire.present
          ? data.coutUnitaire.value
          : this.coutUnitaire,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LigneAchat(')
          ..write('id: $id, ')
          ..write('achatId: $achatId, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('quantite: $quantite, ')
          ..write('coutUnitaire: $coutUnitaire')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, achatId, ingredientId, quantite, coutUnitaire);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LigneAchat &&
          other.id == this.id &&
          other.achatId == this.achatId &&
          other.ingredientId == this.ingredientId &&
          other.quantite == this.quantite &&
          other.coutUnitaire == this.coutUnitaire);
}

class AchatLignesCompanion extends UpdateCompanion<LigneAchat> {
  final Value<String> id;
  final Value<String> achatId;
  final Value<String> ingredientId;
  final Value<int> quantite;
  final Value<int> coutUnitaire;
  final Value<int> rowid;
  const AchatLignesCompanion({
    this.id = const Value.absent(),
    this.achatId = const Value.absent(),
    this.ingredientId = const Value.absent(),
    this.quantite = const Value.absent(),
    this.coutUnitaire = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AchatLignesCompanion.insert({
    required String id,
    required String achatId,
    required String ingredientId,
    required int quantite,
    required int coutUnitaire,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       achatId = Value(achatId),
       ingredientId = Value(ingredientId),
       quantite = Value(quantite),
       coutUnitaire = Value(coutUnitaire);
  static Insertable<LigneAchat> custom({
    Expression<String>? id,
    Expression<String>? achatId,
    Expression<String>? ingredientId,
    Expression<int>? quantite,
    Expression<int>? coutUnitaire,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (achatId != null) 'achat_id': achatId,
      if (ingredientId != null) 'ingredient_id': ingredientId,
      if (quantite != null) 'quantite': quantite,
      if (coutUnitaire != null) 'cout_unitaire': coutUnitaire,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AchatLignesCompanion copyWith({
    Value<String>? id,
    Value<String>? achatId,
    Value<String>? ingredientId,
    Value<int>? quantite,
    Value<int>? coutUnitaire,
    Value<int>? rowid,
  }) {
    return AchatLignesCompanion(
      id: id ?? this.id,
      achatId: achatId ?? this.achatId,
      ingredientId: ingredientId ?? this.ingredientId,
      quantite: quantite ?? this.quantite,
      coutUnitaire: coutUnitaire ?? this.coutUnitaire,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (achatId.present) {
      map['achat_id'] = Variable<String>(achatId.value);
    }
    if (ingredientId.present) {
      map['ingredient_id'] = Variable<String>(ingredientId.value);
    }
    if (quantite.present) {
      map['quantite'] = Variable<int>(quantite.value);
    }
    if (coutUnitaire.present) {
      map['cout_unitaire'] = Variable<int>(coutUnitaire.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AchatLignesCompanion(')
          ..write('id: $id, ')
          ..write('achatId: $achatId, ')
          ..write('ingredientId: $ingredientId, ')
          ..write('quantite: $quantite, ')
          ..write('coutUnitaire: $coutUnitaire, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PointagesTable extends Pointages
    with TableInfo<$PointagesTable, Pointage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PointagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personnelIdMeta = const VerificationMeta(
    'personnelId',
  );
  @override
  late final GeneratedColumn<String> personnelId = GeneratedColumn<String>(
    'personnel_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomPersonnelMeta = const VerificationMeta(
    'nomPersonnel',
  );
  @override
  late final GeneratedColumn<String> nomPersonnel = GeneratedColumn<String>(
    'nom_personnel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entreLeMeta = const VerificationMeta(
    'entreLe',
  );
  @override
  late final GeneratedColumn<DateTime> entreLe = GeneratedColumn<DateTime>(
    'entre_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortieLeMeta = const VerificationMeta(
    'sortieLe',
  );
  @override
  late final GeneratedColumn<DateTime> sortieLe = GeneratedColumn<DateTime>(
    'sortie_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personnelId,
    nomPersonnel,
    entreLe,
    sortieLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pointages';
  @override
  VerificationContext validateIntegrity(
    Insertable<Pointage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('personnel_id')) {
      context.handle(
        _personnelIdMeta,
        personnelId.isAcceptableOrUnknown(
          data['personnel_id']!,
          _personnelIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_personnelIdMeta);
    }
    if (data.containsKey('nom_personnel')) {
      context.handle(
        _nomPersonnelMeta,
        nomPersonnel.isAcceptableOrUnknown(
          data['nom_personnel']!,
          _nomPersonnelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nomPersonnelMeta);
    }
    if (data.containsKey('entre_le')) {
      context.handle(
        _entreLeMeta,
        entreLe.isAcceptableOrUnknown(data['entre_le']!, _entreLeMeta),
      );
    } else if (isInserting) {
      context.missing(_entreLeMeta);
    }
    if (data.containsKey('sortie_le')) {
      context.handle(
        _sortieLeMeta,
        sortieLe.isAcceptableOrUnknown(data['sortie_le']!, _sortieLeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Pointage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Pointage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      personnelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}personnel_id'],
      )!,
      nomPersonnel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom_personnel'],
      )!,
      entreLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}entre_le'],
      )!,
      sortieLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sortie_le'],
      ),
    );
  }

  @override
  $PointagesTable createAlias(String alias) {
    return $PointagesTable(attachedDatabase, alias);
  }
}

class Pointage extends DataClass implements Insertable<Pointage> {
  final String id;
  final String personnelId;
  final String nomPersonnel;
  final DateTime entreLe;
  final DateTime? sortieLe;
  const Pointage({
    required this.id,
    required this.personnelId,
    required this.nomPersonnel,
    required this.entreLe,
    this.sortieLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['personnel_id'] = Variable<String>(personnelId);
    map['nom_personnel'] = Variable<String>(nomPersonnel);
    map['entre_le'] = Variable<DateTime>(entreLe);
    if (!nullToAbsent || sortieLe != null) {
      map['sortie_le'] = Variable<DateTime>(sortieLe);
    }
    return map;
  }

  PointagesCompanion toCompanion(bool nullToAbsent) {
    return PointagesCompanion(
      id: Value(id),
      personnelId: Value(personnelId),
      nomPersonnel: Value(nomPersonnel),
      entreLe: Value(entreLe),
      sortieLe: sortieLe == null && nullToAbsent
          ? const Value.absent()
          : Value(sortieLe),
    );
  }

  factory Pointage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Pointage(
      id: serializer.fromJson<String>(json['id']),
      personnelId: serializer.fromJson<String>(json['personnelId']),
      nomPersonnel: serializer.fromJson<String>(json['nomPersonnel']),
      entreLe: serializer.fromJson<DateTime>(json['entreLe']),
      sortieLe: serializer.fromJson<DateTime?>(json['sortieLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'personnelId': serializer.toJson<String>(personnelId),
      'nomPersonnel': serializer.toJson<String>(nomPersonnel),
      'entreLe': serializer.toJson<DateTime>(entreLe),
      'sortieLe': serializer.toJson<DateTime?>(sortieLe),
    };
  }

  Pointage copyWith({
    String? id,
    String? personnelId,
    String? nomPersonnel,
    DateTime? entreLe,
    Value<DateTime?> sortieLe = const Value.absent(),
  }) => Pointage(
    id: id ?? this.id,
    personnelId: personnelId ?? this.personnelId,
    nomPersonnel: nomPersonnel ?? this.nomPersonnel,
    entreLe: entreLe ?? this.entreLe,
    sortieLe: sortieLe.present ? sortieLe.value : this.sortieLe,
  );
  Pointage copyWithCompanion(PointagesCompanion data) {
    return Pointage(
      id: data.id.present ? data.id.value : this.id,
      personnelId: data.personnelId.present
          ? data.personnelId.value
          : this.personnelId,
      nomPersonnel: data.nomPersonnel.present
          ? data.nomPersonnel.value
          : this.nomPersonnel,
      entreLe: data.entreLe.present ? data.entreLe.value : this.entreLe,
      sortieLe: data.sortieLe.present ? data.sortieLe.value : this.sortieLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Pointage(')
          ..write('id: $id, ')
          ..write('personnelId: $personnelId, ')
          ..write('nomPersonnel: $nomPersonnel, ')
          ..write('entreLe: $entreLe, ')
          ..write('sortieLe: $sortieLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, personnelId, nomPersonnel, entreLe, sortieLe);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Pointage &&
          other.id == this.id &&
          other.personnelId == this.personnelId &&
          other.nomPersonnel == this.nomPersonnel &&
          other.entreLe == this.entreLe &&
          other.sortieLe == this.sortieLe);
}

class PointagesCompanion extends UpdateCompanion<Pointage> {
  final Value<String> id;
  final Value<String> personnelId;
  final Value<String> nomPersonnel;
  final Value<DateTime> entreLe;
  final Value<DateTime?> sortieLe;
  final Value<int> rowid;
  const PointagesCompanion({
    this.id = const Value.absent(),
    this.personnelId = const Value.absent(),
    this.nomPersonnel = const Value.absent(),
    this.entreLe = const Value.absent(),
    this.sortieLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PointagesCompanion.insert({
    required String id,
    required String personnelId,
    required String nomPersonnel,
    required DateTime entreLe,
    this.sortieLe = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       personnelId = Value(personnelId),
       nomPersonnel = Value(nomPersonnel),
       entreLe = Value(entreLe);
  static Insertable<Pointage> custom({
    Expression<String>? id,
    Expression<String>? personnelId,
    Expression<String>? nomPersonnel,
    Expression<DateTime>? entreLe,
    Expression<DateTime>? sortieLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personnelId != null) 'personnel_id': personnelId,
      if (nomPersonnel != null) 'nom_personnel': nomPersonnel,
      if (entreLe != null) 'entre_le': entreLe,
      if (sortieLe != null) 'sortie_le': sortieLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PointagesCompanion copyWith({
    Value<String>? id,
    Value<String>? personnelId,
    Value<String>? nomPersonnel,
    Value<DateTime>? entreLe,
    Value<DateTime?>? sortieLe,
    Value<int>? rowid,
  }) {
    return PointagesCompanion(
      id: id ?? this.id,
      personnelId: personnelId ?? this.personnelId,
      nomPersonnel: nomPersonnel ?? this.nomPersonnel,
      entreLe: entreLe ?? this.entreLe,
      sortieLe: sortieLe ?? this.sortieLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (personnelId.present) {
      map['personnel_id'] = Variable<String>(personnelId.value);
    }
    if (nomPersonnel.present) {
      map['nom_personnel'] = Variable<String>(nomPersonnel.value);
    }
    if (entreLe.present) {
      map['entre_le'] = Variable<DateTime>(entreLe.value);
    }
    if (sortieLe.present) {
      map['sortie_le'] = Variable<DateTime>(sortieLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PointagesCompanion(')
          ..write('id: $id, ')
          ..write('personnelId: $personnelId, ')
          ..write('nomPersonnel: $nomPersonnel, ')
          ..write('entreLe: $entreLe, ')
          ..write('sortieLe: $sortieLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppareilsTable extends Appareils
    with TableInfo<$AppareilsTable, Appareil> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppareilsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomMeta = const VerificationMeta('nom');
  @override
  late final GeneratedColumn<String> nom = GeneratedColumn<String>(
    'nom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jetonHashMeta = const VerificationMeta(
    'jetonHash',
  );
  @override
  late final GeneratedColumn<String> jetonHash = GeneratedColumn<String>(
    'jeton_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stationIdMeta = const VerificationMeta(
    'stationId',
  );
  @override
  late final GeneratedColumn<String> stationId = GeneratedColumn<String>(
    'station_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actifMeta = const VerificationMeta('actif');
  @override
  late final GeneratedColumn<bool> actif = GeneratedColumn<bool>(
    'actif',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("actif" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _creeLeMeta = const VerificationMeta('creeLe');
  @override
  late final GeneratedColumn<DateTime> creeLe = GeneratedColumn<DateTime>(
    'cree_le',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vuLeMeta = const VerificationMeta('vuLe');
  @override
  late final GeneratedColumn<DateTime> vuLe = GeneratedColumn<DateTime>(
    'vu_le',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nom,
    genre,
    jetonHash,
    stationId,
    actif,
    creeLe,
    vuLe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appareils';
  @override
  VerificationContext validateIntegrity(
    Insertable<Appareil> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('nom')) {
      context.handle(
        _nomMeta,
        nom.isAcceptableOrUnknown(data['nom']!, _nomMeta),
      );
    } else if (isInserting) {
      context.missing(_nomMeta);
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    } else if (isInserting) {
      context.missing(_genreMeta);
    }
    if (data.containsKey('jeton_hash')) {
      context.handle(
        _jetonHashMeta,
        jetonHash.isAcceptableOrUnknown(data['jeton_hash']!, _jetonHashMeta),
      );
    } else if (isInserting) {
      context.missing(_jetonHashMeta);
    }
    if (data.containsKey('station_id')) {
      context.handle(
        _stationIdMeta,
        stationId.isAcceptableOrUnknown(data['station_id']!, _stationIdMeta),
      );
    }
    if (data.containsKey('actif')) {
      context.handle(
        _actifMeta,
        actif.isAcceptableOrUnknown(data['actif']!, _actifMeta),
      );
    }
    if (data.containsKey('cree_le')) {
      context.handle(
        _creeLeMeta,
        creeLe.isAcceptableOrUnknown(data['cree_le']!, _creeLeMeta),
      );
    } else if (isInserting) {
      context.missing(_creeLeMeta);
    }
    if (data.containsKey('vu_le')) {
      context.handle(
        _vuLeMeta,
        vuLe.isAcceptableOrUnknown(data['vu_le']!, _vuLeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Appareil map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Appareil(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nom'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      )!,
      jetonHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jeton_hash'],
      )!,
      stationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}station_id'],
      ),
      actif: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}actif'],
      )!,
      creeLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cree_le'],
      )!,
      vuLe: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}vu_le'],
      ),
    );
  }

  @override
  $AppareilsTable createAlias(String alias) {
    return $AppareilsTable(attachedDatabase, alias);
  }
}

class Appareil extends DataClass implements Insertable<Appareil> {
  final String id;
  final String nom;

  /// `serveur` ou `cuisine`.
  final String genre;
  final String jetonHash;
  final String? stationId;
  final bool actif;
  final DateTime creeLe;
  final DateTime? vuLe;
  const Appareil({
    required this.id,
    required this.nom,
    required this.genre,
    required this.jetonHash,
    this.stationId,
    required this.actif,
    required this.creeLe,
    this.vuLe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['nom'] = Variable<String>(nom);
    map['genre'] = Variable<String>(genre);
    map['jeton_hash'] = Variable<String>(jetonHash);
    if (!nullToAbsent || stationId != null) {
      map['station_id'] = Variable<String>(stationId);
    }
    map['actif'] = Variable<bool>(actif);
    map['cree_le'] = Variable<DateTime>(creeLe);
    if (!nullToAbsent || vuLe != null) {
      map['vu_le'] = Variable<DateTime>(vuLe);
    }
    return map;
  }

  AppareilsCompanion toCompanion(bool nullToAbsent) {
    return AppareilsCompanion(
      id: Value(id),
      nom: Value(nom),
      genre: Value(genre),
      jetonHash: Value(jetonHash),
      stationId: stationId == null && nullToAbsent
          ? const Value.absent()
          : Value(stationId),
      actif: Value(actif),
      creeLe: Value(creeLe),
      vuLe: vuLe == null && nullToAbsent ? const Value.absent() : Value(vuLe),
    );
  }

  factory Appareil.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Appareil(
      id: serializer.fromJson<String>(json['id']),
      nom: serializer.fromJson<String>(json['nom']),
      genre: serializer.fromJson<String>(json['genre']),
      jetonHash: serializer.fromJson<String>(json['jetonHash']),
      stationId: serializer.fromJson<String?>(json['stationId']),
      actif: serializer.fromJson<bool>(json['actif']),
      creeLe: serializer.fromJson<DateTime>(json['creeLe']),
      vuLe: serializer.fromJson<DateTime?>(json['vuLe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nom': serializer.toJson<String>(nom),
      'genre': serializer.toJson<String>(genre),
      'jetonHash': serializer.toJson<String>(jetonHash),
      'stationId': serializer.toJson<String?>(stationId),
      'actif': serializer.toJson<bool>(actif),
      'creeLe': serializer.toJson<DateTime>(creeLe),
      'vuLe': serializer.toJson<DateTime?>(vuLe),
    };
  }

  Appareil copyWith({
    String? id,
    String? nom,
    String? genre,
    String? jetonHash,
    Value<String?> stationId = const Value.absent(),
    bool? actif,
    DateTime? creeLe,
    Value<DateTime?> vuLe = const Value.absent(),
  }) => Appareil(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    genre: genre ?? this.genre,
    jetonHash: jetonHash ?? this.jetonHash,
    stationId: stationId.present ? stationId.value : this.stationId,
    actif: actif ?? this.actif,
    creeLe: creeLe ?? this.creeLe,
    vuLe: vuLe.present ? vuLe.value : this.vuLe,
  );
  Appareil copyWithCompanion(AppareilsCompanion data) {
    return Appareil(
      id: data.id.present ? data.id.value : this.id,
      nom: data.nom.present ? data.nom.value : this.nom,
      genre: data.genre.present ? data.genre.value : this.genre,
      jetonHash: data.jetonHash.present ? data.jetonHash.value : this.jetonHash,
      stationId: data.stationId.present ? data.stationId.value : this.stationId,
      actif: data.actif.present ? data.actif.value : this.actif,
      creeLe: data.creeLe.present ? data.creeLe.value : this.creeLe,
      vuLe: data.vuLe.present ? data.vuLe.value : this.vuLe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Appareil(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('genre: $genre, ')
          ..write('jetonHash: $jetonHash, ')
          ..write('stationId: $stationId, ')
          ..write('actif: $actif, ')
          ..write('creeLe: $creeLe, ')
          ..write('vuLe: $vuLe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, nom, genre, jetonHash, stationId, actif, creeLe, vuLe);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Appareil &&
          other.id == this.id &&
          other.nom == this.nom &&
          other.genre == this.genre &&
          other.jetonHash == this.jetonHash &&
          other.stationId == this.stationId &&
          other.actif == this.actif &&
          other.creeLe == this.creeLe &&
          other.vuLe == this.vuLe);
}

class AppareilsCompanion extends UpdateCompanion<Appareil> {
  final Value<String> id;
  final Value<String> nom;
  final Value<String> genre;
  final Value<String> jetonHash;
  final Value<String?> stationId;
  final Value<bool> actif;
  final Value<DateTime> creeLe;
  final Value<DateTime?> vuLe;
  final Value<int> rowid;
  const AppareilsCompanion({
    this.id = const Value.absent(),
    this.nom = const Value.absent(),
    this.genre = const Value.absent(),
    this.jetonHash = const Value.absent(),
    this.stationId = const Value.absent(),
    this.actif = const Value.absent(),
    this.creeLe = const Value.absent(),
    this.vuLe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppareilsCompanion.insert({
    required String id,
    required String nom,
    required String genre,
    required String jetonHash,
    this.stationId = const Value.absent(),
    this.actif = const Value.absent(),
    required DateTime creeLe,
    this.vuLe = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nom = Value(nom),
       genre = Value(genre),
       jetonHash = Value(jetonHash),
       creeLe = Value(creeLe);
  static Insertable<Appareil> custom({
    Expression<String>? id,
    Expression<String>? nom,
    Expression<String>? genre,
    Expression<String>? jetonHash,
    Expression<String>? stationId,
    Expression<bool>? actif,
    Expression<DateTime>? creeLe,
    Expression<DateTime>? vuLe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nom != null) 'nom': nom,
      if (genre != null) 'genre': genre,
      if (jetonHash != null) 'jeton_hash': jetonHash,
      if (stationId != null) 'station_id': stationId,
      if (actif != null) 'actif': actif,
      if (creeLe != null) 'cree_le': creeLe,
      if (vuLe != null) 'vu_le': vuLe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppareilsCompanion copyWith({
    Value<String>? id,
    Value<String>? nom,
    Value<String>? genre,
    Value<String>? jetonHash,
    Value<String?>? stationId,
    Value<bool>? actif,
    Value<DateTime>? creeLe,
    Value<DateTime?>? vuLe,
    Value<int>? rowid,
  }) {
    return AppareilsCompanion(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      genre: genre ?? this.genre,
      jetonHash: jetonHash ?? this.jetonHash,
      stationId: stationId ?? this.stationId,
      actif: actif ?? this.actif,
      creeLe: creeLe ?? this.creeLe,
      vuLe: vuLe ?? this.vuLe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nom.present) {
      map['nom'] = Variable<String>(nom.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (jetonHash.present) {
      map['jeton_hash'] = Variable<String>(jetonHash.value);
    }
    if (stationId.present) {
      map['station_id'] = Variable<String>(stationId.value);
    }
    if (actif.present) {
      map['actif'] = Variable<bool>(actif.value);
    }
    if (creeLe.present) {
      map['cree_le'] = Variable<DateTime>(creeLe.value);
    }
    if (vuLe.present) {
      map['vu_le'] = Variable<DateTime>(vuLe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppareilsCompanion(')
          ..write('id: $id, ')
          ..write('nom: $nom, ')
          ..write('genre: $genre, ')
          ..write('jetonHash: $jetonHash, ')
          ..write('stationId: $stationId, ')
          ..write('actif: $actif, ')
          ..write('creeLe: $creeLe, ')
          ..write('vuLe: $vuLe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$CaisseDb extends GeneratedDatabase {
  _$CaisseDb(QueryExecutor e) : super(e);
  $CaisseDbManager get managers => $CaisseDbManager(this);
  late final $RestaurantsTable restaurants = $RestaurantsTable(this);
  late final $SalleTablesTable salleTables = $SalleTablesTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $ProductsTable products = $ProductsTable(this);
  late final $ServersTable servers = $ServersTable(this);
  late final $HappyHoursTable happyHours = $HappyHoursTable(this);
  late final $OrdersTable orders = $OrdersTable(this);
  late final $OrderItemsTable orderItems = $OrderItemsTable(this);
  late final $PaymentsTable payments = $PaymentsTable(this);
  late final $CaisseSessionsTable caisseSessions = $CaisseSessionsTable(this);
  late final $CaisseMouvementsTable caisseMouvements = $CaisseMouvementsTable(
    this,
  );
  late final $CaisseOperationsTable caisseOperations = $CaisseOperationsTable(
    this,
  );
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $StationsTable stations = $StationsTable(this);
  late final $PrintJobsTable printJobs = $PrintJobsTable(this);
  late final $ReglagesTable reglages = $ReglagesTable(this);
  late final $RemboursementsTable remboursements = $RemboursementsTable(this);
  late final $IngredientsTable ingredients = $IngredientsTable(this);
  late final $RecettesTable recettes = $RecettesTable(this);
  late final $MouvementsStockTable mouvementsStock = $MouvementsStockTable(
    this,
  );
  late final $FournisseursTable fournisseurs = $FournisseursTable(this);
  late final $AchatsTable achats = $AchatsTable(this);
  late final $AchatLignesTable achatLignes = $AchatLignesTable(this);
  late final $PointagesTable pointages = $PointagesTable(this);
  late final $AppareilsTable appareils = $AppareilsTable(this);
  late final Index ordersTableStatut = Index(
    'orders_table_statut',
    'CREATE INDEX orders_table_statut ON orders (table_id, statut)',
  );
  late final Index orderItemsOrder = Index(
    'order_items_order',
    'CREATE INDEX order_items_order ON order_items (commande_id)',
  );
  late final Index paymentsOrder = Index(
    'payments_order',
    'CREATE INDEX payments_order ON payments (commande_id, etat)',
  );
  late final Index caisseOperationsDate = Index(
    'caisse_operations_date',
    'CREATE INDEX caisse_operations_date ON caisse_operations (cree_le)',
  );
  late final Index printJobsEtat = Index(
    'print_jobs_etat',
    'CREATE INDEX print_jobs_etat ON print_jobs (etat, prochaine_tentative)',
  );
  late final Index remboursementsDate = Index(
    'remboursements_date',
    'CREATE INDEX remboursements_date ON remboursements (cree_le)',
  );
  late final Index recettesProduit = Index(
    'recettes_produit',
    'CREATE INDEX recettes_produit ON recettes (produit_id)',
  );
  late final Index mouvementsStockIngredient = Index(
    'mouvements_stock_ingredient',
    'CREATE INDEX mouvements_stock_ingredient ON mouvements_stock (ingredient_id, cree_le)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    restaurants,
    salleTables,
    categories,
    products,
    servers,
    happyHours,
    orders,
    orderItems,
    payments,
    caisseSessions,
    caisseMouvements,
    caisseOperations,
    syncOutbox,
    stations,
    printJobs,
    reglages,
    remboursements,
    ingredients,
    recettes,
    mouvementsStock,
    fournisseurs,
    achats,
    achatLignes,
    pointages,
    appareils,
    ordersTableStatut,
    orderItemsOrder,
    paymentsOrder,
    caisseOperationsDate,
    printJobsEtat,
    remboursementsDate,
    recettesProduit,
    mouvementsStockIngredient,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$RestaurantsTableCreateCompanionBuilder =
    RestaurantsCompanion Function({
      required String id,
      required String nom,
      Value<int> tvaTauxDefaut,
      Value<int> fraisLivraisonDefaut,
      Value<String> fuseau,
      Value<bool> sansConfirmationServeur,
      Value<bool> sansPreparation,
      Value<bool> sansPrete,
      Value<int> rowid,
    });
typedef $$RestaurantsTableUpdateCompanionBuilder =
    RestaurantsCompanion Function({
      Value<String> id,
      Value<String> nom,
      Value<int> tvaTauxDefaut,
      Value<int> fraisLivraisonDefaut,
      Value<String> fuseau,
      Value<bool> sansConfirmationServeur,
      Value<bool> sansPreparation,
      Value<bool> sansPrete,
      Value<int> rowid,
    });

class $$RestaurantsTableFilterComposer
    extends Composer<_$CaisseDb, $RestaurantsTable> {
  $$RestaurantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tvaTauxDefaut => $composableBuilder(
    column: $table.tvaTauxDefaut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fraisLivraisonDefaut => $composableBuilder(
    column: $table.fraisLivraisonDefaut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fuseau => $composableBuilder(
    column: $table.fuseau,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sansConfirmationServeur => $composableBuilder(
    column: $table.sansConfirmationServeur,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sansPreparation => $composableBuilder(
    column: $table.sansPreparation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sansPrete => $composableBuilder(
    column: $table.sansPrete,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RestaurantsTableOrderingComposer
    extends Composer<_$CaisseDb, $RestaurantsTable> {
  $$RestaurantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tvaTauxDefaut => $composableBuilder(
    column: $table.tvaTauxDefaut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fraisLivraisonDefaut => $composableBuilder(
    column: $table.fraisLivraisonDefaut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fuseau => $composableBuilder(
    column: $table.fuseau,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sansConfirmationServeur => $composableBuilder(
    column: $table.sansConfirmationServeur,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sansPreparation => $composableBuilder(
    column: $table.sansPreparation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sansPrete => $composableBuilder(
    column: $table.sansPrete,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RestaurantsTableAnnotationComposer
    extends Composer<_$CaisseDb, $RestaurantsTable> {
  $$RestaurantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<int> get tvaTauxDefaut => $composableBuilder(
    column: $table.tvaTauxDefaut,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fraisLivraisonDefaut => $composableBuilder(
    column: $table.fraisLivraisonDefaut,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fuseau =>
      $composableBuilder(column: $table.fuseau, builder: (column) => column);

  GeneratedColumn<bool> get sansConfirmationServeur => $composableBuilder(
    column: $table.sansConfirmationServeur,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get sansPreparation => $composableBuilder(
    column: $table.sansPreparation,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get sansPrete =>
      $composableBuilder(column: $table.sansPrete, builder: (column) => column);
}

class $$RestaurantsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $RestaurantsTable,
          RestaurantLocal,
          $$RestaurantsTableFilterComposer,
          $$RestaurantsTableOrderingComposer,
          $$RestaurantsTableAnnotationComposer,
          $$RestaurantsTableCreateCompanionBuilder,
          $$RestaurantsTableUpdateCompanionBuilder,
          (
            RestaurantLocal,
            BaseReferences<_$CaisseDb, $RestaurantsTable, RestaurantLocal>,
          ),
          RestaurantLocal,
          PrefetchHooks Function()
        > {
  $$RestaurantsTableTableManager(_$CaisseDb db, $RestaurantsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RestaurantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RestaurantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RestaurantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<int> tvaTauxDefaut = const Value.absent(),
                Value<int> fraisLivraisonDefaut = const Value.absent(),
                Value<String> fuseau = const Value.absent(),
                Value<bool> sansConfirmationServeur = const Value.absent(),
                Value<bool> sansPreparation = const Value.absent(),
                Value<bool> sansPrete = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RestaurantsCompanion(
                id: id,
                nom: nom,
                tvaTauxDefaut: tvaTauxDefaut,
                fraisLivraisonDefaut: fraisLivraisonDefaut,
                fuseau: fuseau,
                sansConfirmationServeur: sansConfirmationServeur,
                sansPreparation: sansPreparation,
                sansPrete: sansPrete,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<int> tvaTauxDefaut = const Value.absent(),
                Value<int> fraisLivraisonDefaut = const Value.absent(),
                Value<String> fuseau = const Value.absent(),
                Value<bool> sansConfirmationServeur = const Value.absent(),
                Value<bool> sansPreparation = const Value.absent(),
                Value<bool> sansPrete = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RestaurantsCompanion.insert(
                id: id,
                nom: nom,
                tvaTauxDefaut: tvaTauxDefaut,
                fraisLivraisonDefaut: fraisLivraisonDefaut,
                fuseau: fuseau,
                sansConfirmationServeur: sansConfirmationServeur,
                sansPreparation: sansPreparation,
                sansPrete: sansPrete,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RestaurantsTable, RestaurantLocal>(table),
                  BaseReferences<
                    _$CaisseDb,
                    $RestaurantsTable,
                    RestaurantLocal
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RestaurantsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $RestaurantsTable,
      RestaurantLocal,
      $$RestaurantsTableFilterComposer,
      $$RestaurantsTableOrderingComposer,
      $$RestaurantsTableAnnotationComposer,
      $$RestaurantsTableCreateCompanionBuilder,
      $$RestaurantsTableUpdateCompanionBuilder,
      (
        RestaurantLocal,
        BaseReferences<_$CaisseDb, $RestaurantsTable, RestaurantLocal>,
      ),
      RestaurantLocal,
      PrefetchHooks Function()
    >;
typedef $$SalleTablesTableCreateCompanionBuilder =
    SalleTablesCompanion Function({
      required String id,
      required String label,
      Value<int> places,
      Value<bool> actif,
      Value<int> ordre,
      Value<int> rowid,
    });
typedef $$SalleTablesTableUpdateCompanionBuilder =
    SalleTablesCompanion Function({
      Value<String> id,
      Value<String> label,
      Value<int> places,
      Value<bool> actif,
      Value<int> ordre,
      Value<int> rowid,
    });

final class $$SalleTablesTableReferences
    extends BaseReferences<_$CaisseDb, $SalleTablesTable, TableSalle> {
  $$SalleTablesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OrdersTable, List<Commande>> _ordersRefsTable(
    _$CaisseDb db,
  ) => MultiTypedResultKey.fromTable(
    db.orders,
    aliasName: 'tables__id__orders__table_id',
  );

  $$OrdersTableProcessedTableManager get ordersRefs {
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.tableId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ordersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SalleTablesTableFilterComposer
    extends Composer<_$CaisseDb, $SalleTablesTable> {
  $$SalleTablesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get places => $composableBuilder(
    column: $table.places,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> ordersRefs(
    Expression<bool> Function($$OrdersTableFilterComposer f) f,
  ) {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.tableId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SalleTablesTableOrderingComposer
    extends Composer<_$CaisseDb, $SalleTablesTable> {
  $$SalleTablesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get places => $composableBuilder(
    column: $table.places,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SalleTablesTableAnnotationComposer
    extends Composer<_$CaisseDb, $SalleTablesTable> {
  $$SalleTablesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get places =>
      $composableBuilder(column: $table.places, builder: (column) => column);

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);

  GeneratedColumn<int> get ordre =>
      $composableBuilder(column: $table.ordre, builder: (column) => column);

  Expression<T> ordersRefs<T extends Object>(
    Expression<T> Function($$OrdersTableAnnotationComposer a) f,
  ) {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.tableId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SalleTablesTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $SalleTablesTable,
          TableSalle,
          $$SalleTablesTableFilterComposer,
          $$SalleTablesTableOrderingComposer,
          $$SalleTablesTableAnnotationComposer,
          $$SalleTablesTableCreateCompanionBuilder,
          $$SalleTablesTableUpdateCompanionBuilder,
          (TableSalle, $$SalleTablesTableReferences),
          TableSalle,
          PrefetchHooks Function({bool ordersRefs})
        > {
  $$SalleTablesTableTableManager(_$CaisseDb db, $SalleTablesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SalleTablesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SalleTablesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SalleTablesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> places = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SalleTablesCompanion(
                id: id,
                label: label,
                places: places,
                actif: actif,
                ordre: ordre,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String label,
                Value<int> places = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SalleTablesCompanion.insert(
                id: id,
                label: label,
                places: places,
                actif: actif,
                ordre: ordre,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SalleTablesTable, TableSalle>(table),
                  $$SalleTablesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ordersRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (ordersRefs) db.orders],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (ordersRefs)
                    await $_getPrefetchedDataByColumns<
                      TableSalle,
                      $SalleTablesTable,
                      Commande,
                      $OrdersTable
                    >(
                      currentTable: table,
                      referencedTable: $$SalleTablesTableReferences
                          ._ordersRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SalleTablesTableReferences(
                            db,
                            table,
                            p0,
                          ).ordersRefs,
                      currentColumn: 'id',
                      referencedColumn: 'table_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SalleTablesTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $SalleTablesTable,
      TableSalle,
      $$SalleTablesTableFilterComposer,
      $$SalleTablesTableOrderingComposer,
      $$SalleTablesTableAnnotationComposer,
      $$SalleTablesTableCreateCompanionBuilder,
      $$SalleTablesTableUpdateCompanionBuilder,
      (TableSalle, $$SalleTablesTableReferences),
      TableSalle,
      PrefetchHooks Function({bool ordersRefs})
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String nom,
  Value<int> ordre,
  Value<bool> actif,
  Value<int?> couleur,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> nom,
  Value<int> ordre,
  Value<bool> actif,
  Value<int?> couleur,
  Value<int> rowid,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$CaisseDb, $CategoriesTable, Categorie> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ProductsTable, List<Produit>> _productsRefsTable(
    _$CaisseDb db,
  ) => MultiTypedResultKey.fromTable(
    db.products,
    aliasName: 'categories__id__products__categorie_id',
  );

  $$ProductsTableProcessedTableManager get productsRefs {
    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.categorieId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$CaisseDb, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get couleur => $composableBuilder(
    column: $table.couleur,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> productsRefs(
    Expression<bool> Function($$ProductsTableFilterComposer f) f,
  ) {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.categorieId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$CaisseDb, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get couleur => $composableBuilder(
    column: $table.couleur,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$CaisseDb, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<int> get ordre =>
      $composableBuilder(column: $table.ordre, builder: (column) => column);

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);

  GeneratedColumn<int> get couleur =>
      $composableBuilder(column: $table.couleur, builder: (column) => column);

  Expression<T> productsRefs<T extends Object>(
    Expression<T> Function($$ProductsTableAnnotationComposer a) f,
  ) {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.categorieId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $CategoriesTable,
          Categorie,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Categorie, $$CategoriesTableReferences),
          Categorie,
          PrefetchHooks Function({bool productsRefs})
        > {
  $$CategoriesTableTableManager(_$CaisseDb db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int?> couleur = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                nom: nom,
                ordre: ordre,
                actif: actif,
                couleur: couleur,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<int> ordre = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int?> couleur = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                nom: nom,
                ordre: ordre,
                actif: actif,
                couleur: couleur,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, Categorie>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (productsRefs) db.products],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (productsRefs)
                    await $_getPrefetchedDataByColumns<
                      Categorie,
                      $CategoriesTable,
                      Produit,
                      $ProductsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CategoriesTableReferences
                          ._productsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).productsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'categorie_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $CategoriesTable,
      Categorie,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Categorie, $$CategoriesTableReferences),
      Categorie,
      PrefetchHooks Function({bool productsRefs})
    >;
typedef $$ProductsTableCreateCompanionBuilder = ProductsCompanion Function({
  required String id,
  Value<String?> categorieId,
  required String nom,
  required int prix,
  Value<int?> prixPromo,
  Value<int?> tauxTva,
  Value<bool> disponible,
  Value<int> ordre,
  Value<String> variantes,
  Value<String> supplements,
  Value<int> rowid,
});
typedef $$ProductsTableUpdateCompanionBuilder = ProductsCompanion Function({
  Value<String> id,
  Value<String?> categorieId,
  Value<String> nom,
  Value<int> prix,
  Value<int?> prixPromo,
  Value<int?> tauxTva,
  Value<bool> disponible,
  Value<int> ordre,
  Value<String> variantes,
  Value<String> supplements,
  Value<int> rowid,
});

final class $$ProductsTableReferences
    extends BaseReferences<_$CaisseDb, $ProductsTable, Produit> {
  $$ProductsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categorieIdTable(_$CaisseDb db) =>
      db.categories.createAlias('products__categorie_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categorieId {
    final $_column = $_itemColumn<String>('categorie_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categorieIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$OrderItemsTable, List<LigneCommandeLocale>>
  _orderItemsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.orderItems,
    aliasName: 'products__id__order_items__produit_id',
  );

  $$OrderItemsTableProcessedTableManager get orderItemsRefs {
    final manager = $$OrderItemsTableTableManager(
      $_db,
      $_db.orderItems,
    ).filter((f) => f.produitId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_orderItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RecettesTable, List<LigneRecette>>
  _recettesRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.recettes,
    aliasName: 'products__id__recettes__produit_id',
  );

  $$RecettesTableProcessedTableManager get recettesRefs {
    final manager = $$RecettesTableTableManager(
      $_db,
      $_db.recettes,
    ).filter((f) => f.produitId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_recettesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProductsTableFilterComposer
    extends Composer<_$CaisseDb, $ProductsTable> {
  $$ProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get prix => $composableBuilder(
    column: $table.prix,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get prixPromo => $composableBuilder(
    column: $table.prixPromo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tauxTva => $composableBuilder(
    column: $table.tauxTva,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get disponible => $composableBuilder(
    column: $table.disponible,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get variantes => $composableBuilder(
    column: $table.variantes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supplements => $composableBuilder(
    column: $table.supplements,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categorieId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categorieId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> orderItemsRefs(
    Expression<bool> Function($$OrderItemsTableFilterComposer f) f,
  ) {
    final $$OrderItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderItems,
      getReferencedColumn: (t) => t.produitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrderItemsTableFilterComposer(
            $db: $db,
            $table: $db.orderItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> recettesRefs(
    Expression<bool> Function($$RecettesTableFilterComposer f) f,
  ) {
    final $$RecettesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recettes,
      getReferencedColumn: (t) => t.produitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecettesTableFilterComposer(
            $db: $db,
            $table: $db.recettes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductsTableOrderingComposer
    extends Composer<_$CaisseDb, $ProductsTable> {
  $$ProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get prix => $composableBuilder(
    column: $table.prix,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get prixPromo => $composableBuilder(
    column: $table.prixPromo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tauxTva => $composableBuilder(
    column: $table.tauxTva,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get disponible => $composableBuilder(
    column: $table.disponible,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get variantes => $composableBuilder(
    column: $table.variantes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supplements => $composableBuilder(
    column: $table.supplements,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categorieId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categorieId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductsTableAnnotationComposer
    extends Composer<_$CaisseDb, $ProductsTable> {
  $$ProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<int> get prix =>
      $composableBuilder(column: $table.prix, builder: (column) => column);

  GeneratedColumn<int> get prixPromo =>
      $composableBuilder(column: $table.prixPromo, builder: (column) => column);

  GeneratedColumn<int> get tauxTva =>
      $composableBuilder(column: $table.tauxTva, builder: (column) => column);

  GeneratedColumn<bool> get disponible => $composableBuilder(
    column: $table.disponible,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ordre =>
      $composableBuilder(column: $table.ordre, builder: (column) => column);

  GeneratedColumn<String> get variantes =>
      $composableBuilder(column: $table.variantes, builder: (column) => column);

  GeneratedColumn<String> get supplements => $composableBuilder(
    column: $table.supplements,
    builder: (column) => column,
  );

  $$CategoriesTableAnnotationComposer get categorieId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categorieId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> orderItemsRefs<T extends Object>(
    Expression<T> Function($$OrderItemsTableAnnotationComposer a) f,
  ) {
    final $$OrderItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderItems,
      getReferencedColumn: (t) => t.produitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrderItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.orderItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> recettesRefs<T extends Object>(
    Expression<T> Function($$RecettesTableAnnotationComposer a) f,
  ) {
    final $$RecettesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recettes,
      getReferencedColumn: (t) => t.produitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecettesTableAnnotationComposer(
            $db: $db,
            $table: $db.recettes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $ProductsTable,
          Produit,
          $$ProductsTableFilterComposer,
          $$ProductsTableOrderingComposer,
          $$ProductsTableAnnotationComposer,
          $$ProductsTableCreateCompanionBuilder,
          $$ProductsTableUpdateCompanionBuilder,
          (Produit, $$ProductsTableReferences),
          Produit,
          PrefetchHooks Function({
            bool categorieId,
            bool orderItemsRefs,
            bool recettesRefs,
          })
        > {
  $$ProductsTableTableManager(_$CaisseDb db, $ProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> categorieId = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<int> prix = const Value.absent(),
                Value<int?> prixPromo = const Value.absent(),
                Value<int?> tauxTva = const Value.absent(),
                Value<bool> disponible = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<String> variantes = const Value.absent(),
                Value<String> supplements = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsCompanion(
                id: id,
                categorieId: categorieId,
                nom: nom,
                prix: prix,
                prixPromo: prixPromo,
                tauxTva: tauxTva,
                disponible: disponible,
                ordre: ordre,
                variantes: variantes,
                supplements: supplements,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> categorieId = const Value.absent(),
                required String nom,
                required int prix,
                Value<int?> prixPromo = const Value.absent(),
                Value<int?> tauxTva = const Value.absent(),
                Value<bool> disponible = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<String> variantes = const Value.absent(),
                Value<String> supplements = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsCompanion.insert(
                id: id,
                categorieId: categorieId,
                nom: nom,
                prix: prix,
                prixPromo: prixPromo,
                tauxTva: tauxTva,
                disponible: disponible,
                ordre: ordre,
                variantes: variantes,
                supplements: supplements,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductsTable, Produit>(table),
                  $$ProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categorieId = false,
                orderItemsRefs = false,
                recettesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (orderItemsRefs) db.orderItems,
                    if (recettesRefs) db.recettes,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categorieId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categorieId,
                            referencedTable: $$ProductsTableReferences
                                ._categorieIdTable(db),
                            referencedColumn: $$ProductsTableReferences
                                ._categorieIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (orderItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Produit,
                          $ProductsTable,
                          LigneCommandeLocale,
                          $OrderItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._orderItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).orderItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'produit_id',
                          typedResults: items,
                        ),
                      if (recettesRefs)
                        await $_getPrefetchedDataByColumns<
                          Produit,
                          $ProductsTable,
                          LigneRecette,
                          $RecettesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableReferences
                              ._recettesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).recettesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'produit_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $ProductsTable,
      Produit,
      $$ProductsTableFilterComposer,
      $$ProductsTableOrderingComposer,
      $$ProductsTableAnnotationComposer,
      $$ProductsTableCreateCompanionBuilder,
      $$ProductsTableUpdateCompanionBuilder,
      (Produit, $$ProductsTableReferences),
      Produit,
      PrefetchHooks Function({
        bool categorieId,
        bool orderItemsRefs,
        bool recettesRefs,
      })
    >;
typedef $$ServersTableCreateCompanionBuilder = ServersCompanion Function({
  required String id,
  required String nom,
  Value<String> role,
  Value<String?> pinHash,
  Value<bool> actif,
  Value<int> rowid,
});
typedef $$ServersTableUpdateCompanionBuilder = ServersCompanion Function({
  Value<String> id,
  Value<String> nom,
  Value<String> role,
  Value<String?> pinHash,
  Value<bool> actif,
  Value<int> rowid,
});

final class $$ServersTableReferences
    extends BaseReferences<_$CaisseDb, $ServersTable, Personnel> {
  $$ServersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OrdersTable, List<Commande>> _ordersRefsTable(
    _$CaisseDb db,
  ) => MultiTypedResultKey.fromTable(
    db.orders,
    aliasName: 'servers__id__orders__serveur_id',
  );

  $$OrdersTableProcessedTableManager get ordersRefs {
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.serveurId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ordersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaymentsTable, List<Reglement>>
  _paymentsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.payments,
    aliasName: 'servers__id__payments__encaisse_par_id',
  );

  $$PaymentsTableProcessedTableManager get paymentsRefs {
    final manager = $$PaymentsTableTableManager(
      $_db,
      $_db.payments,
    ).filter((f) => f.encaisseParId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_paymentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CaisseSessionsTable, List<SessionCaisse>>
  _caisseSessionsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.caisseSessions,
    aliasName: 'servers__id__caisse_sessions__ouverte_par',
  );

  $$CaisseSessionsTableProcessedTableManager get caisseSessionsRefs {
    final manager = $$CaisseSessionsTableTableManager(
      $_db,
      $_db.caisseSessions,
    ).filter((f) => f.ouvertePar.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_caisseSessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ServersTableFilterComposer extends Composer<_$CaisseDb, $ServersTable> {
  $$ServersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pinHash => $composableBuilder(
    column: $table.pinHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> ordersRefs(
    Expression<bool> Function($$OrdersTableFilterComposer f) f,
  ) {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.serveurId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentsRefs(
    Expression<bool> Function($$PaymentsTableFilterComposer f) f,
  ) {
    final $$PaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.encaisseParId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentsTableFilterComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> caisseSessionsRefs(
    Expression<bool> Function($$CaisseSessionsTableFilterComposer f) f,
  ) {
    final $$CaisseSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.caisseSessions,
      getReferencedColumn: (t) => t.ouvertePar,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseSessionsTableFilterComposer(
            $db: $db,
            $table: $db.caisseSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ServersTableOrderingComposer
    extends Composer<_$CaisseDb, $ServersTable> {
  $$ServersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pinHash => $composableBuilder(
    column: $table.pinHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ServersTableAnnotationComposer
    extends Composer<_$CaisseDb, $ServersTable> {
  $$ServersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get pinHash =>
      $composableBuilder(column: $table.pinHash, builder: (column) => column);

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);

  Expression<T> ordersRefs<T extends Object>(
    Expression<T> Function($$OrdersTableAnnotationComposer a) f,
  ) {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.serveurId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentsRefs<T extends Object>(
    Expression<T> Function($$PaymentsTableAnnotationComposer a) f,
  ) {
    final $$PaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.encaisseParId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> caisseSessionsRefs<T extends Object>(
    Expression<T> Function($$CaisseSessionsTableAnnotationComposer a) f,
  ) {
    final $$CaisseSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.caisseSessions,
      getReferencedColumn: (t) => t.ouvertePar,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.caisseSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ServersTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $ServersTable,
          Personnel,
          $$ServersTableFilterComposer,
          $$ServersTableOrderingComposer,
          $$ServersTableAnnotationComposer,
          $$ServersTableCreateCompanionBuilder,
          $$ServersTableUpdateCompanionBuilder,
          (Personnel, $$ServersTableReferences),
          Personnel,
          PrefetchHooks Function({
            bool ordersRefs,
            bool paymentsRefs,
            bool caisseSessionsRefs,
          })
        > {
  $$ServersTableTableManager(_$CaisseDb db, $ServersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String?> pinHash = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServersCompanion(
                id: id,
                nom: nom,
                role: role,
                pinHash: pinHash,
                actif: actif,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<String> role = const Value.absent(),
                Value<String?> pinHash = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServersCompanion.insert(
                id: id,
                nom: nom,
                role: role,
                pinHash: pinHash,
                actif: actif,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ServersTable, Personnel>(table),
                  $$ServersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                ordersRefs = false,
                paymentsRefs = false,
                caisseSessionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ordersRefs) db.orders,
                    if (paymentsRefs) db.payments,
                    if (caisseSessionsRefs) db.caisseSessions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ordersRefs)
                        await $_getPrefetchedDataByColumns<
                          Personnel,
                          $ServersTable,
                          Commande,
                          $OrdersTable
                        >(
                          currentTable: table,
                          referencedTable: $$ServersTableReferences
                              ._ordersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ServersTableReferences(
                                db,
                                table,
                                p0,
                              ).ordersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'serveur_id',
                          typedResults: items,
                        ),
                      if (paymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          Personnel,
                          $ServersTable,
                          Reglement,
                          $PaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ServersTableReferences
                              ._paymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ServersTableReferences(
                                db,
                                table,
                                p0,
                              ).paymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'encaisse_par_id',
                          typedResults: items,
                        ),
                      if (caisseSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Personnel,
                          $ServersTable,
                          SessionCaisse,
                          $CaisseSessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ServersTableReferences
                              ._caisseSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ServersTableReferences(
                                db,
                                table,
                                p0,
                              ).caisseSessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'ouverte_par',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ServersTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $ServersTable,
      Personnel,
      $$ServersTableFilterComposer,
      $$ServersTableOrderingComposer,
      $$ServersTableAnnotationComposer,
      $$ServersTableCreateCompanionBuilder,
      $$ServersTableUpdateCompanionBuilder,
      (Personnel, $$ServersTableReferences),
      Personnel,
      PrefetchHooks Function({
        bool ordersRefs,
        bool paymentsRefs,
        bool caisseSessionsRefs,
      })
    >;
typedef $$HappyHoursTableCreateCompanionBuilder = HappyHoursCompanion Function({
  required String id,
  required String nom,
  Value<String> jours,
  required String debut,
  required String fin,
  required int pourcent,
  Value<String> categories,
  Value<bool> actif,
  Value<int> rowid,
});
typedef $$HappyHoursTableUpdateCompanionBuilder = HappyHoursCompanion Function({
  Value<String> id,
  Value<String> nom,
  Value<String> jours,
  Value<String> debut,
  Value<String> fin,
  Value<int> pourcent,
  Value<String> categories,
  Value<bool> actif,
  Value<int> rowid,
});

class $$HappyHoursTableFilterComposer
    extends Composer<_$CaisseDb, $HappyHoursTable> {
  $$HappyHoursTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jours => $composableBuilder(
    column: $table.jours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get debut => $composableBuilder(
    column: $table.debut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fin => $composableBuilder(
    column: $table.fin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pourcent => $composableBuilder(
    column: $table.pourcent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HappyHoursTableOrderingComposer
    extends Composer<_$CaisseDb, $HappyHoursTable> {
  $$HappyHoursTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jours => $composableBuilder(
    column: $table.jours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get debut => $composableBuilder(
    column: $table.debut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fin => $composableBuilder(
    column: $table.fin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pourcent => $composableBuilder(
    column: $table.pourcent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HappyHoursTableAnnotationComposer
    extends Composer<_$CaisseDb, $HappyHoursTable> {
  $$HappyHoursTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<String> get jours =>
      $composableBuilder(column: $table.jours, builder: (column) => column);

  GeneratedColumn<String> get debut =>
      $composableBuilder(column: $table.debut, builder: (column) => column);

  GeneratedColumn<String> get fin =>
      $composableBuilder(column: $table.fin, builder: (column) => column);

  GeneratedColumn<int> get pourcent =>
      $composableBuilder(column: $table.pourcent, builder: (column) => column);

  GeneratedColumn<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);
}

class $$HappyHoursTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $HappyHoursTable,
          PlageHappyHourLocale,
          $$HappyHoursTableFilterComposer,
          $$HappyHoursTableOrderingComposer,
          $$HappyHoursTableAnnotationComposer,
          $$HappyHoursTableCreateCompanionBuilder,
          $$HappyHoursTableUpdateCompanionBuilder,
          (
            PlageHappyHourLocale,
            BaseReferences<_$CaisseDb, $HappyHoursTable, PlageHappyHourLocale>,
          ),
          PlageHappyHourLocale,
          PrefetchHooks Function()
        > {
  $$HappyHoursTableTableManager(_$CaisseDb db, $HappyHoursTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HappyHoursTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HappyHoursTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HappyHoursTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<String> jours = const Value.absent(),
                Value<String> debut = const Value.absent(),
                Value<String> fin = const Value.absent(),
                Value<int> pourcent = const Value.absent(),
                Value<String> categories = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HappyHoursCompanion(
                id: id,
                nom: nom,
                jours: jours,
                debut: debut,
                fin: fin,
                pourcent: pourcent,
                categories: categories,
                actif: actif,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<String> jours = const Value.absent(),
                required String debut,
                required String fin,
                required int pourcent,
                Value<String> categories = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HappyHoursCompanion.insert(
                id: id,
                nom: nom,
                jours: jours,
                debut: debut,
                fin: fin,
                pourcent: pourcent,
                categories: categories,
                actif: actif,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HappyHoursTable, PlageHappyHourLocale>(table),
                  BaseReferences<
                    _$CaisseDb,
                    $HappyHoursTable,
                    PlageHappyHourLocale
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HappyHoursTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $HappyHoursTable,
      PlageHappyHourLocale,
      $$HappyHoursTableFilterComposer,
      $$HappyHoursTableOrderingComposer,
      $$HappyHoursTableAnnotationComposer,
      $$HappyHoursTableCreateCompanionBuilder,
      $$HappyHoursTableUpdateCompanionBuilder,
      (
        PlageHappyHourLocale,
        BaseReferences<_$CaisseDb, $HappyHoursTable, PlageHappyHourLocale>,
      ),
      PlageHappyHourLocale,
      PrefetchHooks Function()
    >;
typedef $$OrdersTableCreateCompanionBuilder = OrdersCompanion Function({
  required String id,
  required String tableId,
  Value<String?> serveurId,
  required int numero,
  Value<String> statut,
  Value<String> statutPaiement,
  Value<String> canal,
  Value<int> couverts,
  Value<int> remiseMontant,
  Value<String?> remiseMotif,
  Value<int> fraisLivraison,
  Value<String?> adresseLivraison,
  Value<String> origine,
  Value<int> total,
  required DateTime creeLe,
  Value<DateTime?> soumisLe,
  Value<DateTime?> confirmeLe,
  Value<DateTime?> preparationLe,
  Value<DateTime?> serviLe,
  Value<DateTime?> payeLe,
  Value<DateTime?> annuleLe,
  Value<int> rowid,
});
typedef $$OrdersTableUpdateCompanionBuilder = OrdersCompanion Function({
  Value<String> id,
  Value<String> tableId,
  Value<String?> serveurId,
  Value<int> numero,
  Value<String> statut,
  Value<String> statutPaiement,
  Value<String> canal,
  Value<int> couverts,
  Value<int> remiseMontant,
  Value<String?> remiseMotif,
  Value<int> fraisLivraison,
  Value<String?> adresseLivraison,
  Value<String> origine,
  Value<int> total,
  Value<DateTime> creeLe,
  Value<DateTime?> soumisLe,
  Value<DateTime?> confirmeLe,
  Value<DateTime?> preparationLe,
  Value<DateTime?> serviLe,
  Value<DateTime?> payeLe,
  Value<DateTime?> annuleLe,
  Value<int> rowid,
});

final class $$OrdersTableReferences
    extends BaseReferences<_$CaisseDb, $OrdersTable, Commande> {
  $$OrdersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SalleTablesTable _tableIdTable(_$CaisseDb db) =>
      db.salleTables.createAlias('orders__table_id__tables__id');

  $$SalleTablesTableProcessedTableManager get tableId {
    final $_column = $_itemColumn<String>('table_id')!;

    final manager = $$SalleTablesTableTableManager(
      $_db,
      $_db.salleTables,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tableIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ServersTable _serveurIdTable(_$CaisseDb db) =>
      db.servers.createAlias('orders__serveur_id__servers__id');

  $$ServersTableProcessedTableManager? get serveurId {
    final $_column = $_itemColumn<String>('serveur_id');
    if ($_column == null) return null;
    final manager = $$ServersTableTableManager(
      $_db,
      $_db.servers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_serveurIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$OrderItemsTable, List<LigneCommandeLocale>>
  _orderItemsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.orderItems,
    aliasName: 'orders__id__order_items__commande_id',
  );

  $$OrderItemsTableProcessedTableManager get orderItemsRefs {
    final manager = $$OrderItemsTableTableManager(
      $_db,
      $_db.orderItems,
    ).filter((f) => f.commandeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_orderItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaymentsTable, List<Reglement>>
  _paymentsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.payments,
    aliasName: 'orders__id__payments__commande_id',
  );

  $$PaymentsTableProcessedTableManager get paymentsRefs {
    final manager = $$PaymentsTableTableManager(
      $_db,
      $_db.payments,
    ).filter((f) => f.commandeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_paymentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RemboursementsTable, List<RemboursementLocal>>
  _remboursementsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.remboursements,
    aliasName: 'orders__id__remboursements__commande_id',
  );

  $$RemboursementsTableProcessedTableManager get remboursementsRefs {
    final manager = $$RemboursementsTableTableManager(
      $_db,
      $_db.remboursements,
    ).filter((f) => f.commandeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_remboursementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$OrdersTableFilterComposer extends Composer<_$CaisseDb, $OrdersTable> {
  $$OrdersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statut => $composableBuilder(
    column: $table.statut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statutPaiement => $composableBuilder(
    column: $table.statutPaiement,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get canal => $composableBuilder(
    column: $table.canal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get couverts => $composableBuilder(
    column: $table.couverts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remiseMontant => $composableBuilder(
    column: $table.remiseMontant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remiseMotif => $composableBuilder(
    column: $table.remiseMotif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fraisLivraison => $composableBuilder(
    column: $table.fraisLivraison,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adresseLivraison => $composableBuilder(
    column: $table.adresseLivraison,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origine => $composableBuilder(
    column: $table.origine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get soumisLe => $composableBuilder(
    column: $table.soumisLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get confirmeLe => $composableBuilder(
    column: $table.confirmeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get preparationLe => $composableBuilder(
    column: $table.preparationLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get serviLe => $composableBuilder(
    column: $table.serviLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get payeLe => $composableBuilder(
    column: $table.payeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get annuleLe => $composableBuilder(
    column: $table.annuleLe,
    builder: (column) => ColumnFilters(column),
  );

  $$SalleTablesTableFilterComposer get tableId {
    final $$SalleTablesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tableId,
      referencedTable: $db.salleTables,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SalleTablesTableFilterComposer(
            $db: $db,
            $table: $db.salleTables,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableFilterComposer get serveurId {
    final $$ServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serveurId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableFilterComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> orderItemsRefs(
    Expression<bool> Function($$OrderItemsTableFilterComposer f) f,
  ) {
    final $$OrderItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderItems,
      getReferencedColumn: (t) => t.commandeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrderItemsTableFilterComposer(
            $db: $db,
            $table: $db.orderItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentsRefs(
    Expression<bool> Function($$PaymentsTableFilterComposer f) f,
  ) {
    final $$PaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.commandeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentsTableFilterComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> remboursementsRefs(
    Expression<bool> Function($$RemboursementsTableFilterComposer f) f,
  ) {
    final $$RemboursementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.remboursements,
      getReferencedColumn: (t) => t.commandeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemboursementsTableFilterComposer(
            $db: $db,
            $table: $db.remboursements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OrdersTableOrderingComposer extends Composer<_$CaisseDb, $OrdersTable> {
  $$OrdersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statut => $composableBuilder(
    column: $table.statut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statutPaiement => $composableBuilder(
    column: $table.statutPaiement,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get canal => $composableBuilder(
    column: $table.canal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get couverts => $composableBuilder(
    column: $table.couverts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remiseMontant => $composableBuilder(
    column: $table.remiseMontant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remiseMotif => $composableBuilder(
    column: $table.remiseMotif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fraisLivraison => $composableBuilder(
    column: $table.fraisLivraison,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adresseLivraison => $composableBuilder(
    column: $table.adresseLivraison,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origine => $composableBuilder(
    column: $table.origine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get soumisLe => $composableBuilder(
    column: $table.soumisLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get confirmeLe => $composableBuilder(
    column: $table.confirmeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get preparationLe => $composableBuilder(
    column: $table.preparationLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get serviLe => $composableBuilder(
    column: $table.serviLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get payeLe => $composableBuilder(
    column: $table.payeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get annuleLe => $composableBuilder(
    column: $table.annuleLe,
    builder: (column) => ColumnOrderings(column),
  );

  $$SalleTablesTableOrderingComposer get tableId {
    final $$SalleTablesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tableId,
      referencedTable: $db.salleTables,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SalleTablesTableOrderingComposer(
            $db: $db,
            $table: $db.salleTables,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableOrderingComposer get serveurId {
    final $$ServersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serveurId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableOrderingComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrdersTableAnnotationComposer
    extends Composer<_$CaisseDb, $OrdersTable> {
  $$OrdersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get numero =>
      $composableBuilder(column: $table.numero, builder: (column) => column);

  GeneratedColumn<String> get statut =>
      $composableBuilder(column: $table.statut, builder: (column) => column);

  GeneratedColumn<String> get statutPaiement => $composableBuilder(
    column: $table.statutPaiement,
    builder: (column) => column,
  );

  GeneratedColumn<String> get canal =>
      $composableBuilder(column: $table.canal, builder: (column) => column);

  GeneratedColumn<int> get couverts =>
      $composableBuilder(column: $table.couverts, builder: (column) => column);

  GeneratedColumn<int> get remiseMontant => $composableBuilder(
    column: $table.remiseMontant,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remiseMotif => $composableBuilder(
    column: $table.remiseMotif,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fraisLivraison => $composableBuilder(
    column: $table.fraisLivraison,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adresseLivraison => $composableBuilder(
    column: $table.adresseLivraison,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origine =>
      $composableBuilder(column: $table.origine, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  GeneratedColumn<DateTime> get soumisLe =>
      $composableBuilder(column: $table.soumisLe, builder: (column) => column);

  GeneratedColumn<DateTime> get confirmeLe => $composableBuilder(
    column: $table.confirmeLe,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get preparationLe => $composableBuilder(
    column: $table.preparationLe,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get serviLe =>
      $composableBuilder(column: $table.serviLe, builder: (column) => column);

  GeneratedColumn<DateTime> get payeLe =>
      $composableBuilder(column: $table.payeLe, builder: (column) => column);

  GeneratedColumn<DateTime> get annuleLe =>
      $composableBuilder(column: $table.annuleLe, builder: (column) => column);

  $$SalleTablesTableAnnotationComposer get tableId {
    final $$SalleTablesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tableId,
      referencedTable: $db.salleTables,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SalleTablesTableAnnotationComposer(
            $db: $db,
            $table: $db.salleTables,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableAnnotationComposer get serveurId {
    final $$ServersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serveurId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableAnnotationComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> orderItemsRefs<T extends Object>(
    Expression<T> Function($$OrderItemsTableAnnotationComposer a) f,
  ) {
    final $$OrderItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderItems,
      getReferencedColumn: (t) => t.commandeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrderItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.orderItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentsRefs<T extends Object>(
    Expression<T> Function($$PaymentsTableAnnotationComposer a) f,
  ) {
    final $$PaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.commandeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> remboursementsRefs<T extends Object>(
    Expression<T> Function($$RemboursementsTableAnnotationComposer a) f,
  ) {
    final $$RemboursementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.remboursements,
      getReferencedColumn: (t) => t.commandeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemboursementsTableAnnotationComposer(
            $db: $db,
            $table: $db.remboursements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OrdersTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $OrdersTable,
          Commande,
          $$OrdersTableFilterComposer,
          $$OrdersTableOrderingComposer,
          $$OrdersTableAnnotationComposer,
          $$OrdersTableCreateCompanionBuilder,
          $$OrdersTableUpdateCompanionBuilder,
          (Commande, $$OrdersTableReferences),
          Commande,
          PrefetchHooks Function({
            bool tableId,
            bool serveurId,
            bool orderItemsRefs,
            bool paymentsRefs,
            bool remboursementsRefs,
          })
        > {
  $$OrdersTableTableManager(_$CaisseDb db, $OrdersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrdersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrdersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrdersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tableId = const Value.absent(),
                Value<String?> serveurId = const Value.absent(),
                Value<int> numero = const Value.absent(),
                Value<String> statut = const Value.absent(),
                Value<String> statutPaiement = const Value.absent(),
                Value<String> canal = const Value.absent(),
                Value<int> couverts = const Value.absent(),
                Value<int> remiseMontant = const Value.absent(),
                Value<String?> remiseMotif = const Value.absent(),
                Value<int> fraisLivraison = const Value.absent(),
                Value<String?> adresseLivraison = const Value.absent(),
                Value<String> origine = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<DateTime?> soumisLe = const Value.absent(),
                Value<DateTime?> confirmeLe = const Value.absent(),
                Value<DateTime?> preparationLe = const Value.absent(),
                Value<DateTime?> serviLe = const Value.absent(),
                Value<DateTime?> payeLe = const Value.absent(),
                Value<DateTime?> annuleLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrdersCompanion(
                id: id,
                tableId: tableId,
                serveurId: serveurId,
                numero: numero,
                statut: statut,
                statutPaiement: statutPaiement,
                canal: canal,
                couverts: couverts,
                remiseMontant: remiseMontant,
                remiseMotif: remiseMotif,
                fraisLivraison: fraisLivraison,
                adresseLivraison: adresseLivraison,
                origine: origine,
                total: total,
                creeLe: creeLe,
                soumisLe: soumisLe,
                confirmeLe: confirmeLe,
                preparationLe: preparationLe,
                serviLe: serviLe,
                payeLe: payeLe,
                annuleLe: annuleLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tableId,
                Value<String?> serveurId = const Value.absent(),
                required int numero,
                Value<String> statut = const Value.absent(),
                Value<String> statutPaiement = const Value.absent(),
                Value<String> canal = const Value.absent(),
                Value<int> couverts = const Value.absent(),
                Value<int> remiseMontant = const Value.absent(),
                Value<String?> remiseMotif = const Value.absent(),
                Value<int> fraisLivraison = const Value.absent(),
                Value<String?> adresseLivraison = const Value.absent(),
                Value<String> origine = const Value.absent(),
                Value<int> total = const Value.absent(),
                required DateTime creeLe,
                Value<DateTime?> soumisLe = const Value.absent(),
                Value<DateTime?> confirmeLe = const Value.absent(),
                Value<DateTime?> preparationLe = const Value.absent(),
                Value<DateTime?> serviLe = const Value.absent(),
                Value<DateTime?> payeLe = const Value.absent(),
                Value<DateTime?> annuleLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrdersCompanion.insert(
                id: id,
                tableId: tableId,
                serveurId: serveurId,
                numero: numero,
                statut: statut,
                statutPaiement: statutPaiement,
                canal: canal,
                couverts: couverts,
                remiseMontant: remiseMontant,
                remiseMotif: remiseMotif,
                fraisLivraison: fraisLivraison,
                adresseLivraison: adresseLivraison,
                origine: origine,
                total: total,
                creeLe: creeLe,
                soumisLe: soumisLe,
                confirmeLe: confirmeLe,
                preparationLe: preparationLe,
                serviLe: serviLe,
                payeLe: payeLe,
                annuleLe: annuleLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrdersTable, Commande>(table),
                  $$OrdersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                tableId = false,
                serveurId = false,
                orderItemsRefs = false,
                paymentsRefs = false,
                remboursementsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (orderItemsRefs) db.orderItems,
                    if (paymentsRefs) db.payments,
                    if (remboursementsRefs) db.remboursements,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (tableId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.tableId,
                            referencedTable: $$OrdersTableReferences
                                ._tableIdTable(db),
                            referencedColumn: $$OrdersTableReferences
                                ._tableIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (serveurId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.serveurId,
                            referencedTable: $$OrdersTableReferences
                                ._serveurIdTable(db),
                            referencedColumn: $$OrdersTableReferences
                                ._serveurIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (orderItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Commande,
                          $OrdersTable,
                          LigneCommandeLocale,
                          $OrderItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences
                              ._orderItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(
                                db,
                                table,
                                p0,
                              ).orderItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'commande_id',
                          typedResults: items,
                        ),
                      if (paymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          Commande,
                          $OrdersTable,
                          Reglement,
                          $PaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences
                              ._paymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(
                                db,
                                table,
                                p0,
                              ).paymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'commande_id',
                          typedResults: items,
                        ),
                      if (remboursementsRefs)
                        await $_getPrefetchedDataByColumns<
                          Commande,
                          $OrdersTable,
                          RemboursementLocal,
                          $RemboursementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences
                              ._remboursementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(
                                db,
                                table,
                                p0,
                              ).remboursementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'commande_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$OrdersTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $OrdersTable,
      Commande,
      $$OrdersTableFilterComposer,
      $$OrdersTableOrderingComposer,
      $$OrdersTableAnnotationComposer,
      $$OrdersTableCreateCompanionBuilder,
      $$OrdersTableUpdateCompanionBuilder,
      (Commande, $$OrdersTableReferences),
      Commande,
      PrefetchHooks Function({
        bool tableId,
        bool serveurId,
        bool orderItemsRefs,
        bool paymentsRefs,
        bool remboursementsRefs,
      })
    >;
typedef $$OrderItemsTableCreateCompanionBuilder = OrderItemsCompanion Function({
  required String id,
  required String commandeId,
  Value<String?> produitId,
  required String nom,
  required int prixUnitaire,
  Value<int> tauxTva,
  Value<int> quantite,
  Value<String?> note,
  Value<int> remise,
  Value<bool> offert,
  Value<bool> rejetee,
  Value<String?> motifAnnulation,
  Value<String?> convive,
  Value<int> quantiteEnvoyee,
  Value<int> quantitePrete,
  required DateTime creeLe,
  Value<int> rowid,
});
typedef $$OrderItemsTableUpdateCompanionBuilder = OrderItemsCompanion Function({
  Value<String> id,
  Value<String> commandeId,
  Value<String?> produitId,
  Value<String> nom,
  Value<int> prixUnitaire,
  Value<int> tauxTva,
  Value<int> quantite,
  Value<String?> note,
  Value<int> remise,
  Value<bool> offert,
  Value<bool> rejetee,
  Value<String?> motifAnnulation,
  Value<String?> convive,
  Value<int> quantiteEnvoyee,
  Value<int> quantitePrete,
  Value<DateTime> creeLe,
  Value<int> rowid,
});

final class $$OrderItemsTableReferences
    extends BaseReferences<_$CaisseDb, $OrderItemsTable, LigneCommandeLocale> {
  $$OrderItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _commandeIdTable(_$CaisseDb db) =>
      db.orders.createAlias('order_items__commande_id__orders__id');

  $$OrdersTableProcessedTableManager get commandeId {
    final $_column = $_itemColumn<String>('commande_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_commandeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ProductsTable _produitIdTable(_$CaisseDb db) =>
      db.products.createAlias('order_items__produit_id__products__id');

  $$ProductsTableProcessedTableManager? get produitId {
    final $_column = $_itemColumn<String>('produit_id');
    if ($_column == null) return null;
    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_produitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OrderItemsTableFilterComposer
    extends Composer<_$CaisseDb, $OrderItemsTable> {
  $$OrderItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get prixUnitaire => $composableBuilder(
    column: $table.prixUnitaire,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tauxTva => $composableBuilder(
    column: $table.tauxTva,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remise => $composableBuilder(
    column: $table.remise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get offert => $composableBuilder(
    column: $table.offert,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get rejetee => $composableBuilder(
    column: $table.rejetee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motifAnnulation => $composableBuilder(
    column: $table.motifAnnulation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get convive => $composableBuilder(
    column: $table.convive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantiteEnvoyee => $composableBuilder(
    column: $table.quantiteEnvoyee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantitePrete => $composableBuilder(
    column: $table.quantitePrete,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get commandeId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableFilterComposer get produitId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.produitId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrderItemsTableOrderingComposer
    extends Composer<_$CaisseDb, $OrderItemsTable> {
  $$OrderItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get prixUnitaire => $composableBuilder(
    column: $table.prixUnitaire,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tauxTva => $composableBuilder(
    column: $table.tauxTva,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remise => $composableBuilder(
    column: $table.remise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get offert => $composableBuilder(
    column: $table.offert,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get rejetee => $composableBuilder(
    column: $table.rejetee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motifAnnulation => $composableBuilder(
    column: $table.motifAnnulation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get convive => $composableBuilder(
    column: $table.convive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantiteEnvoyee => $composableBuilder(
    column: $table.quantiteEnvoyee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantitePrete => $composableBuilder(
    column: $table.quantitePrete,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get commandeId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableOrderingComposer get produitId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.produitId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrderItemsTableAnnotationComposer
    extends Composer<_$CaisseDb, $OrderItemsTable> {
  $$OrderItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<int> get prixUnitaire => $composableBuilder(
    column: $table.prixUnitaire,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tauxTva =>
      $composableBuilder(column: $table.tauxTva, builder: (column) => column);

  GeneratedColumn<int> get quantite =>
      $composableBuilder(column: $table.quantite, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get remise =>
      $composableBuilder(column: $table.remise, builder: (column) => column);

  GeneratedColumn<bool> get offert =>
      $composableBuilder(column: $table.offert, builder: (column) => column);

  GeneratedColumn<bool> get rejetee =>
      $composableBuilder(column: $table.rejetee, builder: (column) => column);

  GeneratedColumn<String> get motifAnnulation => $composableBuilder(
    column: $table.motifAnnulation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get convive =>
      $composableBuilder(column: $table.convive, builder: (column) => column);

  GeneratedColumn<int> get quantiteEnvoyee => $composableBuilder(
    column: $table.quantiteEnvoyee,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quantitePrete => $composableBuilder(
    column: $table.quantitePrete,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  $$OrdersTableAnnotationComposer get commandeId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableAnnotationComposer get produitId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.produitId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrderItemsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $OrderItemsTable,
          LigneCommandeLocale,
          $$OrderItemsTableFilterComposer,
          $$OrderItemsTableOrderingComposer,
          $$OrderItemsTableAnnotationComposer,
          $$OrderItemsTableCreateCompanionBuilder,
          $$OrderItemsTableUpdateCompanionBuilder,
          (LigneCommandeLocale, $$OrderItemsTableReferences),
          LigneCommandeLocale,
          PrefetchHooks Function({bool commandeId, bool produitId})
        > {
  $$OrderItemsTableTableManager(_$CaisseDb db, $OrderItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrderItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrderItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrderItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> commandeId = const Value.absent(),
                Value<String?> produitId = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<int> prixUnitaire = const Value.absent(),
                Value<int> tauxTva = const Value.absent(),
                Value<int> quantite = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> remise = const Value.absent(),
                Value<bool> offert = const Value.absent(),
                Value<bool> rejetee = const Value.absent(),
                Value<String?> motifAnnulation = const Value.absent(),
                Value<String?> convive = const Value.absent(),
                Value<int> quantiteEnvoyee = const Value.absent(),
                Value<int> quantitePrete = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrderItemsCompanion(
                id: id,
                commandeId: commandeId,
                produitId: produitId,
                nom: nom,
                prixUnitaire: prixUnitaire,
                tauxTva: tauxTva,
                quantite: quantite,
                note: note,
                remise: remise,
                offert: offert,
                rejetee: rejetee,
                motifAnnulation: motifAnnulation,
                convive: convive,
                quantiteEnvoyee: quantiteEnvoyee,
                quantitePrete: quantitePrete,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String commandeId,
                Value<String?> produitId = const Value.absent(),
                required String nom,
                required int prixUnitaire,
                Value<int> tauxTva = const Value.absent(),
                Value<int> quantite = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> remise = const Value.absent(),
                Value<bool> offert = const Value.absent(),
                Value<bool> rejetee = const Value.absent(),
                Value<String?> motifAnnulation = const Value.absent(),
                Value<String?> convive = const Value.absent(),
                Value<int> quantiteEnvoyee = const Value.absent(),
                Value<int> quantitePrete = const Value.absent(),
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => OrderItemsCompanion.insert(
                id: id,
                commandeId: commandeId,
                produitId: produitId,
                nom: nom,
                prixUnitaire: prixUnitaire,
                tauxTva: tauxTva,
                quantite: quantite,
                note: note,
                remise: remise,
                offert: offert,
                rejetee: rejetee,
                motifAnnulation: motifAnnulation,
                convive: convive,
                quantiteEnvoyee: quantiteEnvoyee,
                quantitePrete: quantitePrete,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrderItemsTable, LigneCommandeLocale>(table),
                  $$OrderItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({commandeId = false, produitId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (commandeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.commandeId,
                        referencedTable: $$OrderItemsTableReferences
                            ._commandeIdTable(db),
                        referencedColumn: $$OrderItemsTableReferences
                            ._commandeIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (produitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.produitId,
                        referencedTable: $$OrderItemsTableReferences
                            ._produitIdTable(db),
                        referencedColumn: $$OrderItemsTableReferences
                            ._produitIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OrderItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $OrderItemsTable,
      LigneCommandeLocale,
      $$OrderItemsTableFilterComposer,
      $$OrderItemsTableOrderingComposer,
      $$OrderItemsTableAnnotationComposer,
      $$OrderItemsTableCreateCompanionBuilder,
      $$OrderItemsTableUpdateCompanionBuilder,
      (LigneCommandeLocale, $$OrderItemsTableReferences),
      LigneCommandeLocale,
      PrefetchHooks Function({bool commandeId, bool produitId})
    >;
typedef $$PaymentsTableCreateCompanionBuilder = PaymentsCompanion Function({
  required String id,
  required String commandeId,
  required String moyen,
  Value<String> etat,
  required int montant,
  Value<int> pourboire,
  Value<String?> convive,
  Value<String?> encaisseParId,
  Value<String?> nomEncaisseur,
  Value<String?> note,
  required DateTime creeLe,
  Value<int> rowid,
});
typedef $$PaymentsTableUpdateCompanionBuilder = PaymentsCompanion Function({
  Value<String> id,
  Value<String> commandeId,
  Value<String> moyen,
  Value<String> etat,
  Value<int> montant,
  Value<int> pourboire,
  Value<String?> convive,
  Value<String?> encaisseParId,
  Value<String?> nomEncaisseur,
  Value<String?> note,
  Value<DateTime> creeLe,
  Value<int> rowid,
});

final class $$PaymentsTableReferences
    extends BaseReferences<_$CaisseDb, $PaymentsTable, Reglement> {
  $$PaymentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _commandeIdTable(_$CaisseDb db) =>
      db.orders.createAlias('payments__commande_id__orders__id');

  $$OrdersTableProcessedTableManager get commandeId {
    final $_column = $_itemColumn<String>('commande_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_commandeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ServersTable _encaisseParIdTable(_$CaisseDb db) =>
      db.servers.createAlias('payments__encaisse_par_id__servers__id');

  $$ServersTableProcessedTableManager? get encaisseParId {
    final $_column = $_itemColumn<String>('encaisse_par_id');
    if ($_column == null) return null;
    final manager = $$ServersTableTableManager(
      $_db,
      $_db.servers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_encaisseParIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PaymentsTableFilterComposer
    extends Composer<_$CaisseDb, $PaymentsTable> {
  $$PaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moyen => $composableBuilder(
    column: $table.moyen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etat => $composableBuilder(
    column: $table.etat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pourboire => $composableBuilder(
    column: $table.pourboire,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get convive => $composableBuilder(
    column: $table.convive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomEncaisseur => $composableBuilder(
    column: $table.nomEncaisseur,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get commandeId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableFilterComposer get encaisseParId {
    final $$ServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.encaisseParId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableFilterComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableOrderingComposer
    extends Composer<_$CaisseDb, $PaymentsTable> {
  $$PaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moyen => $composableBuilder(
    column: $table.moyen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etat => $composableBuilder(
    column: $table.etat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pourboire => $composableBuilder(
    column: $table.pourboire,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get convive => $composableBuilder(
    column: $table.convive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomEncaisseur => $composableBuilder(
    column: $table.nomEncaisseur,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get commandeId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableOrderingComposer get encaisseParId {
    final $$ServersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.encaisseParId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableOrderingComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableAnnotationComposer
    extends Composer<_$CaisseDb, $PaymentsTable> {
  $$PaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get moyen =>
      $composableBuilder(column: $table.moyen, builder: (column) => column);

  GeneratedColumn<String> get etat =>
      $composableBuilder(column: $table.etat, builder: (column) => column);

  GeneratedColumn<int> get montant =>
      $composableBuilder(column: $table.montant, builder: (column) => column);

  GeneratedColumn<int> get pourboire =>
      $composableBuilder(column: $table.pourboire, builder: (column) => column);

  GeneratedColumn<String> get convive =>
      $composableBuilder(column: $table.convive, builder: (column) => column);

  GeneratedColumn<String> get nomEncaisseur => $composableBuilder(
    column: $table.nomEncaisseur,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  $$OrdersTableAnnotationComposer get commandeId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableAnnotationComposer get encaisseParId {
    final $$ServersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.encaisseParId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableAnnotationComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $PaymentsTable,
          Reglement,
          $$PaymentsTableFilterComposer,
          $$PaymentsTableOrderingComposer,
          $$PaymentsTableAnnotationComposer,
          $$PaymentsTableCreateCompanionBuilder,
          $$PaymentsTableUpdateCompanionBuilder,
          (Reglement, $$PaymentsTableReferences),
          Reglement,
          PrefetchHooks Function({bool commandeId, bool encaisseParId})
        > {
  $$PaymentsTableTableManager(_$CaisseDb db, $PaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> commandeId = const Value.absent(),
                Value<String> moyen = const Value.absent(),
                Value<String> etat = const Value.absent(),
                Value<int> montant = const Value.absent(),
                Value<int> pourboire = const Value.absent(),
                Value<String?> convive = const Value.absent(),
                Value<String?> encaisseParId = const Value.absent(),
                Value<String?> nomEncaisseur = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion(
                id: id,
                commandeId: commandeId,
                moyen: moyen,
                etat: etat,
                montant: montant,
                pourboire: pourboire,
                convive: convive,
                encaisseParId: encaisseParId,
                nomEncaisseur: nomEncaisseur,
                note: note,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String commandeId,
                required String moyen,
                Value<String> etat = const Value.absent(),
                required int montant,
                Value<int> pourboire = const Value.absent(),
                Value<String?> convive = const Value.absent(),
                Value<String?> encaisseParId = const Value.absent(),
                Value<String?> nomEncaisseur = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => PaymentsCompanion.insert(
                id: id,
                commandeId: commandeId,
                moyen: moyen,
                etat: etat,
                montant: montant,
                pourboire: pourboire,
                convive: convive,
                encaisseParId: encaisseParId,
                nomEncaisseur: nomEncaisseur,
                note: note,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PaymentsTable, Reglement>(table),
                  $$PaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({commandeId = false, encaisseParId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (commandeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.commandeId,
                        referencedTable: $$PaymentsTableReferences
                            ._commandeIdTable(db),
                        referencedColumn: $$PaymentsTableReferences
                            ._commandeIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (encaisseParId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.encaisseParId,
                        referencedTable: $$PaymentsTableReferences
                            ._encaisseParIdTable(db),
                        referencedColumn: $$PaymentsTableReferences
                            ._encaisseParIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $PaymentsTable,
      Reglement,
      $$PaymentsTableFilterComposer,
      $$PaymentsTableOrderingComposer,
      $$PaymentsTableAnnotationComposer,
      $$PaymentsTableCreateCompanionBuilder,
      $$PaymentsTableUpdateCompanionBuilder,
      (Reglement, $$PaymentsTableReferences),
      Reglement,
      PrefetchHooks Function({bool commandeId, bool encaisseParId})
    >;
typedef $$CaisseSessionsTableCreateCompanionBuilder =
    CaisseSessionsCompanion Function({
      required String id,
      Value<int?> numeroZ,
      required DateTime ouverteLe,
      Value<String?> ouvertePar,
      Value<int> fondInitial,
      Value<DateTime?> fermeeLe,
      Value<String?> fermeePar,
      Value<int?> especesComptees,
      Value<String?> note,
      Value<String?> rapportFige,
      Value<int> rowid,
    });
typedef $$CaisseSessionsTableUpdateCompanionBuilder =
    CaisseSessionsCompanion Function({
      Value<String> id,
      Value<int?> numeroZ,
      Value<DateTime> ouverteLe,
      Value<String?> ouvertePar,
      Value<int> fondInitial,
      Value<DateTime?> fermeeLe,
      Value<String?> fermeePar,
      Value<int?> especesComptees,
      Value<String?> note,
      Value<String?> rapportFige,
      Value<int> rowid,
    });

final class $$CaisseSessionsTableReferences
    extends BaseReferences<_$CaisseDb, $CaisseSessionsTable, SessionCaisse> {
  $$CaisseSessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ServersTable _ouverteParTable(_$CaisseDb db) =>
      db.servers.createAlias('caisse_sessions__ouverte_par__servers__id');

  $$ServersTableProcessedTableManager? get ouvertePar {
    final $_column = $_itemColumn<String>('ouverte_par');
    if ($_column == null) return null;
    final manager = $$ServersTableTableManager(
      $_db,
      $_db.servers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ouverteParTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$CaisseMouvementsTable, List<MouvementCaisse>>
  _caisseMouvementsRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.caisseMouvements,
    aliasName: 'caisse_sessions__id__caisse_mouvements__session_id',
  );

  $$CaisseMouvementsTableProcessedTableManager get caisseMouvementsRefs {
    final manager = $$CaisseMouvementsTableTableManager(
      $_db,
      $_db.caisseMouvements,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _caisseMouvementsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CaisseSessionsTableFilterComposer
    extends Composer<_$CaisseDb, $CaisseSessionsTable> {
  $$CaisseSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get numeroZ => $composableBuilder(
    column: $table.numeroZ,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get ouverteLe => $composableBuilder(
    column: $table.ouverteLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fondInitial => $composableBuilder(
    column: $table.fondInitial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fermeeLe => $composableBuilder(
    column: $table.fermeeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fermeePar => $composableBuilder(
    column: $table.fermeePar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get especesComptees => $composableBuilder(
    column: $table.especesComptees,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rapportFige => $composableBuilder(
    column: $table.rapportFige,
    builder: (column) => ColumnFilters(column),
  );

  $$ServersTableFilterComposer get ouvertePar {
    final $$ServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ouvertePar,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableFilterComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> caisseMouvementsRefs(
    Expression<bool> Function($$CaisseMouvementsTableFilterComposer f) f,
  ) {
    final $$CaisseMouvementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.caisseMouvements,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseMouvementsTableFilterComposer(
            $db: $db,
            $table: $db.caisseMouvements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CaisseSessionsTableOrderingComposer
    extends Composer<_$CaisseDb, $CaisseSessionsTable> {
  $$CaisseSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get numeroZ => $composableBuilder(
    column: $table.numeroZ,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get ouverteLe => $composableBuilder(
    column: $table.ouverteLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fondInitial => $composableBuilder(
    column: $table.fondInitial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fermeeLe => $composableBuilder(
    column: $table.fermeeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fermeePar => $composableBuilder(
    column: $table.fermeePar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get especesComptees => $composableBuilder(
    column: $table.especesComptees,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rapportFige => $composableBuilder(
    column: $table.rapportFige,
    builder: (column) => ColumnOrderings(column),
  );

  $$ServersTableOrderingComposer get ouvertePar {
    final $$ServersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ouvertePar,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableOrderingComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CaisseSessionsTableAnnotationComposer
    extends Composer<_$CaisseDb, $CaisseSessionsTable> {
  $$CaisseSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get numeroZ =>
      $composableBuilder(column: $table.numeroZ, builder: (column) => column);

  GeneratedColumn<DateTime> get ouverteLe =>
      $composableBuilder(column: $table.ouverteLe, builder: (column) => column);

  GeneratedColumn<int> get fondInitial => $composableBuilder(
    column: $table.fondInitial,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fermeeLe =>
      $composableBuilder(column: $table.fermeeLe, builder: (column) => column);

  GeneratedColumn<String> get fermeePar =>
      $composableBuilder(column: $table.fermeePar, builder: (column) => column);

  GeneratedColumn<int> get especesComptees => $composableBuilder(
    column: $table.especesComptees,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get rapportFige => $composableBuilder(
    column: $table.rapportFige,
    builder: (column) => column,
  );

  $$ServersTableAnnotationComposer get ouvertePar {
    final $$ServersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ouvertePar,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableAnnotationComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> caisseMouvementsRefs<T extends Object>(
    Expression<T> Function($$CaisseMouvementsTableAnnotationComposer a) f,
  ) {
    final $$CaisseMouvementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.caisseMouvements,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseMouvementsTableAnnotationComposer(
            $db: $db,
            $table: $db.caisseMouvements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CaisseSessionsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $CaisseSessionsTable,
          SessionCaisse,
          $$CaisseSessionsTableFilterComposer,
          $$CaisseSessionsTableOrderingComposer,
          $$CaisseSessionsTableAnnotationComposer,
          $$CaisseSessionsTableCreateCompanionBuilder,
          $$CaisseSessionsTableUpdateCompanionBuilder,
          (SessionCaisse, $$CaisseSessionsTableReferences),
          SessionCaisse,
          PrefetchHooks Function({bool ouvertePar, bool caisseMouvementsRefs})
        > {
  $$CaisseSessionsTableTableManager(_$CaisseDb db, $CaisseSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaisseSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaisseSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CaisseSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> numeroZ = const Value.absent(),
                Value<DateTime> ouverteLe = const Value.absent(),
                Value<String?> ouvertePar = const Value.absent(),
                Value<int> fondInitial = const Value.absent(),
                Value<DateTime?> fermeeLe = const Value.absent(),
                Value<String?> fermeePar = const Value.absent(),
                Value<int?> especesComptees = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> rapportFige = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CaisseSessionsCompanion(
                id: id,
                numeroZ: numeroZ,
                ouverteLe: ouverteLe,
                ouvertePar: ouvertePar,
                fondInitial: fondInitial,
                fermeeLe: fermeeLe,
                fermeePar: fermeePar,
                especesComptees: especesComptees,
                note: note,
                rapportFige: rapportFige,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<int?> numeroZ = const Value.absent(),
                required DateTime ouverteLe,
                Value<String?> ouvertePar = const Value.absent(),
                Value<int> fondInitial = const Value.absent(),
                Value<DateTime?> fermeeLe = const Value.absent(),
                Value<String?> fermeePar = const Value.absent(),
                Value<int?> especesComptees = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> rapportFige = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CaisseSessionsCompanion.insert(
                id: id,
                numeroZ: numeroZ,
                ouverteLe: ouverteLe,
                ouvertePar: ouvertePar,
                fondInitial: fondInitial,
                fermeeLe: fermeeLe,
                fermeePar: fermeePar,
                especesComptees: especesComptees,
                note: note,
                rapportFige: rapportFige,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CaisseSessionsTable, SessionCaisse>(table),
                  $$CaisseSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({ouvertePar = false, caisseMouvementsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (caisseMouvementsRefs) db.caisseMouvements,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (ouvertePar) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.ouvertePar,
                            referencedTable: $$CaisseSessionsTableReferences
                                ._ouverteParTable(db),
                            referencedColumn: $$CaisseSessionsTableReferences
                                ._ouverteParTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (caisseMouvementsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionCaisse,
                          $CaisseSessionsTable,
                          MouvementCaisse,
                          $CaisseMouvementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CaisseSessionsTableReferences
                              ._caisseMouvementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CaisseSessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).caisseMouvementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CaisseSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $CaisseSessionsTable,
      SessionCaisse,
      $$CaisseSessionsTableFilterComposer,
      $$CaisseSessionsTableOrderingComposer,
      $$CaisseSessionsTableAnnotationComposer,
      $$CaisseSessionsTableCreateCompanionBuilder,
      $$CaisseSessionsTableUpdateCompanionBuilder,
      (SessionCaisse, $$CaisseSessionsTableReferences),
      SessionCaisse,
      PrefetchHooks Function({bool ouvertePar, bool caisseMouvementsRefs})
    >;
typedef $$CaisseMouvementsTableCreateCompanionBuilder =
    CaisseMouvementsCompanion Function({
      required String id,
      required String sessionId,
      required String sens,
      required int montant,
      required String motif,
      required DateTime creeLe,
      Value<int> rowid,
    });
typedef $$CaisseMouvementsTableUpdateCompanionBuilder =
    CaisseMouvementsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> sens,
      Value<int> montant,
      Value<String> motif,
      Value<DateTime> creeLe,
      Value<int> rowid,
    });

final class $$CaisseMouvementsTableReferences
    extends
        BaseReferences<_$CaisseDb, $CaisseMouvementsTable, MouvementCaisse> {
  $$CaisseMouvementsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CaisseSessionsTable _sessionIdTable(_$CaisseDb db) => db
      .caisseSessions
      .createAlias('caisse_mouvements__session_id__caisse_sessions__id');

  $$CaisseSessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$CaisseSessionsTableTableManager(
      $_db,
      $_db.caisseSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CaisseMouvementsTableFilterComposer
    extends Composer<_$CaisseDb, $CaisseMouvementsTable> {
  $$CaisseMouvementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sens => $composableBuilder(
    column: $table.sens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motif => $composableBuilder(
    column: $table.motif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  $$CaisseSessionsTableFilterComposer get sessionId {
    final $$CaisseSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.caisseSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseSessionsTableFilterComposer(
            $db: $db,
            $table: $db.caisseSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CaisseMouvementsTableOrderingComposer
    extends Composer<_$CaisseDb, $CaisseMouvementsTable> {
  $$CaisseMouvementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sens => $composableBuilder(
    column: $table.sens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motif => $composableBuilder(
    column: $table.motif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  $$CaisseSessionsTableOrderingComposer get sessionId {
    final $$CaisseSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.caisseSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.caisseSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CaisseMouvementsTableAnnotationComposer
    extends Composer<_$CaisseDb, $CaisseMouvementsTable> {
  $$CaisseMouvementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sens =>
      $composableBuilder(column: $table.sens, builder: (column) => column);

  GeneratedColumn<int> get montant =>
      $composableBuilder(column: $table.montant, builder: (column) => column);

  GeneratedColumn<String> get motif =>
      $composableBuilder(column: $table.motif, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  $$CaisseSessionsTableAnnotationComposer get sessionId {
    final $$CaisseSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.caisseSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CaisseSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.caisseSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CaisseMouvementsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $CaisseMouvementsTable,
          MouvementCaisse,
          $$CaisseMouvementsTableFilterComposer,
          $$CaisseMouvementsTableOrderingComposer,
          $$CaisseMouvementsTableAnnotationComposer,
          $$CaisseMouvementsTableCreateCompanionBuilder,
          $$CaisseMouvementsTableUpdateCompanionBuilder,
          (MouvementCaisse, $$CaisseMouvementsTableReferences),
          MouvementCaisse,
          PrefetchHooks Function({bool sessionId})
        > {
  $$CaisseMouvementsTableTableManager(
    _$CaisseDb db,
    $CaisseMouvementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaisseMouvementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaisseMouvementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CaisseMouvementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> sens = const Value.absent(),
                Value<int> montant = const Value.absent(),
                Value<String> motif = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CaisseMouvementsCompanion(
                id: id,
                sessionId: sessionId,
                sens: sens,
                montant: montant,
                motif: motif,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String sens,
                required int montant,
                required String motif,
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => CaisseMouvementsCompanion.insert(
                id: id,
                sessionId: sessionId,
                sens: sens,
                montant: montant,
                motif: motif,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CaisseMouvementsTable, MouvementCaisse>(table),
                  $$CaisseMouvementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$CaisseMouvementsTableReferences
                            ._sessionIdTable(db),
                        referencedColumn: $$CaisseMouvementsTableReferences
                            ._sessionIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CaisseMouvementsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $CaisseMouvementsTable,
      MouvementCaisse,
      $$CaisseMouvementsTableFilterComposer,
      $$CaisseMouvementsTableOrderingComposer,
      $$CaisseMouvementsTableAnnotationComposer,
      $$CaisseMouvementsTableCreateCompanionBuilder,
      $$CaisseMouvementsTableUpdateCompanionBuilder,
      (MouvementCaisse, $$CaisseMouvementsTableReferences),
      MouvementCaisse,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$CaisseOperationsTableCreateCompanionBuilder =
    CaisseOperationsCompanion Function({
      required String id,
      Value<String?> sessionId,
      required String type,
      Value<String?> serveurId,
      required String nomAffiche,
      Value<String?> commandeId,
      Value<int?> montant,
      Value<String?> motif,
      required DateTime creeLe,
      Value<int> rowid,
    });
typedef $$CaisseOperationsTableUpdateCompanionBuilder =
    CaisseOperationsCompanion Function({
      Value<String> id,
      Value<String?> sessionId,
      Value<String> type,
      Value<String?> serveurId,
      Value<String> nomAffiche,
      Value<String?> commandeId,
      Value<int?> montant,
      Value<String?> motif,
      Value<DateTime> creeLe,
      Value<int> rowid,
    });

class $$CaisseOperationsTableFilterComposer
    extends Composer<_$CaisseDb, $CaisseOperationsTable> {
  $$CaisseOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serveurId => $composableBuilder(
    column: $table.serveurId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomAffiche => $composableBuilder(
    column: $table.nomAffiche,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandeId => $composableBuilder(
    column: $table.commandeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motif => $composableBuilder(
    column: $table.motif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CaisseOperationsTableOrderingComposer
    extends Composer<_$CaisseDb, $CaisseOperationsTable> {
  $$CaisseOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serveurId => $composableBuilder(
    column: $table.serveurId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomAffiche => $composableBuilder(
    column: $table.nomAffiche,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandeId => $composableBuilder(
    column: $table.commandeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motif => $composableBuilder(
    column: $table.motif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CaisseOperationsTableAnnotationComposer
    extends Composer<_$CaisseDb, $CaisseOperationsTable> {
  $$CaisseOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get serveurId =>
      $composableBuilder(column: $table.serveurId, builder: (column) => column);

  GeneratedColumn<String> get nomAffiche => $composableBuilder(
    column: $table.nomAffiche,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commandeId => $composableBuilder(
    column: $table.commandeId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get montant =>
      $composableBuilder(column: $table.montant, builder: (column) => column);

  GeneratedColumn<String> get motif =>
      $composableBuilder(column: $table.motif, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);
}

class $$CaisseOperationsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $CaisseOperationsTable,
          OperationCaisse,
          $$CaisseOperationsTableFilterComposer,
          $$CaisseOperationsTableOrderingComposer,
          $$CaisseOperationsTableAnnotationComposer,
          $$CaisseOperationsTableCreateCompanionBuilder,
          $$CaisseOperationsTableUpdateCompanionBuilder,
          (
            OperationCaisse,
            BaseReferences<_$CaisseDb, $CaisseOperationsTable, OperationCaisse>,
          ),
          OperationCaisse,
          PrefetchHooks Function()
        > {
  $$CaisseOperationsTableTableManager(
    _$CaisseDb db,
    $CaisseOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaisseOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaisseOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CaisseOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> serveurId = const Value.absent(),
                Value<String> nomAffiche = const Value.absent(),
                Value<String?> commandeId = const Value.absent(),
                Value<int?> montant = const Value.absent(),
                Value<String?> motif = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CaisseOperationsCompanion(
                id: id,
                sessionId: sessionId,
                type: type,
                serveurId: serveurId,
                nomAffiche: nomAffiche,
                commandeId: commandeId,
                montant: montant,
                motif: motif,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> sessionId = const Value.absent(),
                required String type,
                Value<String?> serveurId = const Value.absent(),
                required String nomAffiche,
                Value<String?> commandeId = const Value.absent(),
                Value<int?> montant = const Value.absent(),
                Value<String?> motif = const Value.absent(),
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => CaisseOperationsCompanion.insert(
                id: id,
                sessionId: sessionId,
                type: type,
                serveurId: serveurId,
                nomAffiche: nomAffiche,
                commandeId: commandeId,
                montant: montant,
                motif: motif,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CaisseOperationsTable, OperationCaisse>(table),
                  BaseReferences<
                    _$CaisseDb,
                    $CaisseOperationsTable,
                    OperationCaisse
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CaisseOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $CaisseOperationsTable,
      OperationCaisse,
      $$CaisseOperationsTableFilterComposer,
      $$CaisseOperationsTableOrderingComposer,
      $$CaisseOperationsTableAnnotationComposer,
      $$CaisseOperationsTableCreateCompanionBuilder,
      $$CaisseOperationsTableUpdateCompanionBuilder,
      (
        OperationCaisse,
        BaseReferences<_$CaisseDb, $CaisseOperationsTable, OperationCaisse>,
      ),
      OperationCaisse,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> id,
  required String entite,
  required String entiteId,
  required String op,
  required DateTime creeLe,
  Value<int> tentatives,
  Value<String?> derniereErreur,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> id,
  Value<String> entite,
  Value<String> entiteId,
  Value<String> op,
  Value<DateTime> creeLe,
  Value<int> tentatives,
  Value<String?> derniereErreur,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$CaisseDb, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entite => $composableBuilder(
    column: $table.entite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entiteId => $composableBuilder(
    column: $table.entiteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tentatives => $composableBuilder(
    column: $table.tentatives,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get derniereErreur => $composableBuilder(
    column: $table.derniereErreur,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$CaisseDb, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entite => $composableBuilder(
    column: $table.entite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entiteId => $composableBuilder(
    column: $table.entiteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tentatives => $composableBuilder(
    column: $table.tentatives,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get derniereErreur => $composableBuilder(
    column: $table.derniereErreur,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$CaisseDb, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entite =>
      $composableBuilder(column: $table.entite, builder: (column) => column);

  GeneratedColumn<String> get entiteId =>
      $composableBuilder(column: $table.entiteId, builder: (column) => column);

  GeneratedColumn<String> get op =>
      $composableBuilder(column: $table.op, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  GeneratedColumn<int> get tentatives => $composableBuilder(
    column: $table.tentatives,
    builder: (column) => column,
  );

  GeneratedColumn<String> get derniereErreur => $composableBuilder(
    column: $table.derniereErreur,
    builder: (column) => column,
  );
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $SyncOutboxTable,
          EnvoiEnAttente,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            EnvoiEnAttente,
            BaseReferences<_$CaisseDb, $SyncOutboxTable, EnvoiEnAttente>,
          ),
          EnvoiEnAttente,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableManager(_$CaisseDb db, $SyncOutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> entite = const Value.absent(),
                Value<String> entiteId = const Value.absent(),
                Value<String> op = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> tentatives = const Value.absent(),
                Value<String?> derniereErreur = const Value.absent(),
              }) => SyncOutboxCompanion(
                id: id,
                entite: entite,
                entiteId: entiteId,
                op: op,
                creeLe: creeLe,
                tentatives: tentatives,
                derniereErreur: derniereErreur,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String entite,
                required String entiteId,
                required String op,
                required DateTime creeLe,
                Value<int> tentatives = const Value.absent(),
                Value<String?> derniereErreur = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                id: id,
                entite: entite,
                entiteId: entiteId,
                op: op,
                creeLe: creeLe,
                tentatives: tentatives,
                derniereErreur: derniereErreur,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxTable, EnvoiEnAttente>(table),
                  BaseReferences<_$CaisseDb, $SyncOutboxTable, EnvoiEnAttente>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $SyncOutboxTable,
      EnvoiEnAttente,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        EnvoiEnAttente,
        BaseReferences<_$CaisseDb, $SyncOutboxTable, EnvoiEnAttente>,
      ),
      EnvoiEnAttente,
      PrefetchHooks Function()
    >;
typedef $$StationsTableCreateCompanionBuilder = StationsCompanion Function({
  required String id,
  required String nom,
  Value<String> genre,
  Value<String> categories,
  Value<String> imprimante,
  Value<bool> actif,
  Value<int> ordre,
  Value<int> rowid,
});
typedef $$StationsTableUpdateCompanionBuilder = StationsCompanion Function({
  Value<String> id,
  Value<String> nom,
  Value<String> genre,
  Value<String> categories,
  Value<String> imprimante,
  Value<bool> actif,
  Value<int> ordre,
  Value<int> rowid,
});

class $$StationsTableFilterComposer
    extends Composer<_$CaisseDb, $StationsTable> {
  $$StationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imprimante => $composableBuilder(
    column: $table.imprimante,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StationsTableOrderingComposer
    extends Composer<_$CaisseDb, $StationsTable> {
  $$StationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imprimante => $composableBuilder(
    column: $table.imprimante,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordre => $composableBuilder(
    column: $table.ordre,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StationsTableAnnotationComposer
    extends Composer<_$CaisseDb, $StationsTable> {
  $$StationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imprimante => $composableBuilder(
    column: $table.imprimante,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);

  GeneratedColumn<int> get ordre =>
      $composableBuilder(column: $table.ordre, builder: (column) => column);
}

class $$StationsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $StationsTable,
          StationLocale,
          $$StationsTableFilterComposer,
          $$StationsTableOrderingComposer,
          $$StationsTableAnnotationComposer,
          $$StationsTableCreateCompanionBuilder,
          $$StationsTableUpdateCompanionBuilder,
          (
            StationLocale,
            BaseReferences<_$CaisseDb, $StationsTable, StationLocale>,
          ),
          StationLocale,
          PrefetchHooks Function()
        > {
  $$StationsTableTableManager(_$CaisseDb db, $StationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<String> genre = const Value.absent(),
                Value<String> categories = const Value.absent(),
                Value<String> imprimante = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StationsCompanion(
                id: id,
                nom: nom,
                genre: genre,
                categories: categories,
                imprimante: imprimante,
                actif: actif,
                ordre: ordre,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<String> genre = const Value.absent(),
                Value<String> categories = const Value.absent(),
                Value<String> imprimante = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> ordre = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StationsCompanion.insert(
                id: id,
                nom: nom,
                genre: genre,
                categories: categories,
                imprimante: imprimante,
                actif: actif,
                ordre: ordre,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StationsTable, StationLocale>(table),
                  BaseReferences<_$CaisseDb, $StationsTable, StationLocale>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StationsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $StationsTable,
      StationLocale,
      $$StationsTableFilterComposer,
      $$StationsTableOrderingComposer,
      $$StationsTableAnnotationComposer,
      $$StationsTableCreateCompanionBuilder,
      $$StationsTableUpdateCompanionBuilder,
      (
        StationLocale,
        BaseReferences<_$CaisseDb, $StationsTable, StationLocale>,
      ),
      StationLocale,
      PrefetchHooks Function()
    >;
typedef $$PrintJobsTableCreateCompanionBuilder = PrintJobsCompanion Function({
  required String id,
  required String genre,
  required String cible,
  required String titre,
  required Uint8List contenu,
  Value<String> apercu,
  Value<String> etat,
  Value<int> tentatives,
  Value<String?> derniereErreur,
  required DateTime creeLe,
  Value<DateTime?> prochaineTentative,
  Value<DateTime?> imprimeLe,
  Value<int> rowid,
});
typedef $$PrintJobsTableUpdateCompanionBuilder = PrintJobsCompanion Function({
  Value<String> id,
  Value<String> genre,
  Value<String> cible,
  Value<String> titre,
  Value<Uint8List> contenu,
  Value<String> apercu,
  Value<String> etat,
  Value<int> tentatives,
  Value<String?> derniereErreur,
  Value<DateTime> creeLe,
  Value<DateTime?> prochaineTentative,
  Value<DateTime?> imprimeLe,
  Value<int> rowid,
});

class $$PrintJobsTableFilterComposer
    extends Composer<_$CaisseDb, $PrintJobsTable> {
  $$PrintJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cible => $composableBuilder(
    column: $table.cible,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titre => $composableBuilder(
    column: $table.titre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get contenu => $composableBuilder(
    column: $table.contenu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apercu => $composableBuilder(
    column: $table.apercu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etat => $composableBuilder(
    column: $table.etat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tentatives => $composableBuilder(
    column: $table.tentatives,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get derniereErreur => $composableBuilder(
    column: $table.derniereErreur,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get prochaineTentative => $composableBuilder(
    column: $table.prochaineTentative,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get imprimeLe => $composableBuilder(
    column: $table.imprimeLe,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrintJobsTableOrderingComposer
    extends Composer<_$CaisseDb, $PrintJobsTable> {
  $$PrintJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cible => $composableBuilder(
    column: $table.cible,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titre => $composableBuilder(
    column: $table.titre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get contenu => $composableBuilder(
    column: $table.contenu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apercu => $composableBuilder(
    column: $table.apercu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etat => $composableBuilder(
    column: $table.etat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tentatives => $composableBuilder(
    column: $table.tentatives,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get derniereErreur => $composableBuilder(
    column: $table.derniereErreur,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get prochaineTentative => $composableBuilder(
    column: $table.prochaineTentative,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get imprimeLe => $composableBuilder(
    column: $table.imprimeLe,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrintJobsTableAnnotationComposer
    extends Composer<_$CaisseDb, $PrintJobsTable> {
  $$PrintJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<String> get cible =>
      $composableBuilder(column: $table.cible, builder: (column) => column);

  GeneratedColumn<String> get titre =>
      $composableBuilder(column: $table.titre, builder: (column) => column);

  GeneratedColumn<Uint8List> get contenu =>
      $composableBuilder(column: $table.contenu, builder: (column) => column);

  GeneratedColumn<String> get apercu =>
      $composableBuilder(column: $table.apercu, builder: (column) => column);

  GeneratedColumn<String> get etat =>
      $composableBuilder(column: $table.etat, builder: (column) => column);

  GeneratedColumn<int> get tentatives => $composableBuilder(
    column: $table.tentatives,
    builder: (column) => column,
  );

  GeneratedColumn<String> get derniereErreur => $composableBuilder(
    column: $table.derniereErreur,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  GeneratedColumn<DateTime> get prochaineTentative => $composableBuilder(
    column: $table.prochaineTentative,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get imprimeLe =>
      $composableBuilder(column: $table.imprimeLe, builder: (column) => column);
}

class $$PrintJobsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $PrintJobsTable,
          TravailImpression,
          $$PrintJobsTableFilterComposer,
          $$PrintJobsTableOrderingComposer,
          $$PrintJobsTableAnnotationComposer,
          $$PrintJobsTableCreateCompanionBuilder,
          $$PrintJobsTableUpdateCompanionBuilder,
          (
            TravailImpression,
            BaseReferences<_$CaisseDb, $PrintJobsTable, TravailImpression>,
          ),
          TravailImpression,
          PrefetchHooks Function()
        > {
  $$PrintJobsTableTableManager(_$CaisseDb db, $PrintJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrintJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrintJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrintJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> genre = const Value.absent(),
                Value<String> cible = const Value.absent(),
                Value<String> titre = const Value.absent(),
                Value<Uint8List> contenu = const Value.absent(),
                Value<String> apercu = const Value.absent(),
                Value<String> etat = const Value.absent(),
                Value<int> tentatives = const Value.absent(),
                Value<String?> derniereErreur = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<DateTime?> prochaineTentative = const Value.absent(),
                Value<DateTime?> imprimeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrintJobsCompanion(
                id: id,
                genre: genre,
                cible: cible,
                titre: titre,
                contenu: contenu,
                apercu: apercu,
                etat: etat,
                tentatives: tentatives,
                derniereErreur: derniereErreur,
                creeLe: creeLe,
                prochaineTentative: prochaineTentative,
                imprimeLe: imprimeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String genre,
                required String cible,
                required String titre,
                required Uint8List contenu,
                Value<String> apercu = const Value.absent(),
                Value<String> etat = const Value.absent(),
                Value<int> tentatives = const Value.absent(),
                Value<String?> derniereErreur = const Value.absent(),
                required DateTime creeLe,
                Value<DateTime?> prochaineTentative = const Value.absent(),
                Value<DateTime?> imprimeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrintJobsCompanion.insert(
                id: id,
                genre: genre,
                cible: cible,
                titre: titre,
                contenu: contenu,
                apercu: apercu,
                etat: etat,
                tentatives: tentatives,
                derniereErreur: derniereErreur,
                creeLe: creeLe,
                prochaineTentative: prochaineTentative,
                imprimeLe: imprimeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrintJobsTable, TravailImpression>(table),
                  BaseReferences<
                    _$CaisseDb,
                    $PrintJobsTable,
                    TravailImpression
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrintJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $PrintJobsTable,
      TravailImpression,
      $$PrintJobsTableFilterComposer,
      $$PrintJobsTableOrderingComposer,
      $$PrintJobsTableAnnotationComposer,
      $$PrintJobsTableCreateCompanionBuilder,
      $$PrintJobsTableUpdateCompanionBuilder,
      (
        TravailImpression,
        BaseReferences<_$CaisseDb, $PrintJobsTable, TravailImpression>,
      ),
      TravailImpression,
      PrefetchHooks Function()
    >;
typedef $$ReglagesTableCreateCompanionBuilder = ReglagesCompanion Function({
  required String cle,
  required String valeur,
  Value<int> rowid,
});
typedef $$ReglagesTableUpdateCompanionBuilder = ReglagesCompanion Function({
  Value<String> cle,
  Value<String> valeur,
  Value<int> rowid,
});

class $$ReglagesTableFilterComposer
    extends Composer<_$CaisseDb, $ReglagesTable> {
  $$ReglagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cle => $composableBuilder(
    column: $table.cle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get valeur => $composableBuilder(
    column: $table.valeur,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReglagesTableOrderingComposer
    extends Composer<_$CaisseDb, $ReglagesTable> {
  $$ReglagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cle => $composableBuilder(
    column: $table.cle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get valeur => $composableBuilder(
    column: $table.valeur,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReglagesTableAnnotationComposer
    extends Composer<_$CaisseDb, $ReglagesTable> {
  $$ReglagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cle =>
      $composableBuilder(column: $table.cle, builder: (column) => column);

  GeneratedColumn<String> get valeur =>
      $composableBuilder(column: $table.valeur, builder: (column) => column);
}

class $$ReglagesTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $ReglagesTable,
          ReglageLocal,
          $$ReglagesTableFilterComposer,
          $$ReglagesTableOrderingComposer,
          $$ReglagesTableAnnotationComposer,
          $$ReglagesTableCreateCompanionBuilder,
          $$ReglagesTableUpdateCompanionBuilder,
          (
            ReglageLocal,
            BaseReferences<_$CaisseDb, $ReglagesTable, ReglageLocal>,
          ),
          ReglageLocal,
          PrefetchHooks Function()
        > {
  $$ReglagesTableTableManager(_$CaisseDb db, $ReglagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReglagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReglagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReglagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> cle = const Value.absent(),
            Value<String> valeur = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ReglagesCompanion(cle: cle, valeur: valeur, rowid: rowid),
          createCompanionCallback:
              ({
                required String cle,
                required String valeur,
                Value<int> rowid = const Value.absent(),
              }) => ReglagesCompanion.insert(
                cle: cle,
                valeur: valeur,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReglagesTable, ReglageLocal>(table),
                  BaseReferences<_$CaisseDb, $ReglagesTable, ReglageLocal>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReglagesTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $ReglagesTable,
      ReglageLocal,
      $$ReglagesTableFilterComposer,
      $$ReglagesTableOrderingComposer,
      $$ReglagesTableAnnotationComposer,
      $$ReglagesTableCreateCompanionBuilder,
      $$ReglagesTableUpdateCompanionBuilder,
      (ReglageLocal, BaseReferences<_$CaisseDb, $ReglagesTable, ReglageLocal>),
      ReglageLocal,
      PrefetchHooks Function()
    >;
typedef $$RemboursementsTableCreateCompanionBuilder =
    RemboursementsCompanion Function({
      required String id,
      required String commandeId,
      required int montant,
      required String moyen,
      required String motif,
      Value<String?> acteurId,
      required String nomActeur,
      Value<String?> sessionId,
      required DateTime creeLe,
      Value<int> rowid,
    });
typedef $$RemboursementsTableUpdateCompanionBuilder =
    RemboursementsCompanion Function({
      Value<String> id,
      Value<String> commandeId,
      Value<int> montant,
      Value<String> moyen,
      Value<String> motif,
      Value<String?> acteurId,
      Value<String> nomActeur,
      Value<String?> sessionId,
      Value<DateTime> creeLe,
      Value<int> rowid,
    });

final class $$RemboursementsTableReferences
    extends
        BaseReferences<_$CaisseDb, $RemboursementsTable, RemboursementLocal> {
  $$RemboursementsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $OrdersTable _commandeIdTable(_$CaisseDb db) =>
      db.orders.createAlias('remboursements__commande_id__orders__id');

  $$OrdersTableProcessedTableManager get commandeId {
    final $_column = $_itemColumn<String>('commande_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_commandeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RemboursementsTableFilterComposer
    extends Composer<_$CaisseDb, $RemboursementsTable> {
  $$RemboursementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moyen => $composableBuilder(
    column: $table.moyen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motif => $composableBuilder(
    column: $table.motif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acteurId => $composableBuilder(
    column: $table.acteurId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomActeur => $composableBuilder(
    column: $table.nomActeur,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get commandeId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemboursementsTableOrderingComposer
    extends Composer<_$CaisseDb, $RemboursementsTable> {
  $$RemboursementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get montant => $composableBuilder(
    column: $table.montant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moyen => $composableBuilder(
    column: $table.moyen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motif => $composableBuilder(
    column: $table.motif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acteurId => $composableBuilder(
    column: $table.acteurId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomActeur => $composableBuilder(
    column: $table.nomActeur,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get commandeId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemboursementsTableAnnotationComposer
    extends Composer<_$CaisseDb, $RemboursementsTable> {
  $$RemboursementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get montant =>
      $composableBuilder(column: $table.montant, builder: (column) => column);

  GeneratedColumn<String> get moyen =>
      $composableBuilder(column: $table.moyen, builder: (column) => column);

  GeneratedColumn<String> get motif =>
      $composableBuilder(column: $table.motif, builder: (column) => column);

  GeneratedColumn<String> get acteurId =>
      $composableBuilder(column: $table.acteurId, builder: (column) => column);

  GeneratedColumn<String> get nomActeur =>
      $composableBuilder(column: $table.nomActeur, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  $$OrdersTableAnnotationComposer get commandeId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.commandeId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemboursementsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $RemboursementsTable,
          RemboursementLocal,
          $$RemboursementsTableFilterComposer,
          $$RemboursementsTableOrderingComposer,
          $$RemboursementsTableAnnotationComposer,
          $$RemboursementsTableCreateCompanionBuilder,
          $$RemboursementsTableUpdateCompanionBuilder,
          (RemboursementLocal, $$RemboursementsTableReferences),
          RemboursementLocal,
          PrefetchHooks Function({bool commandeId})
        > {
  $$RemboursementsTableTableManager(_$CaisseDb db, $RemboursementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemboursementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemboursementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemboursementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> commandeId = const Value.absent(),
                Value<int> montant = const Value.absent(),
                Value<String> moyen = const Value.absent(),
                Value<String> motif = const Value.absent(),
                Value<String?> acteurId = const Value.absent(),
                Value<String> nomActeur = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RemboursementsCompanion(
                id: id,
                commandeId: commandeId,
                montant: montant,
                moyen: moyen,
                motif: motif,
                acteurId: acteurId,
                nomActeur: nomActeur,
                sessionId: sessionId,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String commandeId,
                required int montant,
                required String moyen,
                required String motif,
                Value<String?> acteurId = const Value.absent(),
                required String nomActeur,
                Value<String?> sessionId = const Value.absent(),
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => RemboursementsCompanion.insert(
                id: id,
                commandeId: commandeId,
                montant: montant,
                moyen: moyen,
                motif: motif,
                acteurId: acteurId,
                nomActeur: nomActeur,
                sessionId: sessionId,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RemboursementsTable, RemboursementLocal>(table),
                  $$RemboursementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({commandeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (commandeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.commandeId,
                        referencedTable: $$RemboursementsTableReferences
                            ._commandeIdTable(db),
                        referencedColumn: $$RemboursementsTableReferences
                            ._commandeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RemboursementsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $RemboursementsTable,
      RemboursementLocal,
      $$RemboursementsTableFilterComposer,
      $$RemboursementsTableOrderingComposer,
      $$RemboursementsTableAnnotationComposer,
      $$RemboursementsTableCreateCompanionBuilder,
      $$RemboursementsTableUpdateCompanionBuilder,
      (RemboursementLocal, $$RemboursementsTableReferences),
      RemboursementLocal,
      PrefetchHooks Function({bool commandeId})
    >;
typedef $$IngredientsTableCreateCompanionBuilder =
    IngredientsCompanion Function({
      required String id,
      required String nom,
      Value<String> unite,
      Value<int> stock,
      Value<int> seuil,
      Value<int> coutMoyen,
      Value<String?> fournisseurId,
      Value<bool> actif,
      Value<int> rowid,
    });
typedef $$IngredientsTableUpdateCompanionBuilder =
    IngredientsCompanion Function({
      Value<String> id,
      Value<String> nom,
      Value<String> unite,
      Value<int> stock,
      Value<int> seuil,
      Value<int> coutMoyen,
      Value<String?> fournisseurId,
      Value<bool> actif,
      Value<int> rowid,
    });

final class $$IngredientsTableReferences
    extends BaseReferences<_$CaisseDb, $IngredientsTable, Ingredient> {
  $$IngredientsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RecettesTable, List<LigneRecette>>
  _recettesRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.recettes,
    aliasName: 'ingredients__id__recettes__ingredient_id',
  );

  $$RecettesTableProcessedTableManager get recettesRefs {
    final manager = $$RecettesTableTableManager(
      $_db,
      $_db.recettes,
    ).filter((f) => f.ingredientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_recettesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MouvementsStockTable, List<MouvementStock>>
  _mouvementsStockRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.mouvementsStock,
    aliasName: 'ingredients__id__mouvements_stock__ingredient_id',
  );

  $$MouvementsStockTableProcessedTableManager get mouvementsStockRefs {
    final manager = $$MouvementsStockTableTableManager(
      $_db,
      $_db.mouvementsStock,
    ).filter((f) => f.ingredientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _mouvementsStockRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AchatLignesTable, List<LigneAchat>>
  _achatLignesRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.achatLignes,
    aliasName: 'ingredients__id__achat_lignes__ingredient_id',
  );

  $$AchatLignesTableProcessedTableManager get achatLignesRefs {
    final manager = $$AchatLignesTableTableManager(
      $_db,
      $_db.achatLignes,
    ).filter((f) => f.ingredientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_achatLignesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$IngredientsTableFilterComposer
    extends Composer<_$CaisseDb, $IngredientsTable> {
  $$IngredientsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unite => $composableBuilder(
    column: $table.unite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stock => $composableBuilder(
    column: $table.stock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seuil => $composableBuilder(
    column: $table.seuil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get coutMoyen => $composableBuilder(
    column: $table.coutMoyen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fournisseurId => $composableBuilder(
    column: $table.fournisseurId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> recettesRefs(
    Expression<bool> Function($$RecettesTableFilterComposer f) f,
  ) {
    final $$RecettesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recettes,
      getReferencedColumn: (t) => t.ingredientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecettesTableFilterComposer(
            $db: $db,
            $table: $db.recettes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> mouvementsStockRefs(
    Expression<bool> Function($$MouvementsStockTableFilterComposer f) f,
  ) {
    final $$MouvementsStockTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mouvementsStock,
      getReferencedColumn: (t) => t.ingredientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MouvementsStockTableFilterComposer(
            $db: $db,
            $table: $db.mouvementsStock,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> achatLignesRefs(
    Expression<bool> Function($$AchatLignesTableFilterComposer f) f,
  ) {
    final $$AchatLignesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.achatLignes,
      getReferencedColumn: (t) => t.ingredientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatLignesTableFilterComposer(
            $db: $db,
            $table: $db.achatLignes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$IngredientsTableOrderingComposer
    extends Composer<_$CaisseDb, $IngredientsTable> {
  $$IngredientsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unite => $composableBuilder(
    column: $table.unite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stock => $composableBuilder(
    column: $table.stock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seuil => $composableBuilder(
    column: $table.seuil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coutMoyen => $composableBuilder(
    column: $table.coutMoyen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fournisseurId => $composableBuilder(
    column: $table.fournisseurId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IngredientsTableAnnotationComposer
    extends Composer<_$CaisseDb, $IngredientsTable> {
  $$IngredientsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<String> get unite =>
      $composableBuilder(column: $table.unite, builder: (column) => column);

  GeneratedColumn<int> get stock =>
      $composableBuilder(column: $table.stock, builder: (column) => column);

  GeneratedColumn<int> get seuil =>
      $composableBuilder(column: $table.seuil, builder: (column) => column);

  GeneratedColumn<int> get coutMoyen =>
      $composableBuilder(column: $table.coutMoyen, builder: (column) => column);

  GeneratedColumn<String> get fournisseurId => $composableBuilder(
    column: $table.fournisseurId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);

  Expression<T> recettesRefs<T extends Object>(
    Expression<T> Function($$RecettesTableAnnotationComposer a) f,
  ) {
    final $$RecettesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recettes,
      getReferencedColumn: (t) => t.ingredientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecettesTableAnnotationComposer(
            $db: $db,
            $table: $db.recettes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> mouvementsStockRefs<T extends Object>(
    Expression<T> Function($$MouvementsStockTableAnnotationComposer a) f,
  ) {
    final $$MouvementsStockTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.mouvementsStock,
      getReferencedColumn: (t) => t.ingredientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MouvementsStockTableAnnotationComposer(
            $db: $db,
            $table: $db.mouvementsStock,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> achatLignesRefs<T extends Object>(
    Expression<T> Function($$AchatLignesTableAnnotationComposer a) f,
  ) {
    final $$AchatLignesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.achatLignes,
      getReferencedColumn: (t) => t.ingredientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatLignesTableAnnotationComposer(
            $db: $db,
            $table: $db.achatLignes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$IngredientsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $IngredientsTable,
          Ingredient,
          $$IngredientsTableFilterComposer,
          $$IngredientsTableOrderingComposer,
          $$IngredientsTableAnnotationComposer,
          $$IngredientsTableCreateCompanionBuilder,
          $$IngredientsTableUpdateCompanionBuilder,
          (Ingredient, $$IngredientsTableReferences),
          Ingredient,
          PrefetchHooks Function({
            bool recettesRefs,
            bool mouvementsStockRefs,
            bool achatLignesRefs,
          })
        > {
  $$IngredientsTableTableManager(_$CaisseDb db, $IngredientsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IngredientsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IngredientsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IngredientsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<String> unite = const Value.absent(),
                Value<int> stock = const Value.absent(),
                Value<int> seuil = const Value.absent(),
                Value<int> coutMoyen = const Value.absent(),
                Value<String?> fournisseurId = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IngredientsCompanion(
                id: id,
                nom: nom,
                unite: unite,
                stock: stock,
                seuil: seuil,
                coutMoyen: coutMoyen,
                fournisseurId: fournisseurId,
                actif: actif,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<String> unite = const Value.absent(),
                Value<int> stock = const Value.absent(),
                Value<int> seuil = const Value.absent(),
                Value<int> coutMoyen = const Value.absent(),
                Value<String?> fournisseurId = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IngredientsCompanion.insert(
                id: id,
                nom: nom,
                unite: unite,
                stock: stock,
                seuil: seuil,
                coutMoyen: coutMoyen,
                fournisseurId: fournisseurId,
                actif: actif,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IngredientsTable, Ingredient>(table),
                  $$IngredientsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                recettesRefs = false,
                mouvementsStockRefs = false,
                achatLignesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (recettesRefs) db.recettes,
                    if (mouvementsStockRefs) db.mouvementsStock,
                    if (achatLignesRefs) db.achatLignes,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (recettesRefs)
                        await $_getPrefetchedDataByColumns<
                          Ingredient,
                          $IngredientsTable,
                          LigneRecette,
                          $RecettesTable
                        >(
                          currentTable: table,
                          referencedTable: $$IngredientsTableReferences
                              ._recettesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$IngredientsTableReferences(
                                db,
                                table,
                                p0,
                              ).recettesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'ingredient_id',
                          typedResults: items,
                        ),
                      if (mouvementsStockRefs)
                        await $_getPrefetchedDataByColumns<
                          Ingredient,
                          $IngredientsTable,
                          MouvementStock,
                          $MouvementsStockTable
                        >(
                          currentTable: table,
                          referencedTable: $$IngredientsTableReferences
                              ._mouvementsStockRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$IngredientsTableReferences(
                                db,
                                table,
                                p0,
                              ).mouvementsStockRefs,
                          currentColumn: 'id',
                          referencedColumn: 'ingredient_id',
                          typedResults: items,
                        ),
                      if (achatLignesRefs)
                        await $_getPrefetchedDataByColumns<
                          Ingredient,
                          $IngredientsTable,
                          LigneAchat,
                          $AchatLignesTable
                        >(
                          currentTable: table,
                          referencedTable: $$IngredientsTableReferences
                              ._achatLignesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$IngredientsTableReferences(
                                db,
                                table,
                                p0,
                              ).achatLignesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'ingredient_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$IngredientsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $IngredientsTable,
      Ingredient,
      $$IngredientsTableFilterComposer,
      $$IngredientsTableOrderingComposer,
      $$IngredientsTableAnnotationComposer,
      $$IngredientsTableCreateCompanionBuilder,
      $$IngredientsTableUpdateCompanionBuilder,
      (Ingredient, $$IngredientsTableReferences),
      Ingredient,
      PrefetchHooks Function({
        bool recettesRefs,
        bool mouvementsStockRefs,
        bool achatLignesRefs,
      })
    >;
typedef $$RecettesTableCreateCompanionBuilder = RecettesCompanion Function({
  required String id,
  required String produitId,
  required String ingredientId,
  required int quantite,
  Value<int> rowid,
});
typedef $$RecettesTableUpdateCompanionBuilder = RecettesCompanion Function({
  Value<String> id,
  Value<String> produitId,
  Value<String> ingredientId,
  Value<int> quantite,
  Value<int> rowid,
});

final class $$RecettesTableReferences
    extends BaseReferences<_$CaisseDb, $RecettesTable, LigneRecette> {
  $$RecettesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductsTable _produitIdTable(_$CaisseDb db) =>
      db.products.createAlias('recettes__produit_id__products__id');

  $$ProductsTableProcessedTableManager get produitId {
    final $_column = $_itemColumn<String>('produit_id')!;

    final manager = $$ProductsTableTableManager(
      $_db,
      $_db.products,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_produitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $IngredientsTable _ingredientIdTable(_$CaisseDb db) =>
      db.ingredients.createAlias('recettes__ingredient_id__ingredients__id');

  $$IngredientsTableProcessedTableManager get ingredientId {
    final $_column = $_itemColumn<String>('ingredient_id')!;

    final manager = $$IngredientsTableTableManager(
      $_db,
      $_db.ingredients,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ingredientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RecettesTableFilterComposer
    extends Composer<_$CaisseDb, $RecettesTable> {
  $$RecettesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnFilters(column),
  );

  $$ProductsTableFilterComposer get produitId {
    final $$ProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.produitId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableFilterComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$IngredientsTableFilterComposer get ingredientId {
    final $$IngredientsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableFilterComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecettesTableOrderingComposer
    extends Composer<_$CaisseDb, $RecettesTable> {
  $$RecettesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProductsTableOrderingComposer get produitId {
    final $$ProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.produitId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableOrderingComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$IngredientsTableOrderingComposer get ingredientId {
    final $$IngredientsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableOrderingComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecettesTableAnnotationComposer
    extends Composer<_$CaisseDb, $RecettesTable> {
  $$RecettesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get quantite =>
      $composableBuilder(column: $table.quantite, builder: (column) => column);

  $$ProductsTableAnnotationComposer get produitId {
    final $$ProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.produitId,
      referencedTable: $db.products,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.products,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$IngredientsTableAnnotationComposer get ingredientId {
    final $$IngredientsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableAnnotationComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecettesTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $RecettesTable,
          LigneRecette,
          $$RecettesTableFilterComposer,
          $$RecettesTableOrderingComposer,
          $$RecettesTableAnnotationComposer,
          $$RecettesTableCreateCompanionBuilder,
          $$RecettesTableUpdateCompanionBuilder,
          (LigneRecette, $$RecettesTableReferences),
          LigneRecette,
          PrefetchHooks Function({bool produitId, bool ingredientId})
        > {
  $$RecettesTableTableManager(_$CaisseDb db, $RecettesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecettesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecettesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecettesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> produitId = const Value.absent(),
                Value<String> ingredientId = const Value.absent(),
                Value<int> quantite = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecettesCompanion(
                id: id,
                produitId: produitId,
                ingredientId: ingredientId,
                quantite: quantite,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String produitId,
                required String ingredientId,
                required int quantite,
                Value<int> rowid = const Value.absent(),
              }) => RecettesCompanion.insert(
                id: id,
                produitId: produitId,
                ingredientId: ingredientId,
                quantite: quantite,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecettesTable, LigneRecette>(table),
                  $$RecettesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({produitId = false, ingredientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (produitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.produitId,
                        referencedTable: $$RecettesTableReferences
                            ._produitIdTable(db),
                        referencedColumn: $$RecettesTableReferences
                            ._produitIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (ingredientId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ingredientId,
                        referencedTable: $$RecettesTableReferences
                            ._ingredientIdTable(db),
                        referencedColumn: $$RecettesTableReferences
                            ._ingredientIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RecettesTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $RecettesTable,
      LigneRecette,
      $$RecettesTableFilterComposer,
      $$RecettesTableOrderingComposer,
      $$RecettesTableAnnotationComposer,
      $$RecettesTableCreateCompanionBuilder,
      $$RecettesTableUpdateCompanionBuilder,
      (LigneRecette, $$RecettesTableReferences),
      LigneRecette,
      PrefetchHooks Function({bool produitId, bool ingredientId})
    >;
typedef $$MouvementsStockTableCreateCompanionBuilder =
    MouvementsStockCompanion Function({
      required String id,
      required String ingredientId,
      required String type,
      required int quantite,
      Value<int?> coutUnitaire,
      Value<String?> reference,
      Value<String?> note,
      Value<String> acteurNom,
      required DateTime creeLe,
      Value<int> rowid,
    });
typedef $$MouvementsStockTableUpdateCompanionBuilder =
    MouvementsStockCompanion Function({
      Value<String> id,
      Value<String> ingredientId,
      Value<String> type,
      Value<int> quantite,
      Value<int?> coutUnitaire,
      Value<String?> reference,
      Value<String?> note,
      Value<String> acteurNom,
      Value<DateTime> creeLe,
      Value<int> rowid,
    });

final class $$MouvementsStockTableReferences
    extends BaseReferences<_$CaisseDb, $MouvementsStockTable, MouvementStock> {
  $$MouvementsStockTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $IngredientsTable _ingredientIdTable(_$CaisseDb db) => db.ingredients
      .createAlias('mouvements_stock__ingredient_id__ingredients__id');

  $$IngredientsTableProcessedTableManager get ingredientId {
    final $_column = $_itemColumn<String>('ingredient_id')!;

    final manager = $$IngredientsTableTableManager(
      $_db,
      $_db.ingredients,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ingredientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MouvementsStockTableFilterComposer
    extends Composer<_$CaisseDb, $MouvementsStockTable> {
  $$MouvementsStockTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get coutUnitaire => $composableBuilder(
    column: $table.coutUnitaire,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acteurNom => $composableBuilder(
    column: $table.acteurNom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  $$IngredientsTableFilterComposer get ingredientId {
    final $$IngredientsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableFilterComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MouvementsStockTableOrderingComposer
    extends Composer<_$CaisseDb, $MouvementsStockTable> {
  $$MouvementsStockTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coutUnitaire => $composableBuilder(
    column: $table.coutUnitaire,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acteurNom => $composableBuilder(
    column: $table.acteurNom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  $$IngredientsTableOrderingComposer get ingredientId {
    final $$IngredientsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableOrderingComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MouvementsStockTableAnnotationComposer
    extends Composer<_$CaisseDb, $MouvementsStockTable> {
  $$MouvementsStockTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get quantite =>
      $composableBuilder(column: $table.quantite, builder: (column) => column);

  GeneratedColumn<int> get coutUnitaire => $composableBuilder(
    column: $table.coutUnitaire,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get acteurNom =>
      $composableBuilder(column: $table.acteurNom, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  $$IngredientsTableAnnotationComposer get ingredientId {
    final $$IngredientsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableAnnotationComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MouvementsStockTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $MouvementsStockTable,
          MouvementStock,
          $$MouvementsStockTableFilterComposer,
          $$MouvementsStockTableOrderingComposer,
          $$MouvementsStockTableAnnotationComposer,
          $$MouvementsStockTableCreateCompanionBuilder,
          $$MouvementsStockTableUpdateCompanionBuilder,
          (MouvementStock, $$MouvementsStockTableReferences),
          MouvementStock,
          PrefetchHooks Function({bool ingredientId})
        > {
  $$MouvementsStockTableTableManager(_$CaisseDb db, $MouvementsStockTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MouvementsStockTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MouvementsStockTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MouvementsStockTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ingredientId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> quantite = const Value.absent(),
                Value<int?> coutUnitaire = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> acteurNom = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MouvementsStockCompanion(
                id: id,
                ingredientId: ingredientId,
                type: type,
                quantite: quantite,
                coutUnitaire: coutUnitaire,
                reference: reference,
                note: note,
                acteurNom: acteurNom,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ingredientId,
                required String type,
                required int quantite,
                Value<int?> coutUnitaire = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> acteurNom = const Value.absent(),
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => MouvementsStockCompanion.insert(
                id: id,
                ingredientId: ingredientId,
                type: type,
                quantite: quantite,
                coutUnitaire: coutUnitaire,
                reference: reference,
                note: note,
                acteurNom: acteurNom,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MouvementsStockTable, MouvementStock>(table),
                  $$MouvementsStockTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ingredientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ingredientId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ingredientId,
                        referencedTable: $$MouvementsStockTableReferences
                            ._ingredientIdTable(db),
                        referencedColumn: $$MouvementsStockTableReferences
                            ._ingredientIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MouvementsStockTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $MouvementsStockTable,
      MouvementStock,
      $$MouvementsStockTableFilterComposer,
      $$MouvementsStockTableOrderingComposer,
      $$MouvementsStockTableAnnotationComposer,
      $$MouvementsStockTableCreateCompanionBuilder,
      $$MouvementsStockTableUpdateCompanionBuilder,
      (MouvementStock, $$MouvementsStockTableReferences),
      MouvementStock,
      PrefetchHooks Function({bool ingredientId})
    >;
typedef $$FournisseursTableCreateCompanionBuilder =
    FournisseursCompanion Function({
      required String id,
      required String nom,
      Value<String?> telephone,
      Value<bool> actif,
      Value<int> rowid,
    });
typedef $$FournisseursTableUpdateCompanionBuilder =
    FournisseursCompanion Function({
      Value<String> id,
      Value<String> nom,
      Value<String?> telephone,
      Value<bool> actif,
      Value<int> rowid,
    });

class $$FournisseursTableFilterComposer
    extends Composer<_$CaisseDb, $FournisseursTable> {
  $$FournisseursTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get telephone => $composableBuilder(
    column: $table.telephone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FournisseursTableOrderingComposer
    extends Composer<_$CaisseDb, $FournisseursTable> {
  $$FournisseursTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get telephone => $composableBuilder(
    column: $table.telephone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FournisseursTableAnnotationComposer
    extends Composer<_$CaisseDb, $FournisseursTable> {
  $$FournisseursTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<String> get telephone =>
      $composableBuilder(column: $table.telephone, builder: (column) => column);

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);
}

class $$FournisseursTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $FournisseursTable,
          Fournisseur,
          $$FournisseursTableFilterComposer,
          $$FournisseursTableOrderingComposer,
          $$FournisseursTableAnnotationComposer,
          $$FournisseursTableCreateCompanionBuilder,
          $$FournisseursTableUpdateCompanionBuilder,
          (
            Fournisseur,
            BaseReferences<_$CaisseDb, $FournisseursTable, Fournisseur>,
          ),
          Fournisseur,
          PrefetchHooks Function()
        > {
  $$FournisseursTableTableManager(_$CaisseDb db, $FournisseursTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FournisseursTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FournisseursTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FournisseursTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<String?> telephone = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FournisseursCompanion(
                id: id,
                nom: nom,
                telephone: telephone,
                actif: actif,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                Value<String?> telephone = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FournisseursCompanion.insert(
                id: id,
                nom: nom,
                telephone: telephone,
                actif: actif,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FournisseursTable, Fournisseur>(table),
                  BaseReferences<_$CaisseDb, $FournisseursTable, Fournisseur>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FournisseursTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $FournisseursTable,
      Fournisseur,
      $$FournisseursTableFilterComposer,
      $$FournisseursTableOrderingComposer,
      $$FournisseursTableAnnotationComposer,
      $$FournisseursTableCreateCompanionBuilder,
      $$FournisseursTableUpdateCompanionBuilder,
      (
        Fournisseur,
        BaseReferences<_$CaisseDb, $FournisseursTable, Fournisseur>,
      ),
      Fournisseur,
      PrefetchHooks Function()
    >;
typedef $$AchatsTableCreateCompanionBuilder = AchatsCompanion Function({
  required String id,
  Value<String?> fournisseurId,
  Value<String?> reference,
  Value<int> total,
  Value<String> acteurNom,
  required DateTime creeLe,
  Value<int> rowid,
});
typedef $$AchatsTableUpdateCompanionBuilder = AchatsCompanion Function({
  Value<String> id,
  Value<String?> fournisseurId,
  Value<String?> reference,
  Value<int> total,
  Value<String> acteurNom,
  Value<DateTime> creeLe,
  Value<int> rowid,
});

final class $$AchatsTableReferences
    extends BaseReferences<_$CaisseDb, $AchatsTable, Achat> {
  $$AchatsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AchatLignesTable, List<LigneAchat>>
  _achatLignesRefsTable(_$CaisseDb db) => MultiTypedResultKey.fromTable(
    db.achatLignes,
    aliasName: 'achats__id__achat_lignes__achat_id',
  );

  $$AchatLignesTableProcessedTableManager get achatLignesRefs {
    final manager = $$AchatLignesTableTableManager(
      $_db,
      $_db.achatLignes,
    ).filter((f) => f.achatId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_achatLignesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AchatsTableFilterComposer extends Composer<_$CaisseDb, $AchatsTable> {
  $$AchatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fournisseurId => $composableBuilder(
    column: $table.fournisseurId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acteurNom => $composableBuilder(
    column: $table.acteurNom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> achatLignesRefs(
    Expression<bool> Function($$AchatLignesTableFilterComposer f) f,
  ) {
    final $$AchatLignesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.achatLignes,
      getReferencedColumn: (t) => t.achatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatLignesTableFilterComposer(
            $db: $db,
            $table: $db.achatLignes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AchatsTableOrderingComposer extends Composer<_$CaisseDb, $AchatsTable> {
  $$AchatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fournisseurId => $composableBuilder(
    column: $table.fournisseurId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acteurNom => $composableBuilder(
    column: $table.acteurNom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AchatsTableAnnotationComposer
    extends Composer<_$CaisseDb, $AchatsTable> {
  $$AchatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fournisseurId => $composableBuilder(
    column: $table.fournisseurId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get acteurNom =>
      $composableBuilder(column: $table.acteurNom, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  Expression<T> achatLignesRefs<T extends Object>(
    Expression<T> Function($$AchatLignesTableAnnotationComposer a) f,
  ) {
    final $$AchatLignesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.achatLignes,
      getReferencedColumn: (t) => t.achatId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatLignesTableAnnotationComposer(
            $db: $db,
            $table: $db.achatLignes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AchatsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $AchatsTable,
          Achat,
          $$AchatsTableFilterComposer,
          $$AchatsTableOrderingComposer,
          $$AchatsTableAnnotationComposer,
          $$AchatsTableCreateCompanionBuilder,
          $$AchatsTableUpdateCompanionBuilder,
          (Achat, $$AchatsTableReferences),
          Achat,
          PrefetchHooks Function({bool achatLignesRefs})
        > {
  $$AchatsTableTableManager(_$CaisseDb db, $AchatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AchatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AchatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AchatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> fournisseurId = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<String> acteurNom = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AchatsCompanion(
                id: id,
                fournisseurId: fournisseurId,
                reference: reference,
                total: total,
                acteurNom: acteurNom,
                creeLe: creeLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> fournisseurId = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<String> acteurNom = const Value.absent(),
                required DateTime creeLe,
                Value<int> rowid = const Value.absent(),
              }) => AchatsCompanion.insert(
                id: id,
                fournisseurId: fournisseurId,
                reference: reference,
                total: total,
                acteurNom: acteurNom,
                creeLe: creeLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AchatsTable, Achat>(table),
                  $$AchatsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({achatLignesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (achatLignesRefs) db.achatLignes],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (achatLignesRefs)
                    await $_getPrefetchedDataByColumns<
                      Achat,
                      $AchatsTable,
                      LigneAchat,
                      $AchatLignesTable
                    >(
                      currentTable: table,
                      referencedTable: $$AchatsTableReferences
                          ._achatLignesRefsTable(db),
                      managerFromTypedResult: (p0) => $$AchatsTableReferences(
                        db,
                        table,
                        p0,
                      ).achatLignesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'achat_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AchatsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $AchatsTable,
      Achat,
      $$AchatsTableFilterComposer,
      $$AchatsTableOrderingComposer,
      $$AchatsTableAnnotationComposer,
      $$AchatsTableCreateCompanionBuilder,
      $$AchatsTableUpdateCompanionBuilder,
      (Achat, $$AchatsTableReferences),
      Achat,
      PrefetchHooks Function({bool achatLignesRefs})
    >;
typedef $$AchatLignesTableCreateCompanionBuilder =
    AchatLignesCompanion Function({
      required String id,
      required String achatId,
      required String ingredientId,
      required int quantite,
      required int coutUnitaire,
      Value<int> rowid,
    });
typedef $$AchatLignesTableUpdateCompanionBuilder =
    AchatLignesCompanion Function({
      Value<String> id,
      Value<String> achatId,
      Value<String> ingredientId,
      Value<int> quantite,
      Value<int> coutUnitaire,
      Value<int> rowid,
    });

final class $$AchatLignesTableReferences
    extends BaseReferences<_$CaisseDb, $AchatLignesTable, LigneAchat> {
  $$AchatLignesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AchatsTable _achatIdTable(_$CaisseDb db) =>
      db.achats.createAlias('achat_lignes__achat_id__achats__id');

  $$AchatsTableProcessedTableManager get achatId {
    final $_column = $_itemColumn<String>('achat_id')!;

    final manager = $$AchatsTableTableManager(
      $_db,
      $_db.achats,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_achatIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $IngredientsTable _ingredientIdTable(_$CaisseDb db) => db.ingredients
      .createAlias('achat_lignes__ingredient_id__ingredients__id');

  $$IngredientsTableProcessedTableManager get ingredientId {
    final $_column = $_itemColumn<String>('ingredient_id')!;

    final manager = $$IngredientsTableTableManager(
      $_db,
      $_db.ingredients,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ingredientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AchatLignesTableFilterComposer
    extends Composer<_$CaisseDb, $AchatLignesTable> {
  $$AchatLignesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get coutUnitaire => $composableBuilder(
    column: $table.coutUnitaire,
    builder: (column) => ColumnFilters(column),
  );

  $$AchatsTableFilterComposer get achatId {
    final $$AchatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.achatId,
      referencedTable: $db.achats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatsTableFilterComposer(
            $db: $db,
            $table: $db.achats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$IngredientsTableFilterComposer get ingredientId {
    final $$IngredientsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableFilterComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AchatLignesTableOrderingComposer
    extends Composer<_$CaisseDb, $AchatLignesTable> {
  $$AchatLignesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantite => $composableBuilder(
    column: $table.quantite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coutUnitaire => $composableBuilder(
    column: $table.coutUnitaire,
    builder: (column) => ColumnOrderings(column),
  );

  $$AchatsTableOrderingComposer get achatId {
    final $$AchatsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.achatId,
      referencedTable: $db.achats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatsTableOrderingComposer(
            $db: $db,
            $table: $db.achats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$IngredientsTableOrderingComposer get ingredientId {
    final $$IngredientsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableOrderingComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AchatLignesTableAnnotationComposer
    extends Composer<_$CaisseDb, $AchatLignesTable> {
  $$AchatLignesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get quantite =>
      $composableBuilder(column: $table.quantite, builder: (column) => column);

  GeneratedColumn<int> get coutUnitaire => $composableBuilder(
    column: $table.coutUnitaire,
    builder: (column) => column,
  );

  $$AchatsTableAnnotationComposer get achatId {
    final $$AchatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.achatId,
      referencedTable: $db.achats,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AchatsTableAnnotationComposer(
            $db: $db,
            $table: $db.achats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$IngredientsTableAnnotationComposer get ingredientId {
    final $$IngredientsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ingredientId,
      referencedTable: $db.ingredients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IngredientsTableAnnotationComposer(
            $db: $db,
            $table: $db.ingredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AchatLignesTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $AchatLignesTable,
          LigneAchat,
          $$AchatLignesTableFilterComposer,
          $$AchatLignesTableOrderingComposer,
          $$AchatLignesTableAnnotationComposer,
          $$AchatLignesTableCreateCompanionBuilder,
          $$AchatLignesTableUpdateCompanionBuilder,
          (LigneAchat, $$AchatLignesTableReferences),
          LigneAchat,
          PrefetchHooks Function({bool achatId, bool ingredientId})
        > {
  $$AchatLignesTableTableManager(_$CaisseDb db, $AchatLignesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AchatLignesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AchatLignesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AchatLignesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> achatId = const Value.absent(),
                Value<String> ingredientId = const Value.absent(),
                Value<int> quantite = const Value.absent(),
                Value<int> coutUnitaire = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AchatLignesCompanion(
                id: id,
                achatId: achatId,
                ingredientId: ingredientId,
                quantite: quantite,
                coutUnitaire: coutUnitaire,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String achatId,
                required String ingredientId,
                required int quantite,
                required int coutUnitaire,
                Value<int> rowid = const Value.absent(),
              }) => AchatLignesCompanion.insert(
                id: id,
                achatId: achatId,
                ingredientId: ingredientId,
                quantite: quantite,
                coutUnitaire: coutUnitaire,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AchatLignesTable, LigneAchat>(table),
                  $$AchatLignesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({achatId = false, ingredientId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (achatId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.achatId,
                        referencedTable: $$AchatLignesTableReferences
                            ._achatIdTable(db),
                        referencedColumn: $$AchatLignesTableReferences
                            ._achatIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (ingredientId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ingredientId,
                        referencedTable: $$AchatLignesTableReferences
                            ._ingredientIdTable(db),
                        referencedColumn: $$AchatLignesTableReferences
                            ._ingredientIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AchatLignesTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $AchatLignesTable,
      LigneAchat,
      $$AchatLignesTableFilterComposer,
      $$AchatLignesTableOrderingComposer,
      $$AchatLignesTableAnnotationComposer,
      $$AchatLignesTableCreateCompanionBuilder,
      $$AchatLignesTableUpdateCompanionBuilder,
      (LigneAchat, $$AchatLignesTableReferences),
      LigneAchat,
      PrefetchHooks Function({bool achatId, bool ingredientId})
    >;
typedef $$PointagesTableCreateCompanionBuilder = PointagesCompanion Function({
  required String id,
  required String personnelId,
  required String nomPersonnel,
  required DateTime entreLe,
  Value<DateTime?> sortieLe,
  Value<int> rowid,
});
typedef $$PointagesTableUpdateCompanionBuilder = PointagesCompanion Function({
  Value<String> id,
  Value<String> personnelId,
  Value<String> nomPersonnel,
  Value<DateTime> entreLe,
  Value<DateTime?> sortieLe,
  Value<int> rowid,
});

class $$PointagesTableFilterComposer
    extends Composer<_$CaisseDb, $PointagesTable> {
  $$PointagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personnelId => $composableBuilder(
    column: $table.personnelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomPersonnel => $composableBuilder(
    column: $table.nomPersonnel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get entreLe => $composableBuilder(
    column: $table.entreLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sortieLe => $composableBuilder(
    column: $table.sortieLe,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PointagesTableOrderingComposer
    extends Composer<_$CaisseDb, $PointagesTable> {
  $$PointagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personnelId => $composableBuilder(
    column: $table.personnelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomPersonnel => $composableBuilder(
    column: $table.nomPersonnel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get entreLe => $composableBuilder(
    column: $table.entreLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sortieLe => $composableBuilder(
    column: $table.sortieLe,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PointagesTableAnnotationComposer
    extends Composer<_$CaisseDb, $PointagesTable> {
  $$PointagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get personnelId => $composableBuilder(
    column: $table.personnelId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nomPersonnel => $composableBuilder(
    column: $table.nomPersonnel,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get entreLe =>
      $composableBuilder(column: $table.entreLe, builder: (column) => column);

  GeneratedColumn<DateTime> get sortieLe =>
      $composableBuilder(column: $table.sortieLe, builder: (column) => column);
}

class $$PointagesTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $PointagesTable,
          Pointage,
          $$PointagesTableFilterComposer,
          $$PointagesTableOrderingComposer,
          $$PointagesTableAnnotationComposer,
          $$PointagesTableCreateCompanionBuilder,
          $$PointagesTableUpdateCompanionBuilder,
          (Pointage, BaseReferences<_$CaisseDb, $PointagesTable, Pointage>),
          Pointage,
          PrefetchHooks Function()
        > {
  $$PointagesTableTableManager(_$CaisseDb db, $PointagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PointagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PointagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PointagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> personnelId = const Value.absent(),
                Value<String> nomPersonnel = const Value.absent(),
                Value<DateTime> entreLe = const Value.absent(),
                Value<DateTime?> sortieLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PointagesCompanion(
                id: id,
                personnelId: personnelId,
                nomPersonnel: nomPersonnel,
                entreLe: entreLe,
                sortieLe: sortieLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String personnelId,
                required String nomPersonnel,
                required DateTime entreLe,
                Value<DateTime?> sortieLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PointagesCompanion.insert(
                id: id,
                personnelId: personnelId,
                nomPersonnel: nomPersonnel,
                entreLe: entreLe,
                sortieLe: sortieLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PointagesTable, Pointage>(table),
                  BaseReferences<_$CaisseDb, $PointagesTable, Pointage>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PointagesTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $PointagesTable,
      Pointage,
      $$PointagesTableFilterComposer,
      $$PointagesTableOrderingComposer,
      $$PointagesTableAnnotationComposer,
      $$PointagesTableCreateCompanionBuilder,
      $$PointagesTableUpdateCompanionBuilder,
      (Pointage, BaseReferences<_$CaisseDb, $PointagesTable, Pointage>),
      Pointage,
      PrefetchHooks Function()
    >;
typedef $$AppareilsTableCreateCompanionBuilder = AppareilsCompanion Function({
  required String id,
  required String nom,
  required String genre,
  required String jetonHash,
  Value<String?> stationId,
  Value<bool> actif,
  required DateTime creeLe,
  Value<DateTime?> vuLe,
  Value<int> rowid,
});
typedef $$AppareilsTableUpdateCompanionBuilder = AppareilsCompanion Function({
  Value<String> id,
  Value<String> nom,
  Value<String> genre,
  Value<String> jetonHash,
  Value<String?> stationId,
  Value<bool> actif,
  Value<DateTime> creeLe,
  Value<DateTime?> vuLe,
  Value<int> rowid,
});

class $$AppareilsTableFilterComposer
    extends Composer<_$CaisseDb, $AppareilsTable> {
  $$AppareilsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jetonHash => $composableBuilder(
    column: $table.jetonHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stationId => $composableBuilder(
    column: $table.stationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get vuLe => $composableBuilder(
    column: $table.vuLe,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppareilsTableOrderingComposer
    extends Composer<_$CaisseDb, $AppareilsTable> {
  $$AppareilsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nom => $composableBuilder(
    column: $table.nom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jetonHash => $composableBuilder(
    column: $table.jetonHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stationId => $composableBuilder(
    column: $table.stationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get actif => $composableBuilder(
    column: $table.actif,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creeLe => $composableBuilder(
    column: $table.creeLe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get vuLe => $composableBuilder(
    column: $table.vuLe,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppareilsTableAnnotationComposer
    extends Composer<_$CaisseDb, $AppareilsTable> {
  $$AppareilsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nom =>
      $composableBuilder(column: $table.nom, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<String> get jetonHash =>
      $composableBuilder(column: $table.jetonHash, builder: (column) => column);

  GeneratedColumn<String> get stationId =>
      $composableBuilder(column: $table.stationId, builder: (column) => column);

  GeneratedColumn<bool> get actif =>
      $composableBuilder(column: $table.actif, builder: (column) => column);

  GeneratedColumn<DateTime> get creeLe =>
      $composableBuilder(column: $table.creeLe, builder: (column) => column);

  GeneratedColumn<DateTime> get vuLe =>
      $composableBuilder(column: $table.vuLe, builder: (column) => column);
}

class $$AppareilsTableTableManager
    extends
        RootTableManager<
          _$CaisseDb,
          $AppareilsTable,
          Appareil,
          $$AppareilsTableFilterComposer,
          $$AppareilsTableOrderingComposer,
          $$AppareilsTableAnnotationComposer,
          $$AppareilsTableCreateCompanionBuilder,
          $$AppareilsTableUpdateCompanionBuilder,
          (Appareil, BaseReferences<_$CaisseDb, $AppareilsTable, Appareil>),
          Appareil,
          PrefetchHooks Function()
        > {
  $$AppareilsTableTableManager(_$CaisseDb db, $AppareilsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppareilsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppareilsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppareilsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nom = const Value.absent(),
                Value<String> genre = const Value.absent(),
                Value<String> jetonHash = const Value.absent(),
                Value<String?> stationId = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                Value<DateTime> creeLe = const Value.absent(),
                Value<DateTime?> vuLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppareilsCompanion(
                id: id,
                nom: nom,
                genre: genre,
                jetonHash: jetonHash,
                stationId: stationId,
                actif: actif,
                creeLe: creeLe,
                vuLe: vuLe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nom,
                required String genre,
                required String jetonHash,
                Value<String?> stationId = const Value.absent(),
                Value<bool> actif = const Value.absent(),
                required DateTime creeLe,
                Value<DateTime?> vuLe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppareilsCompanion.insert(
                id: id,
                nom: nom,
                genre: genre,
                jetonHash: jetonHash,
                stationId: stationId,
                actif: actif,
                creeLe: creeLe,
                vuLe: vuLe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppareilsTable, Appareil>(table),
                  BaseReferences<_$CaisseDb, $AppareilsTable, Appareil>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppareilsTableProcessedTableManager =
    ProcessedTableManager<
      _$CaisseDb,
      $AppareilsTable,
      Appareil,
      $$AppareilsTableFilterComposer,
      $$AppareilsTableOrderingComposer,
      $$AppareilsTableAnnotationComposer,
      $$AppareilsTableCreateCompanionBuilder,
      $$AppareilsTableUpdateCompanionBuilder,
      (Appareil, BaseReferences<_$CaisseDb, $AppareilsTable, Appareil>),
      Appareil,
      PrefetchHooks Function()
    >;

class $CaisseDbManager {
  final _$CaisseDb _db;
  $CaisseDbManager(this._db);
  $$RestaurantsTableTableManager get restaurants =>
      $$RestaurantsTableTableManager(_db, _db.restaurants);
  $$SalleTablesTableTableManager get salleTables =>
      $$SalleTablesTableTableManager(_db, _db.salleTables);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db, _db.products);
  $$ServersTableTableManager get servers =>
      $$ServersTableTableManager(_db, _db.servers);
  $$HappyHoursTableTableManager get happyHours =>
      $$HappyHoursTableTableManager(_db, _db.happyHours);
  $$OrdersTableTableManager get orders =>
      $$OrdersTableTableManager(_db, _db.orders);
  $$OrderItemsTableTableManager get orderItems =>
      $$OrderItemsTableTableManager(_db, _db.orderItems);
  $$PaymentsTableTableManager get payments =>
      $$PaymentsTableTableManager(_db, _db.payments);
  $$CaisseSessionsTableTableManager get caisseSessions =>
      $$CaisseSessionsTableTableManager(_db, _db.caisseSessions);
  $$CaisseMouvementsTableTableManager get caisseMouvements =>
      $$CaisseMouvementsTableTableManager(_db, _db.caisseMouvements);
  $$CaisseOperationsTableTableManager get caisseOperations =>
      $$CaisseOperationsTableTableManager(_db, _db.caisseOperations);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$StationsTableTableManager get stations =>
      $$StationsTableTableManager(_db, _db.stations);
  $$PrintJobsTableTableManager get printJobs =>
      $$PrintJobsTableTableManager(_db, _db.printJobs);
  $$ReglagesTableTableManager get reglages =>
      $$ReglagesTableTableManager(_db, _db.reglages);
  $$RemboursementsTableTableManager get remboursements =>
      $$RemboursementsTableTableManager(_db, _db.remboursements);
  $$IngredientsTableTableManager get ingredients =>
      $$IngredientsTableTableManager(_db, _db.ingredients);
  $$RecettesTableTableManager get recettes =>
      $$RecettesTableTableManager(_db, _db.recettes);
  $$MouvementsStockTableTableManager get mouvementsStock =>
      $$MouvementsStockTableTableManager(_db, _db.mouvementsStock);
  $$FournisseursTableTableManager get fournisseurs =>
      $$FournisseursTableTableManager(_db, _db.fournisseurs);
  $$AchatsTableTableManager get achats =>
      $$AchatsTableTableManager(_db, _db.achats);
  $$AchatLignesTableTableManager get achatLignes =>
      $$AchatLignesTableTableManager(_db, _db.achatLignes);
  $$PointagesTableTableManager get pointages =>
      $$PointagesTableTableManager(_db, _db.pointages);
  $$AppareilsTableTableManager get appareils =>
      $$AppareilsTableTableManager(_db, _db.appareils);
}
