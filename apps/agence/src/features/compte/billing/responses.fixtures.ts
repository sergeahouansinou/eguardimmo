// Réponses réelles de l’API (backend, tests Subscriptions), identifiants Stripe du mode test.

export const subscriptionTrialing = {
  "data": {
    "plan": {
      "code": "free",
      "name": "Gratuit"
    },
    "status": "trialing",
    "trial_ends_at": "2026-12-27T10:00:00+00:00",
    "current_period_start": null,
    "current_period_end": null,
    "currency": "EUR",
    "billing_interval": null,
    "cancel_at_period_end": false,
    "paid": false
  }
} as const;

export const subscriptionActive = {
  "data": {
    "plan": {
      "code": "silver",
      "name": "Silver"
    },
    "status": "active",
    "trial_ends_at": null,
    "current_period_start": "2026-12-12T10:00:00+00:00",
    "current_period_end": "2027-01-12T10:00:00+00:00",
    "currency": "EUR",
    "billing_interval": "month",
    "cancel_at_period_end": false,
    "paid": true
  }
} as const;

export const subscriptionCancelling = {
  "data": {
    "plan": {
      "code": "silver",
      "name": "Silver"
    },
    "status": "cancelling",
    "trial_ends_at": null,
    "current_period_start": "2026-12-12T00:52:54+00:00",
    "current_period_end": "2027-12-12T00:52:54+00:00",
    "currency": "EUR",
    "billing_interval": "year",
    "cancel_at_period_end": true,
    "paid": true
  }
} as const;

export const plans = {
  "data": [
    {
      "code": "free",
      "name": "Gratuit",
      "monthly": {
        "amount": 0,
        "currency": "EUR"
      },
      "yearly": {
        "amount": 0,
        "currency": "EUR"
      },
      "tax_behavior": "exclusive",
      "entitlements": [
        {
          "feature": "banking",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "campaigns",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "charges",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "documents",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "inspections",
          "enabled": true,
          "limit": 4
        },
        {
          "feature": "invoicing",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "leases",
          "enabled": true,
          "limit": 2
        },
        {
          "feature": "maintenance",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "mandates",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "messaging",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "owner_funds",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "properties",
          "enabled": true,
          "limit": 1
        },
        {
          "feature": "recovery",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "rent",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "reporting",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "signatures_monthly",
          "enabled": true,
          "limit": 0
        },
        {
          "feature": "storage_mb",
          "enabled": true,
          "limit": 50
        },
        {
          "feature": "tenants",
          "enabled": true,
          "limit": 2
        },
        {
          "feature": "users",
          "enabled": true,
          "limit": 1
        }
      ]
    },
    {
      "code": "silver",
      "name": "Silver",
      "monthly": {
        "amount": 490,
        "currency": "EUR"
      },
      "yearly": {
        "amount": 5800,
        "currency": "EUR"
      },
      "tax_behavior": "exclusive",
      "entitlements": [
        {
          "feature": "banking",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "campaigns",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "charges",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "documents",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "inspections",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "invoicing",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "leases",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "maintenance",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "mandates",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "messaging",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "owner_funds",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "properties",
          "enabled": true,
          "limit": 5
        },
        {
          "feature": "recovery",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "rent",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "reporting",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "signatures_monthly",
          "enabled": true,
          "limit": 10
        },
        {
          "feature": "storage_mb",
          "enabled": true,
          "limit": 500
        },
        {
          "feature": "tenants",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "users",
          "enabled": true,
          "limit": null
        }
      ]
    },
    {
      "code": "gold",
      "name": "Gold",
      "monthly": {
        "amount": 1090,
        "currency": "EUR"
      },
      "yearly": {
        "amount": 11800,
        "currency": "EUR"
      },
      "tax_behavior": "exclusive",
      "entitlements": [
        {
          "feature": "banking",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "campaigns",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "charges",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "documents",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "inspections",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "invoicing",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "leases",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "maintenance",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "mandates",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "messaging",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "owner_funds",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "properties",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "recovery",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "rent",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "reporting",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "signatures_monthly",
          "enabled": true,
          "limit": 20
        },
        {
          "feature": "storage_mb",
          "enabled": true,
          "limit": 5120
        },
        {
          "feature": "tenants",
          "enabled": true,
          "limit": null
        },
        {
          "feature": "users",
          "enabled": true,
          "limit": null
        }
      ]
    }
  ],
  "meta": {
    "currency": "EUR",
    "online_payment": true
  }
} as const;

