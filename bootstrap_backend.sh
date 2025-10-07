#!/usr/bin/env bash
set -e

PROJECT_NAME="resume-tailor-agent"
mkdir -p "$PROJECT_NAME"
cd "$PROJECT_NAME"

# -------- package.json --------
cat > package.json << 'EOF'
{
  "name": "resume-tailor-agent",
  "version": "1.0.0",
  "private": true,
  "type": "module",
  "main": "src/server.js",
  "scripts": {
    "start": "node src/server.js",
    "dev": "nodemon src/server.js"
  }
}
EOF

# -------- .env.example --------
cat > .env.example << 'EOF'
# Server
PORT=5000
APP_URL=http://localhost:5000

# OpenAI
OPENAI_API_KEY=your_openai_key

# Razorpay (preferred for India)
RAZORPAY_KEY_ID=your_razorpay_key_id
RAZORPAY_KEY_SECRET=your_razorpay_key_secret

# Stripe (optional)
STRIPE_SECRET_KEY=your_stripe_key
EOF

# -------- README --------
cat > README.md << 'EOF'
# Resume Tailoring Agent - Backend

## Quick start
1. Copy .env.example to .env and fill keys.
2. Install: npm install
3. Run dev: npm run dev

## Endpoints
- POST /upload-resume (multipart: resume) -> { text, meta }
- POST /extract-keywords -> { keywords }
- POST /tailor-resume -> { tailoredResume }
- POST /ats-score -> { score, matched, missing }
- POST /export -> { fileUrl } (mock/local)
- POST /payment/checkout -> { orderId, gateway }
- POST /payment/verify -> { verified }
- GET /health -> "OK"

## Notes
- Privacy-first: We do not persist resume files by default.
- Payments: Razorpay implemented; Stripe optional.
- Export: DOCX/PDF generation included (basic).
EOF

# -------- src folder --------
mkdir -p src/controllers src/services src/utils src/middlewares uploads exports

# -------- server.js --------
cat > src/server.js << 'EOF'
import express from "express";
import cors from "cors";
import morgan from "morgan";
import dotenv from "dotenv";
import path from "path";
import { fileURLToPath } from "url";
import routes from "./routes.js";

dotenv.config();

const app = express();
app.use(cors({ origin: "*"}));
app.use(express.json({ limit: "2mb" }));
app.use(express.urlencoded({ extended: true }));
app.use(morgan("dev"));

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Static serve exports for downloads
app.use("/exports", express.static(path.join(__dirname, "../exports")));

app.get("/health", (_req, res) => res.send("OK"));
app.use("/", routes);

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`Resume Tailoring Agent API running on port ${PORT}`);
});
EOF

# -------- routes.js --------
cat > src/routes.js << 'EOF'
import { Router } from "express";
import multer from "multer";
import { uploadResume } from "./controllers/uploadController.js";
import { extractKeywords } from "./controllers/keywordController.js";
import { tailorResume } from "./controllers/tailorController.js";
import { atsScore } from "./controllers/atsController.js";
import { exportFile } from "./controllers/exportController.js";
import { checkoutPayment, verifyPayment } from "./controllers/paymentController.js";

const router = Router();

// Multer for file uploads
const upload = multer({ dest: "uploads/" });

// Resume upload + parse
router.post("/upload-resume", upload.single("resume"), uploadResume);

// Keyword extraction
router.post("/extract-keywords", extractKeywords);

// Tailoring
router.post("/tailor-resume", tailorResume);

// ATS score
router.post("/ats-score", atsScore);

// Export DOCX/PDF
router.post("/export", exportFile);

// Payments
router.post("/payment/checkout", checkoutPayment);
router.post("/payment/verify", verifyPayment);

export default router;
EOF

# -------- controllers: uploadController.js --------
cat > src/controllers/uploadController.js << 'EOF'
import fs from "fs";
import path from "path";
import pdfParse from "pdf-parse";
import mammoth from "mammoth";

