// Réponses réelles de GET /accounting/ledger et POST /accounting/ledger/matches (capturées sur le backend).
export const ledgerBefore = {
  "data": {
    "account": {
      "id": "01a2695a-0d8f-7307-b924-26dbd72fe59f",
      "code": "2000",
      "label": "Créances locataires",
      "role": "tenant_receivable",
      "normal_side": "debit"
    },
    "from": "2026-10-01",
    "to": "2026-11-30",
    "opening_balance": {
      "amount": 51000,
      "currency": "EUR"
    },
    "groups": [
      {
        "party": {
          "id": "01a2695a-0d89-7214-a594-ed1a15105d67",
          "name": "Anaïs Roux"
        },
        "opening_balance": {
          "amount": 0,
          "currency": "EUR"
        },
        "lines": [
          {
            "id": "01a2695a-0d93-721e-9ae3-1c3822e33727",
            "entry_id": "01a2695a-0d92-7136-8f4e-c3f0b09794c8",
            "reference": "2026-000002",
            "date": "2026-10-01",
            "journal": "rent",
            "label": "Loyer novembre",
            "debit": {
              "amount": 45000,
              "currency": "EUR"
            },
            "credit": {
              "amount": 0,
              "currency": "EUR"
            },
            "balance": {
              "amount": 45000,
              "currency": "EUR"
            },
            "match": null
          },
          {
            "id": "01a2695a-0d94-7374-b000-8757c1f67624",
            "entry_id": "01a2695a-0d94-7374-b000-8757c0907a7f",
            "reference": "2026-000003",
            "date": "2026-10-02",
            "journal": "bank",
            "label": "Encaissement",
            "debit": {
              "amount": 0,
              "currency": "EUR"
            },
            "credit": {
              "amount": 45000,
              "currency": "EUR"
            },
            "balance": {
              "amount": 0,
              "currency": "EUR"
            },
            "match": null
          },
          {
            "id": "01a2695a-0d95-7188-8093-6eeaf8406334",
            "entry_id": "01a2695a-0d95-7188-8093-6eeaf657d2ae",
            "reference": "2026-000004",
            "date": "2026-11-01",
            "journal": "rent",
            "label": "Loyer novembre",
            "debit": {
              "amount": 45000,
              "currency": "EUR"
            },
            "credit": {
              "amount": 0,
              "currency": "EUR"
            },
            "balance": {
              "amount": 45000,
              "currency": "EUR"
            },
            "match": null
          }
        ],
        "debit": {
          "amount": 90000,
          "currency": "EUR"
        },
        "credit": {
          "amount": 45000,
          "currency": "EUR"
        },
        "closing_balance": {
          "amount": 45000,
          "currency": "EUR"
        }
      },
      {
        "party": {
          "id": "01a2695a-0d89-7214-a594-ed1a15c0b585",
          "name": "Louis Petit"
        },
        "opening_balance": {
          "amount": 51000,
          "currency": "EUR"
        },
        "lines": [
          {
            "id": "01a2695a-0d97-735c-a712-5825b3f3e8cb",
            "entry_id": "01a2695a-0d96-7149-96ef-66954178ed75",
            "reference": "2026-000005",
            "date": "2026-10-19",
            "journal": "rent",
            "label": "Loyer novembre",
            "debit": {
              "amount": 51000,
              "currency": "EUR"
            },
            "credit": {
              "amount": 0,
              "currency": "EUR"
            },
            "balance": {
              "amount": 102000,
              "currency": "EUR"
            },
            "match": null
          }
        ],
        "debit": {
          "amount": 51000,
          "currency": "EUR"
        },
        "credit": {
          "amount": 0,
          "currency": "EUR"
        },
        "closing_balance": {
          "amount": 102000,
          "currency": "EUR"
        }
      }
    ],
    "debit": {
      "amount": 141000,
      "currency": "EUR"
    },
    "credit": {
      "amount": 45000,
      "currency": "EUR"
    },
    "closing_balance": {
      "amount": 147000,
      "currency": "EUR"
    }
  }
};

