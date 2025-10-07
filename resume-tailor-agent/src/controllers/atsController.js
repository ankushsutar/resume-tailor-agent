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
