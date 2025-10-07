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
