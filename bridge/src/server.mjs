import "dotenv/config";
import express from "express";
import OpenAI from "openai";

const app = express();
const port = Number(process.env.PORT || 8787);
const model = process.env.OPENAI_MODEL || "gpt-5";

if (!process.env.OPENAI_API_KEY) {
  console.error("Missing OPENAI_API_KEY. Copy .env.example to .env and add your key.");
  process.exit(1);
}

const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });

app.use(express.json({ limit: "512kb" }));

app.get("/health", (_req, res) => {
  res.json({ ok: true, service: "roblox-studio-ai-bridge", model });
});

app.post("/v1/review", async (req, res) => {
  try {
    const { source, instruction = "Review this Luau script." } = req.body ?? {};
    const error = validateRequest(source, instruction);
    if (error) return res.status(400).json({ error });

    const response = await openai.responses.create({
      model,
      instructions: [
        "You are reviewing Luau code for Roblox Studio.",
        "Prioritize correctness, client/server trust boundaries, RemoteEvent validation, performance, maintainability, and Roblox-specific pitfalls.",
        "Do not claim you executed the code.",
        "Return concise Markdown with findings ordered by severity and concrete fixes."
      ].join(" "),
      input: `Developer request:\n${instruction}\n\nSelected Luau source:\n\n${source}`
    });

    res.json({ result: response.output_text });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: "The model request failed." });
  }
});

app.post("/v1/refactor", async (req, res) => {
  try {
    const { source, instruction = "Refactor this script without changing intended behavior." } = req.body ?? {};
    const error = validateRequest(source, instruction);
    if (error) return res.status(400).json({ error });

    const response = await openai.responses.create({
      model,
      instructions: [
        "You refactor Luau for Roblox Studio.",
        "Preserve intended behavior unless the developer explicitly requests a behavior change.",
        "Keep client/server authority secure and validate remote input on the server.",
        "Return only the complete replacement Luau source. Do not use Markdown fences."
      ].join(" "),
      input: `Developer request:\n${instruction}\n\nOriginal Luau source:\n\n${source}`
    });

    res.json({ source: stripCodeFence(response.output_text) });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: "The model request failed." });
  }
});

function validateRequest(source, instruction) {
  if (typeof source !== "string" || source.trim().length === 0) {
    return "source must be a non-empty string";
  }
  if (typeof instruction !== "string") {
    return "instruction must be a string";
  }
  if (source.length > 180_000) {
    return "source is too large for this demo bridge";
  }
  if (instruction.length > 8_000) {
    return "instruction is too large";
  }
  return null;
}

function stripCodeFence(text) {
  const trimmed = String(text || "").trim();
  const match = trimmed.match(/^```(?:lua|luau)?\s*([\s\S]*?)\s*```$/i);
  return match ? match[1] : trimmed;
}

app.listen(port, "127.0.0.1", () => {
  console.log(`Roblox Studio AI Bridge listening on http://127.0.0.1:${port}`);
});
