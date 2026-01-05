/**
 * StreetBeats Local Server
 * 
 * A simple Express server that creates Stripe PaymentIntents for testing.
 * This allows testing Stripe PaymentSheet without deploying Cloud Functions.
 * 
 * SETUP INSTRUCTIONS:
 * 1. Copy this file and rename it to server.js
 * 2. Replace the placeholder keys with your actual Stripe test keys
 * 3. Never commit server.js to version control
 * 
 * Endpoints:
 * - POST /create-payment-intent: Creates PaymentIntent + EphemeralKey
 * - GET /health: Health check endpoint
 * 
 * Usage:
 * 1. Replace the placeholder keys below with your actual Stripe test keys
 * 2. Run: npm install
 * 3. Run: npm start
 * 4. Server runs on http://localhost:3000
 */

const express = require('express');
const cors = require('cors');
const Stripe = require('stripe');

// ============================================
// STRIPE API KEYS - Replace with your own keys
// Get these from https://dashboard.stripe.com/test/apikeys
// ============================================
const STRIPE_SECRET_KEY = 'sk_test_YOUR_STRIPE_SECRET_KEY_HERE';
const STRIPE_PUBLISHABLE_KEY = 'pk_test_YOUR_STRIPE_PUBLISHABLE_KEY_HERE';

// Initialize Express
const app = express();
const PORT = process.env.PORT || 3000;

// Initialize Stripe with secret key
const stripe = new Stripe(STRIPE_SECRET_KEY);

// Middleware
app.use(cors());
app.use(express.json());

// In-memory storage for customers (maps userId to Stripe customerId)
// In production, you'd store this in a database
const customerMap = new Map();

/**
 * Health check endpoint
 */
app.get('/health', (req, res) => {
  res.json({ 
    status: 'ok', 
    timestamp: new Date().toISOString(),
    stripe: STRIPE_SECRET_KEY && !STRIPE_SECRET_KEY.includes('YOUR_') ? 'configured' : 'missing'
  });
});


/**
 * Get or create a Stripe customer
 * @param {string} userId - Firebase user ID
 * @param {string} email - User's email
 * @param {string} name - User's display name
 * @returns {Promise<string>} Stripe customer ID
 */
async function getOrCreateCustomer(userId, email, name) {
  // Check in-memory cache first
  if (customerMap.has(userId)) {
    console.log(`Using cached customer for user ${userId}`);
    return customerMap.get(userId);
  }

  // Search for existing customer by metadata
  const existingCustomers = await stripe.customers.list({
    email: email,
    limit: 1
  });

  if (existingCustomers.data.length > 0) {
    const customerId = existingCustomers.data[0].id;
    customerMap.set(userId, customerId);
    console.log(`Found existing customer ${customerId} for user ${userId}`);
    return customerId;
  }

  // Create new customer
  const customer = await stripe.customers.create({
    email: email,
    name: name,
    metadata: {
      firebaseUserId: userId
    }
  });

  customerMap.set(userId, customer.id);
  console.log(`Created new customer ${customer.id} for user ${userId}`);
  return customer.id;
}


/**
 * POST /create-payment-intent
 * 
 * Creates a Stripe PaymentIntent and returns the data needed for PaymentSheet.
 * 
 * Request body:
 * {
 *   amount: number,          // Amount in cents (e.g., 1000 for $10.00)
 *   performerId: string,     // Performer's Firebase user ID
 *   performerName: string,   // Performer's display name
 *   senderId: string,        // Sender's Firebase user ID
 *   senderEmail: string,     // Sender's email
 *   senderName: string       // Sender's display name
 * }
 * 
 * Response:
 * {
 *   clientSecret: string,
 *   ephemeralKey: string,
 *   customerId: string,
 *   publishableKey: string
 * }
 */
app.post('/create-payment-intent', async (req, res) => {
  try {
    const { 
      amount, 
      performerId, 
      performerName, 
      senderId, 
      senderEmail, 
      senderName 
    } = req.body;

    // Validate required fields
    if (!amount || !performerId || !performerName || !senderId || !senderEmail || !senderName) {
      return res.status(400).json({ 
        error: 'Missing required fields',
        required: ['amount', 'performerId', 'performerName', 'senderId', 'senderEmail', 'senderName']
      });
    }

    // Validate amount (minimum $1, maximum $500)
    if (amount < 100) {
      return res.status(400).json({ error: 'Minimum amount is $1.00 (100 cents)' });
    }
    if (amount > 50000) {
      return res.status(400).json({ error: 'Maximum amount is $500.00 (50000 cents)' });
    }

    console.log(`\nCreating PaymentIntent for $${(amount / 100).toFixed(2)}`);
    console.log(`   From: ${senderName} (${senderId})`);
    console.log(`   To: ${performerName} (${performerId})`);


    // Get or create Stripe customer for the sender
    const customerId = await getOrCreateCustomer(senderId, senderEmail, senderName);

    // Create an ephemeral key for the customer
    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customerId },
      { apiVersion: '2023-10-16' }
    );

    // Create the PaymentIntent
    const paymentIntent = await stripe.paymentIntents.create({
      amount: amount,
      currency: 'usd',
      customer: customerId,
      automatic_payment_methods: {
        enabled: true,
      },
      metadata: {
        sender_id: senderId,
        sender_name: senderName,
        performer_id: performerId,
        performer_name: performerName,
        app: 'streetbeats'
      },
      description: `Tip from ${senderName} to ${performerName}`
    });

    console.log(`PaymentIntent created: ${paymentIntent.id}`);

    res.json({
      clientSecret: paymentIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customerId: customerId,
      publishableKey: STRIPE_PUBLISHABLE_KEY,
      paymentIntentId: paymentIntent.id
    });

  } catch (error) {
    console.error('Error creating PaymentIntent:', error.message);
    res.status(500).json({ 
      error: 'Failed to create payment intent',
      message: error.message 
    });
  }
});


/**
 * Start the server
 */
app.listen(PORT, () => {
  console.log(`\nStreetBeats Local Server running on http://localhost:${PORT}`);
  console.log(`\nAvailable endpoints:`);
  console.log(`   GET  /health                - Health check`);
  console.log(`   POST /create-payment-intent - Create PaymentIntent for PaymentSheet`);
  console.log(`\nStripe Test Cards:`);
  console.log(`   Success:     4242 4242 4242 4242`);
  console.log(`   Declined:    4000 0000 0000 9995`);
  console.log(`   3D Secure:   4000 0025 0000 3155`);
  console.log(`\n   Use any future expiry (e.g., 12/34) and any CVC (e.g., 123)\n`);
});
