<?php

declare(strict_types=1);

return [
    'billing' => [
        'gateway' => env('SUBSCRIPTIONS_BILLING_GATEWAY', 'none'),
        'currencies' => array_values(array_filter(explode(',', (string) env('SUBSCRIPTIONS_BILLING_CURRENCIES', 'EUR')))),
        'return_url' => env('SUBSCRIPTIONS_BILLING_RETURN_URL', 'http://agence.eguardimmo.test:3000/compte/abonnement'),
        'providers' => [
            'stripe' => [
                'secret_key' => env('PAYMENTS_STRIPE_SECRET_KEY'),
                'publishable_key' => env('PAYMENTS_STRIPE_PUBLISHABLE_KEY'),
                'webhook_secret' => env('SUBSCRIPTIONS_STRIPE_WEBHOOK_SECRET'),
                'tax_code' => 'txcd_10103001',
                'portal_configuration' => env('SUBSCRIPTIONS_STRIPE_PORTAL_CONFIGURATION', ''),
            ],
        ],
    ],
];
