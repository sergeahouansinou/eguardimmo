// Réponses réelles de l’API (tests Recovery du backend) ; la ligne de mandant suit MandantResource, la capture n’en contenait aucune.

export const partiesResponse = {
  "data": [
    {
      "id": "01a26932-44d9-72d6-afdd-9c12eaa41585",
      "kind": "person",
      "display_name": "Patrick Pelletier",
      "primary_email": null,
      "primary_phone": null,
      "is_anonymized": false,
      "archived_at": null
    }
  ],
  "links": {
    "first": null,
    "last": null,
    "prev": null,
    "next": null
  },
  "meta": {
    "path": "https://api.eguardimmo.test/api/v1/org/01a26932-44c8-71b0-a534-eefc25ee1dd2/parties",
    "per_page": 8,
    "next_cursor": null,
    "prev_cursor": null
  }
};

export const tenanciesResponse = {
  "data": [
    {
      "party": {
        "id": "01a26932-44d9-72d6-afdd-9c12eaa41585",
        "display_name": "Patrick Pelletier",
        "kind": "person",
        "is_anonymized": false
      },
      "leases": [
        {
          "id": "01a26932-44d6-73c9-90d6-c27bfda17af6",
          "reference": "BL-2026-97008",
          "role": "tenant",
          "phase": "running",
          "main_unit": {
            "id": "01a26932-44d8-73c3-bcb4-7d8349877448",
            "reference": "LOT-30522",
            "property": {
              "id": "01a26932-44d7-7315-9629-3027ebc22174",
              "name": "Résidence Richard"
            }
          },
          "since": "2026-01-01",
          "end_date": null
        }
      ]
    }
  ]
};

export const unitsResponse = {
  "data": [
    {
      "id": "01a26932-44d8-73c3-bcb4-7d8349877448",
      "property": {
        "id": "01a26932-44d7-7315-9629-3027ebc22174",
        "name": "Résidence Richard"
      },
      "parent_unit_id": null,
      "unit_type": {
        "id": "01a26932-4494-72e2-bc81-ab891a3c6d28",
        "key": "apartment",
        "label": "Appartement",
        "semantic_key": "residential"
      },
      "reference": "LOT-30522",
      "floor": 1,
      "surface_hundredths": 5200,
      "characteristics": [],
      "custom_fields": [],
      "lock_version": 1,
      "archived_at": null
    }
  ],
  "links": {
    "first": null,
    "last": null,
    "prev": null,
    "next": null
  },
  "meta": {
    "path": "https://api.eguardimmo.test/api/v1/org/01a26932-44c8-71b0-a534-eefc25ee1dd2/units",
    "per_page": 5,
    "next_cursor": null,
    "prev_cursor": null
  }
};

export const leasesResponse = {
  "data": [
    {
      "id": "01a26932-44d6-73c9-90d6-c27bfda17af6",
      "reference": "BL-2026-97008",
      "jurisdiction": "FR",
      "regime_key": "fr.residential.unfurnished",
      "status": "signed",
      "phase": "running",
      "starts_on": "2026-01-01",
      "end_date": "2028-12-31",
      "duration_months": 36,
      "tacit_renewal": true,
      "periodicity": "monthly",
      "currency": "EUR",
      "main_unit": {
        "id": "01a26932-44d8-73c3-bcb4-7d8349877448",
        "reference": "LOT-30522",
        "property": {
          "id": "01a26932-44d7-7315-9629-3027ebc22174",
          "name": "Résidence Richard"
        }
      },
      "tenants": [
        {
          "id": "01a26932-44d9-72d6-afdd-9c12eaa41585",
          "display_name": "Patrick Pelletier",
          "kind": "person",
          "is_anonymized": false
        }
      ],
      "lock_version": 1,
      "archived_at": null
    }
  ],
  "links": {
    "first": null,
    "last": null,
    "prev": null,
    "next": null
  },
  "meta": {
    "path": "https://api.eguardimmo.test/api/v1/org/01a26932-44c8-71b0-a534-eefc25ee1dd2/leases",
    "per_page": 5,
    "next_cursor": null,
    "prev_cursor": null
  }
};

export const debtorsResponse = {
  "data": [
    {
      "party": {
        "id": "01a26932-44d9-72d6-afdd-9c12eaa41585",
        "name": "Patrick Pelletier"
      },
      "outstanding": {
        "amount": 210000,
        "currency": "EUR"
      },
      "items": 3,
      "oldest_due_date": "2026-09-05",
      "days_overdue": 72
    }
  ],
  "meta": {
    "as_of": "2026-11-16",
    "total": {
      "amount": 210000,
      "currency": "EUR"
    },
    "items": 3,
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
        "bucket": "31_90",
        "outstanding": {
          "amount": 140000,
          "currency": "EUR"
        },
        "items": 2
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
    "unassigned": {
      "items": 0,
      "outstanding": {
        "amount": 0,
        "currency": "EUR"
      }
    }
  }
};

export const mandantsEmptyResponse = {
  "data": []
};

export const mandantRow = (partyId: string, displayName: string) => ({ party_id: partyId, display_name: displayName, mandate_count: 2, running_mandate_count: 1 });