export const invoices = {
  "data": [
    {
      "id": "in_1UleYYP8RUGP7jqXB49g881f",
      "number": "D3AB57CB-0006",
      "issued_at": "2026-12-12T00:52:58+00:00",
      "total": {
        "amount": 44100,
        "currency": "EUR"
      },
      "tax": {
        "amount": 0,
        "currency": "EUR"
      },
      "status": "paid",
      "pdf_url": "https://pay.stripe.com/invoice/acct_1R2gprP8RUGP7jqX/test_YWNjdF8xUjJncHJQOFJVR1A3anFYLF9WbkYyY2VvSlFuaXJrRUk1MWhYVnhmYUNxR3BTZWVBLDE4NzU3NzU4Mg0200dYPHvHGk/pdf?s=ap",
      "hosted_url": "https://invoice.stripe.com/i/acct_1R2gprP8RUGP7jqX/test_YWNjdF8xUjJncHJQOFJVR1A3anFYLF9WbkYyY2VvSlFuaXJrRUk1MWhYVnhmYUNxR3BTZWVBLDE4NzU3NzU4Mg0200dYPHvHGk?s=ap"
    },
    {
      "id": "in_1UleYUP8RUGP7jqXpzEuXmOe",
      "number": "D3AB57CB-0005",
      "issued_at": "2026-12-12T00:52:54+00:00",
      "total": {
        "amount": 4900,
        "currency": "EUR"
      },
      "tax": {
        "amount": 0,
        "currency": "EUR"
      },
      "status": "paid",
      "pdf_url": "https://pay.stripe.com/invoice/acct_1R2gprP8RUGP7jqX/test_YWNjdF8xUjJncHJQOFJVR1A3anFYLF9WbkYyY3JvdFVFNGRpRGZ5ZWtuQVdROU9jYWltRlJDLDE4NzU3NzU4Mg02006HYrLywD/pdf?s=ap",
      "hosted_url": "https://invoice.stripe.com/i/acct_1R2gprP8RUGP7jqX/test_YWNjdF8xUjJncHJQOFJVR1A3anFYLF9WbkYyY3JvdFVFNGRpRGZ5ZWtuQVdROU9jYWltRlJDLDE4NzU3NzU4Mg02006HYrLywD?s=ap"
    }
  ]
} as const;

export const invoicesEmpty = {
  "data": []
} as const;

export const checkout = {
  "data": {
    "provider": "stripe",
    "publishable_key": "pk_test_eguardimmo",
    "client_secret": "cs_test_a1b2c3_secret_fixture"
  }
} as const;

export const portal = {
  "data": {
    "url": "https://billing.stripe.com/p/session/test_fixture"
  }
} as const;

export const problemReauth = {
  "type": "https://api.eguardimmo.test/problems/reauthentication_required",
  "title": "Confirmation requise",
  "status": 403,
  "detail": "Confirmez votre identité pour continuer.",
  "code": "reauthentication_required",
  "request_id": "01a2691b-bf04-7397-83bd-8a1881357125"
} as const;

// Réponse réelle de GET /subscription/usage (plan Gratuit, organisation vide, tests Subscriptions).
export const usageFree = {
  "data": [
    { "feature": "properties", "used": 0, "limit": 1, "unit": "count" },
    { "feature": "tenants", "used": 0, "limit": 2, "unit": "count" },
    { "feature": "leases", "used": 0, "limit": 2, "unit": "count" },
    { "feature": "inspections", "used": 0, "limit": 4, "unit": "count" },
    { "feature": "storage_mb", "used": 0, "limit": 50, "unit": "megabytes" },
    { "feature": "users", "used": 1, "limit": 1, "unit": "count" }
  ]
};