export const ledgerAfter = {
  "data": {
    "account": {
      "id": "01a2695a-0d8f-7307-b924-26dbd72fe59f",
      "code": "2000",
      "label": "Créances locataires",
      "role": "tenant_receivable",
      "normal_side": "debit"
    },
    "from": "2026-10-01",
    "to": "2026-11-30",
    "opening_balance": {
      "amount": 51000,
      "currency": "EUR"
    },
    "groups": [
      {
        "party": {
          "id": "01a2695a-0d89-7214-a594-ed1a15105d67",
          "name": "Anaïs Roux"
        },
        "opening_balance": {
          "amount": 0,
          "currency": "EUR"
        },
        "lines": [
          {
            "id": "01a2695a-0d93-721e-9ae3-1c3822e33727",
            "entry_id": "01a2695a-0d92-7136-8f4e-c3f0b09794c8",
            "reference": "2026-000002",
            "date": "2026-10-01",
            "journal": "rent",
            "label": "Loyer novembre",
            "debit": {
              "amount": 45000,
              "currency": "EUR"
            },
            "credit": {
              "amount": 0,
              "currency": "EUR"
            },
            "balance": {
              "amount": 45000,
              "currency": "EUR"
            },
            "match": {
              "id": "01a2695a-0dbc-7146-8b54-8cc0c6114eaa",
              "code": "A"
            }
          },
          {
            "id": "01a2695a-0d94-7374-b000-8757c1f67624",
            "entry_id": "01a2695a-0d94-7374-b000-8757c0907a7f",
            "reference": "2026-000003",
            "date": "2026-10-02",
            "journal": "bank",
            "label": "Encaissement",
            "debit": {
              "amount": 0,
              "currency": "EUR"
            },
            "credit": {
              "amount": 45000,
              "currency": "EUR"
            },
            "balance": {
              "amount": 0,
              "currency": "EUR"
            },
            "match": {
              "id": "01a2695a-0dbc-7146-8b54-8cc0c6114eaa",
              "code": "A"
            }
          },
          {
            "id": "01a2695a-0d95-7188-8093-6eeaf8406334",
            "entry_id": "01a2695a-0d95-7188-8093-6eeaf657d2ae",
            "reference": "2026-000004",
            "date": "2026-11-01",
            "journal": "rent",
            "label": "Loyer novembre",
            "debit": {
              "amount": 45000,
              "currency": "EUR"
            },
            "credit": {
              "amount": 0,
              "currency": "EUR"
            },
            "balance": {
              "amount": 45000,
              "currency": "EUR"
            },
            "match": null
          }
        ],
        "debit": {
          "amount": 90000,
          "currency": "EUR"
        },
        "credit": {
          "amount": 45000,
          "currency": "EUR"
        },
        "closing_balance": {
          "amount": 45000,
          "currency": "EUR"
        }
      },
      {
        "party": {
          "id": "01a2695a-0d89-7214-a594-ed1a15c0b585",
          "name": "Louis Petit"
        },
        "opening_balance": {
          "amount": 51000,
          "currency": "EUR"
        },
        "lines": [
          {
            "id": "01a2695a-0d97-735c-a712-5825b3f3e8cb",
            "entry_id": "01a2695a-0d96-7149-96ef-66954178ed75",
            "reference": "2026-000005",
            "date": "2026-10-19",
            "journal": "rent",
            "label": "Loyer novembre",
            "debit": {
              "amount": 51000,
              "currency": "EUR"
            },
            "credit": {
              "amount": 0,
              "currency": "EUR"
            },
            "balance": {
              "amount": 102000,
              "currency": "EUR"
            },
            "match": null
          }
        ],
        "debit": {
          "amount": 51000,
          "currency": "EUR"
        },
        "credit": {
          "amount": 0,
          "currency": "EUR"
        },
        "closing_balance": {
          "amount": 102000,
          "currency": "EUR"
        }
      }
    ],
    "debit": {
      "amount": 141000,
      "currency": "EUR"
    },
    "credit": {
      "amount": 45000,
      "currency": "EUR"
    },
    "closing_balance": {
      "amount": 147000,
      "currency": "EUR"
    }
  }
};

export const ledgerMatch = {
  "data": {
    "id": "01a2695a-0dbc-7146-8b54-8cc0c6114eaa",
    "code": "A",
    "account_id": "01a2695a-0d8f-7307-b924-26dbd72fe59f",
    "party_id": "01a2695a-0d89-7214-a594-ed1a15105d67"
  }
};
