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
