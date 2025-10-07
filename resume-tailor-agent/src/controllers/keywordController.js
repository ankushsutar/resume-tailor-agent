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
