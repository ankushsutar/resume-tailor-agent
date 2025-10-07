import Razorpay from "razorpay";
import crypto from "crypto";
// Stripe optional
import Stripe from "stripe";

const razorpay = process.env.RAZORPAY_KEY_ID && process.env.RAZORPAY_KEY_SECRET
  ? new Razorpay({
      key_id: process.env.RAZORPAY_KEY_ID,
      key_secret: process.env.RAZORPAY_KEY_SECRET
    })
  : null;

const stripe = process.env.STRIPE_SECRET_KEY ? new Stripe(process.env.STRIPE_SECRET_KEY) : null;

export async function checkoutPayment(req, res) {
  try {
    const { amount, currency, gateway } = req.body;
    const amt = Number(amount) || 19900; // default 199.00 in paise/cents
    const curr = currency || "INR";
    const gw = gateway || (razorpay ? "razorpay" : "stripe");

    if (gw === "razorpay") {
      if (!razorpay) return res.status(400).json({ error: "Razorpay not configured." });
      const order = await razorpay.orders.create({
        amount: amt,
        currency: curr,
        receipt: `rcpt_${Date.now()}`,
        notes: { product: "Resume Tailoring" }
      });
      return res.json({ gateway: "razorpay", orderId: order.id, amount: order.amount, currency: order.currency });
    } else {
      if (!stripe) return res.status(400).json({ error: "Stripe not configured." });
      const session = await stripe.checkout.sessions.create({
        mode: "payment",
        payment_method_types: ["card"],
        line_items: [
          { price_data: { currency: curr, product_data: { name: "Resume Tailoring" }, unit_amount: amt }, quantity: 1 }
        ],
        success_url: `${process.env.APP_URL}/success`,
        cancel_url: `${process.env.APP_URL}/cancel`
      });
      return res.json({ gateway: "stripe", sessionId: session.id, url: session.url });
    }
  } catch (err) {
    console.error("checkoutPayment error:", err);
    return res.status(500).json({ error: "Payment checkout failed." });
  }
}

export async function verifyPayment(req, res) {
  try {
    const { gateway } = req.body;
    if (gateway === "razorpay") {
      const { razorpay_order_id, razorpay_payment_id, razorpay_signature } = req.body;
      if (!razorpay_order_id || !razorpay_payment_id || !razorpay_signature) {
        return res.status(400).json({ error: "Missing Razorpay verification params." });
      }
      const body = razorpay_order_id + "|" + razorpay_payment_id;
      const expectedSignature = crypto
        .createHmac("sha256", process.env.RAZORPAY_KEY_SECRET)
        .update(body.toString())
        .digest("hex");
      const verified = expectedSignature === razorpay_signature;
      return res.json({ verified });
    } else {
      // For Stripe, rely on webhook in production; simplified here.
      return res.json({ verified: true });
    }
  } catch (err) {
    console.error("verifyPayment error:", err);
    return res.status(500).json({ error: "Payment verification failed." });
  }
}
