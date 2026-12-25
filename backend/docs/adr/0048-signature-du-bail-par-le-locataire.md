# ADR 0048 — Signature du bail par le locataire

Statut : proposé (2026-12-22), à relire par un juriste avant ouverture en production. Concrétise la « solution hybride » de l'ADR 0011 (§ Signature électronique) pour la première étape : la signature électronique **simple** du locataire sur le document du bail. Complète l'ADR 0036 (« aucun parcours de signature n'est encore codé ») et réutilise la preuve de l'ADR 0045.

## Contexte

- Le bail naît en brouillon ; `SignLease` (agence) le passe à `signed` en enregistrant une date et un fichier signé hors ligne. Rien ne permettait au locataire de lire et signer lui-même.
- La maquette mobile « CptSignatureBail » (planche 36) montre : faits du bail, document PDF, zone de signature, case d'accord, refus motivé.

## Décision

### 1. Parcours

1. L'agence (`owner`, `admin`, `manager`) envoie le bail à un locataire en cours : `POST /org/{org}/leases/{lease}/signature-requests` `{party_id}`. Le bail doit être **brouillon, complet** (lot principal, loyer en vigueur), non archivé ; la fiche doit être un locataire en cours **rattaché à un compte** (`PartyLinks::accountsOf`). Un seul parcours ouvert par (bail, locataire) : colonne virtuelle `live_key` unique.
2. Le serveur **fige** la fiche de synthèse du bail (PDF produit par `LeaseContracts`, ADR 0036) : copie privée dans Documents (`tenant_space`, jamais servie par le téléchargement générique), empreinte SHA-256, taille, nombre de pages (best effort), faits présentés (bailleur, locataire, début, durée, loyer, dépôt). Si le PDF ne peut pas être produit (Gotenberg), 503 et **rien n'est écrit**.
3. Le locataire lit `GET /tenant/lease-signatures[/{id}]` et le PDF figé `…/document` (`Cache-Control: private, no-store`). Chaque lecture revérifie l'empreinte (409 `lease_signature_document_altered` si le contenu a changé) et écrit un événement `viewed`.
4. Il signe `POST /tenant/lease-signatures/{id}/signature` `{agree: true, signature_kind: typed_name, document_sha256}` sous `reauthenticated` (preuve de moins de 10 minutes, ADR 0045) ou refuse `POST …/refusal` `{reason, note?}` (motifs fermés : `rent_or_charges`, `clauses`, `other` ; précision libre ≤ 500 caractères, **chiffrée**, jamais dans l'audit ni le journal).
5. Le serveur ne reprend du client **ni nom ni date** : le nom signé est le nom **figé à l'envoi** (`facts.tenant_name`, celui que le locataire a vu) ; si la fiche a été renommée depuis, la demande est close `superseded` (409 `lease_signature_closed`) et l'agence en renvoie une. L'horodatage est celui du serveur, l'empreinte présentée doit égaler l'empreinte figée (409 `lease_signature_document_mismatch` sinon). **Sous verrou, la signature exige qu'un événement `viewed` du même compte existe pour la demande** (journalisé par `GET …/document`) : sinon 409 `lease_signature_not_viewed`. Le refus reprend les mêmes contrôles d'échéance et de version du bail (`SignatureOpenness`) : une demande échue ou remplacée est close, jamais « refusée ».
6. La signature du locataire **ne change pas le statut du bail** : il reste brouillon. `SignLease` (agence) demeure la validation qui le fait passer à `signed` ; la notification `leases.signature_signed` invite l'équipe à le faire. Un refus laisse le bail en brouillon et notifie l'équipe. Sous verrou, `SignLease` répond 409 `lease_signature_outdated` si un locataire en cours a signé une version du bail différente de la version courante (`lease_lock_version`) sans avoir signé depuis la version courante. Sortie : envoyer une nouvelle demande de signature, ou valider avec un `signed_file_id` (contrat signé hors application). Un locataire sorti du bail ne bloque pas.

### 2. Statuts et validité

`pending → signed | refused | cancelled | expired | superseded`. Validité 7 jours (`LEASES_SIGNATURE_VALIDITY_DAYS`, 1 à 30), fixée par le serveur. Le statut **effectif** est calculé à la lecture (échu ⇒ `expired`, bail modifié depuis l'envoi ⇒ `superseded`) et persisté par : la commande planifiée `leases:expire-signature-requests` (horaire), le hook `Lease::saved` (toute écriture qui change `lock_version`, `status` ou `archived_at` remplace les parcours ouverts, avec événement `superseded`), l'agence (`DELETE …/signature-requests/{id}`, rejouable) et les tentatives de signature tardives. Une demande close ne se rouvre pas : l'agence en envoie une nouvelle.

### 3. Preuve

- Journal `lease_signature_events` **en ajout seul** (déclencheurs `RowGuards`, ADR 0017) : `sent`, `viewed`, `signed`, `refused`, `cancelled`, `expired`, `superseded`, avec IP, navigateur, méthode de réauthentification, empreinte du document, horodatage serveur.
- Table `lease_signature_requests` : colonnes cœur (document, empreinte, validité, signataire, version du bail) figées dès l'insertion ; **aucune modification** une fois la demande close ; suppression interdite.
- Audit : `leases.signature_request.{sent,document_viewed,signed,refused,cancelled}` sans contenu sensible.

### 4. Sécurité

- Locataire : `auth:sanctum`, `no-operator-token`, `space:tenant`, `verified`, `leases.private`. La propriété se vérifie par le couple (organisation, fiche) rattaché au compte **et** `signer_user_id` ; toute autre demande répond 404 identique (`lease_signature_not_found`), sans distinguer « inexistante » et « à autrui ». Un compte dont la fiche est détachée perd l'accès.
- Débits : envoi 20/h, lecture 60/min, document 30/min, signature et refus 10/h.
- Idempotence : rejouer une signature ou un refus répond 409 `lease_signature_closed` sans second événement (verrou du bail puis de la demande).

## Options écartées

- **Code à usage unique (OTP) à l'instant de signer** (ADR 0011) : la planche n'a pas de champ de code ; la ré-authentification récente (mot de passe ou TOTP, ADR 0045) en tient lieu. À arbitrer par le juriste : un OTP par SMS ou e-mail ajouterait un second facteur distinct.
- **Passer le bail à `signed` dès la signature du locataire** : écarte l'agence (date, fichier signé, co-locataires, bailleur) ; la validation par l'agence reste.
- **Signature manuscrite dessinée (image)** : valeur probante comparable mais fichier à stocker, à protéger et à rendre ; la signature saisie (`typed_name`) est le nom de la fiche pris côté serveur.
- **Exemplaire dans `lease_documents`** : refuse les brouillons et n'est lisible du locataire que sur un bail signé (ADR 0036) ; l'exemplaire se relit par `…/document`.

## Limites juridiques

Signature électronique **simple** : pas de scellement PAdES, pas d'horodatage qualifié, pas de prestataire de confiance (hors périmètre, services externes, ADR 0011). Elle ne vaut pas, à elle seule, signature qualifiée ; la force probante repose sur le faisceau (document figé, empreinte, journal, IP, réauthentification) et se discute devant un juge. Texte d'accord et valeur au regard du droit local du bail : à faire valider.

## Conséquences

- Aucune dépendance de module nouvelle : Leases lit déjà Documents, Parties (`PartyLinks`) et Organizations (`OrganizationDirectory`) ; Notifications écoute les événements `LeaseSignatureRequested/Signed/Refused`.
- Actions à l'exploitation : migration `2026_12_22_400000_create_lease_signature_tables`, planificateur actif (`leases:expire-signature-requests`), Gotenberg joignable (`LEASES_GOTENBERG_URL`).
