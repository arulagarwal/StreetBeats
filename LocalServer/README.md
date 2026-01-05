# StreetBeats Local Server

A simple Express server that creates Stripe PaymentIntents for testing the StreetBeats iOS app. This allows testing Stripe PaymentSheet without deploying Cloud Functions or incurring Firebase costs.

## Prerequisites

- Node.js 18+ installed

## Setup

### 1. Install Dependencies

```bash
cd LocalServer
npm install
```

### 2. Stripe API Keys (Pre-configured)

The Stripe test API keys are already hardcoded in `server.js`. Since this is a private repository, no additional configuration is needed.

> **Note:** The keys are test mode keys (`sk_test_` and `pk_test_`), so no real charges will occur.

## Running the Server

```bash
npm start
```

You should see:

```
🚀 StreetBeats Local Server running on http://localhost:3000

📋 Available endpoints:
   GET  /health                - Health check
   POST /create-payment-intent - Create PaymentIntent for PaymentSheet

💳 Stripe Test Cards:
   Success:     4242 4242 4242 4242
   Declined:    4000 0000 0000 9995
   3D Secure:   4000 0025 0000 3155

   Use any future expiry (e.g., 12/34) and any CVC (e.g., 123)
```

## Testing with iOS Simulator

The iOS Simulator can reach `localhost` directly, so no additional configuration is needed.

## Test Cards

Use these Stripe test card numbers:

| Card Number | Result |
|-------------|--------|
| `4242 4242 4242 4242` | ✅ Success |
| `4000 0000 0000 9995` | ❌ Declined (insufficient funds) |
| `4000 0025 0000 3155` | 🔐 Requires 3D Secure authentication |
| `4000 0000 0000 0002` | ❌ Declined (generic) |

For all test cards:
- **Expiry**: Any future date (e.g., `12/34`)
- **CVC**: Any 3 digits (e.g., `123`)
- **ZIP**: Any 5 digits (e.g., `12345`)

## Troubleshooting

### iOS app can't connect

1. Check the server is running: `curl http://localhost:3000/health`
2. For physical device, ensure correct IP address
3. Check iOS App Transport Security settings allow HTTP (for localhost)

### Payment fails immediately

1. Check server console for error messages
2. Ensure amount is at least 100 cents ($1.00)

## Project Structure

```
LocalServer/
├── package.json     # Dependencies
├── server.js        # Main server code (configure keys here)
└── README.md        # This file
```

## Related Documentation

- [Stripe PaymentSheet iOS](https://stripe.com/docs/payments/accept-a-payment?platform=ios)
- [Stripe Test Cards](https://stripe.com/docs/testing)
- [Stripe API Reference](https://stripe.com/docs/api)
