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
