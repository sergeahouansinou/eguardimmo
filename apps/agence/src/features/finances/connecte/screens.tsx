"use client";

import { bindLot } from "@/features/gestion/bind";
import { EncaissementsApiPage } from "./encaissements/EncaissementsApiPage";
import { FacturesApiPage } from "./factures/FacturesApiPage";
import { LoyersApiPage } from "./loyers/LoyersApiPage";
import { PaiementsEnLigneApiPage } from "./paiements/PaiementsEnLigneApiPage";
import { SaisiePaiementApiPage } from "./saisie/SaisiePaiementApiPage";

export const LoyersConnectedScreen = bindLot(LoyersApiPage);
export const FacturesConnectedScreen = bindLot(FacturesApiPage);
export const EncaissementsConnectedScreen = bindLot(EncaissementsApiPage);
export const SaisiePaiementConnectedScreen = bindLot(SaisiePaiementApiPage);
export const PaiementsEnLigneConnectedScreen = bindLot(PaiementsEnLigneApiPage);