export async function uploadResume(req, res) {
  try {
    if (!req.file) return res.status(400).json({ error: "No resume file received." });

    const filePath = req.file.path;
    const ext = path.extname(req.file.originalname).toLowerCase();

    let text = "";
    let meta = { type: "", name: req.file.originalname, size: req.file.size };

    if (ext === ".pdf") {
      const buffer = fs.readFileSync(filePath);
      const data = await pdfParse(buffer);
      text = data.text || "";
      meta.type = "pdf";
    } else if (ext === ".docx") {
      const buffer = fs.readFileSync(filePath);
      const result = await mammoth.extractRawText({ buffer });
      text = result.value || "";
      meta.type = "docx";
    } else if (ext === ".txt") {
      text = fs.readFileSync(filePath, "utf8");
      meta.type = "txt";
    } else {
      return res.status(400).json({ error: "Unsupported file type. Use PDF, DOCX, or TXT." });
    }

    // Privacy-first: remove uploaded file after parsing
    try { fs.unlinkSync(filePath); } catch (_) {}

    // Basic cleanup
    text = text.replace(/\r/g, " ").replace(/\t/g, " ").replace(/\s{2,}/g, " ").trim();

    return res.json({ text, meta });
  } catch (err) {
    console.error("uploadResume error:", err);
    return res.status(500).json({ error: "Failed to parse resume." });
  }
}
EOF

# -------- controllers: keywordController.js --------
cat > src/controllers/keywordController.js << 'EOF'
import { extractKeywordsFromJD } from "../services/aiService.js";

export async function extractKeywords(req, res) {
  try {
    const { jobDescription } = req.body;
    if (!jobDescription || jobDescription.trim().length < 20) {
      return res.status(400).json({ error: "Job description is too short or missing." });
    }

    const keywords = await extractKeywordsFromJD(jobDescription);
    return res.json({ keywords });
  } catch (err) {
    console.error("extractKeywords error:", err);
    return res.status(500).json({ error: "Keyword extraction failed." });
  }
}
EOF

# -------- controllers: tailorController.js --------
cat > src/controllers/tailorController.js << 'EOF'
import { tailorResumeText } from "../services/aiService.js";

export async function tailorResume(req, res) {
  try {
    const { resumeText, keywords } = req.body;
    if (!resumeText || !Array.isArray(keywords)) {
      return res.status(400).json({ error: "Missing resumeText or keywords array." });
    }

    const tailoredResume = await tailorResumeText(resumeText, keywords);
    return res.json({ tailoredResume });
  } catch (err) {
    console.error("tailorResume error:", err);
    return res.status(500).json({ error: "Resume tailoring failed." });
  }
}
EOF

# -------- controllers: atsController.js --------
cat > src/controllers/atsController.js << 'EOF'
export async function atsScore(req, res) {
  try {
    const { tailoredResume, jobDescription } = req.body;
    if (!tailoredResume || !jobDescription) {
      return res.status(400).json({ error: "Missing tailoredResume or jobDescription." });
    }

    const jdTokens = tokenize(jobDescription);
    const resumeTokens = tokenize(tailoredResume);

    const uniqueJD = new Set(jdTokens);
    const matched = [];
    const missing = [];

    uniqueJD.forEach((tok) => {
      if (resumeTokens.includes(tok)) matched.push(tok);
      else missing.push(tok);
    });

    const score = Math.round((matched.length / (matched.length + missing.length)) * 100);
    return res.json({ score, matched, missing });
  } catch (err) {
    console.error("atsScore error:", err);
    return res.status(500).json({ error: "ATS scoring failed." });
  }
}

