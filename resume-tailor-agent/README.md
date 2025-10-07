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
