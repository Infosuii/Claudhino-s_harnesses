# AWS Bedrock

AWS-hosted foundation models (Claude, Llama, Mistral, Amazon Nova) behind one Converse API, billed to an AWS account.
Checked 2026-12-01 against the official docs.

## The 3 most demo-able things
1. **Claude on AWS**: the same Claude models, with AWS billing and credits (sponsor credits usually come as AWS credits).
2. **Model swap in one string**: Converse has one request shape for every model, so you can show Claude next to Nova or Llama live.
3. **Knowledge Bases and Agents**: managed RAG over an S3 folder, and managed agents. Set them up in the console before the event.

## Key
- `AWS_BEARER_TOKEN_BEDROCK` (required): a Bedrock API key. In the console: Bedrock > API keys > Generate. Long-term keys are for exploring (fine for a hackathon). Short-term keys last up to 12 h.
- `AWS_REGION` (optional): defaults to `us-east-1`.
- `BEDROCK_MODEL_ID` (optional): defaults to `global.anthropic.claude-opus-5-5` (Claude Opus 5.5, global profile, 10% cheaper). Use an **inference profile** ID (`global.`, `us.`, `eu.`): the bare `anthropic.claude-opus-5-5` isn't invokable in-region.

## Free tier and limits (2026-12-01)
- No free tier for model inference: pay per token (see aws.amazon.com/bedrock/pricing). Hackathon AWS credits cover it.
- Model access is automatic for current models, but the first call auto-subscribes through AWS Marketplace and can take up to 15 minutes. Make that first call before kickoff.
- Quotas are per model and region (Service Quotas console). New accounts get low ones.

## Load-bearing in 60 seconds
**The one feature: the reasoning step runs inside AWS, on the team's own account.** Route the core decision (classify, plan, extract) through `askBedrock()`.
- 0-20 s: the user's input goes in; the screen shows "running on Amazon Bedrock (Claude Opus 5.5, eu/us region)".
- 20-45 s: the structured result drives the next screen (a decision with reasons, a filled form).
- 45-60 s: one line in the pitch: data stays in our AWS account and region, billed to AWS credits, no extra vendor.
Judges with AWS credits as the prize look for Bedrock in the request path, not an AWS logo.

## Add it
`hk kit add aws-bedrock` copies `client.ts` (`askBedrock(prompt)`) and, in a Next.js app, `app/api/aws-bedrock/route.ts`.
Smoke test the key: `hk kit check aws-bedrock` (a 1-token Converse call). The snippets use fetch and the standard library, so nothing to install. For IAM credentials instead of an API key, install the SDK: `npm i @aws-sdk/client-bedrock-runtime` or `pip install boto3`.

## Demo insurance (record, then replay)
- `DEMO_RECORD=1 npm run dev` (or `python app.py`), then click through the demo once: each AWS Bedrock response is saved to `.demo-cache/aws-bedrock/` (never a key or header; git-ignored).
- `DEMO_REPLAY=1 npm run dev`: the same answers come back with their recorded delay and the network is never touched. Venue wifi down or key dead, the demo looks the same.
- A prompt that wasn't recorded gets the newest recording of the same call; nothing recorded at all is one clear error.
- Off by default. `hk demo-guard` checks the recordings exist before the pitch.

## Gotchas
1. `AccessDeniedException` on the first call usually means a missing Marketplace subscription permission (`aws-marketplace:Subscribe`), not a bad key.
2. `ValidationException` about on-demand throughput: use the `global.`/`us.` inference profile ID, not the base model ID.
3. API keys work only for Bedrock. S3, Knowledge Base setup and the rest of AWS still need IAM credentials.

## Docs
- API keys: https://docs.aws.amazon.com/bedrock/latest/userguide/api-keys-use.html
- Converse: https://docs.aws.amazon.com/bedrock/latest/userguide/conversation-inference.html
- Inference profiles: https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support.html
- Model access: https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html
