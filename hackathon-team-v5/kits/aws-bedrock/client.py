"""AWS Bedrock: one Converse call with a Bedrock API key (bearer token). Standard library only: nothing to install.
Using IAM credentials instead? The official SDK: pip install boto3 (boto3 reads AWS_BEARER_TOKEN_BEDROCK too)."""
import json
import os
import urllib.error
import urllib.parse
import urllib.request

try:  # DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README
    from .replay import demo_urlopen
except ImportError:
    from replay import demo_urlopen


def ask_bedrock(prompt: str, max_tokens: int = 16000) -> str:
    key = os.environ.get("AWS_BEARER_TOKEN_BEDROCK")
    if not key:
        raise RuntimeError("AWS_BEARER_TOKEN_BEDROCK is not set: export it or add it to .env (Bedrock console > API keys > Generate)")
    region = os.environ.get("AWS_REGION", "us-east-1")
    model = os.environ.get("BEDROCK_MODEL_ID", "global.anthropic.claude-opus-5-5")
    url = f"https://bedrock-runtime.{region}.amazonaws.com/model/{urllib.parse.quote(model, safe='')}/converse"
    body = {"messages": [{"role": "user", "content": [{"text": prompt}]}], "inferenceConfig": {"maxTokens": max_tokens}}
    req = urllib.request.Request(url, data=json.dumps(body).encode(), method="POST", headers={
        "authorization": f"Bearer {key}", "content-type": "application/json"})
    try:
        with demo_urlopen("aws-bedrock", req, 120) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"Bedrock {e.code}: {e.read().decode(errors='replace')[:300]}") from None
    return "".join(c.get("text", "") for c in data.get("output", {}).get("message", {}).get("content", []))


if __name__ == "__main__":
    print(ask_bedrock("Say hello in five words."))
