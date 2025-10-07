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
