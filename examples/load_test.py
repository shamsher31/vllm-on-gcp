"""Send many requests at once to see continuous batching at work.

    pip install openai
    python examples/load_test.py --users 1
    python examples/load_test.py --users 32

Compare the two runs: total tokens per second should rise a lot,
while each request gets only a little slower.
While it runs, watch the vLLM log for "Running: N reqs" and "KV cache usage".
"""
import argparse
import asyncio
import os
import time

from openai import AsyncOpenAI

PROMPTS = [
    "Write a short story about a robot learning to cook.",
    "Explain how a GPU differs from a CPU.",
    "Give five tips for writing clean Python code.",
    "Describe the city of Pune to a first-time visitor.",
    "What is the difference between training and inference?",
    "Summarise how the internet works for a ten-year-old.",
    "List the pros and cons of remote work.",
    "Explain what a vector database is.",
]


async def one_request(client, model, prompt, max_tokens):
    start = time.perf_counter()
    resp = await client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": prompt}],
        max_tokens=max_tokens,
        temperature=0.7,
    )
    elapsed = time.perf_counter() - start
    return resp.usage.completion_tokens, elapsed


async def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--users", type=int, default=32, help="requests sent at the same time")
    parser.add_argument("--max-tokens", type=int, default=256)
    parser.add_argument("--model", default=os.environ.get("MODEL", "LiquidAI/LFM2.5-VL-450M"))
    parser.add_argument("--base-url", default=os.environ.get("BASE_URL", "http://localhost:8000/v1"))
    args = parser.parse_args()

    client = AsyncOpenAI(base_url=args.base_url, api_key="not-needed")
    prompts = [PROMPTS[i % len(PROMPTS)] for i in range(args.users)]

    print(f"Sending {args.users} requests at once to {args.base_url} ...")
    start = time.perf_counter()
    results = await asyncio.gather(
        *(one_request(client, args.model, p, args.max_tokens) for p in prompts)
    )
    wall = time.perf_counter() - start

    total_tokens = sum(tokens for tokens, _ in results)
    avg_latency = sum(t for _, t in results) / len(results)
    per_user_speed = sum(tok / t for tok, t in results) / len(results)

    print(f"Requests:               {len(results)}")
    print(f"Total output tokens:    {total_tokens}")
    print(f"Wall time:              {wall:.1f} s")
    print(f"Total throughput:       {total_tokens / wall:.0f} tokens/s")
    print(f"Avg time per request:   {avg_latency:.1f} s")
    print(f"Avg speed per user:     {per_user_speed:.0f} tokens/s")


if __name__ == "__main__":
    asyncio.run(main())
