<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum SavedViewScreen: string
{
    case Annonces = 'annonces';
    case Assurances = 'assurances';
    case BalanceAgee = 'balance-agee';
    case Banque = 'banque';
    case Baux = 'baux';
    case Biens = 'biens';
    case Campagnes = 'campagnes';
    case Charges = 'charges';
    case ComptesRendus = 'comptes-rendus';
    case Conges = 'conges';
    case Contacts = 'contacts';
    case Depenses = 'depenses';
    case Documents = 'documents';
    case Ecritures = 'ecritures';
    case Encaissements = 'encaissements';
    case Equipe = 'equipe';
    case EtatsDesLieux = 'etats-des-lieux';
    case Factures = 'factures';
    case Fiscalite = 'fiscalite';
    case Fonds = 'fonds';
    case GrandLivre = 'grand-livre';
    case Honoraires = 'honoraires';
    case Impayes = 'impayes';
    case Interventions = 'interventions';
    case Journal = 'journal';
    case Locataires = 'locataires';
    case Loyers = 'loyers';
    case Mandants = 'mandants';
    case Mandats = 'mandats';
    case PaiementsEnLigne = 'paiements-en-ligne';
    case Reversements = 'reversements';
    case Support = 'support';
    case Taches = 'taches';
}