function tokenize(str) {
  return (str || "")
    .toLowerCase()
    .replace(/[^a-z0-9+.#]/g, " ")
    .split(/\s+/)
    .filter(Boolean)
    .filter((t) => t.length > 2);
}
EOF

# -------- controllers: exportController.js --------
cat > src/controllers/exportController.js << 'EOF'
import path from "path";
import { fileURLToPath } from "url";
import fs from "fs";
import PDFDocument from "pdfkit";
import { Document, Packer, Paragraph, TextRun } from "docx";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

export async function exportFile(req, res) {
  try {
    const { format, content } = req.body;
    if (!content || !format) return res.status(400).json({ error: "Missing content or format." });

    const safeName = `resume_${Date.now()}`;
    const exportsDir = path.join(__dirname, "../..", "exports");
    if (!fs.existsSync(exportsDir)) fs.mkdirSync(exportsDir, { recursive: true });

    if (format === "pdf") {
      const pdfPath = path.join(exportsDir, `${safeName}.pdf`);
      const doc = new PDFDocument({ margin: 40 });
      const stream = fs.createWriteStream(pdfPath);
      doc.pipe(stream);

      content.split("\n").forEach((line) => doc.fontSize(11).text(line));
      doc.end();

      stream.on("finish", () => {
        return res.json({ fileUrl: `/exports/${safeName}.pdf` });
      });
    } else if (format === "docx") {
      const docxPath = path.join(exportsDir, `${safeName}.docx`);
      const paragraphs = content.split("\n").map((line) => new Paragraph({ children: [new TextRun(line)] }));
      const doc = new Document({ sections: [{ properties: {}, children: paragraphs }] });
      const buffer = await Packer.toBuffer(doc);
      fs.writeFileSync(docxPath, buffer);
      return res.json({ fileUrl: `/exports/${safeName}.docx` });
    } else {
      return res.status(400).json({ error: "Unsupported format. Use 'pdf' or 'docx'." });
    }
  } catch (err) {
    console.error("exportFile error:", err);
    return res.status(500).json({ error: "Export failed." });
  }
}
EOF

# -------- controllers: paymentController.js --------
cat > src/controllers/paymentController.js << 'EOF'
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
EOF

# -------- services: aiService.js --------
cat > src/services/aiService.js << 'EOF'
import OpenAI from "openai";

const client = process.env.OPENAI_API_KEY ? new OpenAI({ apiKey: process.env.OPENAI_API_KEY }) : null;

export async function extractKeywordsFromJD(jobDescription) {
  if (!client) throw new Error("OpenAI not configured.");
  const prompt = `Extract the top 20 role-relevant keywords from this job description.
Return a JSON array of single strings (skills, tools, responsibilities). Only the JSON array.

Job Description:
${jobDescription}
`;

  const completion = await client.chat.completions.create({
    model: "gpt-4o-mini",
    messages: [
      { role: "system", content: "You extract ATS-relevant keywords succinctly." },
      { role: "user", content: prompt }
    ],
    temperature: 0.2
  });

  let content = completion.choices[0]?.message?.content?.trim() || "[]";
  // Safe parse: strip backticks if any
  content = content.replace(/^```json\s*/i, "").replace(/```$/i, "");
  try {
    const parsed = JSON.parse(content);
    return Array.isArray(parsed) ? parsed.slice(0, 20) : [];
  } catch {
    return [];
  }
}

export async function tailorResumeText(resumeText, keywords) {
  if (!client) throw new Error("OpenAI not configured.");
  const keywordList = keywords.join(", ");
  const prompt = `Rewrite the following resume content to naturally incorporate these keywords while maintaining professional tone, ATS-friendly structure (no tables), and measurable impact.
Ensure bullet points remain concise; keep role-specific achievements; avoid fluff.
Keywords: ${keywordList}

Resume:
${resumeText}
`;

  const completion = await client.chat.completions.create({
    model: "gpt-4o-mini",
    messages: [
      { role: "system", content: "You are a professional resume optimizer focusing on ATS compatibility." },
      { role: "user", content: prompt }
    ],
    temperature: 0.3
  });

  return completion.choices[0]?.message?.content?.trim() || resumeText;
}
EOF

# -------- Install dependencies --------
npm install express cors morgan dotenv multer pdf-parse mammoth openai docx pdfkit razorpay stripe nodemon

echo "✅ Project scaffolded."
echo "Next steps:"
echo "1) Copy .env.example to .env and fill your keys."
echo "2) Run: npm run dev"
