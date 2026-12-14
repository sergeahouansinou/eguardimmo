// Réponses réelles de GET /recovery/aged-balance (tests Recovery du backend : deux locataires, l'un avec mandant, dossier et paiement).

export const agedBalance = {
  "data": [
    {
      "party": {
        "id": "01a26941-e0f1-7143-aadb-0d0870ba1eea",
        "name": "Roland Maillot"
      },
      "lease": {
        "id": "01a26941-e0ef-7209-a27b-9a87f99bedc5",
        "reference": "BL-2026-18244"
      },
      "unit": {
        "id": "01a26941-e0f1-7143-aadb-0d086f693144",
        "reference": "LOT-80799",
        "address": {"line1": "12 rue des Tilleuls", "line2": null, "postal_code": "69006", "city": "Lyon", "country": "FR"},
        "property": {
          "id": "01a26941-e0f0-7052-b099-cf099b9895b2",
          "name": "Résidence Moreno"
        }
      },
      "mandant": {
        "party_id": "01a26941-e176-7027-ba53-1f9db60904d2",
        "name": "Lucas Perrot"
      },
      "outstanding": {
        "amount": 202000,
        "currency": "EUR"
      },
      "not_due": {"amount": 0, "currency": "EUR"},
      "buckets": {
        "0_30": {
          "amount": 70000,
          "currency": "EUR"
        },
        "31_60": {
          "amount": 82000,
          "currency": "EUR"
        },
        "61_90": {
          "amount": 50000,
          "currency": "EUR"
        },
        "over_90": {
          "amount": 0,
          "currency": "EUR"
        }
      },
      "items": 4,
      "oldest_due_date": "2026-09-05",
      "days_overdue": 72,
      "last_payment_on": "2026-11-10",
      "has_account": true,
      "reminders": {"count": 1, "last_on": "2026-11-10"},
      "next_step": "follow_up",
      "case": {
        "id": "01a26941-e1ab-73ea-a364-ec338c111d86",
        "number": "RC-2026-0001",
        "status": "open",
        "last_act": {
          "type": "call",
          "performed_on": "2026-11-16"
        }
      }
    },
    {
      "party": {
        "id": "01a26941-e1b4-7067-9c91-6cdc32a9abfc",
        "name": "Philippe Bernard"
      },
      "lease": {
        "id": "01a26941-e1b3-71af-b4de-7158a0d2aacf",
        "reference": "BL-2026-55974"
      },
      "unit": {
        "id": "01a26941-e1b4-7067-9c91-6cdc31260006",
        "reference": "LOT-94362",
        "address": {"line1": "3 avenue Meunier", "line2": null, "postal_code": "69006", "city": "Lyon", "country": "FR"},
        "property": {
          "id": "01a26941-e1b3-71af-b4de-7158a1e4b681",
          "name": "Résidence Meunier"
        }
      },
      "mandant": null,
      "outstanding": {
        "amount": 12000,
        "currency": "EUR"
      },
      "not_due": {"amount": 45000, "currency": "EUR"},
      "buckets": {
        "0_30": {
          "amount": 0,
          "currency": "EUR"
        },
        "31_60": {
          "amount": 12000,
          "currency": "EUR"
        },
        "61_90": {
          "amount": 0,
          "currency": "EUR"
        },
        "over_90": {
          "amount": 0,
          "currency": "EUR"
        }
      },
      "items": 1,
      "oldest_due_date": "2026-10-15",
      "days_overdue": 32,
      "last_payment_on": null,
      "has_account": false,
      "reminders": {"count": 0, "last_on": null},
      "next_step": "first_reminder",
      "case": null
    }
  ],
  "meta": {
    "as_of": "2026-11-16",
    "total": {
      "amount": 214000,
      "currency": "EUR"
    },
    "items": 5,
    "buckets": [
      {
        "bucket": "0_30",
        "outstanding": {
          "amount": 70000,
          "currency": "EUR"
        },
        "items": 1
      },
      {
        "bucket": "31_60",
        "outstanding": {
          "amount": 94000,
          "currency": "EUR"
        },
        "items": 3
      },
      {
        "bucket": "61_90",
        "outstanding": {
          "amount": 50000,
          "currency": "EUR"
        },
        "items": 1
      },
      {
        "bucket": "over_90",
        "outstanding": {
          "amount": 0,
          "currency": "EUR"
        },
        "items": 0
      }
    ],
    "not_due": {"amount": 45000, "currency": "EUR"},
    "unassigned": {
      "items": 0,
      "outstanding": {
        "amount": 0,
        "currency": "EUR"
      }
    }
  }
};

export const agedBalanceEmpty = {
  "data": [],
  "meta": {
    "as_of": "2026-11-16",
    "total": {
      "amount": 0,
      "currency": "EUR"
    },
    "items": 0,
    "buckets": [
      {
        "bucket": "0_30",
        "outstanding": {
          "amount": 0,
          "currency": "EUR"
        },
        "items": 0
      },
      {
        "bucket": "31_60",
        "outstanding": {
          "amount": 0,
          "currency": "EUR"
        },
        "items": 0
      },
      {
        "bucket": "61_90",
        "outstanding": {
          "amount": 0,
          "currency": "EUR"
        },
        "items": 0
      },
      {
        "bucket": "over_90",
        "outstanding": {
          "amount": 0,
          "currency": "EUR"
        },
        "items": 0
      }
    ],
    "not_due": {"amount": 0, "currency": "EUR"},
    "unassigned": {
      "items": 0,
      "outstanding": {
        "amount": 0,
        "currency": "EUR"
      }
    }
  }
};
