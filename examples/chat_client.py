"""Call vLLM with the official OpenAI Python client.

    pip install openai
    python examples/chat_client.py
"""
import os

from openai import OpenAI

MODEL = os.environ.get("MODEL", "LiquidAI/LFM2.5-VL-450M")
BASE_URL = os.environ.get("BASE_URL", "http://localhost:8000/v1")

# vLLM does not check the key unless you start it with --api-key.
client = OpenAI(base_url=BASE_URL, api_key="not-needed")

stream = client.chat.completions.create(
    model=MODEL,
    messages=[
        {"role": "user", "content": "In simple words, what is PagedAttention in vLLM?"},
    ],
    max_tokens=200,
    stream=True,
)

for chunk in stream:
    if chunk.choices and chunk.choices[0].delta.content:
        print(chunk.choices[0].delta.content, end="", flush=True)
print()
