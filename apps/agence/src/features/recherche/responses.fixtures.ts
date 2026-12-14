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

// Formes reprises des ressources PortfolioRowResource, MandantRowResource, AccountResource, SubAccountPageResource et DocumentRegister.
export const portfolioResponse = {
  data: [
    {
      unit: {
        id: "01a26932-44d8-73c3-bcb4-7d8349877448",
        reference: "LOT-30522",
        property: { id: "01a26932-44d7-7315-9629-3027ebc22174", name: "Résidence Richard" },
        address: { line1: "5 rue Vendôme", line2: null, postal_code: "69006", city: "Lyon", country: "FR" },
        unit_type: { id: "01a26932-4494-72e2-bc81-ab891a3c6d28", key: "apartment", label: "Appartement", semantic_key: "residential" },
        surface_hundredths: 5200,
        floor: 1,
        characteristics: {},
        cover_photo_id: "01a26932-0000-7000-8000-0000000000f0",
        photo_count: 1,
        is_archived: false,
      },
      occupancy: "occupied",
      state: "in_debt",
      lease: null,
      tenants: [{ id: "01a26932-44d9-72d6-afdd-9c12eaa41585", display_name: "Patrick Pelletier" }],
      mandate: { id: "01a26932-0000-7000-8000-0000000000d0", reference: "M-2023-0071", status: "active", end_date: null, to_renew: false, mandant: { id: "01a26932-0000-7000-8000-0000000000aa", display_name: "SCI Richard" } },
      rent: null,
      debt: null,
    },
  ],
  meta: { page: 1, per_page: 8, total: 14, last_page: 2, as_of: "2026-11-16" },
};

export const mandantRowsResponse = {
  data: [
    {
      mandant: { id: "01a26932-0000-7000-8000-0000000000aa", display_name: "Claire Pelletier", type: "individual", legal_form: null, email: null, is_archived: false },
      state: "active",
      mandate: { id: "01a26932-0000-7000-8000-0000000000d0", reference: "M-2023-0071", end_date: null },
      running_mandate_count: 1,
      unit_count: 2,
      monthly_rent: { amount: 184000, currency: "EUR" },
      payable: null,
      debt: null,
      iban_last4: null,
    },
  ],
  meta: { page: 1, per_page: 8, total: 1, last_page: 1, as_of: "2026-11-16" },
  kpis: { mandants: { total: 6 } },
};

export const accountsResponse = {
  data: [
    { id: "01a26932-0000-7000-8000-0000000000e1", code: "411", label: "Locataires", role: "tenant_receivable", normal_side: "debit", balances: [{ amount: 45000, currency: "EUR" }] },
    { id: "01a26932-0000-7000-8000-0000000000e2", code: "512", label: "Banque", role: "bank", normal_side: "debit", balances: [] },
  ],
};

export const subAccountsResponse = {
  data: [{ party: { id: "01a26932-44d9-72d6-afdd-9c12eaa41585", name: "Patrick Pelletier" }, balance: { amount: 45000, currency: "EUR" }, lines: 3 }],
};

export const documentsResponse = {
  data: [
    {
      id: "01a26932-0000-7000-8000-0000000000f5",
      kind: "lease",
      description: null,
      archived_at: null,
      lock_version: 1,
      created_at: "2026-01-02T09:00:00+00:00",
      file: { id: "01a26932-0000-7000-8000-0000000000f6", name: "Bail Pelletier.pdf", mime_type: "application/pdf", size_bytes: 1200, scan_status: "clean" },
      subject: { type: "lease", id: "01a26932-44d6-73c9-90d6-c27bfda17af6", label: "Bail BL-2026-97008" },
      sharing: { mandant: false, tenant: true },
    },
  ],
  meta: { page: 1, per_page: 5, total: 1, last_page: 1, as_of: "2026-11-16" },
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
