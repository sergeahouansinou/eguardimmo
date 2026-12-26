# ADR 0041 — SeBook : géographie, annonces, favoris, visites et réservations

Statut : proposé (2026-11-21), à valider. Précise les modules Geography, Listings et Bookings de l'ADR 0005 et l'espace SeBook des ADR 0003 et 0010. Maquettes : canevas « eGuardImmo, SeBook marketplace » (9 planches). Hors périmètre de cette tranche : photos et médias, calendrier d'indisponibilités saisi par l'hôte, avis, encaissement réel (voir « Paiement »), carte interactive.

Chemins : `app/…` et `tests/…` relatifs à `backend/` ; `apps/…` à la racine.

## Décision

### Geography (socle)

- `geo_countries` (code ISO 3166-1 alpha-2, nom) et `geo_cities` (pays, nom, code postal, slug unique par pays, latitude, longitude). Données de référence, lecture seule côté API, alimentées par seeder (France : communes principales, pas d'import massif dans cette tranche).
- Endpoint public `GET /api/v1/marketplace/places?q=` : 2 à 80 caractères, 10 résultats maximum, correspondance préfixe sur nom ou code postal, limitation de débit par IP.

### Listings

- `listings` : `public_ref` (chaîne opaque de 12 caractères, unique, jamais l'id), `id` UUID (ADR 0015), `organization_id` (cloisonnement ADR 0006), `unit_id` nullable (clé vers Properties, sans jointure de module : via `PublicApi`), `kind` (`short_stay` | `long_term`), `category` (`studio` | `apartment` | `house` | `shared`), `title` (≤ 120), `description` (≤ 4 000, texte brut), `city_id`, `neighbourhood` (≤ 80), `price_minor` (entier, unité mineure), `currency` (`EUR` par défaut), `price_unit` (`night` | `month`), `capacity`, `area_m2`, `rooms`, `amenities` (liste blanche d'identifiants), `min_nights`, `cancellation_policy` (`flexible` | `moderate` | `strict`), `deposit_minor`, `status` (`draft` | `published` | `archived`), `published_at`, `lock_version`.
- Aucune adresse exacte ni coordonnée d'unité n'est exposée en public : quartier et ville seulement.
- `listing_favorites` (user_id, listing_id, unique) et `listing_leads` (demande de visite : user_id, listing_id, créneau souhaité ≤ 120, message ≤ 1 000, statut `new` | `answered`). Une demande de visite crée une conversation Messaging avec l'hôte quand le module l'expose, sinon reste en base et notifie l'organisation (Notifications).
- Gestion côté organisation : `GET|POST /org/{organization}/listings`, `GET|PATCH /org/{organization}/listings/{listing}`, `POST …/publish`, `POST …/archive`. Rôles `owner`, `admin`, `manager`. Publication refusée si le titre, le prix, la ville ou la capacité manquent (`422`, code `listing_incomplete`). Concurrence : `lock_version` (ADR 0014).

### Bookings

- `bookings` : `id` UUID, `reference` (`SB-AAAA-NNNNNN`, séquence continue par année sous verrou), `listing_id`, `user_id` (voyageur), `check_in`, `check_out` (dates, départ exclusif), `nights`, `guests`, `nightly_minor`, `subtotal_minor`, `service_fee_minor`, `total_minor`, `currency`, `status` (`pending_payment` | `confirmed` | `cancelled` | `completed`), `cancelled_at`, `cancel_reason`. Montants recalculés par le serveur, jamais acceptés du client.
- Disponibilité : un séjour est refusé (`409`, code `dates_unavailable`) s'il chevauche une réservation `pending_payment` non expirée ou `confirmed` du même listing. Contrôle sous verrou de ligne du listing dans la transaction de création. Une réservation `pending_payment` expire après 30 minutes (commande planifiée).
- `GET /marketplace/listings/{ref}/availability?from&to` public : liste des plages occupées, sans identité.
- Annulation par le voyageur (`POST /marketplace/bookings/{id}/cancel`) : permise tant que `status` est `pending_payment` ou `confirmed` et que `check_in` est futur ; remboursement calculé selon `cancellation_policy` (flexible : intégral jusqu'à 1 jour avant ; moderate : intégral jusqu'à 5 jours ; strict : 50 % jusqu'à 7 jours) et indiqué dans la réponse, sans mouvement d'argent dans cette tranche.
- Isolation : un voyageur ne lit et n'annule que ses réservations (`404` sur celles d'autrui) ; une organisation ne lit que celles de ses annonces (`GET /org/{organization}/bookings`).

### API publique `/api/v1/marketplace`

| Route | Accès |
|---|---|
| `GET /places` | public, limité par IP |
| `GET /listings` (filtres `place`, `kind`, `category`, `guests`, `min_price`, `max_price`, `amenities[]`, `sort` = `relevance|price_asc|price_desc|recent`, curseur `after`, `per_page` ≤ 24) | public |
| `GET /listings/{ref}` | public, annonce `published` seulement (`404` sinon) |
| `GET /listings/{ref}/availability` | public |
| `GET|PUT|DELETE /favorites/{ref}`, `GET /favorites` | `auth:sanctum` + e-mail vérifié |
| `POST /listings/{ref}/visit-requests` | idem, 5 par heure et par compte |
| `POST /listings/{ref}/quote` (calcul du prix, sans écriture) | public |
| `POST /bookings`, `GET /bookings`, `GET /bookings/{id}`, `POST /bookings/{id}/cancel` | `auth:sanctum` + e-mail vérifié, clé d'idempotence obligatoire sur `POST /bookings` |

Erreurs au format ADR 0014. Pas d'énumération : recherche et fiche ne divulguent ni l'organisation interne, ni l'id, ni les coordonnées exactes. Le nom d'agence affiché provient d'une projection publique de l'organisation (nom, vérification de carte professionnelle).

### Paiement

Aucun PSP n'est branché dans cette tranche : une réservation reste `pending_payment` jusqu'à l'événement `PaiementConfirmé` (ADR 0005, Payments ⇢ Bookings), écouté par `Bookings` pour passer à `confirmed`. Tant que Payments n'expose pas cet événement pour les réservations, l'interface affiche « Paiement à finaliser » et n'annonce jamais « confirmée » : aucune confirmation simulée. Le prix de service est un paramètre de configuration (`marketplace.service_fee_basis_points`, défaut 0, **[À RENSEIGNER]** par l'utilisateur, cf. ADR 0013).

### Front

- `apps/sebook`, port 3060, rendu serveur, `/marketplace` côté API ; métadonnées OG, JSON-LD `LodgingBusiness` ou `Accommodation`, `sitemap.xml`, `robots.txt`. Contenu utilisateur échappé par React, jamais de HTML brut. CSP de `packages/config`. Session partagée du hub (ADR 0004/0010) ; connexion par redirection vers `apps/auth` avec `return_to`.
- Interactions couvertes : onglets de portée, recherche avec suggestions de lieux, filtres et tri, liste/carte (liste seulement, carte reportée), favoris, fiche, demande de visite (fenêtre), réservation en trois étapes, annulation confirmée, compte voyageur.

## Options écartées

- **Annonces dans Properties** : mélangerait données privées de gestion et contenu public.
- **Id séquentiel ou UUID de l'unité en URL** : fuite et énumération ; `public_ref` opaque.
- **Confirmation immédiate sans paiement** : fausserait l'état et le calendrier de l'hôte.
- **Recherche plein texte externe (Meilleur moteur dédié)** : inutile à ce volume ; index MySQL suffisant (ADR 0017).
- **Photos dans cette tranche** : dépend des règles de stockage et d'analyse d'Documents ; à décider à part.

## Mise en œuvre (2026-11-21) : écarts et formes réelles

Les trois modules sont codés (`app/Modules/{Geography,Listings,Bookings}`). Ce qui diffère du texte ci-dessus ou le précise :

### Liens entre modules

Amendement correspondant dans l'ADR 0005. Listings → Geography (`CityDirectory`, `CityData`), Organizations (`OrganizationDirectory::names`, nom d'agence affiché) et Identity (`ErrorCode::EmailUnverified` pour le middleware `marketplace.traveler`, événement `AccountDeleted`, modèle `User`) ; Bookings → Listings (`ListingDirectory`, `ListingBookingData`, `ListingSummaryData`, enums `CancellationPolicy` et `ListingKind`) et Identity (modèle `User`, prénom du voyageur côté organisation) ; Geography ne dépend d'aucun module. Le lien Listings → Properties n'est pas codé : `unit_id` existe, sans usage. Aucune clé étrangère SQL entre modules, hors `organization_id`.

### Formes de réponse

Enveloppe `{data}` ; listes : `meta.has_more` et `meta.next_cursor`. Montants `{amount, currency}` en unités mineures.

- `GET /marketplace/places?q=` : `data[] = {slug, name, postal_code, country, region, latitude, longitude}` (centre de la commune, donnée publique ; amendement du 2026-12-22).
- `GET /marketplace/listings` (curseur `after`, `per_page` ≤ 24) et favoris : fiche courte `{ref, kind, category, title, city{slug,name,postal_code}, neighbourhood, price, price_unit, capacity, rooms, area_m2, amenities[], min_nights, host{name}}`. `GET /listings/{ref}` ajoute `description`, `deposit`, `cancellation_policy`, `published_at`. Ni id, ni organisation, ni statut, ni version en public.
- Organisation : `{id, public_ref, kind, category, status, title, description, city, city_id, neighbourhood, price, price_unit, deposit, capacity, area_m2, rooms, amenities, min_nights, cancellation_policy, published_at, missing_for_publication[], lock_version}`.
- `GET /listings/{ref}/availability?from&to` : `data[] = {check_in, check_out}`.
- `POST /listings/{ref}/quote` (corps `check_in`, `check_out`, `guests`) : `{nights, nightly, subtotal, service_fee, total, cancellation_policy, available}`.
- `POST /bookings` : 201 à la création, 200 au rejeu de la même clé. Réservation `{id, reference, status, payment ("to_finalize" tant que `pending_payment`), listing{ref,title,city,neighbourhood,host{name}}, check_in, check_out, nights, guests, nightly, subtotal, service_fee, total, cancellation_policy, expires_at, cancelled_at, cancel_reason, refund}`. Côté organisation : sans id d'utilisateur ni e-mail, `traveler = {first_name}`.
- `POST /listings/{ref}/visit-requests` : `{id, status, requested_slot, created_at}`.

### Règles précisées

- Un séjour de `long_term` ne se réserve pas (`listing_not_bookable`) ; 90 nuits au plus ; `guests` ≤ `capacity` ; `min_nights` respecté.
- Remboursement : calculé sur `total_minor` selon la politique figée sur la réservation ; 0 pour `pending_payment`. Annulation refusée si l'arrivée est aujourd'hui ou passée (jour calculé dans `marketplace.timezone`, `Europe/Paris`).
- Le passage à `completed` est fait par la commande planifiée `bookings:sweep` (chaque minute), qui expire aussi les `pending_payment` échues.
- Plafonds de réservations en attente (revue de sécurité) : au plus **2 réservations `pending_payment` non expirées par compte** (`too_many_pending_bookings`, 409) et **une par couple annonce/compte** (`pending_booking_exists`, 409), contrôlés sous le verrou de l'annonce, après la relecture de la clé d'idempotence (un rejeu ne compte pas deux fois). `POST /bookings` a son propre limiteur, 10 par heure et par compte (`marketplace-bookings-create`), distinct des lectures (60 par minute).
- `POST …/publish` et `POST …/archive` exigent `lock_version` dans le corps (422 s'il manque) et rendent `409 listing_stale_version` en cas d'écart, même quand l'annonce est déjà dans l'état demandé. Forme modifiée : ces deux corps étaient vides.
- Champs d'une ligne (`title`, `neighbourhood`, `requested_slot`) : balises, caractères de contrôle (Cc) et de format (Cf) refusés. Textes de plusieurs lignes (`description`, `message`) : seul `\n` est admis.
- `ListingLead` est journalisé (ADR 0016) ; message et créneau masqués.
- Prix : `price_unit` est dérivé du `kind` (`night` pour `short_stay`, `month` pour `long_term`) ; `kind` ne change pas après création ; devises `EUR` et `XOF`. Tri `relevance` équivaut à `recent`.
- Paiement : `ConfirmBooking` (action testée, sans route) attend un événement Payments pour les réservations, qui n'existe pas encore.
- Demande de visite : seul l'événement `VisitRequested` est émis ; ni conversation Messaging ni notification de l'organisation tant que ces listeners n'existent pas. L'organisation est affichée par son nom, y compris une organisation individuelle ; la vérification de la carte professionnelle n'est pas faite.
- Middleware `marketplace.traveler` : e-mail vérifié, avec le code `email_unverified` du module Identity plutôt que le `forbidden` générique de `verified`.
- Amorçage : `GeographyCatalog::seed()` (appelé par `DatabaseSeeder`) ; `MarketplaceDemoSeeder` (six annonces illustratives) est à lancer à la main, uniquement en `local` et `testing`, avec `MARKETPLACE_DEMO_ORGANIZATION`.

### Codes d'erreur ajoutés (à reporter dans l'ADR 0014)

Listings : `listing_not_found` (404), `listing_incomplete` (422, extension `missing`), `listing_city_invalid` (422), `listing_stale_version` (409), `listing_archived` (409). Bookings : `booking_not_found` (404), `listing_not_bookable`, `min_nights_not_met`, `stay_too_long`, `guests_exceed_capacity`, `bookings_idempotency_key_required` (422), `dates_unavailable`, `booking_not_cancellable`, `booking_not_confirmable`, `idempotency_key_reused`, `pending_booking_exists`, `too_many_pending_bookings` (409).

### Vérifications restantes

- **Le verrou de disponibilité n'a pas été testé sur MySQL réel.** Les tests tournent sur SQLite en mémoire, où `lockForUpdate()` est sans effet et où il n'y a pas de concurrence : la sérialisation des réservations d'une même annonce (verrou de ligne de `listings` dans la transaction de `CreateBooking`, avec relecture de la clé d'idempotence) et l'unicité `(user_id, idempotency_key)` restent à éprouver avec des requêtes simultanées sur MySQL (InnoDB, `REPEATABLE READ`) : deux `POST /bookings` aux dates qui se chevauchent doivent donner une création et un `409 dates_unavailable`, et deux plafonds simultanés ne doivent pas dépasser 2 réservations en attente. Aucune base MySQL éphémère n'a pu être lancée lors de ce lot ; il faut en démarrer une dédiée (jamais la base de développement) avant l'ouverture publique.
- Le plafond de 2 réservations en attente par compte est sérialisé par le verrou de l'annonce : deux demandes simultanées du même compte sur deux annonces différentes peuvent le dépasser tant qu'aucun verrou par compte n'existe ; le limiteur de 10 demandes par heure borne l'écart.
- Listener Payments → `ConfirmBooking`, notifications de l'hôte et conversation Messaging pour les demandes de visite : à créer avec leurs modules.


## Avis et photos d'annonce (2026-12-21)

La ligne « Photos dans cette tranche » des options écartées est levée pour les photos ; les avis sont ajoutés. Liens inter-modules : amendement du même jour dans l'ADR 0005.

### Routes (espace `/marketplace`, préfixe `/api/v1`)

| Route | Accès |
|---|---|
| `GET /listings/{ref}/reviews` | public, `throttle:marketplace-listings` ; `per_page` (1 à 50, 20 par défaut), `cursor`, `rating` (5, 4 ou 3 = trois étoiles et moins), `sort` (`recent` ou `top`) |
| `GET /listings/{ref}/reviews/mine` | `auth:sanctum`, `no-operator-token`, `marketplace.traveler`, `throttle:marketplace-reviews` |
| `POST /listings/{ref}/reviews` | mêmes middlewares, `throttle:marketplace-review-submit` (10 par heure et par compte) |
| `GET /listings/{ref}/photos/{photo}` | public, `throttle:marketplace-photos` (300 par minute et par IP, hors du limiteur `api`) |
| `POST /org/{organization}/listings/{listing}/photos`, `DELETE …/photos/{photo}` | rôles owner, admin, manager ; 30 écritures par minute |

### Règles

- Avis : une note de 1 à 5, un commentaire de 1000 caractères au plus en texte brut (`PlainText`), un seul avis par couple (compte, annonce) (`review_already_submitted`, 409). Statut et `verified_stay` sont décidés par le serveur : un séjour terminé du compte sur l'annonce publie l'avis et le marque vérifié, sinon il reste `pending` (la modération n'existe pas encore : un avis `pending` n'est ni listé ni compté). Un membre de l'organisation de l'annonce reçoit `review_forbidden` (403). Le public ne voit que les avis publiés ; le résumé (`average` arrondie à une décimale, `count`, `distribution`) porte sur tous les avis publiés, jamais sur le filtre. Le nom affiché est le prénom et l'initiale du nom (« Marie L. »), `Voyageur` si le compte est supprimé ou sans nom. À la suppression du compte, le commentaire est effacé et la note reste dans la moyenne.
- Photos : table `listing_photos` (12 par annonce au plus, `photo_limit_reached` 422, vérifié sous le verrou de l'annonce), disque privé `listing_photos` (`storage/app/listing-photos`, 0600), nom UUID v7 sans extension. Dépôt multipart `photo` : JPEG, PNG ou WebP lus sur le contenu, 5 Mo, de 200 à 8000 px ; l'image est réencodée sans EXIF et réduite à 2048 px (`photo_invalid` si elle est illisible). Lecture publique seulement si l'annonce est publiée : type relu sur le contenu, `nosniff`, CSP `sandbox`, `Cache-Control: public, max-age=300`. La fiche publique expose `photos` (`id`, `url` absolue, `position`) et la carte `cover_url` ; la fiche de gestion expose `photos`.
- Codes d'erreur ajoutés (à reporter dans l'ADR 0014) : `review_not_found` (404), `review_already_submitted` (409), `review_forbidden` (403), `photo_not_found` (404), `photo_limit_reached` (422), `photo_invalid` (422).
- Hors périmètre : modération des avis `pending`, réponse de l'hôte, réordonnancement des photos.

## Signalement d'annonce (2026-12-21)

- `POST /marketplace/listings/{ref}/reports` : `auth:sanctum`, `no-operator-token`, `marketplace.traveler`, `throttle:marketplace-report-submit` (10 par heure et par compte). Corps en liste blanche : `target` (`listing` ou `agency`), `reason` (`scam`, `duplicate_or_off_topic`, `misleading`, `offensive_or_illegal`, `already_published`, `other`), `details` (texte brut de 1000 caractères au plus, obligatoire et non vide après `trim` quand `reason` vaut `other`). Réponse 201 `{"data":{"id","target","reason","created_at"}}` : jamais les détails, le statut ni l'identifiant de l'annonce.
- Table `listing_reports` (clé unique annonce, compte, cible ; statut `open`, `reviewed` ou `dismissed`, toujours `open` à la création, seule la modération le change). Aucune route publique ni voyageur ne relit un signalement, et la modération (console) reste à coder.
- Erreurs : `listing_not_found` (404, annonce inconnue ou non publiée), `report_already_submitted` (409), `report_forbidden` (403, membre actif de l'organisation de l'annonce). À reporter dans l'ADR 0014.
- Compte supprimé (`AccountDeleted`) : `details` est effacé, motif, cible et statut sont gardés.

## Recherche par titre et compteur (2026-12-21)

- `GET /marketplace/listings?q=` : 2 à 80 caractères après `trim`, texte brut (balises et caractères de contrôle refusés), sinon 422 ; un terme vide est ignoré. La recherche « contient » porte sur `listings.title_search`, copie du titre en minuscules, sans accents (`Str::ascii`) et à espaces réduits, recalculée à chaque écriture du titre (mutateur du modèle `Listing`, exclue du journal d'activité) et remplie pour les annonces existantes par la migration. Le même calcul s'applique au terme : la comparaison ne dépend pas de la collation de la base (SQLite des tests comme MySQL). Le motif est un paramètre lié ; `%`, `_` et le caractère d'échappement `!` saisis restent littéraux (`LIKE … ESCAPE '!'`). Compatible avec tous les filtres, tris et curseurs (`after`), dont les colonnes ne dépendent que du tri.
- `GET /marketplace/listings/count` : public, `throttle:marketplace-listings`, mêmes filtres et mêmes règles de validation que la recherche (`q`, `place`, `kind`, `category`, `guests`, `min_price`, `max_price`, `amenities`), sans `per_page`, `after` ni `sort` (ignorés). Réponse 200 `{"data":{"count":<entier>}}`, calculé sur les annonces publiées. Route déclarée avant `/{ref}`.

## Durcissement des photos et de la recherche (2026-12-21, revue de sécurité)

- Dépôt de photo : le quota de douze est vérifié avant le décodage (refus rapide), puis de nouveau sous le verrou de l'annonce au moment de l'écriture. L'image est limitée à 16 millions de pixels, réduite à 2048 px avant d'être pivotée selon l'EXIF, et décodée au plus deux à la fois sur la plateforme (verrous atomiques du cache, `ListingPhotoGate`) : au-delà, `photo_processing_busy` (503, `Retry-After: 5`). Ce limiteur suppose un cache partagé qui prend en charge les verrous atomiques (Redis, base de données).
- Sauvegarde : le dossier `storage/app/listing-photos` est créé par `install.sh` et archivé par `backup.sh` avec `documents` et `private`.
- Paramètres : un tableau à la place d'une chaîne (`sort[]=x`) répond 422 sur la recherche, le compteur et les avis.
- Recherche : `title_search` est tronquée à 255 caractères à l'écriture (la translittération peut allonger un titre) ; le terme, lui, n'est jamais tronqué. Un terme sans aucun caractère comparable après normalisation (idéogrammes, émojis) ne correspond à aucune annonce, pour la liste comme pour le compteur.

## Vidéos d'annonces (2026-12-22)

Vidéos courtes d'une annonce (écran 28 des maquettes mobiles) : flux vertical, j'aime, enregistrement, partage, commentaires avec réponses, signalement. Même modèle que les photos : disque privé, nom UUID, type relu sur le contenu, lecture publique seulement si l'annonce et la vidéo sont publiées. Aucun nouveau lien entre modules : Listings lit `MembershipDirectory` (rôles) et `OrganizationDirectory::names` comme pour les avis ; l'ADR 0005 n'est pas amendé.

### Routes (préfixe `/api/v1`, module Listings, fichier `Http/videos_routes.php` monté par `VideoBootstrap` depuis le fournisseur)

| Route | Accès |
|---|---|
| `GET /marketplace/videos` (`after`, `per_page` ≤ 10, 5 par défaut), `GET /marketplace/videos/{ref}`, `GET /marketplace/videos/{ref}/comments` (`after`, `per_page` ≤ 50, 20 par défaut) | publiques, `throttle:marketplace-videos` (120 par minute et par compte ou IP, hors du limiteur `api`). Jeton Sanctum facultatif lu par `OptionalUser` (`$request->user('sanctum')`) : `liked`, `saved`, `mine` et `mine` des commentaires ne sont renseignés que s'il est valide, un jeton absent ou périmé reste un visiteur |
| `GET /marketplace/videos/{ref}/stream`, `GET …/poster` | publiques, `throttle:marketplace-video-stream` (600 par minute et par IP, hors du limiteur `api` : un lecteur émet plusieurs requêtes `Range` par vidéo) |
| `PUT|DELETE …/like`, `PUT|DELETE …/save`, `POST …/share`, `DELETE /marketplace/videos/{ref}` | `auth:sanctum`, `no-operator-token`, `marketplace.traveler`, `throttle:marketplace-video-interactions` (120 par minute) |
| `POST …/comments`, `DELETE …/comments/{comment}` | mêmes middlewares, `throttle:marketplace-video-comments` (10 par minute et 120 par heure) |
| `POST …/reports` | mêmes middlewares, `throttle:marketplace-video-report` (10 par heure) |
| `GET|POST /org/{organization}/listings/{listing}/videos`, `DELETE /org/{organization}/videos/{video}` | rôles owner, admin, manager ; dépôt `throttle:listings-video-upload` (20 par heure et par compte), lecture 120 et suppression 30 par minute |

### Règles

- Tables additives : `listing_videos` (organisation, annonce, `public_ref`, légende, chemin, affiche, type, taille, durée, statut `published|removed`), `video_likes`, `video_saves`, `video_shares` (unique par compte et vidéo), `video_comments` (`parent_id`, suppression logique), `video_reports` (unique par compte et vidéo). Les compteurs (`likes`, `comments`, `saves`, `shares`) sont recomptés sur les lignes, jamais stockés ; un partage ne compte qu'une fois par compte.
- Dépôt : multipart `video` (MP4, WebM ou QuickTime lus sur le contenu par `finfo`, 50 Mo, 120 secondes), `poster` facultatif (JPEG, PNG ou WebP, réencodé sans EXIF par `ListingPhotoImage`, sous le verrou de traitement des photos), `caption` (texte brut de 500 caractères au plus), `duration_seconds` (repli). Le fichier est copié sans réencodage sous un nom UUID v7 sans extension sur le disque `listing_videos` (`storage/app/listing-videos`, 0600, hors racine web). Quota de trois vidéos publiées par annonce, vérifié avant l'écriture puis sous le verrou de l'annonce (`video_limit_reached`, 422) ; une annonce archivée refuse le dépôt (`listing_archived`, 409).
- Durée : lue dans l'en-tête du conteneur sans outil externe (`VideoProbe` : atome `mvhd` de MP4 et QuickTime, éléments `Info` de WebM). **Écart assumé** : un MP4 ou QuickTime sans durée lisible est refusé (`video_invalid`) ; un WebM sans `Duration` (enregistrement en direct) retient la durée déclarée par le client, bornée de 1 à 120, non vérifiée. Au-delà de 120 secondes : `video_too_long` (422).
- Lecture : `stream` ne sert qu'une vidéo publiée d'une annonce publiée, type relu sur les 4 premiers Ko (404 si ce n'est plus une vidéo). `Range` : une seule plage `bytes=a-b`, `a-` ou `-n`, bornée à 4 Mo par réponse (206 avec `Content-Range`) ; hors fichier, multiple ou mal formée : 416 `video_range_not_satisfiable` avec `Content-Range: bytes */taille`. Sans `Range` : 200 avec le fichier entier. En-têtes : `Accept-Ranges`, `Content-Disposition: inline`, `X-Content-Type-Options: nosniff`, CSP `default-src 'none'; sandbox`, `Cache-Control: public, max-age=300`.
- Flux : plus récentes d'abord (curseur `after` sur l'identifiant UUID v7). Élément `{ref, agency{ref,name}, listing{ref,title,city,price{amount,currency},price_unit,kind}, caption, tags[], poster_url, video_url, duration_seconds, likes, comments, saves, shares, liked, saved, mine}` ; `city` est le nom de la ville (texte), `agency.ref` vient de la fiche publique de l'agence (null sans fiche). Les `tags` sont dérivés de l'annonce (`#longuedurée` ou `#courtedurée`, `#maison`, `#appartement`, `#studio` ou `#colocation`, `#140m2`, `#4ch` sauf studio), jamais saisis. `mine` : le compte est owner, admin ou manager de l'organisation propriétaire.
- J'aime et enregistrement : idempotents dans les deux sens, réponse 200 `{data:{active, count}}`. Partage : `POST …/share` renvoie `{data:{url, shares}}`, lien `{SEBOOK_PUBLIC_URL}/videos/{ref}` ou, sans cette variable, la route `GET /marketplace/videos/{ref}` de l'API.
- Commentaires : texte brut de 500 caractères au plus, jamais vide après `trim` (balises et caractères de contrôle refusés). Une réponse (`parent_id`) n'a qu'un niveau : répondre à une réponse rattache au commentaire racine ; un parent inconnu, d'une autre vidéo ou supprimé donne `video_comment_not_found` (404). L'auteur est montré sous la forme « Prénom N. » avec ses initiales, `Voyageur` si le compte est supprimé. Liste du plus ancien au plus récent, `meta.total` et `total` (commentaires visibles, réponses comprises). Suppression du sien seulement (celui d'un autre compte est introuvable, 404) : le commentaire et ses réponses sont masqués (suppression logique), le compteur baisse, l'action est journalisée (`listings.video.comment_deleted`).
- Signalement : motifs `inappropriate`, `spam`, `copyright`, `violence`, `other` ; `details` facultatif (texte brut de 500 caractères) ; un seul par compte et vidéo (`video_report_already_submitted`, 409) ; un gestionnaire de l'agence propriétaire reçoit `video_report_forbidden` (403). Réponse 201 `{data:{id, reason, created_at}}`, statut toujours `open`, modération (console) à coder.
- Suppression : la ligne passe à `removed` (avec `removed_at`) et les fichiers sont effacés après la transaction ; commentaires, signalements et interactions restent en base, masqués avec la vidéo. Par l'agence (`DELETE /org/…/videos/{video}`, introuvable hors de son organisation) ou par un gestionnaire depuis le flux (`DELETE /marketplace/videos/{ref}` : 403 `video_forbidden` pour un autre compte sur une vidéo visible, 404 si elle ne l'est pas). Journal d'audit : `listings.video.added`, `listings.video.removed`, `listings.video.comment_deleted`.
- Compte supprimé (`AccountDeleted`, listener `EraseDeletedAccountVideos`) : j'aime, enregistrements et partages effacés ; commentaires vidés (texte effacé) et masqués avec leurs réponses ; `details` des signalements effacé.
- Codes d'erreur ajoutés (enum `VideoErrorCode`, à reporter dans l'ADR 0014) : `video_not_found`, `video_comment_not_found` (404), `video_forbidden`, `video_report_forbidden`, `video_two_factor_required`, `video_organization_suspended` (403), `video_invalid`, `video_too_long`, `video_limit_reached` (422), `video_report_already_submitted` (409), `video_range_not_satisfiable` (416).
- Exploitation : `install.sh` crée `storage/app/listing-videos`, `backup.sh` l'archive, la configuration PHP-FPM passe `upload_max_filesize` à 51M (`post_max_size` 65M et `client_max_body_size` 65m suffisent). Sur un serveur déjà installé, créer le dossier à la main avant la prochaine sauvegarde.
- Revue de sécurité (2026-12-22) : `DELETE /marketplace/videos/{ref}` applique les mêmes garde-fous que l'espace agence (`video_two_factor_required` si l'organisation impose la 2FA et que le compte n'en a pas, `video_organization_suspended` si elle est suspendue, 403 dans les deux cas). Au dépôt, `VideoScrubber` remplace sur place les atomes `udta` et `meta` d'un MP4 ou QuickTime par des atomes `free` de même taille (position GPS, appareil) sans réencodage ; un WebM n'est pas traité. L'auteur supprime son commentaire même si l'annonce n'est plus publiée.
- Risques résiduels assumés, à traiter avant une mise en production réelle : diffusion de `/stream` par PHP sans plafond de connexions ni `X-Accel-Redirect` (limiteur de 600 requêtes par minute et par IP seulement) ; pas de plafond d'octets par organisation ; une agence suspendue reste visible dans la carte, les annonces et les vidéos publiques (défaut antérieur à ce lot) ; pas de retrait d'un commentaire par l'agence ni de journal d'audit des signalements ; une réponse peut survivre une fraction de seconde au masquage de son parent (aucun verrou).
- Hors périmètre : réencodage ou miniature automatique, lecture adaptative (HLS), modération des signalements, modification de la légende, classement par popularité.

## Carte, agences publiques et favoris filtrés (2026-12-22)

Maquettes mobiles 22 à 30 (espace public). Liens inter-modules : amendement du même jour dans l'ADR 0005. Migrations additives : `geo_cities.region`, `organization_public_profiles`, `agency_reports`.

### Routes (espace `/marketplace`, préfixe `/api/v1`)

| Route | Accès |
|---|---|
| `GET /listings/map` | public, `throttle:marketplace-map` (30 par minute et par IP) |
| `GET /agencies`, `GET /agency-zones`, `GET /agencies/{ref}`, `GET /agencies/{ref}/listings`, `GET /agencies/{ref}/reviews` | public, `throttle:marketplace-agencies` (60 par minute et par IP) |
| `POST /agencies/{ref}/reports` | `auth:sanctum`, `no-operator-token`, `marketplace.traveler`, `throttle:marketplace-report-submit` (10 par heure et par compte, partagé avec le signalement d'annonce) |
| `GET /favorites?kind=` | inchangée (voyageur vérifié) ; filtre `kind` (`short_stay` ou `long_term`) |
| `GET|PUT /org/{organization}/public-profile` | organisation : lecture pour tout membre, écriture `owner` et `admin` (20 par minute) |

`ref` d'agence : 12 caractères `[a-z2-9]`, opaque, tirée au hasard (`AgencyRef`), jamais l'identifiant de l'organisation. Une référence mal formée ne correspond à aucune route (404 générique).

### Formes de réponse (copiées de réponses de test)

- Carte d'annonce (recherche, favoris, carte, annonces d'agence) : deux champs ajoutés, `location` et `host.agency_ref`, plus `favorited_at` (null hors favoris).
  `{"ref":"q65wqwqx9cge","kind":"short_stay","category":"apartment","title":"Loft des Pentes","city":{"slug":"lyon","name":"Lyon","postal_code":"69001"},"neighbourhood":"Croix-Rousse","price":{"amount":9000,"currency":"EUR"},"price_unit":"night","capacity":4,"rooms":2,"area_m2":45,"amenities":["wifi","kitchen"],"min_nights":1,"location":{"lat":45.76834,"lng":4.83264},"host":{"name":"Agence des Lilas","agency_ref":"ffgj8xqk7rju"},"published_at":"2026-12-22T09:00:00+00:00","favorites_count":0,"favorited_at":null,"cover_url":null}`
  `location` vaut null quand l'annonce n'a pas de ville ; `host.agency_ref` vaut null quand l'organisation n'a pas de fiche publique active.
- `GET /listings/map?south&west&north&east[&q|place|kind|category|guests|min_price|max_price|amenities[]]` : `{"data":[carte…],"meta":{"total":1,"truncated":false}}`, 60 cartes au plus, les plus récentes d'abord. `total` = annonces publiées dont l'épingle est dans la zone et qui respectent les filtres.
- `GET /places?q=` : `{"slug":"lyon","name":"Lyon","postal_code":"69001","country":"FR","region":"Rhône","latitude":45.764,"longitude":4.8357}` (`region` = département, null hors France).
- `GET /agencies?q&zone&after&per_page` (24 au plus, 12 par défaut) : `{"data":[{"ref":"ffgj8xqk7rju","name":"Agence des Lilas","address":"12 rue des Lilas, Limeil-Brévannes","listings_count":1,"has_phone":true,"has_email":false,"verified":false}],"meta":{"has_more":false,"next_cursor":null}}`.
- `GET /agency-zones` : `{"data":[{"slug":"val-de-marne","name":"Val-de-Marne","count":1}]}` (`count` = nombre d'agences visibles de la zone, tri décroissant puis par nom).
- `GET /agencies/{ref}` : `{"data":{"ref":"ffgj8xqk7rju","name":"Agence des Lilas","legal_name":"SAS Immobilière des Lilas","siren":"552100554","professional_card":"CPI 9401 2016 000 012 345","address":"12 rue des Lilas, Limeil-Brévannes","postal_code":"94450","city":"Limeil-Brévannes","verified":false,"member_since":"2026-12-22","phone":"+33 1 45 98 00 00","email":null,"listings_count":1,"short_term_count":1,"long_term_count":0,"rating":null}}` ; `rating` = `{"average":4.3,"count":3}` dès qu'un avis publié existe.
- `GET /agencies/{ref}/listings?kind&after&per_page` : cartes d'annonces publiées de l'agence, `meta.has_more` et `meta.next_cursor`.
- `GET /agencies/{ref}/reviews` : mêmes paramètres (`cursor`, `per_page`, `rating`, `sort`) et même forme que les avis d'annonce : `{"data":[],"meta":{"next_cursor":null,"summary":{"average":null,"count":0,"distribution":{"5":0,"4":0,"3":0,"2":0,"1":0}}}}`.
- `POST /agencies/{ref}/reports` : corps `{reason, details?, target?}` (`target`, s'il est envoyé, ne peut valoir que `agency`) ; réponse 201 `{"data":{"id","target":"agency","reason","created_at"}}`, jamais les détails ni l'identifiant de l'agence.
- `GET|PUT /org/{organization}/public-profile` : `{"data":{"ref","listed","show_phone","show_email","verified"}}` ; corps du `PUT` : `listed`, `show_phone`, `show_email` (booléens obligatoires). 201 à la création de la fiche, 200 ensuite ; `ref` null et tout à faux tant que la fiche n'existe pas.
- `GET /favorites` : chaque carte porte `favorited_at` (date d'ajout), la plus récente d'abord ; `kind` inconnu ou tableau : 422.

### Règles

- **Position approximative.** Le serveur ne connaît aucune coordonnée exacte d'unité ni d'annonce : `location` est le centre de la ville (`geo_cities`) décalé d'au plus 600 m, par un HMAC-SHA256 de `public_ref` sous une clé dérivée de `APP_KEY` (`ApproximateLocation`), arrondi à 5 décimales. Déterministe (l'épingle ne bouge pas d'une requête à l'autre), imprévisible sans la clé. Changer `APP_KEY` déplace les épingles sans rien révéler.
- **Carte.** `south`, `west`, `north`, `east` : chaînes décimales (6 décimales au plus), latitude de -90 à 90, longitude de -180 à 180, sud < nord, ouest < est, étendue de 10° de latitude et 15° de longitude au plus (sinon 422, « zoomez »). Pas d'antiméridien. Le filtre SQL porte sur les villes proches du rectangle (marge de 0,01°), puis la position d'épingle est calculée en PHP et comparée au rectangle : au plus 5 000 annonces candidates sont examinées, au-delà `truncated` vaut true et `total` est un minimum. Mêmes filtres et mêmes règles de validation que la recherche (`q` texte brut, tableaux refusés). Une annonce non publiée n'est jamais renvoyée.
- **Agence visible** = organisation de type `agency`, non suspendue, avec une fiche publique `listed`, une identité légale renseignée et au moins une annonce publiée. Sinon 404 `agency_not_found`, identique pour une référence inconnue, désactivée, suspendue ou sans annonce publiée (pas d'énumération). Le nom commercial est le nom de l'organisation ; adresse, SIREN, carte professionnelle, téléphone et e-mail viennent de l'identité légale (`organization_legal_identities`). Le téléphone et l'e-mail ne sortent que si l'agence a coché `show_phone` / `show_email` et les a renseignés ; `has_phone` / `has_email` reflètent exactement cela. `verified` n'est vrai que si la plateforme a posé `verified_at` : aucune route ne l'écrit pour l'instant (futur écran de console), toutes les agences sont donc « non vérifiées ».
- **Fiche publique** (`organization_public_profiles`, Organizations) : une ligne par organisation (`public_ref` unique, `listed`, `show_phone`, `show_email`, `verified_at`), créée à la première écriture et jamais depuis un champ du client (référence et vérification ignorées). Publier (`listed` vrai) exige une identité légale (`public_profile_incomplete`, 422) ; une organisation individuelle ne peut pas avoir de fiche (`public_profile_unavailable`, 422). Journalisée (ADR 0016).
- **Zones.** Département déduit du code postal de l'adresse légale de l'agence (`FrenchDepartments`, `CityDirectory::zoneOf`, Corse 2A/2B comprise, outre-mer à trois chiffres), `slug` = nom sans accents. Les agences hors de France n'ont pas de zone : elles apparaissent dans la liste mais ni dans `agency-zones` ni sous un filtre `zone`.
- **Liste des agences.** Tri par nom (sans accents ni casse) puis référence ; curseur `after` = clé de tri de la dernière agence servie (base64 URL, validé : texte sans caractère de contrôle). Le calcul se fait en mémoire sur les agences qui ont une annonce publiée (volume attendu : quelques centaines) ; à revoir au-delà de quelques milliers. `q` : 2 à 80 caractères, texte brut ; `zone` : `[a-z0-9-]` de 80 caractères au plus.
- **Avis d'agence** : avis publiés des annonces publiées de l'agence (jamais ceux d'un brouillon, d'une annonce archivée ou en attente de modération) ; `rating` de la fiche = moyenne à une décimale sur ces mêmes avis.
- **Signalement d'agence** : table `agency_reports` (agence, compte, motif, détails, statut `open` à la création), un par compte et par agence (409 `report_already_submitted`), refusé aux membres de l'agence (403 `report_forbidden`), 404 si l'agence n'est pas visible. Motifs de `ReportReason` (« autre » exige des détails). Compte supprimé : `details` effacé, comme pour les annonces. La modération (console) reste à coder.
- **Favoris** : `favorited_at` = date de création de la ligne `listing_favorites` ; le filtre `kind` s'applique dans la sous-requête des annonces publiées, donc le curseur reste stable.
- Codes d'erreur ajoutés (à reporter dans l'ADR 0014) : `agency_not_found` (404), `public_profile_unavailable` et `public_profile_incomplete` (422). `report_forbidden` couvre désormais aussi l'agence.

### Décisions

- Pas de table d'agence dans Listings : la fiche publique vit dans Organizations (propriétaire du nom, de l'identité légale et de l'adhésion) et Listings la lit par `AgencyDirectory`. Option écartée : dupliquer nom, adresse et SIREN dans Listings (deux sources à tenir à jour).
- Pas de colonne de coordonnées sur `listings` : la position approximative se recalcule ; stocker un décalage aléatoire aurait créé une donnée à protéger pour rien.
- Signalement d'agence dans une table propre plutôt que `listing_reports` : la ligne existante exige une annonce (clé étrangère non nulle) et son unicité est par annonce ; la rendre nullable aurait modifié une table en service.

### Vérifications restantes

- Rejouer `GeographyCatalog::seed()` (ou la migration, qui remplit `region` pour les communes existantes) : sur une base déjà peuplée, `region` est rempli par la migration `2026_12_22_100000_add_region_to_geo_cities`.
- Aucune agence n'est visible tant qu'aucune organisation n'a activé sa fiche (`PUT /org/{organization}/public-profile`) : l'écran de réglage correspondant n'existe pas encore côté mobile ni web. Les agences déjà en base sont à activer à la main ou par ce `PUT`.
- La pose de `verified_at` (vérification de la carte professionnelle par la plateforme) reste à coder dans la console.
- Charge réelle de `GET /listings/map` et de la liste des agences non mesurée (tests sur SQLite) ; la requête de carte examine jusqu'à 5 000 lignes à trois colonnes.

## Lien annonce ↔ lot (2026-12-22)

- Routes organisation seulement : `unit_id` (uuid ou `null`) est lu dans le détail, la liste et la vue d'ensemble d'une annonce (`ListingResource`), accepté à la création (`POST /org/{organization}/listings`) et à la modification (`PATCH …/listings/{listing}` : clé absente = lien inchangé, `null` = détache). `GET /org/{organization}/listings?unit_id=<uuid>` retrouve l'annonce d'un lot (uuid validé, tableau refusé). Les routes `/marketplace` n'exposent toujours pas `unit_id`.
- Le lot est vérifié par `Properties\PublicApi\UnitDirectory::find` dans la transaction ; inconnu, d'une autre organisation ou archivé : même réponse 422 `listing_unit_invalid` (aucune fuite d'existence). Un lot n'a qu'une annonce non archivée : 422 `listing_unit_already_listed`, aussi à la republication d'une annonce archivée. Le refus d'un lot archivé ne vaut qu'à l'attache : une annonce déjà liée garde son lot si celui-ci est archivé ensuite.
- Intégrité en base : migration additive `2026_12_22_100100_add_unit_link_to_listings` (colonne virtuelle `live_unit_key` = `unit_id` si le statut n'est pas `archived`, unique ; index `(organization_id, unit_id)` pour le filtre). Une course entre deux requêtes est donc arrêtée par la base.
- Lien inter-modules ajouté : Listings → Properties (`UnitDirectory`), lecture seule ; amendement du même jour dans l'ADR 0005, règle d'architecture de `tests/Feature/Listings/ArchitectureTest.php` ajustée (PublicApi seulement). Properties n'appelle pas Listings : pas de cycle.
- Codes d'erreur ajoutés (à reporter dans l'ADR 0014) : `listing_unit_invalid` (422), `listing_unit_already_listed` (422).

## Reprise des anciennes annonces (2026-12-26)

`legacy:import listings` (optionnel, après `properties`) reprend les annonces publiées et non supprimées de l'ancienne application, avec leurs photos (12 au plus, ordre d'origine).

- Rejetées : ventes, et types de bien sans catégorie (boutique, terrain, bureau…). Immeuble et hôtel deviennent `apartment`, signalés.
- Durée : « nuitée » et « day » donnent `short_stay`, « mois » et « month » `long_term`. Devise de l'organisation. `published_at` = date de création d'origine.
- Capacité absente de l'ancienne base : déduite, deux personnes par chambre (une en colocation), signalée pour vérification par l'agence. Sans chambre renseignée, l'annonce reste en brouillon.
- Commune cherchée par nom dans Geography (`CityDirectory::findByName`), puis à l'échelon supérieur, la localité devenant alors le quartier. Introuvable : brouillon. Rue et nom d'emplacement ne sont jamais repris.
- Référentiel étendu à des villes du Bénin, du Togo, du Cameroun, de Côte d'Ivoire et du Canada ; elles n'ont pas de code postal et l'API rend `postal_code: null`.
- Un lot qui a déjà une annonce vivante garde la sienne.
