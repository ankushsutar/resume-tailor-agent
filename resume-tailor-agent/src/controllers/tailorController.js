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
